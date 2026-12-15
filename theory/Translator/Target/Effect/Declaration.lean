/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Refusal
public import Translator.Target.Effect.Declaration.Nominal

import Translator.Target.Effect.Declaration.Basic
import Translator.Target.Effect.Schema
import Translator.Target.Effect.Shape

/-!
# Declaration

The module defines the declarations of TypeScript that a declaration of the core takes in Effect,
by the kind of the declaration. A structure of data takes a schema of Effect branded by its name,
with a field for every field of the structure, as
{lit}`Schema.Struct({ X: Schema.Rational, … }).pipe(Schema.brand('Tristimulus'))`, a type of the
same name for what the schema decodes, a constructor that checks a value by the schema, a
constructor that brands a value by {lit}`Brand.nominal`, and a guard. A refinement takes the schema
of its type with a filter that calls its condition, the function of the theory, and the brand of
its name, a type of the same name, and the two constructors. A structure with type parameters takes
an interface with a field for every field and a constructor that gives a value as a caller writes
it. A bundled structure takes the declarations of a nominal type. A functor and a type constructor
take an interface that extends the type lambda of Effect, with their object at the object of the
lambda as its type, and a curried functor the same with a type parameter for the type it maps,
after an interface of the structure that its object gives where its declaration names the fields of
the structure. A class of functors takes an interface that extends the type class of Effect, a
constructor, and the predicates of its axioms, a function of an instance and of an equivalence of
the values of the functor. A type alias takes a type alias, a function the declaration of its
signature, and a value a constant of its type. Every declaration and every field takes its
documentation comment.

## Implementation Notes

A structure of data takes a schema in place of a type alone, so a value from outside the package
takes the brand of the structure only by decoding, which checks every field, and a brand of Effect,
as two structures with the same fields, such as a color and a change of a color, stay apart in
TypeScript only by their brands.

A structure of data and a refinement take the two constructors that Effect gives a type of its own,
as {lit}`Rational.make` and {lit}`Rational.makeUnsafe`. A refinement takes no guard, as its
condition is a predicate that the theory exports under the name that the guard would take.
-/

public section

namespace Translator.Effect

/-- Gives the two constructors that a type with a schema takes, as Effect gives its own, such as
{lit}`Rational.make` and {lit}`Rational.makeUnsafe`: the smart constructor, which checks a value by
the schema and gives nothing where the schema refuses it, and the unsafe constructor, which brands
a value without a check, given the name of the parameter and the documentation whose addresses the
two cite. -/
def schemaConstructorsOf (naming : Naming) (typeName parameter : String)
    (documentation : TypeScript.Documentation) : List TypeScript.Statement :=
  let type := TypeScript.TypeExpression.reference (.identifier typeName) []
  let written := fun (constructor : String) ↦ some { documentation with
    text := s!"Creates {Export.articledOf typeName} through its {constructor} constructor." }
  [.constant (written "smart") true (constructorNameOf { naming with unchecked := false }) none
      (.arrow []
        [.mk (.identifier parameter)
          (some (.reference (.symbol (.effect "Brand" "Brand.Unbranded")) [type]))] .inline
        (some (.reference (.symbol (.effect "Option" "Option")) [type]))
        (.expression (.call (.member (.identifier typeName) "makeOption")
          [.identifier parameter]))),
    .constant (written "unsafe") true (constructorNameOf { naming with unchecked := true }) none
      (.call (.instantiation (.symbol (.effect "Brand" "nominal")) [type]) [])]

/-- Gives the guard of a type with a schema, which tells whether a value is one that the schema
accepts, given the documentation whose addresses it cites. -/
def schemaGuardOf (typeName : String) (documentation : TypeScript.Documentation) :
    TypeScript.Statement :=
  .constant
    (some { documentation with
      text := s!"Tells whether a value is {Export.articledOf typeName}." })
    true s!"is{typeName}" none
    (.call (.symbol (.effect "Schema" "is")) [.identifier typeName])

