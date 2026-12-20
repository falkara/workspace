/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Core.Specification
public import Translator.Lean.Reify.Declaration -- shake: keep
public import Translator.Target.JavaScript.Effect.Declaration

import Translator.Core.Link
import Translator.Core.Rename
import Translator.Lean.Body
import Translator.Lean.Reify.Declaration.Bundled
import Translator.Lean.Reify.Declaration.Function
import Translator.Lean.Reify.Vector
import Translator.Lean.ToCore.Declaration
import Translator.Target.JavaScript.Effect.Declaration.Basic
import Translator.Target.JavaScript.Runtime.Effect
import Translator.Target.JavaScript.Effect.Schema
import Translator.Target.JavaScript.Print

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

open Translator.Lean Translator.Target

/-- Runs a computation of the translator in an environment, as a program runs it, after recording
the addresses of the sources that the theory names, without a limit of heartbeats, as every reading
of the translator ends by its fuel and the kernel of Lean reduces a value as long as the value
takes. -/
def runIn {α : Type} (environment : Lean.Environment) (computation : Lean.MetaM α) : IO α := do
  let recorded : Lean.MetaM α := do
    Known.record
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
the name that the records of the theory give the declaration in the environment of the reading. -/
def namingOf (packageNamespace : Lean.Name) : Lean.MetaM (Lean.Name → JavaScript.Effect.Naming) := do
  let environment ← Lean.getEnv
  -- The constructor of a structure of data brands a value without a check, which its name says.
  let structures := ((Lean.Export.exportsOf environment).map (·.declaration)).filter
    (Lean.isStructure environment)
  let unchecked ← structures.filterM fun name ↦ do
    try return (← kindOf name) matches .type .dataStructure catch _ => return false
  let namingOf := JavaScript.Effect.namingOf packageNamespace (Lean.Source.declaringModuleOf environment)
    (Lean.Export.exportedNameOf? environment .effect)
  return fun declaration ↦
    { namingOf declaration with unchecked := unchecked.contains declaration }

/-- Gives the names that the target Effect puts in place of the names of the core, by which every
lowering into Effect renames the core first, as the core holds the names of the theory. -/
def targetNamesOf : Lean.MetaM (String → String) := do
  return Lean.Export.targetNameOf (← Lean.getEnv) .effect

/-- Gives a term of the core with the names that the target Effect puts in. -/
def targetTermOf (term : Core.Term) : Lean.MetaM Core.Term := do
  return term.rename (← targetNamesOf)

/-- Gives a module of the core with the names that the target Effect puts in. -/
def targetModuleOf (core : Core.Module Core.TypeTerm Core.Argument) :
    Lean.MetaM (Core.Module Core.TypeTerm Core.Argument) := do
  return core.rename (← targetNamesOf)

/-- Gives the documentation that the target Effect writes of every function that it derives from a
declaration, which every lowering into Effect takes beside the core, as the core holds the
documentation of the theory alone. -/
def derivedCommentsOf : Lean.MetaM JavaScript.Effect.DerivedComments := do
  let environment ← Lean.getEnv
  return fun declaration role constructor ↦
    Lean.Source.derivedCommentOf environment declaration role constructor

/-- Gives the roles of the functions that the translator derives from a declaration of a kind, in
the order of {name}`Lean.Export.Derived.order`: the schema and the constructor of a
structure of data, the constructor of any other structure and of a bundled structure, the schema of
a refinement, the constructor and the axioms of a class of functors, and the instance of a functor,
a curried functor, and a type constructor, beside the primitive constructor and the guard of a
bundled structure that is its own root and the function at the monad of Effect that a function in a
monad takes, which its definition tells. -/
def derivedOf : DeclarationKind → List Lean.Export.Derived
  | .type .dataStructure => [.schema, .constructor]
  | .type .structure | .type .bundled => [.constructor]
  | .type .refinement => [.schema]
  | .type .functorClass => [.constructor, .axioms]
  | .type .functor | .type .curriedFunctor | .type .typeConstructor => [.instance]
  | .type .alias | .function | .value => []

