/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Effect.Type

import Translator.Target.JavaScript.Effect.Declaration.Basic
import Translator.Target.JavaScript.Effect.Shape

/-!
# Bundled

The module defines the declarations of TypeScript that a bundled structure of the core takes in
Effect, a nominal type, which a value is of by an identifier that it holds and not by its fields. A
bundled structure takes an interface with a field for every field, extending the label of its
structure where it has one, a constructor that takes an instance of the class of functors for every
functor among its type parameters before its fields, a primitive constructor, which every other
constructor passes the fields to and which passes them on to the primitive constructor of its root,
a constructor at the monad of the computations where its monad is a type parameter, and a type that
gives every type parameter of a structure. A root takes as well a brand, a constant that names the
root after the package, as {lit}`'~@falkara/simulation/Coalgebra'`, its interface extends
{lit}`Pipeable` of Effect and holds the brand, a prototype holds {lit}`pipe`, the brand, and what
logs a value, its primitive constructor gives an object of the prototype that holds the fields, and
its guard tells a value by the brand, as Effect writes a value that holds functions, such as a
schedule.

## Implementation Notes

A bundled structure takes its brand and {lit}`pipe` from the primitive constructor of its root,
which every constructor and every function that builds one calls, at every monad, so a value that a
caller writes as an object of its fields alone is none in TypeScript. The primitive constructor
creates an object of the prototype and assigns the fields to it, so that a value holds its fields
alone as properties of its own and shows them alone where it is logged. The parameter of a
constructor is the object of the fields that a caller writes, with every parameter with a default
value at its default, as the interface holds the brand and {lit}`pipe` beside the fields.

The primitive constructor of the root takes the fields of any structure that applies it and gives
them with the prototype, and every other bundled structure takes a primitive constructor of its own
at every monad, which a function of the theory calls, as TypeScript infers its type parameters from
the type of the place of the call, which types a function among the fields whose parameters the
theory leaves unannotated, while it infers the fields of the primitive constructor of the root from
the fields alone, which leaves such a parameter untyped.

The brand, the prototype, and the primitive constructor take names without the name of the
structure where the structure takes the name of its module, {lit}`TypeId`, {lit}`Prototype`, and
{lit}`of`, as Effect names them, and the guard is {lit}`is` followed by the name of the root, as
{lit}`isCoalgebra`. The guard reads no type but the brand, so it names every type lambda among the
type parameters of the root as a type lambda and every other type as {lit}`unknown`.
-/

public section

namespace Translator.Target.JavaScript.Effect

/-- Gives the name of the primitive constructor of a bundled structure: {lit}`of` where it takes the
name of its module, and its words in camel case followed by {lit}`Of` otherwise. -/
def primitiveNameOf (naming : Naming) : String :=
  if naming.takesModuleName then "of" else s!"{valueNameOf naming}Of"

/-- Gives the name of a constant that the module of a root keeps to itself, such as its brand: the
name alone where the root takes the name of its module, and after the name of the root otherwise. -/
def privateNameOf (naming : Naming) (name : String) : String :=
  if naming.takesModuleName then name else s!"{typeNameOf naming}{name}"

/-- Gives the name of the type that gives a type parameter of a bundled structure: the name of the
parameter alone where the structure takes the name of its module, such as {lit}`State` in the
module {lit}`Coalgebra`, and after the name of the structure otherwise. -/
def extractorNameOf (naming : Naming) (parameter : String) : String :=
  if naming.takesModuleName then parameter else s!"{typeNameOf naming}{parameter}"

/-- Gives the type of TypeScript that holds every value of a type of a field: a function type of a
function of the same parameters at {lit}`never` into {lit}`unknown`, and {lit}`unknown` for every
other type. -/
def broadestOf : JavaScript.TypeExpression → JavaScript.TypeExpression
  | .function _ parameters _ =>
    .function [] (parameters.map fun | .mk binding _ => .mk binding (some (.keyword .never)))
      (.keyword .unknown)
  | _ => .keyword .unknown

