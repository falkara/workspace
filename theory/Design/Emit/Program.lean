/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Design.Emit.Core
public import Design.Format.Read
public import Translator.Target.JavaScript.Refusal
public import Translator.Target.JavaScript.Lowering.Naming
public import Translator.Target.JavaScript.Lowering.Parameter

import Translator.Target.JavaScript.Effect.Harness
import Translator.Target.JavaScript.Effect.Declaration.Basic
import Translator.Target.JavaScript.Lowering.Term
import Translator.Target.JavaScript.Imports
import Translator.Target.JavaScript.Name
import Translator.Target.JavaScript.Runtime.Effect

/-!
# Program

The module defines the program of Effect that a design of the core takes, {lit}`<Name>.design.ts`,
or {lit}`<Name>.wiring.ts` for a diagram of signals, and its test, {lit}`<Name>.design.test.ts` or
{lit}`<Name>.wiring.test.ts`. The program binds the expression of the term of every box to an
exported constant by the name of its binding, after the boxes wired into it, and imports every
module of the package that the expressions name from the package by its name, such as
{lit}`import { MealyMachine } from '@falkara/simulation';`, as an application of the package does,
and every module of Effect by name. The test of {lit}`@effect/vitest` checks every box whose term is
a stream against the values that the kernel of Lean computes for the first elements of the term, as
a vector checks a rule, and imports the program as the namespace {lit}`Design`.

The module defines as well the modules of Effect that a library of the core takes, one for every
module that the boxes of the library export their values from, such as {lit}`src/Length.ts`, each
of which exports the expression of the term of every box of its module by the name and with the
comment of its export.

## Implementation Notes

The test checks that the program computes what the kernel of Lean computes for the terms of the
design, the chain from the design to the program, and not that the program is correct, as a prefix
of a stream is no proof of the stream. It names every function of Effect that runs a box by its
member of the harness of {module}`Translator.Target.JavaScript.Effect.Harness`.
-/

public section

namespace Design.Emit.Program

open Translator Translator.Target Translator.Target.JavaScript Translator.Target.JavaScript.Effect

/-- Tells whether a name is one that a program binds a term to, a name that opens with a letter,
{lit}`_`, or {lit}`$`, goes on with letters, digits, {lit}`_`, and {lit}`$`, and is no reserved word
of JavaScript. -/
def isBindingName (name : String) : Bool :=
  match name.toList with
  | first :: rest =>
    (first.isAlpha || first == '_' || first == '$') &&
      rest.all (fun character ↦ character.isAlphanum || character == '_' || character == '$') &&
      !JavaScript.reservedWords.contains name
  | [] => false

/-- Gives the name of TypeScript that the term of a box binds to, the words of its id between
hyphens in camel case, such as {lit}`box1` for {lit}`box-1`, where the words give a name that is no
reserved word of JavaScript. -/
def bindingNameOf? (id : String) : Option String :=
  let name := JavaScript.camelCaseOf ((id.splitOn "-").filter (!·.isEmpty))
  if isBindingName name then some name else none

/-- Gives the name of the package of a theory by the directory of the theory, which the program of
a design imports it by, such as {lit}`@falkara/simulation` for {lit}`Simulation`. -/
def packageNameOf (directoryOfTheory : String) : String :=
  s!"@falkara/{"-".intercalate (JavaScript.wordsOf directoryOfTheory |>.map String.toLower)}"

/-- Gives the header of the program of a design and of its test, given the name of the design. -/
def designHeaderOf (name : String) : String :=
  s!"Written by the elaborator from the design `{name}`, so every change by hand is lost when \
    the elaborator runs."

/-- Gives the expression of TypeScript that the term of a binding of a design takes, given the
namespace of the theory and the naming and the type parameters of every declaration, or refuses
where the rule of a primitive names an argument that an application does not give. -/
def bindingExpressionOf (theory : Lean.Name) (namingOf : Lean.Name → Naming)
    (parametersOf : Lean.Name → List DeclaredParameter) (binding : Core.Binding) :
    Except Refusal JavaScript.Expression :=
  lowerTerm { theory, namingOf, parametersOf, readers := [], runtime := .effect } binding.term

