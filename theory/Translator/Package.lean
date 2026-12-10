/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Core.Specification
public import Translator.Lean.Reify.Declaration
public import Translator.Target.Effect.Naming
public import Translator.Target.Effect.Parameter
public import Translator.TypeScript.Syntax

import Lean.DocString
import Translator.Lean.Body
import Translator.Lean.ToCore.Theorem
import Translator.Lean.Reify.Theorem
import Translator.Path
import Translator.Target.Effect.Module
import Translator.Target.Effect.Test
import Translator.Target.Effect.Vector
import Translator.TypeScript.Imports
import Translator.Translate
import Translator.TypeScript.Print
import Translator.Write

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
theorems of a module that the binding exports take the file of tests of the same path, such as
{lit}`Coalgebra/MealyMachine.test.ts`, as the translator reads a theorem into a tree under its
variables, translates it into a specification of the core, and lowers the specification into a
test of Effect, and the laws of the class of functors at every instance of the module take tests of
the same file, such as {lit}`Functor.test.ts`, and so does every vector of a function of the
module, which checks the function that the translator writes at the value that the kernel of Lean
computes for the vector. Before it gives a file, the translation fails with a reason for every
comment that the command {lit}`export_typescript` gives a declaration under a role whose function
the translator never derives from it, such as {lit}`constructor` on a function, and it fails at a
declaration that lacks the comment of a function the translator derives from it.

## Implementation Notes

The translation writes a file for every module of the theory rather than for every module of the
package, as Effect keeps a module for every data type.

A module of the theory is the module of the package, and a module of the package by hand at its
path fails the program rather than takes the declarations of the theory beside it, as
{module}`Translator.Write` guards it. The header and the file {lit}`.gitattributes` mark every file
that the program writes as generated, and the header names the translator and the module of the
theory that the file comes from, or the module of the binding where another module declares the
declarations of the file, such as the functors of Mathlib and the effect functor.

The imports of a file follow from the names that its declarations name alone, so a file imports
exactly what it names.
-/

public section

namespace Translator

open Translator.Lean

/-- Gives the roles of the functions that the translator derives from a declaration of a kind, in
the order of {name}`Export.Derived.order`: the schema and the constructor of a
structure of data, the constructor of any other structure and of a bundled structure, the schema of
a refinement, the constructor and the axioms of a class of functors, and the instance of a functor,
a curried functor, and a type constructor, beside the primitive constructor and the guard of a
bundled structure that is its own root and the function at the monad of Effect that a function in a
monad takes, which its definition tells. -/
def derivedOf : DeclarationKind → List Export.Derived
  | .dataStructure => [.schema, .constructor]
  | .structure | .bundled => [.constructor]
  | .refinement .. => [.schema]
  | .functorClass => [.constructor, .axioms]
  | .functor | .curriedFunctor | .typeConstructor => [.instance]
  | .type | .function | .value => []

/-- Gives a refusal for every comment that the command {lit}`export_typescript` gives a declaration
of the theory under a role whose function the translator never derives from the declaration, such
as a constructor of a function. -/
def surplusOf (name : Lean.Name) : Lean.MetaM (List Refusal) := do
  let environment ← Lean.getEnv
  -- A theorem takes a test and no declaration, so the translator derives no function from it.
  let derived ← if environment.find? name matches some (.thmInfo _) then pure [] else
    let kind ← kindOf name
    -- A function in a monad that applies an operation of the monad takes a function at the
    -- monad of Effect.
    let effect ← if kind matches .function then
        pure ((← functionMonadsOf (← rulesOf) (← Lean.getConstInfo name)).any
          (·.any (·.2 matches .computation ..)))
      else pure false
    -- A kind of system whose monad is a type parameter with a default value takes a constructor
    -- at the monad of Effect.
    let effectConstructor ← if kind matches .bundled then
        parametersOf (← rulesOf) (← Lean.getConstInfo name) fun parameters _ _ ↦ do
          let inMonad ← parameters.toList.anyM fun parameter ↦ do
            return isTypeConstructorType (← Lean.Meta.inferType parameter) &&
              (← defaultOf? parameter).isSome
          return inMonad && (← effectLabelOf? (← rulesOf)).isSome
      else pure false
    -- A bundled structure that is its own root takes the primitive constructor and the guard.
    let ownRoot ← if kind matches .bundled then pure ((← rootOf name) == name) else pure false
    pure (derivedOf kind ++ (if ownRoot then [.primitiveConstructor, .guard] else []) ++
      (if effectConstructor then [.effectConstructor] else []) ++ if effect then [.effect] else [])
  return (Export.Derived.order.filter fun role ↦ !derived.contains role &&
    (Export.derivedCommentOf? environment name role).isSome).map
      (.surplusComment name)

