/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Effect.Type

import Translator.Lean.Export
import Translator.Path
import Translator.Target.JavaScript.Effect.Shape
import Translator.Target.JavaScript.Name

/-!
# Declaration

The module defines what the declarations of TypeScript of every kind of declaration of the core
share in Effect: the names that a declaration takes, the members and the type parameters that its
fields and its type parameters take, the expression of a value, the predicates of the laws of a
class of functors, and the constructors and the guard of a type with a schema.

## Implementation Notes

A declaration takes its name in Pascal case, such as {lit}`Tristimulus`, and its value, its
constructor, and the predicates of its axioms in camel case, {lit}`make` and {lit}`axioms` where it
takes the name of its module, as Effect names a constructor, such as {lit}`Tristimulus.make`.

A function in a monad at the monad of the computations, which Effect writes as its effects, takes
the words of the function without a final {lit}`M`, which names a function in a monad in Lean, as
{lit}`behaviorM`, followed by {lit}`Effect`, as Effect names the functions of its effects,
{lit}`behaviorEffect`, while the core holds the words of the function at every monad, as every
target names a function at a monad by conventions of its own.

A rational number takes {lit}`Rational.makeUnsafe` of Effect, which throws only on a denominator of
0, as a rational number of Lean has a positive denominator.
-/

public section

namespace Translator.Target.JavaScript.Effect

/-- Gives the documentation comment of TypeScript that a documentation of the core takes. -/
def documentationOf (documentation : Core.Documentation) : JavaScript.Documentation :=
  { text := documentation.text, addresses := documentation.addresses }

/-- Gives the name that a declaration takes as a type, its words in Pascal case. -/
def typeNameOf (naming : Naming) : String :=
  JavaScript.pascalCaseOf naming.words

/-- Gives the name that a declaration takes as a value, its words in camel case. -/
def valueNameOf (naming : Naming) : String :=
  JavaScript.camelCaseOf naming.words

/-- Gives the naming that a function takes at the monad that it is written at: at the monad of
the computations, the words of the function without a final {lit}`M`, followed by {lit}`Effect`,
and the naming itself at every other monad. -/
def functionNamingOf (monad : Option Core.FunctionMonad) (naming : Naming) : Naming :=
  if monad matches some (.computation ..) then
    { naming with
      words := match naming.words.getLast? with
        | some last =>
          if last.endsWith "M" then
            naming.words.dropLast ++ [String.ofList last.toList.dropLast, "Effect"]
          else naming.words ++ ["Effect"]
        | none => ["Effect"] }
  else naming

/-- Gives the name that the instance of the class of functors that a functor takes takes, given the
class: the name of the class in camel case where the functor takes the name of its module, such as
{lit}`functor`, and the name of the functor otherwise. -/
def instanceNameOf (functorClass : Option Naming) (naming : Naming) : String :=
  if naming.takesModuleName then ((functorClass.map typeNameOf).getD "").decapitalize
  else valueNameOf naming

/-- Gives the parameters and the type of the instance of the class of functors that a functor
takes, given the class: an instance of every functor among the type parameters, named as the
functor in camel case, and the instance of the class at the functor. -/
def instanceSignatureOf (context : Context) (functorClass : Option Lean.Name)
    (naming : Naming) (typeParameters : List (Core.TypeParameter Core.Argument)) :
    List JavaScript.Parameter × JavaScript.TypeExpression :=
  let className := (functorClass.map (nameOf context)).getD (.identifier "")
  (typeParameters.filterMap fun parameter ↦
      if parameter.kind == .functor then
        some (.mk (.identifier parameter.name.decapitalize)
          (some (.reference className [.reference (.identifier parameter.name) []])))
      else none,
    .reference className
      [.reference (.identifier (typeNameOf naming))
        (typeParameters.map fun parameter ↦ .reference (.identifier parameter.name) [])])

/-- Gives the name of the constructor of a structure: {lit}`make` where it takes the name of its
module, and its words in camel case otherwise, followed by {lit}`Unsafe` where the constructor
brands a value without a check, as Effect names a constructor that checks nothing. -/
def constructorNameOf (naming : Naming) : String :=
  s!"{if naming.takesModuleName then "make" else valueNameOf naming}\
    {if naming.unchecked then "Unsafe" else ""}"