/-- Gives the declarations of TypeScript that a bundled structure takes, given its naming, its
documentation and that of its constructor, of its primitive constructor, and of its guard, where it
takes one, its root, its type parameters, the type it extends, and its fields, with the class of
functors, where the theory gives one. -/
def lowerBundled (context : Context) (functorClass : Option Lean.Name) (naming : Naming)
    (documentation constructor primitive : Core.Documentation) (guard : Option Core.Documentation)
    (root : Core.Root)
    (typeParameters : List (Core.TypeParameter Core.Argument)) (extended : Option Core.TypeTerm)
    (fields : List (Core.Field Core.TypeTerm)) : List JavaScript.Statement :=
  let typeParameters := orderedParametersOf typeParameters
  let typeName := typeNameOf naming
  -- The constructor leaves every parameter with a default value at its default, such as the
  -- identity monad of a kind of system, as TypeScript infers no type through a type lambda that
  -- a parameter applies.
  let constructed := typeParameters.filter (·.default.isNone)
  let (functors, others) := constructed.partition (·.kind == .functor)
  let generics := fun (all : List (Core.TypeParameter Core.Argument)) ↦
    all.map (typeParameterOf context .inferred)
  -- The constructor takes the fields that a caller writes, at the defaults, and gives the
  -- structure that the primitive constructor builds from them.
  let written := typeParameters.foldl (fun written parameter ↦ match parameter.default with
      | some default => substitute parameter.name (lowerArgument context default) 256 written
      | none => written)
    (JavaScript.TypeExpression.object (membersOf context fields))
  let fieldsFunction := fun (all : List (Core.TypeParameter Core.Argument)) ↦
    JavaScript.Expression.arrow (generics all) [.mk (.identifier "fields") (some written)]
      .inline
      (some (.reference (.identifier typeName)
        (constructed.map fun parameter ↦ .reference (.identifier parameter.name) [])))
      (.expression (.call (.identifier (primitiveNameOf naming)) [.identifier "fields"]))
  -- A functor among the parameters takes an instance of the class of functors in a call of its
  -- own before the fields, so TypeScript infers the other parameters from the fields, and the
  -- constructor leaves every instance unused, named as its functor after an underscore.
  let constructorValue := if functors.isEmpty then fieldsFunction constructed
    else
      .arrow (generics functors)
        (functors.map fun parameter ↦ .mk (.identifier s!"_{parameter.name.decapitalize}")
          (some (.reference ((functorClass.map (nameOf context)).getD (.identifier ""))
            [.reference (.identifier parameter.name) []])))
        .inline none (.expression (fieldsFunction others))
  let interfaceOf := fun (extension : Option JavaScript.TypeExpression)
      (brand : List JavaScript.Member) ↦
    JavaScript.Statement.interface (some (documentationOf documentation)) true typeName
      (typeParametersOf context (fields.map (·.type)) typeParameters) extension
      (brand ++ membersOf context fields)
  let made := JavaScript.Statement.constant (some (documentationOf constructor)) true
    (constructorNameOf naming) none constructorValue
  -- Every type parameter takes a type that gives it of a structure, as `Stream.Success` of
  -- Effect gives the type of the values of a stream, so that a function over any structure
  -- names what the structure takes.
  let extractors := typeParameters.map fun parameter ↦
    JavaScript.Statement.typeAlias
      (some { text := s!"The type that `{typeName}` takes as its `{parameter.name}`.",
              addresses := (documentationOf documentation).addresses })
      true (extractorNameOf naming parameter.name.capitalize) [.mk .inferred "T" none none]
      (.extraction (.reference (.identifier "T") []) (.identifier typeName)
        (typeParameters.map (·.name)) parameter.name)
  (· ++ extractors) <| match root with
  -- A bundled structure that applies the structure of a root takes a primitive constructor at
  -- every monad, which a function of the theory calls at the monad of its result, and which
  -- passes the fields to the primitive constructor of the root.
  | .label label =>
    [interfaceOf (extended.map (lowerType context)) [], made,
      .constant (some (documentationOf primitive)) true (primitiveNameOf naming) none
        (.arrow (generics typeParameters)
          [.mk (.identifier "fields") (some (.object (membersOf context fields)))] .inline
          (some (.reference (.identifier typeName)
            (typeParameters.map fun parameter ↦ .reference (.identifier parameter.name) [])))
          (.expression (.call
            (theoryMemberOf context.theory context.mainModule (context.namingOf label)
              (primitiveNameOf (context.namingOf label)))
            [.identifier "fields"])))]
  | .own =>
    let typeId := privateNameOf naming "TypeId"
    let prototype := privateNameOf naming "Prototype"
    let pipeable :=
      JavaScript.TypeExpression.reference (.symbol (.effect "Pipeable" "Pipeable")) []
    let brand := JavaScript.Member.computed typeId (.query (.identifier typeId))
    let fieldsType := JavaScript.TypeExpression.reference (.identifier "Fields") []
    [.constant none false typeId none (.literal (.string
        s!"~@{context.theory.toString.toLower.replace "." "/"}/{typeName}")),
      -- The prototype of every value, which a value reaches by its chain and never holds as its
      -- own, so that a value shows its fields alone, under the name of its type, where it is
      -- logged, as a value of Effect does.
      .constant none false prototype
        (some (.intersection [pipeable,
          .reference (.symbol (.effect "Inspectable" "Inspectable")) [], .object [brand]]))
        (.object [.spread (.symbol (.effect "Pipeable" "Prototype")),
          .spread (.symbol (.effect "Inspectable" "BaseProto")),
          .computed typeId (.identifier typeId),
          .method "toJSON" (.object [.mk none "_id" (.literal (.string typeName)),
            .spread (.identifier "this")])]),
      interfaceOf (some pipeable) [brand],
      made,
      .constant (some (documentationOf primitive)) true (primitiveNameOf naming) none
        (.arrow
          [.mk .inferred "Fields"
            (some (.object ((membersOf context fields).map fun
              | .property _ name type => .property none name (broadestOf type)
              | member => member))) none]
          [.mk (.identifier "fields") (some fieldsType)] .inline
          (some (.intersection [fieldsType, .query (.identifier prototype)]))
          -- `Object` is written bare, as Effect has no namespace of that name to shadow it.
          (.expression (.call (.member (.identifier "Object") "assign")
            [.call (.member (.identifier "Object") "create") [.identifier prototype],
              .identifier "fields"]))),
      .constant (guard.map documentationOf) true s!"is{typeName}" none
        (.arrow [] [.mk (.identifier "u") (some (.keyword .unknown))] .inline
          (some (.predicate "u" (.reference (.identifier typeName)
            (typeParameters.map fun parameter ↦ if parameter.kind == .type then .keyword .unknown
              else .reference (.symbol (.effect "HKT" "TypeLambda")) []))))
          (.expression (.call (.symbol (.effect "Predicate" "hasProperty"))
            [.identifier "u", .identifier typeId])))]