/-- Gives the module of the core that a module of the theory of a package takes, as a file writes
it, with every declaration that the theory gives a counterpart in TypeScript and the body of every
function and instance, or fails with the reason of the first declaration or body without one. -/
def implementedModuleOf (module : Lean.Name) :
    Lean.MetaM (Core.Module Core.TypeTerm Core.Argument) := do
  let core ← coreModuleOf module
  Lean.withEnv ((← Lean.getEnv).setMainModule module) do
  let context ← contextOf
  let termContext : ToCore.TermContext :=
    { rules := context.rules, streams := [], unavailable := Target.unavailableOf Effect.rule }
  let declarations ← core.declarations.mapM fun declaration ↦ do
    match declaration with
    | .function name documentation typeParameters bundledParameters monad signature none =>
      do
      let body ← match ← bodyOf termContext name with
        | .ok body => pure body
        | .error refusal => Lean.throwError refusal.render
      -- A function at the identity monad takes the body whose operations of the monad the
      -- identity erases.
      let body ← match monad with
        | some .identity =>
          match Core.Term.atIdentity name (unfoldingDepth * 16) body.term with
          | .ok term => pure { body with term }
          | .error refusal => Lean.throwError refusal.render
        | _ => pure body
      return .function name documentation typeParameters bundledParameters monad signature
        (some body)
    -- An instance takes the action of its functor from the equation that the rules give the
    -- functor.
    | .instance name documentation typeParameters none => do
      match ← instanceBodyOf termContext name with
      | .ok body => return .instance name documentation typeParameters (some body)
      | .error refusal => Lean.throwError refusal.render
    | declaration => return declaration
  return { core with declarations }

/-- Gives the file of TypeScript that holds the declarations of a module of the core of the theory
of a package, given the naming and the type parameters of every declaration, the functions that
the modules of the package declare, by their modules and their names, and the bundled structures
of the theory, or refuses with the reason of the first body without an implementation. -/
def printedFileOf (theory : Lean.Name) (namingOf : Lean.Name → Effect.Naming)
    (parametersOf : Lean.Name → List Effect.DeclaredParameter)
    (core : Core.Module Core.TypeTerm Core.Argument)
    (functions : List (Lean.Name × String) := []) (bundles : List Lean.Name := []) :
    Except Refusal String := do
  let statements ← Effect.lowerModule
    { theory, mainModule := core.module, namingOf, parametersOf, channels := false } core
    functions bundles
  return TypeScript.Module.print {
    header := s!"Written by the translator from `{core.module}`, so every change by hand is lost \
      when the translator runs."
    imports := TypeScript.importsOf (statements.flatMap TypeScript.Statement.symbols)
    statements }

/-- Gives the file of TypeScript that holds the declarations of a module of the theory of a package
that the theory gives a counterpart in TypeScript, named without the namespace of the package, with
the body of every function and instance, or fails with the reason of the first declaration or body
without one. -/
def fileOf (theory packageNamespace module : Lean.Name) : Lean.MetaM String := do
  let core ← implementedModuleOf module
  let namingOf ← namingOf packageNamespace
  match printedFileOf theory namingOf (← effectParametersOf) core (core.declarations.filterMap fun
      | .function name _ _ _ monad _ (some _) =>
        some (module, Effect.valueNameOf (Effect.functionNamingOf monad (namingOf name)))
      | _ => none) with
  | .ok file => return file
  | .error refusal => Lean.throwError refusal.render

