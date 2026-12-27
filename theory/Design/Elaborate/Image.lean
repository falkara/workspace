/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Lean.Meta.Basic

import Design.Check.Image.Layout
import Design.Palette
import Design.Palette.Operation
import Design.Wiring.Grammar
import Lean.AddDecl
import Design.Elaborate.Refusal
import Translator.Core.Json
import Translator.Core.References
import Translator.Source.Lean.Body
import Translator.Source.Lean.Reify.Instantiation
import Translator.Target.JavaScript.Runtime.Effect
import Translator.Driver.Translate

/-!
# Image

The module defines the image of the checker that modules of the theory give, such as
{lit}`applications/checker/assets/Simulation.export`: the environment with the definitions
{lit}`Checker.Image.<field>`, each a field of the grammar of the wiring of machines,
{lit}`Checker.Image.Operation.<name>`, each an operation of the palette at the rational numbers,
{lit}`Checker.Image.Core.<name>`, each the JSON of the term of the core of the machine of an
operation, {lit}`Checker.Image.Reference.<field>`, each the JSON of the name of the declaration of
the combinator of a field of the grammar, {lit}`Checker.Image.modules`, the JSON of the module of
every declaration that the terms of the image name, and {lit}`Checker.Image.package`, and the
constants that the image exports, every leaf of the palettes of the modules and the definitions,
which {lit}`LeanExport.dumpEnv` writes with every constant that they name, their proofs included.

## Implementation Notes

Every function here computes a value of an environment and reads and writes no file, so a check
reaches it, and the program {lit}`elaborator` writes the image that it gives.
-/

public section

namespace Design.Elaborate

open Design Design.Check Translator Translator.Driver Translator.Source.Lean Translator.Target

/-- Gives the environment with the definitions of the image of the checker, every field of the
grammar of the wiring of machines at the identity monad and the namespace of the boxes, and the
constants that the image is the export of: every leaf of the palettes of modules of the theory of a
package and the definitions, given the namespace of the theory and the text of every module, or
fails where the rules of the translator give no grammar. -/
def imageOf (theory : Lean.Name) (modules : List (Lean.Name × String)) :
    Lean.MetaM (Lean.Environment × List Lean.Name) := do
  let leaves := (← modules.flatMapM fun (module, text) ↦
    Design.Palette.modulePrimitivesOf theory theory module text).filter (·.isLeaf)
  let some grammar ← Wiring.grammarOf (← rulesOf) (theory ++ `MealyMachine.behavior)
    | Lean.throwError CheckRefusal.noGrammar.render
  let context ← contextOf
  let names ← targetNamesOf
  let cores ← (← Design.operations).mapM fun operation ↦ do
    let term ← operation.termOf grammar.rational grammar.boolean
    -- The machine of the operation in the core, as the program `elaborator` reads the box of an
    -- operation.
    let some (machine, _) := grammar.machineOf term (← Lean.Meta.inferType term)
      | Lean.throwError m!"`{operation.name}` gives no machine."
    let core ← match ← termOf context (JavaScript.unavailableOf JavaScript.Effect.rule)
        (← Lean.Meta.inferType machine) machine with
      -- The checker writes programs of Effect, so the image holds the names of Effect.
      | (_, .ok core) => targetTermOf core
      | (_, .error refusal) => Lean.throwError refusal.render
    return (operation.name, term, core)
  let operations := cores.flatMap fun (name, term, core) ↦
    [(Image.operationName name, term),
      (Image.operationCoreName name, Lean.mkStrLit (Lean.toJson core).compress)]
  -- The declaration of every combinator, which its field applies after its binders.
  let combinators ← Wiring.Grammar.combinators.mapM fun field ↦ do
    let rec bodyOf : Lean.Expr → Lean.Expr
      | .lam _ _ body _ => bodyOf body
      | expression => expression
    let some name := ((grammar.entries.lookup field).map (bodyOf · |>.getAppFn.constName?)).join
      | Lean.throwError m!"The field `{field}` of the grammar applies no declaration."
    return (field, name)
  let references := combinators.map fun (field, name) ↦
    (Image.referenceName field, Lean.mkStrLit (Lean.toJson name).compress)
  -- Where an application of every combinator holds the types that it takes, which the checker
  -- cannot read either.
  let instantiations ← combinators.mapM fun (field, name) ↦ do
    return (Image.instantiationName field,
      Lean.mkStrLit (Lean.toJson ((← instantiationSchemeOf context.rules name).map
        fun (parameter, source) ↦ (names parameter, source))).compress)
  -- The module of every declaration that a term of the image names, as the records of the theory
  -- give it, which the checker cannot read.
  let environment ← Lean.getEnv
  let moduleOf := Source.Lean.Source.declaringModuleOf environment
  let named := combinators.map (fun (_, name) ↦ name) ++
    cores.flatMap fun (_, _, core) ↦ core.references
  let modules := named.eraseDups.map fun name ↦ (name, moduleOf name)
  -- The checker names every declaration by its own name, as the image holds no other.
  if let some name := named.find? (Export.exportedNameOf? environment .effect · |>.isSome) then
    Lean.throwError m!"`{name}` takes another name in its package than its own, which the image \
      of the checker holds none of."
  -- What the target Effect knows of the type parameters of the same declarations, which the
  -- checker cannot read either.
  let parametersOf ← effectParametersOf
  let parameters := named.eraseDups.map fun name ↦ (name, parametersOf name)
  let definitions := grammar.entries.map (fun (field, value) ↦
      (Image.fieldName field, value)) ++ operations ++ references ++ instantiations ++
    [(Image.modulesName, Lean.mkStrLit (Lean.toJson modules).compress),
      (Image.parametersName, Lean.mkStrLit (Lean.toJson parameters).compress),
      (Image.packageName, Lean.mkStrLit theory.toString)]
  for (name, value) in definitions do
    Lean.addDecl (.defnDecl (Lean.mkDefinitionValEx name [] (← Lean.Meta.inferType value) value
      .abbrev .safe [name]))
  return (← Lean.getEnv, leaves.map (·.declaration) ++ definitions.map (·.1))

end Design.Elaborate
