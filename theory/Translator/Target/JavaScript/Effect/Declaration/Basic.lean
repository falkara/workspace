/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Lowering.Naming

import Translator.Source.Lean.Export

/-!
# Declaration

The module defines what the declarations of TypeScript share in Effect beyond what every runtime
writes alike: the expression of a value, and the constructors and the guard of a type with a schema.

## Implementation Notes

A declaration takes its name in Pascal case, such as {lit}`Tristimulus`, and its value and its
constructor in camel case, {lit}`make` where it takes the name of its module, as Effect names a
constructor, such as {lit}`Tristimulus.make`.

A rational number takes {lit}`Rational.makeUnsafe` of Effect, which throws only on a denominator of
0, as a rational number of Lean has a positive denominator.
-/

public section

namespace Translator.Target.JavaScript.Effect

/-- Gives the expression of TypeScript that writes a value of the core, a rational number by
{lit}`Rational.fromBigInt` or {lit}`Rational.makeUnsafe`, a structure by its constructor with a
value for every field, the constructor of the module being written unless a constructor is given,
as a test names it in the module of the package, a pair as a tuple, a list as an array, a boolean,
a natural number, an integer, and an ordering as their literals, and a character and a string as a
string. -/
def initializerOf (value : Core.Value) (constructorOf : Lean.Name → JavaScript.Expression) :
    JavaScript.Expression :=
  match value with
  | .rational numerator 1 =>
    .call (.symbol (.effect "Rational" "fromBigInt")) [.literal (.bigInt numerator)]
  | .rational numerator denominator =>
    .call (.symbol (.effect "Rational" "makeUnsafe"))
      [.literal (.bigInt numerator), .literal (.bigInt denominator)]
  | .structure declaration fields =>
    .call (constructorOf declaration) [.object (initializersOf fields)]
  | .pair first second =>
    .array [initializerOf first constructorOf, initializerOf second constructorOf]
  | .array elements => .array (elementsOf elements)
  | .boolean value => .literal (.boolean value)
  | .natural value => .literal (.number value)
  | .integer value => .literal (.bigInt value)
  | .ordering value => .literal (.ofOrdering value)
  | .character value => .literal (.string (String.singleton value))
  | .string value => .literal (.string value)
where
  /-- Gives a property of the object of a structure for every field. -/
  initializersOf : List (String × Core.Value) → List JavaScript.Property
    | [] => []
    | (name, value) :: rest =>
      .mk none name (initializerOf value constructorOf) :: initializersOf rest
  /-- Gives the expression of every element of a list, in order. -/
  elementsOf : List Core.Value → List JavaScript.Expression
    | [] => []
    | value :: rest => initializerOf value constructorOf :: elementsOf rest

/-- Gives the two constructors that a type with a schema takes, as Effect gives its own, such as
{lit}`Rational.make` and {lit}`Rational.makeUnsafe`: the smart constructor, which checks a value by
the schema and gives nothing where the schema refuses it, and the unsafe constructor, which brands
a value without a check, given the name of the parameter and the documentation whose addresses the
two cite. -/
def schemaConstructorsOf (naming : Naming) (typeName parameter : String)
    (documentation : JavaScript.Documentation) : List JavaScript.Statement :=
  let type := JavaScript.TypeExpression.reference (.identifier typeName) []
  let written := fun (constructor : String) ↦ some { documentation with
    text := s!"Creates {Source.Lean.Export.articledOf typeName} through its {constructor} \
      constructor." }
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
def schemaGuardOf (typeName : String) (documentation : JavaScript.Documentation) :
    JavaScript.Statement :=
  .constant
    (some { documentation with
      text := s!"Tells whether a value is {Source.Lean.Export.articledOf typeName}." })
    true s!"is{typeName}" none
    (.call (.symbol (.effect "Schema" "is")) [.identifier typeName])

end Translator.Target.JavaScript.Effect