/-- Gives the test of TypeScript that a theorem of the theory takes, where the theory gives it a
counterpart in TypeScript, given the namespaces of the theory and of the package and the functions
that the modules of the package declare, by their modules and their names, or fails with the reason
where the theorem has none. -/
def testOf (theory packageNamespace name : Lean.Name)
    (functions : List (Lean.Name × String) := []) : Lean.MetaM TypeScript.Statement := do
  let rules ← rulesOf
  let namingOf ← namingOf packageNamespace
  let parametersOf ← effectParametersOf
  reifyTheorem packageNamespace name fun tree ↦ do
    -- Every type that a call of the theorem takes reads with the variables of the theorem, the
    -- carrier of a system that the test draws as the type parameter that a function names it by.
    let context ← contextOf
    let carriers ← carriersOf (← Lean.getLCtx).getFVars.toList
    let trees := tree.left :: tree.right :: tree.haves.map (·.2) ++
      tree.hypotheses.flatMap fun (_, left, right) ↦ [left, right]
    let types ← trees.foldlM (init := []) fun types term ↦ do
      return types ++ (← instantiationTypesOf context carriers types term)
    return do
      let specification ← tree.toSpecification
        { rules, streams := [], unavailable := Target.unavailableOf Effect.rule, types }
      Effect.lowerSpecification theory namingOf parametersOf specification functions

/-- Gives the tests of TypeScript of the laws of the class of functors at every instance of a module
of the core of the theory of a package, or fails with the reason where an instance has none. -/
def lawTestsOf (theory : Lean.Name) (core : Core.Module Core.TypeTerm Core.Argument) :
    Lean.MetaM (List TypeScript.Statement) := do
  let some functorClass := core.functorClass | return []
  let namingOf ← namingOf theory
  core.declarations.flatMapM fun
    | .instance name _ typeParameters (some _) => do
      return (← instanceLawsOf name
        (typeParameters.map fun parameter ↦ (parameter.name, parameter.kind))).map
          (Effect.lowerInstanceLaw theory namingOf functorClass)
    | _ => return []

/-- Gives every vector of a function of the theory of a package in the core, each named after the
last word of its declaration, with a comment that names the value it checks by the comment of its
declaration, and computing in the monad of the computations where its declaration is a computation,
a stream, or a resumption in the model of Effect, or fails with the reason where a vector has no
term or no value. -/
def functionVectorsOf (function : Lean.Name) :
    Lean.MetaM (List Core.FunctionVector) := do
  let environment ← Lean.getEnv
  let rules ← rulesOf
  (Translator.Rule.functionVectorsOf environment function).mapM fun vector ↦ do
    let (term, expected) ← vectorTermOf vector.declaration
    let documentation := Lean.Source.documentationOf environment
      s!"Checks the value that the kernel of Lean computes for {
        ((← Lean.findDocString? environment vector.declaration).getD "").decapitalize}" none
    let computation := match (← Lean.getConstInfo vector.declaration).type.getAppFn with
      | .const former _ =>
        [some Core.Former.reader, some .monadicStream, some .monadicResumption].contains
          (Translator.Rule.formerOf? rules former)
      | _ => false
    return {
      name := match vector.declaration with
        | .str _ last => last
        | declaration => declaration.toString
      documentation
      term
      expected
      computation }

/-- Gives the file of tests of TypeScript that holds the tests of the theorems of a module of the
theory of a package, the tests of the laws of its instances, and the tests of the vectors of its
functions, given the functions that the modules of the package declare, by their modules and their
names, which imports the modules of the package that the tests name in the order of the modules of
the theory. -/
def testFileOf (theory module : Lean.Name) (packageNamespace : Lean.Name)
    (theorems : List Lean.Name) (functions : List (Lean.Name × String) := [])
    (laws vectors : List TypeScript.Statement := []) : Lean.MetaM String := do
  let moduleNames := (← Lean.getEnv).header.moduleNames.toList
  let tests ← theorems.mapM fun name ↦ testOf theory packageNamespace name functions
  return TypeScript.Module.print (Effect.testModuleOf
    s!"Written by the translator from `{module}`, so every change by hand is lost when the \
      translator runs."
    (pathOf theory module)
    (fun path ↦ (moduleNames.findIdx? (pathOf theory · == path)).getD moduleNames.length)
    (tests ++ laws ++ vectors))