/-- Gives the declarations of TypeScript that a declaration of the core takes in a file of a
module of the theory, with the class of functors, where the theory gives one, or refuses where a
structure of data or a refinement holds a type that takes no schema. -/
def lowerDeclaration (context : Context) (functorClass : Option Lean.Name)
    (declaration : Core.Declaration Core.TypeTerm Core.Argument) :
    Except Refusal (List TypeScript.Statement) := do
  let naming := context.namingOf declaration.declaration
  -- The reading gives a structure of data and a refinement types of data alone, so the refusal
  -- tells a declaration that no reading gave.
  let schemaOf := fun (type : Core.TypeTerm) ↦
    match lowerSchema context type with
    | some schema => pure schema
    | none => throw (Refusal.noSchema declaration.declaration)
  match declaration with
  | .data _ documentation schema constructor fields =>
    let typeName := typeNameOf naming
    let members ← fields.mapM fun field ↦
      return TypeScript.Property.mk (some (documentationOf field.documentation)) field.name
        (← schemaOf field.type)
    return [.constant (some (documentationOf schema)) true typeName none
        (.call
          (.member (.call (.symbol (.effect "Schema" "Struct")) [.object members]) "pipe")
          [.call (.symbol (.effect "Schema" "brand")) [.literal (.string typeName)]]),
      .typeAlias (some (documentationOf documentation)) true typeName []
        (.query (.qualified typeName "Type"))] ++
      schemaConstructorsOf naming typeName "fields" (documentationOf constructor) ++
      [schemaGuardOf typeName (documentationOf constructor)]
  | .refinement _ documentation schema base condition =>
    let typeName := typeNameOf naming
    return [.constant (some (documentationOf schema)) true typeName none
        (.call (.member (← schemaOf base) "pipe")
          [.call (.symbol (.effect "Schema" "check"))
              [.call (.symbol (.effect "Schema" "makeFilter"))
                [theoryMemberOf context.theory context.mainModule (context.namingOf condition)
                  (valueNameOf (context.namingOf condition))]],
            .call (.symbol (.effect "Schema" "brand")) [.literal (.string typeName)]]),
      .typeAlias (some (documentationOf documentation)) true typeName []
        (.query (.qualified typeName "Type"))] ++
      schemaConstructorsOf naming typeName "value" (documentationOf documentation)
  | .structure _ documentation constructor typeParameters fields =>
    let typeParameters := orderedParametersOf typeParameters
    let typeName := typeNameOf naming
    let arguments := typeParameters.map fun parameter ↦
      TypeScript.TypeExpression.reference (.identifier parameter.name) []
    return [.interface (some (documentationOf documentation)) true typeName
        (typeParametersOf context (fields.map (·.type)) typeParameters) none
        (membersOf context fields),
      .constant (some (documentationOf constructor)) true (constructorNameOf naming) none
        (.arrow (typeParameters.map fun parameter ↦ .mk .inferred parameter.name none none)
          [.mk (.identifier "fields") (some (.reference (.identifier typeName) arguments))] .inline
          none (.expression (.identifier "fields")))]
  | .nominal _ documentation constructor root typeParameters extended fields =>
    return lowerNominal context functorClass naming documentation constructor root typeParameters
      extended fields
  | .lambda _ documentation typeParameters object =>
    let typeParameters := orderedParametersOf typeParameters
    return [.interface (some (documentationOf documentation)) true (typeNameOf naming)
      (typeParametersOf context [object] typeParameters)
      (some (.reference (.symbol (.effect "HKT" "TypeLambda")) []))
      [.property none "type" (lowerType context object)]]
  | .curried _ documentation typeParameters parameter object record =>
    let typeParameters := orderedParametersOf typeParameters
    let lambda := fun (type : TypeScript.TypeExpression) ↦ TypeScript.Statement.interface
      (some (documentationOf documentation)) true (typeNameOf naming)
      (typeParametersOf context [object] typeParameters ++
        [.mk (varianceOf context.parametersOf parameter [object]) parameter none none])
      (some (.reference (.symbol (.effect "HKT" "TypeLambda")) []))
      [.property none "type" type]
    return match record with
    | none => [lambda (lowerType context object)]
    -- An object that is a structure whose fields the theory names takes an interface of its own,
    -- named as the theory names the structure, with a type parameter for every field, as
    -- TypeScript refuses `this['Target']` within a type literal.
    | some record =>
      [.interface (some (documentationOf record.documentation)) true record.name
          (record.parameters.map fun name ↦ .mk .covariant name none none) none
          (record.fields.map fun (name, documentation, parameterName) ↦
            .property (some (documentationOf documentation)) name
              (.reference (.identifier parameterName) [])),
        lambda (.reference (.identifier record.name) (record.arguments.map (lowerType context)))]
  | .functorClass _ documentation constructor axioms functor fields laws =>
    let typeName := typeNameOf naming
    let generic : TypeScript.TypeParameter :=
      .mk .inferred functor (some (.reference (.symbol (.effect "HKT" "TypeLambda")) [])) none
    let instanceType := TypeScript.TypeExpression.reference (.identifier typeName)
      [.reference (.identifier functor) []]
    return [.interface (some (documentationOf documentation)) true typeName
        [.mk (varianceOf context.parametersOf functor (fields.map (·.type))) functor
          (some (.reference (.symbol (.effect "HKT" "TypeLambda")) [])) none]
        (some (.reference (.symbol (.effect "HKT" "TypeClass"))
          [.reference (.identifier functor) []]))
        (membersOf context fields),
      .constant (some (documentationOf constructor)) true (constructorNameOf naming) none
        (.arrow [generic] [.mk (.identifier "fields") (some instanceType)] .inline none
          (.expression (.identifier "fields"))),
      .constant (some (documentationOf axioms)) true
        (if naming.takesModuleName then "axioms" else s!"{valueNameOf naming}Axioms") none
        (.arrow [generic]
          [.mk (.identifier "instance") (some instanceType),
            .mk (.identifier "equivalence")
              (some (.function [.mk .inferred "X" none none]
                [.mk (.identifier "self")
                    (some (kindOf functor (.reference (.identifier "X") []))),
                  .mk (.identifier "that")
                    (some (kindOf functor (.reference (.identifier "X") [])))]
                (.keyword .boolean)))]
          .lines none (.expression (.parenthesized (.object (laws.map (lawOf context))))))]
  | .alias _ documentation typeParameters type =>
    let typeParameters := orderedParametersOf typeParameters
    return [.typeAlias (some (documentationOf documentation)) true (typeNameOf naming)
      (typeParametersOf context [type] typeParameters) (lowerType context type)]
  | .function _ documentation typeParameters bundledParameters monad signature _ =>
    return [functionStatementOf context (documentationOf documentation)
      (typeNameOf (functionNamingOf monad naming)) (typeParameters ++ bundledParameters) monad
      signature]
  | .value _ documentation type value =>
    return [.constant (some (documentationOf documentation)) true (valueNameOf naming)
      (some (lowerType context type))
      (initializerOf value fun structureName ↦
        .identifier (constructorNameOf (context.namingOf structureName)))]
  | .instance .. => return []
  | .computationConstructor _ documentation typeParameters monad computation fields =>
    return [lowerComputationConstructor context naming documentation typeParameters monad
      computation fields]

end Translator.Effect
