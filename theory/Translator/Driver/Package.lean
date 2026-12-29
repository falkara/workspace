/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Lean.Meta.Basic
public import Translator.Driver.Link

import Translator.Driver.Compile
import Translator.Core.References
import Translator.Driver.Translate

/-!
# Package

The module defines the files of TypeScript of a package that the theory of the package gives. Every
file of a module of the theory, such as {lit}`Falkara/Simulation/Coalgebra/MealyMachine.lean`, takes
the path that the module {lit}`Path` gives in the directory of the source, such as
{lit}`Coalgebra/MealyMachine.ts`, the module of the package itself, named without the namespace of
the package, such as {lit}`Falkara.Simulation`, as the folders of the theory order its files and its
namespace orders its names, as Mathlib keeps them apart. A file imports from Effect the modules its
declarations name, {lit}`Brand`, {lit}`Schema`, and every module whose function a value calls, such
as {lit}`Rational.fromBigInt`, as values and every other module as a type, and every other module
of the theory whose declarations it names as a namespace after the last word of the module, such as
{lit}`import type * as Functor from '#src/Functor';`, as a value where a schema or a body names one
of its declarations and as a type otherwise. Every function and every instance takes its body from
the theory: the translation reads its definition, or the equation of its value or of its instance
that the rules give, and writes its implementation into the file, and fails with the reason where
the definition has no implementation. The package takes the entry point {lit}`Entrypoint.ts`,
which exports every module of the theory as a namespace, where it keeps no module of its own. The
theorems of a module that the library exports take the file of tests of the same path, such as
{lit}`Coalgebra/MealyMachine.test.ts`, as the translator reads a theorem into a tree under its
variables, translates it into a specification of the core, and lowers the specification into a
test of Effect, and the laws of the class of functors at every instance of the module take tests of
the same file, such as {lit}`Functor.test.ts`, and so does every vector of a function of the
module, which checks the function that the translator writes at the value that the kernel of Lean
computes for the vector. Before it gives a file, the translation fails with a reason for every
comment that the command {lit}`export_api` gives a declaration under a role whose function
the translator never derives from it, such as {lit}`constructor` on a function, and for every role
that the clause of a target omits, as the target Effect writes every function that the translator
derives, and it fails at a declaration that lacks the comment of a function the translator derives
from it.

## Implementation Notes

The module reads the theory by {lit}`Translator.Driver.Compile` and the choice of the design from
the environment, and {module}`Translator.Driver.Link` writes every file from the two alone.

The translation writes a file for every module of the theory rather than for every module of the
package, as Effect keeps a module for every data type.

A module of the theory is the module of the package, and a module of the package by hand at its
path fails the program rather than takes the declarations of the theory beside it, as
{lit}`Translator.Driver.Write` guards it. The header and the file {lit}`.gitattributes` mark every
file that the program writes as generated, and the header names the translator and the module of
the theory that the file comes from, or the module of the design where another module declares the
declarations of the file, such as the functors of Mathlib.

The imports of a file follow from the names that its declarations name alone, so a file imports
exactly what it names.
-/

public section

namespace Translator.Driver

open Translator.Source.Lean Translator.Target

/-- Gives the value that the link gives, or fails with every reason that it refuses with. -/
def linkedOrFail {α : Type} : Except (List Refusal) α → Lean.MetaM α
  | .ok value => return value
  | .error refusals =>
    Lean.throwError (Lean.MessageData.joinSep (refusals.map (·.render)) "\n\n")

/-- Gives the library that the exports of the environment choose, to link, given the namespaces of
the theory and of the package, with the core of the declarations of modules of the package and of
theorems alone, as the link reads no other. -/
def linkingOf (theory packageNamespace : Lean.Name) (modules : List Lean.Name)
    (theorems : List Lean.Name := []) : Lean.MetaM Linking := do
  let environment ← Lean.getEnv
  let choices : List Choice := (Source.Lean.Export.exportsOf environment).map fun exported ↦ {
    declaration := exported.declaration
    module := Source.Lean.Source.declaringModuleOf environment exported.declaration }
  let implemented := (choices.filter (modules.contains ·.module)).foldl (·.insert ·.declaration)
    (Lean.NameSet.ofList theorems)
  return { theory, packageNamespace, choices, compiled := ← compiledOf implemented.contains }

/-- Gives the file of TypeScript that holds the declarations of a module of the theory of a package
that the theory gives a counterpart in TypeScript, named without the namespace of the package, with
the body of every function and instance, or the file of its JavaScript in the runtime of plain
objects, or fails with the reason of the first declaration or body without one. -/
def fileOf (theory packageNamespace module : Lean.Name)
    (writing : JavaScript.Writing := .effect) : Lean.MetaM String := do
  let linking ← linkingOf theory packageNamespace [module]
  linkedOrFail do
    let refusals := linking.refusalsOf [module]
    unless refusals.isEmpty do throw refusals
    let core := linking.coreOf module
    (linking.fileOf core (linking.functionsOf core writing.runtime) (writing := writing)).mapError
      ([·])

/-- Tells whether a declaration of the core is a functor on types or takes a type parameter that is
one, which the core states as a kind rather than as a declaration that it names. -/
def _root_.Translator.Core.Declaration.isOfFunctors :
    Core.Declaration Core.TypeTerm Core.Argument → Bool
  | .lambda .. | .curried .. => true
  | .structure _ _ typeParameters _ | .bundled _ _ _ typeParameters _ _
  | .alias _ _ typeParameters _ | .instance _ typeParameters _
  | .computationConstructor _ typeParameters .. =>
    typeParameters.any (·.kind == .functor)
  | _ => false

/-- Gives the declarations that the counterpart of a declaration of the theory names in the core,
each once, those that the specification of a theorem names and those that the declarations of the
core of any other declaration name, with the declaration of the functors that the rules of the
translator give where a declaration of the core is a functor or takes one, or fails with the reason
where the declaration has no counterpart. -/
def referencesOf (name : Lean.Name) : Lean.MetaM (List Lean.Name) := do
  if (← Lean.getConstInfo name).isTheorem then
    return (← specificationOf name).references
  let declarations ← declarationsOf name
  let rules ← rulesOf
  let functors := if declarations.any Core.Declaration.isOfFunctors then
      Rule.constantsOf rules (.structural .functor)
    else []
  return (functors ++ declarations.flatMap Core.Declaration.references).eraseDups

/-- Gives the file of tests of TypeScript that holds the tests of theorems of a module of the theory
of a package, given the namespaces of the theory and of the package, or fails with the reason of
the first theorem without a test. -/
def testFileOf (theory module packageNamespace : Lean.Name) (theorems : List Lean.Name) :
    Lean.MetaM String := do
  let linking ← linkingOf theory packageNamespace [] theorems
  let tests ← linkedOrFail do
    theorems.filterMapM fun name ↦ do
      let some declared := linking.held[name]? | throw [.unknownChoice name]
      if let some reason := declared.testRefusal then throw [.uncompiled reason]
      (linking.testOf? declared []).mapError ([·])
  return linking.testFileOf module tests

end Translator.Driver