/-- Gives the roles of the functions that the translator derives from a declaration of the theory,
in the order of {name}`Lean.Export.Derived.order`: those of its kind, the primitive constructor and the
guard of a bundled structure that is its own root, the constructor at the monad of Effect of a kind
of system whose monad is a type parameter with a default value, and the function at the monad of
Effect of a function in a monad that applies an operation of the monad, and none of a theorem, which
takes a test and no declaration. -/
def derivedRolesOf (name : Lean.Name) : Lean.MetaM (List Lean.Export.Derived) := do
  if (← Lean.getEnv).find? name matches some (.thmInfo _) then return []
  let kind ← kindOf name
  -- A function in a monad that applies an operation of the monad takes a function at the monad of
  -- Effect.
  let effect ← if kind matches .function then
      pure ((← functionMonadsOf (← rulesOf) (← Lean.getConstInfo name)).any
        (·.any (·.2 matches .computation ..)))
    else pure false
  -- A kind of system whose monad is a type parameter with a default value takes a constructor at
  -- the monad of Effect.
  let effectConstructor ← if kind matches .type .bundled then
      parametersOf (← rulesOf) (← Lean.getConstInfo name) fun parameters _ _ ↦ do
        let inMonad ← parameters.toList.anyM fun parameter ↦ do
          return isTypeConstructorType (← Lean.Meta.inferType parameter) &&
            (← defaultOf? parameter).isSome
        return inMonad && (← effectLabelOf? (← rulesOf)).isSome
    else pure false
  -- A bundled structure that is its own root takes the primitive constructor and the guard.
  let ownRoot ← if kind matches .type .bundled then pure ((← rootOf name) == name) else pure false
  let derived := derivedOf kind ++ (if ownRoot then [.primitiveConstructor, .guard] else []) ++
    (if effectConstructor then [.effectConstructor] else []) ++ if effect then [.effect] else []
  return Lean.Export.Derived.order.filter derived.contains

/-- Gives the word of the subkind of a type of the theory as the translator reads it, such as
{lit}`bundled`, or none for a declaration that is no type or that the translator reads no kind
of. -/
def subkindWordOf? (name : Lean.Name) : Lean.MetaM (Option String) := do
  try
    match ← kindOf name with
    | .type subkind => return some subkind.word
    | _ => return none
  catch _ => return none

/-- Gives what the target Effect knows of the type parameters of every declaration of the theory
that the theory gives a counterpart and that gives a type, in their order: the default value of
every parameter, where it takes one, and the polarities at which the declaration takes it, as the
reading of the theory gives them, and no parameter for every other declaration, or fails with the
reason where a default value has no translation. -/
def effectParametersOf : Lean.MetaM (Lean.Name → List JavaScript.Effect.DeclaredParameter) := do
  let context ← contextOf
  let environment ← Lean.getEnv
  let table : List (Lean.Name × List JavaScript.Effect.DeclaredParameter) ←
      (Lean.Export.exportsOf environment).filterMapM fun exported ↦ do
    let name := exported.declaration
    let some information := environment.find? name | return none
    -- A declaration that gives no type, such as a functor or a function, takes its arguments as
    -- its reading orders them.
    unless ← Lean.Meta.forallTelescope information.type fun _ result ↦ return result.isSort do
      return none
    let parameters ← declaredParametersOf { rules := context.rules, lambdaParameter := none } name
    match parameters.mapM fun (parameter, polarities) ↦ do
        return ({ default := (← TypeParameter.toCore context parameter).default, polarities } :
          JavaScript.Effect.DeclaredParameter) with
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
  let declarations := (← declarationsOf name).map (·.rename (← targetNamesOf))
  match declarations.flatMapM (JavaScript.Effect.lowerDeclaration
    { theory := packageNamespace, mainModule := (← Lean.getEnv).mainModule,
      namingOf := ← namingOf packageNamespace, parametersOf := ← effectParametersOf
      channels := false }
    (← derivedCommentsOf) (← functorClassOf)) with
  | .ok statements => return JavaScript.Statement.printBlock statements
  | .error refusal => Lean.throwError refusal.render

