/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Lean.Meta.Basic
public import Translator.Driver.Python.Sample
public import Translator.Driver.Refusal
public import Translator.Source.Lean.ToCore.Term

import Lean.DocString
import Lean.OriginalConstKind
import Translator.Driver.Translate
import Translator.Source.Lean.Body
import Translator.Source.Lean.Reify.Vector
import Translator.Target.Python.Module
import Translator.Target.Python.Path
import Translator.Target.Python.Print
import Translator.Target.Python.Vector

/-!
# Python

The module defines the files of Python of a package that the theory of the package gives: the file
of every module of the theory with a declaration that the package exports, such as
{lit}`scaling.py`, and the file of its tests, such as {lit}`test_scaling.py`, which checks the
functions of the module at the values that the kernel of Lean computes for their vectors.

## Implementation Notes

The files take no exported theorem, as a theorem has no counterpart in Python and holds of the
functions that the files define by the correctness of the lowering, while the vectors test what
that correctness assumes, the model of Python and the printer.

A module defines its functions in the order of the theory, as Lean defines a function before
another names it and a function of Python calls the functions before it alone.

A vector gives a test at chosen values, and a sample theory, which takes no vector, a test at every
combination of samples.
-/

public section

namespace Translator.Driver.Python

open Translator.Source.Lean Translator.Target

/-- Gives the exported declarations of a module that are no theorems, in the order of the
theory. -/
def exportedOf (module : Lean.Name) : Lean.MetaM (List Lean.Name) := do
  let environment ← Lean.getEnv
  let lineOf := fun (name : Lean.Name) ↦
    ((Lean.declRangeExt.find? environment name).map (·.range.pos.line)).getD 0
  let names := (Export.exportsOf environment).map (·.declaration) |>.filter fun name ↦
    Source.declaringModuleOf environment name == module &&
      !Lean.wasOriginallyTheorem environment name
  return names.mergeSort fun first second ↦ lineOf first ≤ lineOf second

/-- Gives the name of a declaration in Python, the name that its export gives it or the last word of
its own, in snake case. -/
def nameOf (environment : Lean.Environment) (declaration : Lean.Name) : String :=
  let exported := (Export.exportsOf environment).find? (·.declaration == declaration)
  Python.snakeCaseOf ((exported.bind (·.exportedName)).getD (match declaration with
    | .str _ last => last
    | _ => declaration.toString))

/-- Gives the context of the reading of a term, which refuses no primitive, as the target refuses
every primitive that it does not write. -/
def termContextOf : Lean.MetaM ToCore.TermContext := do
  return { rules := ← rulesOf, streams := [], unavailable := fun _ ↦ none }

/-- Gives the core of the exported declarations of a module, every function with its body, or fails
with the reason where a declaration has no core. -/
def coreOf (module : Lean.Name) : Lean.MetaM (Core.Module Core.TypeTerm Core.Argument) := do
  let context ← termContextOf
  let declarations ← (← exportedOf module).flatMapM fun name ↦ do
    (← declarationsOf name).mapM fun
      | .function reference documentation typeParameters bundled monad signature none => do
        let body ← match ← bodyOf context reference with
          | .ok body => pure body
          | .error refusal => Lean.throwError refusal.render
        return .function reference documentation typeParameters bundled monad signature (some body)
      | declaration => return declaration
  return { module, declarations, functorClass := none }

/-- Gives the vectors of a function in the core, or fails with the reason where a vector has no term
or no value. -/
def vectorsOf (function : Lean.Name) : Lean.MetaM (List Core.FunctionVector) := do
  let environment ← Lean.getEnv
  let context ← termContextOf
  (Rule.functionVectorsOf environment function).mapM fun { declaration, .. } ↦ do
    let (tree, expected) ← reifyVector declaration
    match tree.toTerm context (tree.source.approxDepth.toNat + unfoldingDepth) with
    | .error refusal => Lean.throwError refusal.render
    | .ok term => return {
        name := match declaration with
          | .str _ last => last
          | _ => declaration.toString
        documentation := Source.documentationOf environment
          s!"Checks the value that the kernel of Lean computes for {
            ((← Lean.findDocString? environment declaration).getD "").decapitalize}" none
        term, expected, computation := false }

/-- Gives the test of a declaration of a module at the samples of its parameters. -/
def sampledTest? (definitions : Python.Definitions) :
    Core.Declaration Core.TypeTerm Core.Argument → Lean.MetaM (Option Python.Test)
  | .function function _ _ _ _ (.function _ parameters result) _ =>
    some <$> sampledTestOf definitions function (parameters.map fun | .mk _ type => type) result
  | _ => return none

/-- Gives the file of a module of the theory of a package and the file of its tests, each by its
name and its text, or no file where the package exports no declaration of the module. The tests
check the samples of the parameters of every function where the caller asks for them, and the
vectors of every function otherwise. -/
def moduleFilesOf (theory module : Lean.Name) (sampled : Bool) :
    Lean.MetaM (Except Refusal (List (String × String))) := do
  let core ← coreOf module
  if core.declarations.isEmpty then return .ok []
  let nameOf := nameOf (← Lean.getEnv)
  let header := s!"Written by the translator from `{module}`, so every change by hand is lost when \
    the translator runs."
  let written : Except Refusal (String × Python.Module × Python.Definitions) := do
    let name ← Python.moduleNameOf theory module
    let core ← Python.inSnakeCase nameOf core
    return (name, ← Python.lowerModule nameOf header core,
      Python.importedFrom name (← Python.lowerDeclarations nameOf [] core.declarations))
  match written with
  | .error refusal => return .error refusal
  | .ok (name, lowered, definitions) =>
    let tests ← if sampled then
        .ok <$> core.declarations.filterMapM (sampledTest? definitions)
      else do
        let vectors ← core.declarations.flatMapM fun declaration ↦ do
          return (← vectorsOf declaration.declaration).map (declaration.declaration, ·)
        pure (vectors.mapM fun (function, vector) ↦ Python.lowerVector definitions function vector)
    match tests with
    | .error refusal => return .error (.python refusal)
    | .ok tests =>
      -- A method of a class hides every method of its name before it, so a repeated name would drop
      -- a test.
      if let some name := (tests.map (·.name)).find? ((tests.map (·.name)).count · > 1) then
        return .error (.python (.definedName module name))
      let testFile := if tests.isEmpty then [] else
        [(s!"test_{name}.py", Python.TestModule.print { header, module := name, tests })]
      return .ok ((s!"{name}.py", lowered.print) :: testFile)

/-- Gives the files of Python of the modules of the theory of a package, each by its path in a
directory and its text, with the tests at the samples of the parameters or at the vectors, or the
refusal of every module that has none. -/
def filesOf (theory : Lean.Name) (modules : List Lean.Name) (directory : System.FilePath)
    (sampled : Bool := false) :
    Lean.MetaM (Except (List Refusal) (List (System.FilePath × String))) := do
  let written ← modules.mapM (moduleFilesOf theory · sampled)
  let refusals := written.filterMap fun
    | .error refusal => some refusal
    | .ok _ => none
  unless refusals.isEmpty do return .error refusals
  return .ok ((written.flatMap fun files ↦ files.toOption.getD []).map fun (name, text) ↦
    (directory / name, text))

end Translator.Driver.Python