/-- Gives the program of a design, given the namespace of the theory, the naming and the type
parameters of every declaration, the name of its package, such as {lit}`@falkara/simulation`, and
the header of the file, or refuses where the term of a box has no expression. -/
def designModuleOf (theory : Lean.Name) (namingOf : Lean.Name → Naming)
    (parametersOf : Lean.Name → List DeclaredParameter) (package header : String)
    (design : Design.Core) : Except Refusal JavaScript.Module := do
  let statements ← design.bindings.mapM fun binding ↦ do
    return JavaScript.Statement.constant
      (some { text := s!"The term of the box `{binding.box}` of the design, which the kernel of \
        Lean checks.", addresses := [] })
      true binding.name none (← bindingExpressionOf theory namingOf parametersOf binding)
  let symbols := statements.flatMap JavaScript.Statement.symbols
  let modules := (symbols.filterMap fun
    | (.package qualifier _ _, _) => some qualifier
    | _ => none).eraseDups.mergeSort fun first second ↦ decide (first ≤ second)
  let effect := JavaScript.effectImportsOf symbols
  let imports : List JavaScript.Import :=
    (if modules.isEmpty then [] else [.named false (modules.map (⟨false, ·⟩)) package]) ++
    if effect.isEmpty then [] else
      [.named false (effect.map fun (module, usage) ↦ ⟨usage == .type, module⟩) "effect"]
  return { header, imports := [imports], statements }

/-- Gives the module of TypeScript of every module of a library, by the path of the module from the
source of the library, such as {lit}`Length`, in the order that the boxes first name the modules,
given the namespace of the library, the naming and the type parameters of every declaration, the
header of the files, and the boxes of the library, or refuses where the term of a box has no
expression. Every module
exports the expression of the term of every box that names it, after the boxes wired into it, by
the name and with the comment of its export, and imports every module of Effect that the
expressions name by name. -/
def libraryModulesOf (theory : Lean.Name) (namingOf : Lean.Name → Naming)
    (parametersOf : Lean.Name → List DeclaredParameter) (header : String)
    (boxes : List Design.Box) (design : Design.Core) :
    Except Refusal (List (String × JavaScript.Module)) := do
  let exports := design.bindings.filterMap fun binding ↦
    ((boxes.find? (·.id == binding.box)).bind (·.exported)).map (binding, ·)
  let modules := (boxes.filterMap fun box ↦ box.exported.map (·.module)).eraseDups
  modules.mapM fun module ↦ do
    let statements ← (exports.filter (·.2.module == module)).mapM fun (binding, exported) ↦ do
      return JavaScript.Statement.constant
        (some { text := exported.documentation, addresses := exported.see })
        true exported.name none (← bindingExpressionOf theory namingOf parametersOf binding)
    let effect := JavaScript.effectImportsOf (statements.flatMap JavaScript.Statement.symbols)
    let imports : List JavaScript.Import := if effect.isEmpty then [] else
      [.named false (effect.map fun (module, usage) ↦ ⟨usage == .type, module⟩) "effect"]
    return (module, { header, imports := [imports], statements })