/-- Gives every file that the theory of a package takes in the directory of the source of the
package, each by its path and its text, in the order that the program writes them: the file of
every module of the theory with a declaration, the entry point, where the package keeps no module
of its own among the paths that the directory holds and the directory holds no entry point by hand,
and the file of tests of every module with a theorem with a test, an instance, whose laws its tests
check, or a function with a vector, given the namespace of the theory, its modules, the paths that
the directory holds, and the text of the entry point that it holds, where it holds one. It fails
with the reason of every comment under a role whose function the translator never derives, before
any file, as no file takes the comment, and with the reason of the first declaration, body,
theorem, or vector without a counterpart. -/
def packageFilesOf (theory : Lean.Name) (sources : List Lean.Source.Module)
    (directory : System.FilePath) (held : List System.FilePath) (entrypoint : Option String) :
    Lean.MetaM (List (System.FilePath × String)) := do
  let surplus ← sources.flatMapM fun source ↦
    (source.declarations ++ source.theorems).flatMapM surplusOf
  unless surplus.isEmpty do
    Lean.throwError (Lean.MessageData.joinSep (surplus.map (·.render)) "\n\n")
  let pathOf := fun (module : Lean.Name) ↦ directory / Translator.pathOf theory module
  let cores ← sources.filterMapM fun source ↦ do
    if source.declarations.isEmpty then return none
    return some (source.module, ← implementedModuleOf source.module)
  -- A term at the monad of Effect calls a function of any module at the monad of Effect, where the
  -- module writes it there.
  let namingOf ← namingOf theory
  let parametersOf ← effectParametersOf
  let functions := cores.flatMap fun (module, core) ↦ core.declarations.filterMap fun
    | .function name _ _ _ monad _ (some _) =>
      some (module, Effect.valueNameOf (Effect.functionNamingOf monad (namingOf name)))
    | _ => none
  -- The body of a function builds a bundled structure of any module by its primitive constructor.
  let bundles ← sources.flatMapM fun source ↦ source.declarations.filterM fun name ↦ do
    return (← kindOf name) matches .bundled
  let moduleFiles ← cores.mapM fun (module, core) ↦ do
    match printedFileOf theory namingOf parametersOf core functions bundles with
    | .ok file => return ((pathOf module).addExtension "ts", file)
    | .error refusal => Lean.throwError refusal.render
  -- The package takes its entry point from the translator where it keeps no module of its own,
  -- every module of the theory as a namespace after the last word of its path.
  let entrypointPath := directory / "Entrypoint.ts"
  let written : List String := cores.map fun (module, _) ↦ Translator.pathOf theory module
  let ownModules := held.all fun file ↦
    file == entrypointPath || file.toString.endsWith ".test.ts" || file.extension != some "ts" ||
      written.any fun path ↦ (directory / path).addExtension "ts" == file
  let entrypointFile := if !cores.isEmpty && ownModules &&
      entrypoint.all (writerOf? · == some "the translator") then
      [(entrypointPath, TypeScript.Module.print {
        header := s!"Written by the translator from the modules of `{theory}`, so every change by \
          hand is lost when the translator runs."
        imports := []
        statements := (written.mergeSort fun first second ↦ decide (first ≤ second)).map
          fun path ↦
            .exportNamespace ((System.FilePath.mk path).fileName.getD path) s!"#src/{path}" })]
    else []
  -- A module takes a file of tests where it has a theorem with a test, an instance, whose laws its
  -- tests check, or a function with a vector.
  let testFiles ← sources.filterMapM fun source ↦ do
    let laws ← match cores.find? (·.1 == source.module) with
      | some (_, core) => lawTestsOf theory core
      | none => pure []
    let vectors ← source.declarations.flatMapM fun name ↦ do
      match (← functionVectorsOf name).mapM
          (Effect.lowerFunctionVector theory namingOf parametersOf functions bundles) with
      | .ok tests => return tests
      | .error refusal => Lean.throwError refusal.render
    if source.theorems.isEmpty && laws.isEmpty && vectors.isEmpty then return none
    return some ((pathOf source.module).addExtension "test.ts",
      ← testFileOf theory source.module theory source.theorems functions laws vectors)
  return moduleFiles ++ entrypointFile ++ testFiles

end Translator
