/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Core.Specification

/-!
# Rename

The module defines the renaming of the core: every name of a type parameter, a field, and a variable
of a type, a term, a declaration, a module, or a test by one function, while the names of the
declarations of the theory, the documentation, and the names of the tests stay.

## Implementation Notes

A name that a target may choose, such as that of the field of a structure of Mathlib, stands in the
core by the full name of the theory, such as {lit}`CategoryTheory.Functor.obj`, so that one core
serves every target, and a target renames the core by its own names before it lowers the core. One
function renames every name alike, so that a name stays the same wherever it is bound and used.
-/

public section

namespace Translator.Core

mutual

/-- Gives a type with every name that it holds renamed. -/
def TypeTerm.rename (f : String → String) : TypeTerm → TypeTerm
  | .parameter name => .parameter (f name)
  | .option element => .option (element.rename f)
  | .array element => .array (element.rename f)
  | .stream element => .stream (element.rename f)
  | .sequence element => .sequence (element.rename f)
  | .product first second => .product (first.rename f) (second.rename f)
  | .record declaration fields => .record declaration (fields.map (NamedType.rename f))
  | .sum left right => .sum (left.rename f) (right.rename f)
  | .computation success failure requirements =>
    .computation (success.rename f) (failure.rename f) (requirements.rename f)
  | .computationStream element failure requirements =>
    .computationStream (element.rename f) (failure.rename f) (requirements.rename f)
  | .resumption element result => .resumption (element.rename f) (result.rename f)
  | .computationResumption element result failure requirements =>
    .computationResumption (element.rename f) (result.rename f) (failure.rename f)
      (requirements.rename f)
  | .object constructor argument => .object (constructor.rename f) (argument.rename f)
  | .declared declaration arguments => .declared declaration (arguments.map (Argument.rename f))
  | .function typeParameters parameters result =>
    .function (typeParameters.map f) (parameters.map (NamedType.rename f)) (result.rename f)
  | .morphism domain codomain => .morphism (domain.rename f) (codomain.rename f)
  | .rational => .rational
  | .string => .string
  | .boolean => .boolean
  | .unit => .unit
  | .character => .character
  | .natural => .natural
  | .integer => .integer
  | .ordering => .ordering
  | .lambdaParameter => .lambdaParameter

/-- Gives a type constructor with every name that it holds renamed. -/
def TypeConstructor.rename (f : String → String) : TypeConstructor → TypeConstructor
  | .parameter name => .parameter (f name)
  | .identity label => .identity label
  | .option => .option
  | .declared declaration arguments => .declared declaration (arguments.map (Argument.rename f))

/-- Gives an argument with every name that it holds renamed. -/
def Argument.rename (f : String → String) : Argument → Argument
  | .type type => .type (type.rename f)
  | .typeConstructor constructor => .typeConstructor (constructor.rename f)

/-- Gives a named type with its name and every name of its type renamed. -/
def NamedType.rename (f : String → String) : NamedType → NamedType
  | .mk name type => .mk (f name) (type.rename f)

end

/-- Gives a pattern with every name that it holds renamed. -/
def Pattern.rename (f : String → String) : Pattern → Pattern
  | .name whole => .name (f whole)
  | .pair fields first second =>
    .pair (fields.map (Prod.map f f)) (first.rename f) (second.rename f)
  | .unit => .unit

mutual

/-- Gives a term with every name that it holds renamed. -/
def Term.rename (f : String → String) : Term → Term
  | .bound name => .bound (f name)
  | .sample name => .sample (f name)
  | .natural value => .natural value
  | .number value => .number value
  | .character value => .character value
  | .text value => .text value
  | .unit => .unit
  | .array elements => .array (Term.renameElements f elements)
  | .element term index => .element (term.rename f) index
  | .field term name => .field (term.rename f) (f name)
  | .pair fields first second =>
    .pair (fields.map (Prod.map f f)) (first.rename f) (second.rename f)
  | .apply function argument => .apply (function.rename f) (argument.rename f)
  | .call function arguments => .call (function.rename f) (Term.renameElements f arguments)
  | .morphism function => .morphism (function.rename f)
  | .applyMorphism function argument => .applyMorphism (function.rename f) (argument.rename f)
  | .lambda binder body result =>
    .lambda { pattern := binder.pattern.rename f, type := binder.type.map (·.rename f) }
      (body.rename f) (result.map (·.rename f))
  | .bind name value body => .bind (f name) (value.rename f) (body.rename f)
  | .construct declaration carrier fields =>
    .construct declaration (carrier.map (·.rename f)) (Term.renameFields f fields)
  | .global declaration instantiation arguments =>
    .global declaration (instantiation.map fun (name, type) ↦ (f name, type.rename f))
      (Term.renameElements f arguments)
  | .primitive operation arguments => .primitive operation (Term.renameElements f arguments)
  | .functorMap functor function => .functorMap (f functor) (function.rename f)

