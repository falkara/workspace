/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Lean.Meta.Basic
public import Translator.Core.Specification
public import Translator.Lean.ToCore.Type
public import Translator.Target.Effect.Naming
public import Translator.Target.Effect.Parameter

import Translator.Lean.Body
import Translator.Lean.Reify.Declaration
import Translator.Lean.Reify.Vector
import Translator.Lean.ToCore.Declaration
import Translator.Target.Effect.Declaration
import Translator.Target.Effect.Rules
import Translator.Target.Effect.Schema
import Translator.TypeScript.Print

/-!
# Translate

The module defines the session and the phases of the translator: the run of a computation of the
translator in an environment, the context of a translation into the core, the naming and the type
parameters of a declaration in Effect, and the translation of a declaration, a type, a schema, a
module, and a vector of the theory, which reads it into trees, translates the trees into the core,
and lowers the core into Effect, as {lit}`Translator.Package` composes them into the files of a
package and {lit}`Translator.Conformance` into the conformance suite.

## Implementation Notes

Every function here computes a value of an environment and reads and writes no file, so a check
reaches it, and a program reads the files, calls the functions, and writes what they give.
-/

public section

namespace Translator

open Translator.Lean

/-- Runs a computation of the translator in an environment, as a program runs it, after recording
the addresses of the sources that the theory names, without a limit of heartbeats, as every reading
of the translator ends by its fuel and the kernel of Lean reduces a value as long as the value
takes. -/
def runIn {α : Type} (environment : Lean.Environment) (computation : Lean.MetaM α) : IO α := do
  let recorded : Lean.MetaM α := do
    Source.recordAddresses
    computation
  let (value, _) ← (recorded.run' {} {}).toIO
    { fileName := "", fileMap := default, maxHeartbeats := 0 } { env := environment }
  return value

/-- Gives the context of a translation into the core: the rules of the translator, the declaration
that labels the identity functor, and the declaration that states the monad of Effect, where the
theory gives each a counterpart. -/
def contextOf : Lean.MetaM ToCore.Context := do
  let rules ← rulesOf
  return {
    rules
    identity := identityLabelOf? (← Lean.getEnv) rules
    effect := ← effectLabelOf? rules }

/-- Gives the naming of Effect of every declaration of the theory of a package, by the module and
the name that the records of the theory and of the binding give the declaration in the environment
of the reading. -/
def namingOf (packageNamespace : Lean.Name) : Lean.MetaM (Lean.Name → Effect.Naming) := do
  let environment ← Lean.getEnv
  return Effect.namingOf packageNamespace (Lean.Source.declaringModuleOf environment)
    (Export.exportedNameOf? environment)

/-- Gives what the target Effect knows of the type parameters of every declaration of the theory
that the theory gives a counterpart and that gives a type, in their order: the default value of
every parameter, where it takes one, and the polarities at which the declaration takes it, as the
reading of the theory gives them, and no parameter for every other declaration, or fails with the
reason where a default value has no translation. -/
def effectParametersOf : Lean.MetaM (Lean.Name → List Effect.DeclaredParameter) := do
  let context ← contextOf
  let environment ← Lean.getEnv
  let table : List (Lean.Name × List Effect.DeclaredParameter) ←
      (Export.exportsOf environment).filterMapM fun exported ↦ do
    let name := exported.declaration
    let some information := environment.find? name | return none
    -- A declaration that gives no type, such as a functor or a function, takes its arguments as
    -- its reading orders them.
    unless ← Lean.Meta.forallTelescope information.type fun _ result ↦ return result.isSort do
      return none
    let parameters ← declaredParametersOf { rules := context.rules, lambdaParameter := none } name
    match parameters.mapM fun (parameter, polarities) ↦ do
        return ({ default := (← TypeParameter.toCore context parameter).default, polarities } :
          Effect.DeclaredParameter) with
    | .ok parameters => return some (name, parameters)
    | .error refusal => Lean.throwError refusal.render
  return fun name ↦ (table.lookup name).getD []

/-- Gives the declarations of the core that a declaration of the theory takes, where the theory
gives it a counterpart in TypeScript, or fails with the reason where the declaration has none. -/
def declarationsOf (name : Lean.Name) :
    Lean.MetaM (List (Core.Declaration Core.TypeTerm Core.Argument)) := do
  let trees ← reifyDeclaration name
  match trees.mapM (Declaration.toCore (← contextOf)) with
  | .ok declarations => return declarations
  | .error refusal => Lean.throwError refusal.render

/-- Gives the declaration of TypeScript that a declaration of the theory takes, where the theory
gives it a counterpart in TypeScript, named without the namespace of its module, or fails with the
reason where the declaration has none. -/
def declarationOf (packageNamespace name : Lean.Name) : Lean.MetaM String := do
  let declarations ← declarationsOf name
  match declarations.flatMapM (Effect.lowerDeclaration
    { theory := packageNamespace, mainModule := (← Lean.getEnv).mainModule,
      namingOf := ← namingOf packageNamespace, parametersOf := ← effectParametersOf
      channels := false }
    (← functorClassOf)) with
  | .ok statements => return TypeScript.Statement.printBlock statements
  | .error refusal => Lean.throwError refusal.render

/-- Gives the type of TypeScript that a type of the theory takes, as the translator reads it into a
tree, translates it into the core, and lowers it into Effect, or fails with the reason where the
type has none. -/
def typeOf (packageNamespace : Lean.Name) (type : Lean.Expr) : Lean.MetaM String := do
  let context ← contextOf
  let tree ← reify { rules := context.rules, lambdaParameter := none } (fuelOf type) type
  match tree.toType context with
  | .ok core =>
    return (Effect.lowerType
      { theory := packageNamespace, mainModule := (← Lean.getEnv).mainModule,
        namingOf := ← namingOf packageNamespace, parametersOf := ← effectParametersOf
        channels := false }
      core).print
  | .error refusal => Lean.throwError refusal.render

/-- Gives the schema of Effect that a type of data of the theory takes, as the translator reads the
type into a tree, translates it into a type of the core that is a type of data, and lowers it into
Effect, or fails with the reason where the type has none. -/
def schemaOf (packageNamespace : Lean.Name) (type : Lean.Expr) : Lean.MetaM String := do
  let context ← contextOf
  let tree ← reify { rules := context.rules, lambdaParameter := none } (fuelOf type) type
  match tree.toDataType context with
  | .ok dataType =>
    -- A schema names a declaration without arguments, so no type parameter is asked for.
    let some schema := Effect.lowerSchema
        { theory := packageNamespace, mainModule := (← Lean.getEnv).mainModule,
          namingOf := ← namingOf packageNamespace, parametersOf := fun _ ↦ [], channels := false }
        dataType
      | Lean.throwError (Refusal.render (.notData type))
    return schema.print
  | .error refusal => Lean.throwError refusal.render

/-- Gives the module of the core that a module of the theory of a package takes, with every
declaration that the theory gives a counterpart in TypeScript and no body, every function in a
monad at the identity monad alone where the palette of the editor reads the module, or fails with
the reason of the first declaration without one. -/
def coreModuleOf (module : Lean.Name) (identityAlone : Bool := false) :
    Lean.MetaM (Core.Module Core.TypeTerm Core.Argument) := do
  -- The module names the declarations of its own module alone and every other after the namespace
  -- of its module.
  Lean.withEnv ((← Lean.getEnv).setMainModule module) do
  match Module.toCore (← contextOf) (← reifyModule module identityAlone) with
  | .ok core => return core
  | .error refusal => Lean.throwError refusal.render

/-- Gives the term in the core of the declaration of a vector and the value that the kernel of Lean
computes for it, or fails with the reason where the vector has no term or no value. -/
def vectorTermOf (declaration : Lean.Name) :
    Lean.MetaM (Core.Term × Core.Expected) := do
  let rules ← rulesOf
  let (tree, expected) ← reifyVector declaration
  -- Every parameter of a function of a vector takes its closed type, as a target infers no type of
  -- the parameters of a function that it composes before it passes it on.
  let context ← contextOf
  let types ← (candidateTypesOf tree.source).eraseDups.filterMapM fun type ↦ do
    return (← coreTypeOf context type).map (type, ·)
  let types := types ++ (← instantiationTypesOf context [] types tree)
  let unavailable := Target.unavailableOf Effect.rule
  match tree.toTerm { rules, streams := [], unavailable, types }
      (tree.source.approxDepth.toNat + 256) with
  | .ok term => return (term, expected)
  | .error refusal => Lean.throwError refusal.render

end Translator