/-- The counterpart of an exported declaration in the package of a target: the names that the
package exports it and the functions derived from it by, and its signature there. -/
structure Counterpart where
  /-- The target whose package holds the counterpart. -/
  target : Lean.Export.Target
  /-- The names that the package exports the declaration and the functions derived from it by, in
  the order of the package. -/
  names : List String
  /-- The signature of the declaration in the package, on one line. -/
  signature : String

/-- A declaration that a module of the theory of a package exports, with its kind, the roles of the
functions that the translator derives from it, and its counterpart in every target. -/
structure ExportedDeclaration where
  /-- The declaration. -/
  declaration : Lean.Name
  /-- The kind of the declaration. -/
  kind : DeclarationKind
  /-- The roles of the functions that the translator derives from the declaration. -/
  roles : List Lean.Export.Derived
  /-- The counterpart of the declaration in every target, in the order of the targets. -/
  counterparts : List Counterpart

/-- Gives the name that a statement of TypeScript exports, where it exports one. -/
def exportedNameOf? : JavaScript.Statement → Option String
  | .constant _ true name .. | .typeAlias _ true name .. | .interface _ true name ..
  | .function _ true name .. | .exportAs _ name => some name
  | _ => none

/-- Gives the characters of a text without its comments, each from {lit}`/*` to {lit}`*/`, given
whether a comment is open. -/
def withoutComments : Bool → List Char → List Char
  | false, '/' :: '*' :: rest => withoutComments true rest
  | false, character :: rest => character :: withoutComments false rest
  | true, '*' :: '/' :: rest => withoutComments false rest
  | true, _ :: rest => withoutComments true rest
  | _, [] => []

/-- Gives a text without its comments and with every run of white space in it as one space, and
none at either end. -/
def oneLineOf (text : String) : String :=
  let characters := withoutComments false text.toList
  let (words, current) := characters.foldl (init := ([], [])) fun (words, current) character ↦
    if character.isWhitespace then
      (if current.isEmpty then words else String.ofList current.reverse :: words, [])
    else (words, character :: current)
  let words := if current.isEmpty then words else String.ofList current.reverse :: words
  " ".intercalate words.reverse

/-- Gives the type of TypeScript that a type of the theory takes, as the translator reads it into a
tree, translates it into the core, and lowers it into Effect, or fails with the reason where the
type has none. -/
def typeOf (packageNamespace : Lean.Name) (type : Lean.Expr) : Lean.MetaM String := do
  let context ← contextOf
  let tree ← reify { rules := context.rules, lambdaParameter := none } (fuelOf type) type
  match tree.toType context with
  | .ok core =>
    return (JavaScript.Effect.lowerType
      { theory := packageNamespace, mainModule := (← Lean.getEnv).mainModule,
        namingOf := ← namingOf packageNamespace, parametersOf := ← effectParametersOf
        channels := false }
      (core.rename (← targetNamesOf))).print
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
    let some schema := JavaScript.Effect.lowerSchema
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

/-- Refuses a declaration that needs a declaration of a list that the library does not export, with
the first of them. -/
def requireExported (name : Lean.Name) (needed : List Lean.Name) : Lean.MetaM Unit := do
  let environment ← Lean.getEnv
  if let some unchosen := needed.find? (!Lean.Export.isExported environment ·) then
    Lean.throwError (Refusal.render (.unchosenNeed name unchosen))