/-- Gives the terms of a list with every name that they hold renamed. -/
def Term.renameElements (f : String → String) : List Term → List Term
  | [] => []
  | term :: rest => term.rename f :: Term.renameElements f rest

/-- Gives the values of the fields of a structure with their names and every name that they hold
renamed. -/
def Term.renameFields (f : String → String) : List (String × Term) → List (String × Term)
  | [] => []
  | (name, term) :: rest => (f name, term.rename f) :: Term.renameFields f rest

end

mutual

/-- Gives a value with the names of its fields renamed. -/
def Value.rename (f : String → String) : Value → Value
  | .structure declaration fields => .structure declaration (Value.renameFields f fields)
  | .pair first second => .pair (first.rename f) (second.rename f)
  | .array elements => .array (Value.renameElements f elements)
  | .rational numerator denominator => .rational numerator denominator
  | .boolean value => .boolean value
  | .natural value => .natural value
  | .integer value => .integer value
  | .ordering value => .ordering value
  | .character value => .character value
  | .string value => .string value

/-- Gives the values of a list with the names of their fields renamed. -/
def Value.renameElements (f : String → String) : List Value → List Value
  | [] => []
  | value :: rest => value.rename f :: Value.renameElements f rest

/-- Gives the values of the fields of a structure with the names of the fields renamed. -/
def Value.renameFields (f : String → String) : List (String × Value) → List (String × Value)
  | [] => []
  | (name, value) :: rest => (f name, value.rename f) :: Value.renameFields f rest

end

/-- Gives a type parameter with its name and every name of its default value renamed. -/
def TypeParameter.rename (f : String → String) (parameter : TypeParameter Argument) :
    TypeParameter Argument :=
  { parameter with name := f parameter.name, default := parameter.default.map (·.rename f) }

/-- Gives a field with its name and every name of its type renamed. -/
def Field.rename (f : String → String) (field : Field TypeTerm) : Field TypeTerm :=
  { field with name := f field.name, type := field.type.rename f }

/-- Gives a monad of a function with the names of its type parameters renamed. -/
def FunctionMonad.rename (f : String → String) : FunctionMonad → FunctionMonad
  | .parameter name => .parameter (f name)
  | .identity => .identity
  | .computation failure requirements => .computation (f failure) (f requirements)

/-- Gives the body of a function with every name that it holds renamed. -/
def Body.rename (f : String → String) (body : Body) : Body :=
  { parameters := body.parameters.map f, term := body.term.rename f }

/-- Gives a morphism of a law with every name that it holds renamed. -/
def Morphism.rename (f : String → String) : Morphism TypeTerm → Morphism TypeTerm
  | .parameter name => .parameter (f name)
  | .identity type => .identity (type.rename f)
  | .compose first second => .compose (first.rename f) (second.rename f)
  | .map domain codomain morphism =>
    .map (domain.rename f) (codomain.rename f) (morphism.rename f)

/-- Gives a law with every name that it holds renamed. -/
def Law.rename (f : String → String) (law : Law TypeTerm) : Law TypeTerm :=
  { law with
    name := f law.name
    typeParameters := law.typeParameters.map f
    parameters := law.parameters.map fun (name, type) ↦ (f name, type.rename f)
    domain := law.domain.rename f
    equivalence := law.equivalence.map (·.rename f)
    left := law.left.rename f
    right := law.right.rename f }

/-- Gives the record of a curried functor with every name that it holds renamed. -/
def Record.rename (f : String → String) (record : Record TypeTerm) : Record TypeTerm :=
  { record with
    name := f record.name
    parameters := record.parameters.map f
    fields := record.fields.map fun (name, documentation, parameter) ↦
      (f name, documentation, f parameter)
    arguments := record.arguments.map (·.rename f) }

/-- Gives a declaration with every name that it holds renamed but those of declarations. -/
def Declaration.rename (f : String → String) :
    Declaration TypeTerm Argument → Declaration TypeTerm Argument
  | .data declaration documentation schema constructor fields =>
    .data declaration documentation schema constructor (fields.map (·.rename f))
  | .refinement declaration documentation schema base condition =>
    .refinement declaration documentation schema (base.rename f) condition
  | .structure declaration documentation constructor typeParameters fields =>
    .structure declaration documentation constructor (typeParameters.map (·.rename f))
      (fields.map (·.rename f))
  | .bundled declaration documentation constructor root typeParameters extended fields =>
    .bundled declaration documentation constructor root (typeParameters.map (·.rename f))
      (extended.map (·.rename f)) (fields.map (·.rename f))
  | .lambda declaration documentation typeParameters object =>
    .lambda declaration documentation (typeParameters.map (·.rename f)) (object.rename f)
  | .curried declaration documentation typeParameters parameter object record =>
    .curried declaration documentation (typeParameters.map (·.rename f)) (f parameter)
      (object.rename f) (record.map (·.rename f))
  | .functorClass declaration documentation constructor axioms functor fields laws =>
    .functorClass declaration documentation constructor axioms (f functor)
      (fields.map (·.rename f)) (laws.map (·.rename f))
  | .alias declaration documentation typeParameters type =>
    .alias declaration documentation (typeParameters.map (·.rename f)) (type.rename f)
  | .function declaration documentation typeParameters bundledParameters monad signature body =>
    .function declaration documentation (typeParameters.map f) (bundledParameters.map f)
      (monad.map (·.rename f)) (signature.rename f) (body.map (·.rename f))
  | .value declaration documentation type contents =>
    .value declaration documentation (type.rename f) (contents.rename f)
  | .instance declaration documentation typeParameters body =>
    .instance declaration documentation (typeParameters.map (·.rename f)) (body.map (·.rename f))
  | .computationConstructor declaration documentation typeParameters monad computation fields =>
    .computationConstructor declaration documentation (typeParameters.map (·.rename f)) (f monad)
      computation (fields.map (·.rename f))