/-- Gives the expression of a member of the module that holds a declaration, in a module: the name
alone where the module is the same, and the symbol of the module of the declaration otherwise,
which the file imports as a namespace after the last word of the module of the theory. -/
def theoryMemberOf (theory module : Lean.Name) (naming : Naming) (member : String) :
    JavaScript.Expression :=
  if naming.module == module then .identifier member
  else .symbol (.theory (match naming.module with
      | .str _ last => last
      | _ => "")
    (pathOf theory naming.module) member)

/-- Gives the type of TypeScript that the object of a type lambda that is a parameter takes at a
type, {lit}`HKT.Kind<F, never, never, never, X>`. -/
def kindOf (functor : String) (object : JavaScript.TypeExpression) : JavaScript.TypeExpression :=
  .reference (.symbol (.effect "HKT" "Kind"))
    [.reference (.identifier functor) [], .keyword .never, .keyword .never, .keyword .never, object]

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

/-- Gives the expression of TypeScript that a morphism of a law takes: a variable by its name, an
identity as {lit}`Function.identity`, a composite as {lit}`Function.flow`, and the action of the
functor on a morphism as {lit}`instance.map`, each with its types. -/
def morphismOf (context : Context) : Core.Morphism Core.TypeTerm → JavaScript.Expression
  | .parameter name => .identifier name
  | .identity type =>
    .instantiation (.symbol (.effect "Function" "identity")) [lowerType context type]
  | .compose first second =>
    .call (.symbol (.effect "Function" "flow"))
      [morphismOf context first, morphismOf context second]
  | .map domain codomain morphism =>
    .call (.instantiation (.member (.identifier "instance") "map")
        [lowerType context domain, lowerType context codomain])
      [morphismOf context morphism]

/-- Gives the predicate of TypeScript that a law takes, a function of the variables of the law and
of a value of the domain of its morphisms that tells by {lit}`equivalence` whether the two morphisms
give one value. -/
def lawOf (context : Context) (law : Core.Law Core.TypeTerm) : JavaScript.Property :=
  let equivalence : JavaScript.Expression := match law.equivalence with
    | some object => .instantiation (.identifier "equivalence") [lowerType context object]
    | none => .identifier "equivalence"
  .mk (some (documentationOf law.documentation)) law.name
    (.arrow (law.typeParameters.map fun parameter ↦ .mk .inferred parameter none none)
      ((law.parameters.map fun (name, type) ↦
          .mk (.identifier name) (some (lowerType context type))) ++
        [.mk (.identifier "value") (some (lowerType context law.domain))])
      .inline (some (.keyword .boolean))
      (.expression (.call equivalence
        [.call (.parenthesized (morphismOf context law.left)) [.identifier "value"],
          .call (.parenthesized (morphismOf context law.right)) [.identifier "value"]])))

/-- Gives the members of TypeScript that the fields of a structure take, each a read-only property
with its documentation comment. -/
def membersOf (context : Context) (fields : List (Core.Field Core.TypeTerm)) :
    List JavaScript.Member :=
  fields.map fun field ↦
    .property (some (documentationOf field.documentation)) field.name (lowerType context field.type)

/-- Gives the type parameters of TypeScript of a declaration, each with the variance at which it
occurs in the given types of the declaration. -/
def typeParametersOf (context : Context) (types : List Core.TypeTerm)
    (typeParameters : List (Core.TypeParameter Core.Argument)) : List JavaScript.TypeParameter :=
  typeParameters.map fun parameter ↦
    typeParameterOf context (varianceOf context.parametersOf parameter.name types) parameter

/-- Gives the two constructors that a type with a schema takes, as Effect gives its own, such as
{lit}`Rational.make` and {lit}`Rational.makeUnsafe`: the smart constructor, which checks a value by
the schema and gives nothing where the schema refuses it, and the unsafe constructor, which brands
a value without a check, given the name of the parameter and the documentation whose addresses the
two cite. -/
def schemaConstructorsOf (naming : Naming) (typeName parameter : String)
    (documentation : JavaScript.Documentation) : List JavaScript.Statement :=
  let type := JavaScript.TypeExpression.reference (.identifier typeName) []
  let written := fun (constructor : String) ↦ some { documentation with
    text := s!"Creates {Lean.Export.articledOf typeName} through its {constructor} constructor." }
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
      text := s!"Tells whether a value is {Lean.Export.articledOf typeName}." })
    true s!"is{typeName}" none
    (.call (.symbol (.effect "Schema" "is")) [.identifier typeName])

end Translator.Target.JavaScript.Effect