/-- Gives the test of {lit}`@effect/vitest` of every module of a library whose values state
properties, by the path of the module from the source of the library, such as {lit}`Length`, in
the order that the boxes first name the modules, given the namespace of the library, the naming
and the type parameters of every declaration, the header of the files, and the boxes of the
library, or refuses where the term of a property has no expression. The test describes every value of its module that states
properties by the name of its export, checks that the term of every property is true, and imports
every value that the terms name by name from its module, such as
{lit}`import { inch } from '#src/Length';`. -/
def libraryTestModulesOf (theory : Lean.Name) (namingOf : Lean.Name → Naming)
    (parametersOf : Lean.Name → List DeclaredParameter) (header : String)
    (boxes : List Design.Box) (design : Design.Core) :
    Except Refusal (List (String × JavaScript.Module)) := do
  let moduleOf := fun (box : String) ↦
    ((boxes.find? (·.id == box)).bind (·.exported)).map (·.module)
  let modules := (boxes.filterMap fun box ↦ box.exported.map (·.module)).eraseDups.filter
    fun module ↦ design.properties.any (moduleOf ·.box == some module)
  modules.mapM fun module ↦ do
    let properties := design.properties.filter (moduleOf ·.box == some module)
    -- The values in the order of the file, as a test names no value that another follows from.
    let described := boxes.filterMap fun box ↦
      (properties.find? (·.box == box.id)).map fun property ↦ (box.id, property.name)
    let statements ← described.mapM fun (box, name) ↦ do
      let tests ← (properties.filter (·.box == box)).mapM fun property ↦ do
        let holds ← lowerTerm { theory, namingOf, parametersOf, readers := [], runtime := .effect }
          property.holds
        return JavaScript.Statement.expression none
          (.call (.identifier "it")
            [.literal (.string property.statement),
              .arrow [] [] .inline none (.block
                [.expression none (.call (.member (.call (.identifier "expect") [holds]) "toBe")
                  [.literal (.boolean true)])])])
      return JavaScript.Statement.expression none
        (.call (.identifier "describe")
          [.literal (.string name), .arrow [] [] .inline none (.block tests)])
    let effect := JavaScript.effectImportsOf (statements.flatMap (·.symbols))
    let exports := (properties.flatMap (·.exports)).eraseDups
    let imported := (exports.map (·.1)).eraseDups.mergeSort fun first second ↦
      decide (first ≤ second)
    return (module, {
      header
      imports := [
        .named false [⟨false, "describe"⟩, ⟨false, "expect"⟩, ⟨false, "it"⟩] "@effect/vitest" ::
          if effect.isEmpty then [] else
            [.named false (effect.map fun (module, usage) ↦ ⟨usage == .type, module⟩) "effect"],
        imported.map fun source ↦
          .named false (((exports.filter (·.1 == source)).map (·.2)).mergeSort
            (fun first second ↦ decide (first ≤ second)) |>.map (⟨false, ·⟩)) s!"#src/{source}"]
      statements })

/-- Gives the test of a design, given the naming of every declaration, the header of the file, and
the path of the program of the design, such as {lit}`./Twice.design`, which checks the first
elements of every box whose term is a stream against the values that the kernel of Lean computes,
every structure of which the test builds by the name of its constructor. -/
def designTestModuleOf (namingOf : Lean.Name → Naming) (header program : String)
    (design : Design.Core) : JavaScript.Module :=
  let constructorOf := fun (declaration : Lean.Name) ↦
    JavaScript.Expression.identifier (constructorNameOf (namingOf declaration))
  let tests := design.checks.map fun check ↦ JavaScript.Statement.expression
    (some { text := s!"Checks that the box `{check.box}` gives the first elements that the \
      kernel of Lean computes for its term, which checks the chain from the design to the \
      program and not the correctness of the program, as a prefix of a stream is no proof of the \
      stream.", addresses := [] })
    (.call (.identifier "it")
      [.literal (.string check.box),
        .arrow [] [] .inline none (.block
          [.constant none false "actual" none
              (.call (.symbol (Harness.symbol .effectRunSync))
                [.call (.symbol (Harness.symbol .streamRunCollect))
                  [.call (.symbol (Harness.symbol .streamTake))
                    [.member (.identifier "Design") check.name,
                      .literal (.number check.values.length)]]]),
            .constant none false "expected" none
              (.array (check.values.map (initializerOf · constructorOf))),
            .expression none (.call (.member (.call (.identifier "expect")
              [.identifier "actual"]) "toEqual") [.identifier "expected"])])])
  let statements := [JavaScript.Statement.expression none
    (.call (.identifier "describe")
      [.literal (.string design.name), .arrow [] [] .inline none (.block tests)])]
  let effect := JavaScript.effectImportsOf (statements.flatMap (·.symbols))
  { header
    imports := [
      .named false [⟨false, "describe"⟩, ⟨false, "expect"⟩, ⟨false, "it"⟩] "@effect/vitest" ::
        if effect.isEmpty then [] else
          [.named false (effect.map fun (module, _) ↦ ⟨false, module⟩) "effect"],
      [.namespaced false "Design" program]]
    statements }

end Design.Emit.Program