/-- Gives the constructor of a bundled structure at the monad of the computations, given its
naming, its documentation, the type parameters of the structure but its monad, the name of its
monad, the declaration that states the monad of the computations, and its fields. -/
def lowerComputationConstructor (context : Context) (naming : Naming)
    (documentation : Core.Documentation) (typeParameters : List (Core.TypeParameter Core.Argument))
    (monad : String) (computation : Lean.Name) (fields : List (Core.Field Core.TypeTerm)) :
    JavaScript.Statement :=
  -- The constructor takes the failures and the requirements of Effect after the type parameters
  -- of the structure, and the structure takes the monad of Effect at them in place of its monad.
  let channels := ["E", "R"].map fun name ↦ JavaScript.TypeParameter.mk .inferred name none none
  let effect := JavaScript.TypeExpression.reference (nameOf context computation)
    [.reference (.identifier "E") [], .reference (.identifier "R") []]
  .constant (some (documentationOf documentation)) true
    (s!"{constructorNameOf naming}Effect") none
    (.arrow ((typeParameters.map (typeParameterOf context .inferred)) ++ channels)
      [.mk (.identifier "fields")
        (some (substitute monad effect 256 (.object (membersOf context fields))))]
      .inline
      (some (.reference (.identifier (typeNameOf naming))
        (typeParameters.map (fun parameter ↦ .reference (.identifier parameter.name) []) ++
          [effect])))
      (.expression (.call (.identifier (primitiveNameOf naming)) [.identifier "fields"])))

end Translator.Target.JavaScript.Effect