/-- Gives a module of the core with what the library takes of it, or fails with the first need of it
that the library does not export, every one a line. The core of a declaration says nothing of the
library, so this is the one step that reads what the library exports before the lowering. -/
def linkedOf (core : Core.Module Core.TypeTerm Core.Argument) :
    Lean.MetaM (Core.Module Core.TypeTerm Core.Argument) := do
  let chosen := (Lean.Export.exportsOf (← Lean.getEnv)).foldl (·.insert ·.declaration)
    ({} : Lean.NameSet)
  let linked := core.linked chosen
  let missing := linked.missing chosen (← functorClassOf)
  unless missing.isEmpty do
    Lean.throwError (Lean.MessageData.joinSep
      (missing.map fun (name, needed) ↦ Refusal.render (.unchosenNeed name needed)) "\n\n")
  return linked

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
  let unavailable := JavaScript.unavailableOf JavaScript.Effect.rule
  match tree.toTerm { rules, streams := [], unavailable, types }
      (tree.source.approxDepth.toNat + 256) with
  | .ok term => return (term, expected)
  | .error refusal => Lean.throwError refusal.render

/-- Gives the declarations that a module of the theory of a package exports, each with its kind, its
roles, and its counterpart in Effect: the names of every statement that Effect exports for it, the
name of every reading of a function at a monad and of its instance among them, and as its
signature, on one line, the name of its first reading and the type of the function where it is a
function, and else the first statement that bears its own name, or else the first, without its
documentation comment, or fails with the reason where a declaration has no counterpart. -/
def exportedDeclarationsOf (packageNamespace module : Lean.Name) (declarations : List Lean.Name) :
    Lean.MetaM (List ExportedDeclaration) := do
  let core := (← linkedOf (← coreModuleOf module)).rename (← targetNamesOf)
  let namingOf ← namingOf packageNamespace
  let context : JavaScript.Effect.Context :=
    { theory := packageNamespace, mainModule := module, namingOf,
      parametersOf := ← effectParametersOf, channels := false }
  let comments ← derivedCommentsOf
  declarations.mapM fun name ↦ do
    let naming := namingOf name
    let own := core.declarations.filter (·.declaration == name)
    let statements ← match own.flatMapM
        (JavaScript.Effect.lowerDeclaration context comments core.functorClass) with
      | .ok statements => pure statements
      | .error refusal => Lean.throwError refusal.render
    -- The module writes the instance of a functor apart from its declarations.
    let instances := own.filterMap fun
      | .instance .. =>
        some (JavaScript.Effect.instanceNameOf (core.functorClass.map namingOf) naming)
      | _ => none
    -- A function without its body takes the statement of its type, named as a type, so the names
    -- of a function are those of its readings at their monads, each a value.
    let readings := own.filterMap fun
      | .function _ _ _ _ monad .. =>
        some (JavaScript.Effect.valueNameOf (JavaScript.Effect.functionNamingOf monad naming))
      | _ => none
    let exported := statements.filter (exportedNameOf? · |>.isSome)
    let ownNames := [JavaScript.Effect.typeNameOf naming, JavaScript.Effect.valueNameOf naming]
    let principal := (exported.find? fun statement ↦
      (exportedNameOf? statement).any ownNames.contains).orElse fun _ ↦ exported.head?
    let signature := match readings.head?, principal with
      | some reading, some (.typeAlias _ _ _ _ type) => s!"{reading}: {type.print}"
      | some reading, some (.interface _ _ _ _ _ members) =>
        s!"{reading}: {(JavaScript.TypeExpression.object members).print}"
      | _, some (.constant _ exported name type value) =>
        JavaScript.Statement.printBlock [.constant none exported name type value]
      | _, some (.typeAlias _ exported name typeParameters type) =>
        JavaScript.Statement.printBlock [.typeAlias none exported name typeParameters type]
      | _, some (.interface _ exported name typeParameters extended members) =>
        JavaScript.Statement.printBlock
          [.interface none exported name typeParameters extended members]
      | _, some statement => JavaScript.Statement.printBlock [statement]
      | _, none => ""
    let names := if readings.isEmpty then exported.filterMap exportedNameOf? else readings
    return {
      declaration := name
      kind := ← kindOf name
      roles := ← derivedRolesOf name
      counterparts := [{
        target := .effect
        names := (names ++ instances).eraseDups
        signature := oneLineOf signature }] }

end Translator