/-- Gives a module with every name that its declarations hold renamed. -/
def Module.rename (f : String → String) (module : Module TypeTerm Argument) :
    Module TypeTerm Argument :=
  { module with declarations := module.declarations.map (·.rename f) }

mutual

/-- Gives the data that a test draws with every name that it holds renamed, the parameter of a table
as the name of a value, with a small first letter, as it may take the name of the type parameter
that it ranges over. -/
def Draw.rename (f : String → String) : Draw → Draw
  | .option element => .option (element.rename f)
  | .tuple first second => .tuple (first.rename f) (second.rename f)
  | .result left right => .result (left.rename f) (right.rename f)
  | .record fields => .record (Draw.renameFields f fields)
  | .table parameter image => .table (f parameter).decapitalize (image.rename f)
  | .computation failure value => .computation (failure.rename f) (value.rename f)
  | .schema declaration => .schema declaration
  | .values => .values
  | .unit => .unit
  | .rational => .rational
  | .count => .count

/-- Gives the data of the fields of a record with every name that they hold renamed. -/
def Draw.renameFields (f : String → String) : List (String × Draw) → List (String × Draw)
  | [] => []
  | (name, draw) :: rest => (f name, draw.rename f) :: Draw.renameFields f rest

end

/-- Gives a variable of a theorem with every name that it holds renamed. -/
def Variable.rename (f : String → String) : Variable → Variable
  | .value name draw => .value (f name) (draw.rename f)
  | .stream name element headed => .stream (f name) (element.rename f) headed
  | .system name declaration field table computation =>
    .system (f name) declaration (f field) (table.rename f) computation

/-- Gives a comparison with the names of the variables that it reads renamed. -/
def Comparison.rename (f : String → String) : Comparison → Comparison
  | .values => .values
  | .prefix stream infinite => .prefix (stream.map f) infinite
  | .computation count stream => .computation (f count) (stream.map f)

/-- Gives a specification with every name that it holds renamed but that of its test. -/
def Specification.rename (f : String → String) (specification : Specification) : Specification :=
  { specification with
    variables := specification.variables.map (·.rename f)
    hypotheses := specification.hypotheses.map fun hypothesis ↦
      { hypothesis with left := hypothesis.left.rename f, right := hypothesis.right.rename f }
    haves := specification.haves.map fun (name, term) ↦ (f name, term.rename f)
    left := specification.left.rename f
    right := specification.right.rename f
    comparison := specification.comparison.rename f }

/-- Gives a law of an instance as a test with every name that it holds renamed. -/
def InstanceLaw.rename (f : String → String) (law : InstanceLaw) : InstanceLaw :=
  { law with
    law := f law.law
    morphisms := law.morphisms.map fun (name, draw) ↦ (f name, draw.rename f)
    value := law.value.rename f }

/-- Gives the value that the kernel of Lean computes with the names of its fields renamed. -/
def Expected.rename (f : String → String) : Expected → Expected
  | .value contents => .value (contents.rename f)
  | .prefix values => .prefix (values.map (·.rename f))
  | .result outcome => .result (outcome.map (·.rename f) (·.rename f))
  | .prefixes results => .prefixes (results.map (·.map (·.rename f) (·.rename f)))
  | .resumptionPrefixes results => .resumptionPrefixes (results.map
      (·.map (·.rename f) fun (outputs, outcome) ↦
        (outputs.map (·.rename f), outcome.map (·.rename f))))

/-- Gives a vector of a primitive with every name that it holds renamed. -/
def Vector.rename (f : String → String) (vector : Vector) : Vector :=
  { vector with term := vector.term.rename f, expected := vector.expected.rename f }

/-- Gives a vector of a function with every name that it holds renamed but that of its test. -/
def FunctionVector.rename (f : String → String) (vector : FunctionVector) : FunctionVector :=
  { vector with term := vector.term.rename f, expected := vector.expected.rename f }

end Translator.Core
