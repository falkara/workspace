/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Core.Semantics.Primitive
public import Translator.Core.Semantics.Type

/-!
# Term

The module defines the meaning of the terms of the core: the contexts of the variables of a term,
the interpretation of the type parameters, of the monad, and of the declarations of the theory that
a term names, and the value of Lean that a term means in a context at a semantic type of
{module}`Translator.Core.Semantics.Type`, built from the meaning of every primitive, and the value
that the body of a function of the theory means at the type of the function.

## Implementation Notes

The meaning is a function of Lean into the values of Lean that the semantic types stand for, rather
than a translation of a term into an expression of Lean or a function into one type of every value,
so a theorem may speak of the meaning of every term, and the meaning of a term is the value itself,
which the definition that a reading reads it from equals by definition.

A term of the core carries no type, as no function names the type of its parameter and no
primitive its type parameters, so a term means a value at a type alone. The meaning checks a term
against a semantic type that it is given, a function against a function type and a primitive
against the type of its result, and infers the type of a term only where a type parameter of a
primitive lies in no type it is given, such as the element of a list whose length a term takes or
the state of an accumulating map, and where a variable or a declaration of the theory is applied.
The meaning is none where a term has no value at the type, and otherwise a value that Lean computes
from the term by definition, so the meaning of a term that a reading gives closes against the
definition it was read from by {tactic}`rfl`.

A structure built at a record means the values of its fields, where the interpretation takes its
declaration as a bundled structure.

A morphism of the category of types stands for the morphism of Lean, which Lean applies by its
function, {name}`CategoryTheory.ConcreteCategory.hom`, and makes of a function by
{name}`TypeCat.ofHom`, as the theory states the structure of a coalgebra as a morphism. A variable
of a morphism stands for its function where a function is expected, as Lean takes a morphism as its
function there, such as the morphism that the map of a sum or of a computation maps by.

A declaration of the theory means what an interpretation gives it: a structure a type of Lean with
its fields, the structure of the values of its fields, and the values of the fields of a structure,
and a function or a value its value with its semantic type at the types that a call takes, the
semantic types of its type parameters and of the carriers of its bundled parameters by their names,
as the term states them, so a function that a term calls at several types means a value at each of
them, and the term alone tells which. A structure that the interpretation leaves out stands for the
empty type, as the meaning of a type is total.

The integer of a rational or an integer literal, the term {name}`Translator.Core.Term.natural`,
means a value as the argument of the literal alone, the one place where the reading builds it, and
nothing elsewhere, as Effect writes it as an integer of arbitrary size that only
{lit}`Rational.fromBigInt` and an integer literal take, while a natural number of the type of the
natural numbers is the term {name}`Translator.Core.Term.number`, which a number of JavaScript
represents.

A primitive means the value of Lean that its meaning gives at the types of the term, and a
proposition that stands for a boolean, whether a natural number is at most another, means the
boolean that decides it, as the reading decides again every proposition that stands for a boolean.
An operation of a monad and a stream in a monad mean their values at the monad that the
interpretation gives, with its instance, and the failure of a computation and its handling mean the
failure with its error and the handling of the failure where the interpretation gives the type of
the errors and the instance of the monads that fail with them, and nothing otherwise, as a monad
need not fail. A computation that an operation of a monad runs after another is a thunk, a function
of the one value of the type of one value, as Lean takes it. A list holds a value by the
equality of Lean of a rational number, a string, a boolean, a character, or a natural number alone,
as Lean synthesizes another equality for every other type.
-/

@[expose] public section

namespace Translator.Core

open CategoryTheory

attribute [local instance high] decidableEqName beqName

/-- A context, the semantic type of every variable by its name, the variable bound last first. -/
abbrev Context := List (String × SemanticType)

/-- Gives the type of the values of the variables of a context, the product of their types in the
order of the context. -/
def Context.Denotation (types : Types) : Context → Type
  | [] => Unit
  | (_, type) :: context => type.Denotation types × Context.Denotation types context

/-- Gives the semantic type of the variable that a context binds last by a name, and its value at
the values of the variables of the context, or none where the context binds no variable by the
name. -/
def Context.lookup? (types : Types) : (context : Context) → String →
    Option ((type : SemanticType) × (context.Denotation types → type.Denotation types))
  | [], _ => none
  | (bound, type) :: context, name =>
    if bound = name then some ⟨type, fun values ↦ values.1⟩
    else (Context.lookup? types context name).map fun found ↦
      ⟨found.1, fun values ↦ found.2 values.2⟩

/-- The interpretation of a structure of the theory by its fields. -/
structure StructureInterpretation (types : Types) (reference : Lean.Name) where
  /-- The fields by their names and semantic types, in the order of their declaration. -/
  fields : Context
  /-- The structure of the values of its fields. -/
  make : fields.Denotation types → types.declared reference
  /-- The values of the fields of a structure. -/
  project : types.declared reference → fields.Denotation types

/-- An interpretation of the type parameters, the monad, and the declarations of the theory that a
term names. -/
structure Interpretation where
  /-- The types of Lean that the names of the semantic types stand for. -/
  types : Types
  /-- The instance of the class of monads on the monad of the computations. -/
  monadInstance : Monad types.monad
  /-- The interpretation of every structure that the interpretation interprets. -/
  structures : List ((reference : Lean.Name) × StructureInterpretation types reference)
  /-- The bundled structures, which a term builds at the record of their fields. -/
  bundles : List Lean.Name
  /-- The semantic type and the value of every function and value that the interpretation
  interprets, at every instantiation that it interprets, the semantic types of the type parameters
  and of the carriers of the function by their names. -/
  globals : List ((Lean.Name × List (String × SemanticType)) ×
    (type : SemanticType) × type.Denotation types)
  /-- The semantic type of the errors of the computations and the instance of the class of monads
  that fail with them on the monad of the computations, where the computations fail. -/
  failure : Option ((error : SemanticType) × MonadExceptOf (error.Denotation types) types.monad) :=
    none

/-- Gives the semantic types that a call of a function of the theory takes, by the names of the
type parameters and of the carriers of the function, or none where a type has no semantic type. -/
def instantiationOf? (instantiation : List (String × TypeTerm)) :
    Option (List (String × SemanticType)) :=
  instantiation.mapM fun (name, type) ↦ return (name, ← type.semantic? {})

/-- Gives the semantic type and the value that an interpretation gives a function of the theory at
the types that a call takes, or none where it gives none. -/
def Interpretation.global? (interpretation : Interpretation) (reference : Lean.Name)
    (instantiation : List (String × TypeTerm)) :
    Option ((type : SemanticType) × type.Denotation interpretation.types) := do
  interpretation.globals.lookup (reference, ← instantiationOf? instantiation)

/-- Gives the interpretation of a structure that an interpretation interprets, or none. -/
def Interpretation.structure? (interpretation : Interpretation) (reference : Lean.Name) :
    Option (StructureInterpretation interpretation.types reference) :=
  interpretation.structures.findSome? fun found ↦
    if h : found.1 = reference then some (h ▸ found.2) else none

/-- Gives the context that a pattern binds a value of a semantic type in after a context, and the
values of its variables at the value and the values of the context, or none where the pattern does
not take the type apart: a name binds the whole value, the one value of the type of one value binds
none, and a pair binds its first component and then its second, where the product names its fields
as the pair does. -/
def Pattern.extend? (types : Types) : Pattern → (type : SemanticType) →
    (context : Context) → Option ((extended : Context) ×
      (type.Denotation types × context.Denotation types → extended.Denotation types))
  | .name bound, type, context => some ⟨(bound, type) :: context, fun values ↦ values⟩
  | .unit, .unit, context => some ⟨context, fun values ↦ values.2⟩
  | .pair fields first second, .product typeFields firstType secondType, context => do
    unless fields = typeFields do none
    let ⟨inner, bindFirst⟩ ← Pattern.extend? types first firstType context
    let ⟨outer, bindSecond⟩ ← Pattern.extend? types second secondType inner
    return ⟨outer, fun values ↦ bindSecond (values.1.2, bindFirst (values.1.1, values.2))⟩
  | _, _, _ => none

variable (interpretation : Interpretation)

mutual

/-- Gives the semantic type of a term in a context where the term determines it, or none: the type
of a variable, a literal, a pair, a field, a structure, the result of an application of a function
or a morphism, of a binding, of a function whose binder names its type and of the morphism it gives,
of a declaration of the theory on its arguments, and of a primitive whose type parameters its
arguments determine. -/
def Term.type? (context : Context) : Term → Option SemanticType
  | .bound name => (context.lookup? interpretation.types name).map (·.1)
  | .number _ => some .natural
  | .character _ => some .character
  | .text _ => some .string
  | .unit => some .unit
  | .element tuple 0 => do
    let .product none first _ ← Term.type? context tuple | none
    return first
  | .element tuple 1 => do
    let .product none _ second ← Term.type? context tuple | none
    return second
  | .field value name => do
    match ← Term.type? context value with
    | .declared reference =>
      return (← (← interpretation.structure? reference).fields.lookup? interpretation.types name).1
    | whole => return (← whole.field? interpretation.types name).1
  | .pair fields first second => do
    return .product fields (← Term.type? context first) (← Term.type? context second)
  | .apply function _ | .applyMorphism function _ => do
    match ← Term.type? context function with
    | .function _ codomain | .morphism _ codomain => some codomain
    | _ => none
  | .call function arguments => do
    Term.argumentsType? context (← Term.type? context function) arguments
  | .lambda binder body _ => do
    -- The pattern of the one value of the type of one value tells its domain without a type.
    let domain ← match binder.pattern, binder.type with
      | .unit, none => some .unit
      | _, type => do (← type).semantic? {}
    let ⟨extended, _⟩ ← binder.pattern.extend? interpretation.types domain context
    return .function domain (← Term.type? extended body)
  | .morphism function => do
    let .function domain codomain ← Term.type? context function | none
    return .morphism domain codomain
  | .bind name value body => do
    Term.type? ((name, ← Term.type? context value) :: context) body
  | .construct reference none _ => some (.declared reference)
  | .global reference instantiation arguments => do
    Term.argumentsType? context (← interpretation.global? reference instantiation).1 arguments
  | .primitive .rationalLiteral _ | .primitive .rationalFraction _
  | .primitive .rationalNegate _ | .primitive .rationalAdd _
  | .primitive .rationalSubtract _ | .primitive .rationalMultiply _
  | .primitive .rationalQuotient _ | .primitive .rationalMinimum _
  | .primitive .rationalMaximum _ | .primitive .rationalPower _
  | .primitive .rationalNthRoot _ => some .rational
  | .primitive .rationalDivide _ => some (.option .rational)
  | .primitive .integerLiteral _ | .primitive .integerOfNatural _ | .primitive .integerNegate _
  | .primitive .integerAdd _ | .primitive .integerSubtract _ | .primitive .integerMultiply _
  | .primitive .integerFloorDivide _ | .primitive .integerModulo _ | .primitive .integerShiftLeft _
  | .primitive .rationalFloor _ | .primitive .rationalCeil _ => some .integer
  | .primitive .naturalAdd _ | .primitive .naturalSubtract _
  | .primitive .naturalMultiply _ | .primitive .integerSize _
  | .primitive .integerToNatural _ => some .natural
  | .primitive .rationalLogarithm _ => some .integer
  | .primitive .integerNthRoot _ => some .integer
  | .primitive .optionBind [_, function] => do
    let .function _ codomain ← Term.type? context function | none
    return codomain
  | .primitive .naturalIterate [_, _, initial] => Term.type? context initial
  | .primitive .rationalOfInteger _ => some .rational
  | .primitive .orderingLess _ | .primitive .orderingEqual _ | .primitive .orderingGreater _
  | .primitive .rationalCompare _ => some .ordering
  | .primitive .integerLessThan _ | .primitive .integerLessEqual _
  | .primitive .integerEquals _ => some .boolean
  | .primitive .booleanTrue _ | .primitive .booleanFalse _ | .primitive .booleanAnd _
  | .primitive .booleanNot _ | .primitive .naturalLessEqual _ | .primitive .characterEquals _
  | .primitive .characterNotEquals _ | .primitive .arrayEvery _ | .primitive .arrayContains _
  | .primitive .optionAny _ | .primitive .rationalLessThan _ | .primitive .rationalLessEqual _
  | .primitive .rationalEquals _ | .primitive .booleanOr _ | .primitive .booleanImplies _
  | .primitive .booleanExclusiveOr _ | .primitive .booleanEquivalent _
  | .primitive .booleanDifference _ => some .boolean
  | .primitive .booleanCond [_, whenTrue, _] => Term.type? context whenTrue
  | .primitive .orderingCases [_, less, _, _] => Term.type? context less
  | .primitive .stringCharacters _ => some (.array .character)
  | .primitive .stringOfCharacters _ => some .string
  | .primitive .characterToUpper _ => some .character
  | .primitive .arrayLength _ => some .natural
  | .primitive .optionSome [value] => return .option (← Term.type? context value)
  | .primitive .optionGetD [option, _] => do
    let .option item ← Term.type? context option | none
    return item
  | .primitive .optionMap [function, _] => do
    let .function _ codomain ← Term.type? context function | none
    return .option codomain
  | .primitive .optionMap₂ [function, _, _] => do
    let .function _ (.function _ codomain) ← Term.type? context function | none
    return .option codomain
  | .primitive .sumGetRight [sum] => do
    let .sum _ right ← Term.type? context sum | none
    return .option right
  | .primitive .sumMap [function, sum] => do
    let .function _ codomain ← Term.type? context function | none
    let .sum left _ ← Term.type? context sum | none
    return .sum left codomain
  | .primitive .arrayHead [list] | .primitive .arrayLast [list] => do
    let .array item ← Term.type? context list | none
    return .option item
  | .primitive .arrayTakeWhile [_, list] => Term.type? context list
  | .primitive .arrayMap [function, _] => do
    let .function _ codomain ← Term.type? context function | none
    return .array codomain
  | .primitive .streamCons [head, _] | .primitive .streamConst [head] =>
    return .stream (← Term.type? context head)
  | .primitive .sequenceCons [head, _] => return .sequence (← Term.type? context head)
  | .primitive .streamTail [stream] => Term.type? context stream
  | .primitive .streamZip [first, second] => do
    let .stream firstType ← Term.type? context first | none
    let .stream secondType ← Term.type? context second | none
    return .stream (.product none firstType secondType)
  | .primitive .streamScan [_, state, _] => return .stream (← Term.type? context state)
  | .primitive .monadicStreamScan [_, state, _] =>
    return .monadicStream (← Term.type? context state)
  | _ => none

/-- Gives the semantic type of the result of a function of a semantic type applied to arguments,
one after another, or none where it takes fewer. -/
def Term.argumentsType? (context : Context) : SemanticType → List Term → Option SemanticType
  | type, [] => some type
  | .function _ codomain, _ :: rest => Term.argumentsType? context codomain rest
  | _, _ => none

end

-- The meaning of every former of a term, by cases, as long as the formers are many.
set_option linter.longDeclaration false in
mutual

/-- Gives the value that a term means at a semantic type, at the values of the variables of a
context, or none where the term has no value at the type: a variable its value, a literal itself,
an element of a pair and a field their projections, a pair, an application of a function or of a
morphism, a function of its argument by the pattern of its binder and the morphism it gives, a
binding the body at the value, a structure of the theory the structure of the values of its fields,
and a bundled structure the record of them, a declaration of the theory its value applied to its
arguments, and a primitive its meaning at the types of the term applied to its arguments. -/
def Term.denote (context : Context) : Term → (type : SemanticType) →
    Option (context.Denotation interpretation.types → type.Denotation interpretation.types)
  | .bound name, type => do
    let ⟨found, value⟩ ← context.lookup? interpretation.types name
    if h : found = type then some (h ▸ value)
    -- A morphism stands for its function where a function is expected.
    else match found, value with
      | .morphism domain codomain, value =>
        if h : SemanticType.function domain codomain = type then
          some (h ▸ fun values argument ↦ ConcreteCategory.hom (value values) argument)
        else none
      | _, _ => none
  | .number value, .natural => some fun _ ↦ value
  | .character value, .character => some fun _ ↦ value
  | .text value, .string => some fun _ ↦ value
  | .unit, .unit => some fun _ ↦ ()
  | .array elements, .array item => Term.denoteElements context elements item
  | .element tuple 0, type => do
    let .product none _ second ← Term.type? interpretation context tuple | none
    let value ← Term.denote context tuple (.product none type second)
    return fun values ↦ (value values).1
  | .element tuple 1, type => do
    let .product none first _ ← Term.type? interpretation context tuple | none
    let value ← Term.denote context tuple (.product none first type)
    return fun values ↦ (value values).2
  | .field value name, type => do
    match ← Term.type? interpretation context value with
    | .declared reference =>
      let interpreted ← interpretation.structure? reference
      let ⟨found, project⟩ ← interpreted.fields.lookup? interpretation.types name
      let whole ← Term.denote context value (.declared reference)
      if h : found = type then some fun values ↦ h ▸ project (interpreted.project (whole values))
      else none
    | wholeType =>
      let ⟨found, project⟩ ← wholeType.field? interpretation.types name
      let whole ← Term.denote context value wholeType
      if h : found = type then some fun values ↦ h ▸ project (whole values) else none
  | .pair fields first second, .product typeFields firstType secondType => do
    unless fields = typeFields do none
    let firstValue ← Term.denote context first firstType
    let secondValue ← Term.denote context second secondType
    return fun values ↦ (firstValue values, secondValue values)
  | .apply function argument, type => do
    match ← Term.type? interpretation context function with
    | .function domain _ =>
      let functionValue ← Term.denote context function (.function domain type)
      let argumentValue ← Term.denote context argument domain
      return fun values ↦ functionValue values (argumentValue values)
    | .morphism domain _ =>
      let morphismValue ← Term.denote context function (.morphism domain type)
      let argumentValue ← Term.denote context argument domain
      return fun values ↦ ConcreteCategory.hom (morphismValue values) (argumentValue values)
    | _ => none
  | .applyMorphism arrow argument, type => do
    let .morphism domain _ ← Term.type? interpretation context arrow | none
    let morphismValue ← Term.denote context arrow (.morphism domain type)
    let argumentValue ← Term.denote context argument domain
    return fun values ↦ ConcreteCategory.hom (morphismValue values) (argumentValue values)
  | .call function arguments, type => do
    let functionType ← Term.type? interpretation context function
    let functionValue ← Term.denote context function functionType
    Term.denoteArguments context arguments functionType type functionValue
  | .lambda binder body _, .function domain codomain => do
    unless binder.type.all (·.semantic? {} == some domain) do none
    let ⟨extended, binding⟩ ← binder.pattern.extend? interpretation.types domain context
    let bodyValue ← Term.denote extended body codomain
    return fun values argument ↦ bodyValue (binding (argument, values))
  | .morphism function, .morphism domain codomain => do
    let functionValue ← Term.denote context function (.function domain codomain)
    return fun values ↦ TypeCat.ofHom (functionValue values)
  | .bind name value body, type => do
    let valueType ← Term.type? interpretation context value
    let valueValue ← Term.denote context value valueType
    let bodyValue ← Term.denote ((name, valueType) :: context) body type
    return fun values ↦ bodyValue (valueValue values, values)
  | .construct reference none fields, .declared expected => do
    unless reference = expected do none
    let interpreted ← interpretation.structure? expected
    let fieldValues ← Term.denoteFields context fields interpreted.fields
    return fun values ↦ interpreted.make (fieldValues values)
  | .construct reference _ fields, .recordCons name type rest => do
    unless interpretation.bundles.any fun bundle ↦ decide (bundle = reference) do none
    Term.denoteRecord context fields (.recordCons name type rest)
  | .global reference instantiation arguments, type => do
    let ⟨globalType, value⟩ ← interpretation.global? reference instantiation
    Term.denoteArguments context arguments globalType type fun _ ↦ value
  -- The integer of a rational literal means its value as the argument of the literal alone.
  | .primitive .rationalLiteral [.natural value], .rational =>
    some fun _ ↦ (Primitive.denote.{0} .rationalLiteral).down value
  -- The integers of a fraction mean its value as the arguments of the fraction alone, and a
  -- fraction means a value only where its denominator is positive.
  | .primitive .rationalFraction [.natural numerator, .natural (denominator + 1)], .rational =>
    some fun _ ↦ (Primitive.denote.{0} .rationalFraction).down numerator (denominator + 1)
  | .primitive .rationalNegate [rational], .rational => do
    let rationalValue ← Term.denote context rational .rational
    return fun values ↦ (Primitive.denote.{0} .rationalNegate).down (rationalValue values)
  | .primitive .rationalAdd [left, right], .rational => do
    let leftValue ← Term.denote context left .rational
    let rightValue ← Term.denote context right .rational
    return fun values ↦
      (Primitive.denote.{0} .rationalAdd).down (leftValue values) (rightValue values)
  | .primitive .rationalSubtract [left, right], .rational => do
    let leftValue ← Term.denote context left .rational
    let rightValue ← Term.denote context right .rational
    return fun values ↦
      (Primitive.denote.{0} .rationalSubtract).down (leftValue values) (rightValue values)
  | .primitive .rationalMultiply [left, right], .rational => do
    let leftValue ← Term.denote context left .rational
    let rightValue ← Term.denote context right .rational
    return fun values ↦
      (Primitive.denote.{0} .rationalMultiply).down (leftValue values) (rightValue values)
  | .primitive .rationalDivide [left, right], .option .rational => do
    let leftValue ← Term.denote context left .rational
    let rightValue ← Term.denote context right .rational
    return fun values ↦
      (Primitive.denote.{0} .rationalDivide).down (leftValue values) (rightValue values)
  | .primitive .rationalQuotient [left, right], .rational => do
    let leftValue ← Term.denote context left .rational
    let rightValue ← Term.denote context right .rational
    return fun values ↦
      (Primitive.denote.{0} .rationalQuotient).down (leftValue values) (rightValue values)
  | .primitive .rationalPower [base, exponent], .rational => do
    let baseValue ← Term.denote context base .rational
    let exponentValue ← Term.denote context exponent .integer
    return fun values ↦
      (Primitive.denote.{0} .rationalPower).down (baseValue values) (exponentValue values)
  | .primitive .rationalMinimum [left, right], .rational => do
    let leftValue ← Term.denote context left .rational
    let rightValue ← Term.denote context right .rational
    return fun values ↦
      (Primitive.denote.{0} .rationalMinimum).down (leftValue values) (rightValue values)
  | .primitive .rationalMaximum [left, right], .rational => do
    let leftValue ← Term.denote context left .rational
    let rightValue ← Term.denote context right .rational
    return fun values ↦
      (Primitive.denote.{0} .rationalMaximum).down (leftValue values) (rightValue values)
  | .primitive .optionSome [value], .option item => do
    let valueValue ← Term.denote context value item
    return fun values ↦ Primitive.denote.{0} .optionSome _ (valueValue values)
  | .primitive .optionNone [], .option item => some fun _ ↦
    Primitive.denote.{0} .optionNone (item.Denotation interpretation.types)
  | .primitive .optionMap [function, option], .option codomain => do
    let .option domain ← Term.type? interpretation context option | none
    let functionValue ← Term.denote context function (.function domain codomain)
    let optionValue ← Term.denote context option (.option domain)
    return fun values ↦
      Primitive.denote.{0} .optionMap _ _ (functionValue values) (optionValue values)
  | .primitive .optionMap₂ [function, first, second], .option codomain => do
    let .option firstType ← Term.type? interpretation context first | none
    let .option secondType ← Term.type? interpretation context second | none
    let functionValue ←
      Term.denote context function (.function firstType (.function secondType codomain))
    let firstValue ← Term.denote context first (.option firstType)
    let secondValue ← Term.denote context second (.option secondType)
    return fun values ↦ Primitive.denote.{0} .optionMap₂ _ _ _ (functionValue values)
      (firstValue values) (secondValue values)
  | .primitive .optionGetD [option, default], type => do
    let optionValue ← Term.denote context option (.option type)
    let defaultValue ← Term.denote context default type
    return fun values ↦
      Primitive.denote.{0} .optionGetD _ (optionValue values) (defaultValue values)
  | .primitive .optionAny [predicate, option], .boolean => do
    let .option item ← Term.type? interpretation context option | none
    let predicateValue ← Term.denote context predicate (.function item .boolean)
    let optionValue ← Term.denote context option (.option item)
    return fun values ↦
      Primitive.denote.{0} .optionAny _ (predicateValue values) (optionValue values)
  | .primitive .sumLeft [value], .sum left right => do
    let valueValue ← Term.denote context value left
    return fun values ↦ Primitive.denote.{0} .sumLeft _ (right.Denotation interpretation.types)
      (valueValue values)
  | .primitive .sumRight [value], .sum left right => do
    let valueValue ← Term.denote context value right
    return fun values ↦ Primitive.denote.{0} .sumRight (left.Denotation interpretation.types) _
      (valueValue values)
  | .primitive .sumGetRight [sum], .option right => do
    let .sum left _ ← Term.type? interpretation context sum | none
    let sumValue ← Term.denote context sum (.sum left right)
    return fun values ↦ Primitive.denote.{0} .sumGetRight _ _ (sumValue values)
  | .primitive .sumMap [function, sum], .sum left codomain => do
    let .sum _ domain ← Term.type? interpretation context sum | none
    let functionValue ← Term.denote context function (.function domain codomain)
    let sumValue ← Term.denote context sum (.sum left domain)
    return fun values ↦
      Primitive.denote.{0} .sumMap _ _ _ (functionValue values) (sumValue values)
  | .primitive .booleanTrue [], .boolean => some fun _ ↦ (Primitive.denote.{0} .booleanTrue).down
  | .primitive .booleanFalse [], .boolean => some fun _ ↦ (Primitive.denote.{0} .booleanFalse).down
  | .primitive .booleanAnd [left, right], .boolean => do
    let leftValue ← Term.denote context left .boolean
    let rightValue ← Term.denote context right .boolean
    return fun values ↦
      (Primitive.denote.{0} .booleanAnd).down (leftValue values) (rightValue values)
  | .primitive .booleanNot [boolean], .boolean => do
    let booleanValue ← Term.denote context boolean .boolean
    return fun values ↦ (Primitive.denote.{0} .booleanNot).down (booleanValue values)
  | .primitive .booleanOr [left, right], .boolean => do
    let leftValue ← Term.denote context left .boolean
    let rightValue ← Term.denote context right .boolean
    return fun values ↦
      (Primitive.denote.{0} .booleanOr).down (leftValue values) (rightValue values)
  | .primitive .booleanImplies [left, right], .boolean => do
    let leftValue ← Term.denote context left .boolean
    let rightValue ← Term.denote context right .boolean
    return fun values ↦
      (Primitive.denote.{0} .booleanImplies).down (leftValue values) (rightValue values)
  | .primitive .booleanExclusiveOr [left, right], .boolean => do
    let leftValue ← Term.denote context left .boolean
    let rightValue ← Term.denote context right .boolean
    return fun values ↦
      (Primitive.denote.{0} .booleanExclusiveOr).down (leftValue values) (rightValue values)
  | .primitive .booleanEquivalent [left, right], .boolean => do
    let leftValue ← Term.denote context left .boolean
    let rightValue ← Term.denote context right .boolean
    return fun values ↦
      (Primitive.denote.{0} .booleanEquivalent).down (leftValue values) (rightValue values)
  | .primitive .booleanDifference [left, right], .boolean => do
    let leftValue ← Term.denote context left .boolean
    let rightValue ← Term.denote context right .boolean
    return fun values ↦
      (Primitive.denote.{0} .booleanDifference).down (leftValue values) (rightValue values)
  | .primitive .rationalLessThan [left, right], .boolean => do
    let leftValue ← Term.denote context left .rational
    let rightValue ← Term.denote context right .rational
    return fun values ↦ @decide
      ((Primitive.denote.{0} .rationalLessThan).down (leftValue values) (rightValue values))
      (Rat.instDecidableLt (leftValue values) (rightValue values))
  | .primitive .rationalLessEqual [left, right], .boolean => do
    let leftValue ← Term.denote context left .rational
    let rightValue ← Term.denote context right .rational
    return fun values ↦ @decide
      ((Primitive.denote.{0} .rationalLessEqual).down (leftValue values) (rightValue values))
      (Rat.instDecidableLe (leftValue values) (rightValue values))
  | .primitive .rationalEquals [left, right], .boolean => do
    let leftValue ← Term.denote context left .rational
    let rightValue ← Term.denote context right .rational
    return fun values ↦ @decide
      ((Primitive.denote.{0} .rationalEquals).down (leftValue values) (rightValue values))
      (instDecidableEqRat (leftValue values) (rightValue values))
  | .primitive .booleanCond [condition, whenTrue, whenFalse], type => do
    let conditionValue ← Term.denote context condition .boolean
    let whenTrueValue ← Term.denote context whenTrue type
    let whenFalseValue ← Term.denote context whenFalse type
    return fun values ↦ Primitive.denote.{0} .booleanCond _ (conditionValue values)
      (whenTrueValue values) (whenFalseValue values)
  | .primitive .naturalLessEqual [left, right], .boolean => do
    let leftValue ← Term.denote context left .natural
    let rightValue ← Term.denote context right .natural
    return fun values ↦ @decide
      ((Primitive.denote.{0} .naturalLessEqual).down (leftValue values) (rightValue values))
      (Nat.decLe (leftValue values) (rightValue values))
  -- The natural number of an integer literal means its value as the argument of the literal alone.
  | .primitive .integerLiteral [.natural value], .integer =>
    some fun _ ↦ (Primitive.denote.{0} .integerLiteral).down value
  | .primitive .integerOfNatural [count], .integer => do
    let naturalValue ← Term.denote context count .natural
    return fun values ↦ (Primitive.denote.{0} .integerOfNatural).down (naturalValue values)
  | .primitive .integerNegate [integer], .integer => do
    let integerValue ← Term.denote context integer .integer
    return fun values ↦ (Primitive.denote.{0} .integerNegate).down (integerValue values)
  | .primitive .integerAdd [left, right], .integer => do
    let leftValue ← Term.denote context left .integer
    let rightValue ← Term.denote context right .integer
    return fun values ↦
      (Primitive.denote.{0} .integerAdd).down (leftValue values) (rightValue values)
  | .primitive .integerSubtract [left, right], .integer => do
    let leftValue ← Term.denote context left .integer
    let rightValue ← Term.denote context right .integer
    return fun values ↦
      (Primitive.denote.{0} .integerSubtract).down (leftValue values) (rightValue values)
  | .primitive .integerMultiply [left, right], .integer => do
    let leftValue ← Term.denote context left .integer
    let rightValue ← Term.denote context right .integer
    return fun values ↦
      (Primitive.denote.{0} .integerMultiply).down (leftValue values) (rightValue values)
  | .primitive .integerFloorDivide [left, right], .integer => do
    let leftValue ← Term.denote context left .integer
    let rightValue ← Term.denote context right .integer
    return fun values ↦
      (Primitive.denote.{0} .integerFloorDivide).down (leftValue values) (rightValue values)
  | .primitive .integerModulo [left, right], .integer => do
    let leftValue ← Term.denote context left .integer
    let rightValue ← Term.denote context right .integer
    return fun values ↦
      (Primitive.denote.{0} .integerModulo).down (leftValue values) (rightValue values)
  | .primitive .integerShiftLeft [integer, count], .integer => do
    let integerValue ← Term.denote context integer .integer
    let naturalValue ← Term.denote context count .natural
    return fun values ↦
      (Primitive.denote.{0} .integerShiftLeft).down (integerValue values) (naturalValue values)
  | .primitive .integerLessThan [left, right], .boolean => do
    let leftValue ← Term.denote context left .integer
    let rightValue ← Term.denote context right .integer
    return fun values ↦ @decide
      ((Primitive.denote.{0} .integerLessThan).down (leftValue values) (rightValue values))
      (Int.decLt (leftValue values) (rightValue values))
  | .primitive .integerLessEqual [left, right], .boolean => do
    let leftValue ← Term.denote context left .integer
    let rightValue ← Term.denote context right .integer
    return fun values ↦ @decide
      ((Primitive.denote.{0} .integerLessEqual).down (leftValue values) (rightValue values))
      (Int.decLe (leftValue values) (rightValue values))
  | .primitive .integerEquals [left, right], .boolean => do
    let leftValue ← Term.denote context left .integer
    let rightValue ← Term.denote context right .integer
    return fun values ↦ @decide
      ((Primitive.denote.{0} .integerEquals).down (leftValue values) (rightValue values))
      (Int.decEq (leftValue values) (rightValue values))
  | .primitive .naturalAdd [left, right], .natural => do
    let leftValue ← Term.denote context left .natural
    let rightValue ← Term.denote context right .natural
    return fun values ↦
      (Primitive.denote.{0} .naturalAdd).down (leftValue values) (rightValue values)
  | .primitive .naturalSubtract [left, right], .natural => do
    let leftValue ← Term.denote context left .natural
    let rightValue ← Term.denote context right .natural
    return fun values ↦
      (Primitive.denote.{0} .naturalSubtract).down (leftValue values) (rightValue values)
  | .primitive .naturalMultiply [left, right], .natural => do
    let leftValue ← Term.denote context left .natural
    let rightValue ← Term.denote context right .natural
    return fun values ↦
      (Primitive.denote.{0} .naturalMultiply).down (leftValue values) (rightValue values)
  | .primitive .rationalOfInteger [integer], .rational => do
    let integerValue ← Term.denote context integer .integer
    return fun values ↦ (Primitive.denote.{0} .rationalOfInteger).down (integerValue values)
  | .primitive .rationalFloor [rational], .integer => do
    let rationalValue ← Term.denote context rational .rational
    return fun values ↦ (Primitive.denote.{0} .rationalFloor).down (rationalValue values)
  | .primitive .rationalCeil [rational], .integer => do
    let rationalValue ← Term.denote context rational .rational
    return fun values ↦ (Primitive.denote.{0} .rationalCeil).down (rationalValue values)
  | .primitive .integerSize [integer], .natural => do
    let integerValue ← Term.denote context integer .integer
    return fun values ↦ (Primitive.denote.{0} .integerSize).down (integerValue values)
  | .primitive .integerToNatural [integer], .natural => do
    let integerValue ← Term.denote context integer .integer
    return fun values ↦ (Primitive.denote.{0} .integerToNatural).down (integerValue values)
  | .primitive .rationalNthRoot [degree, places, rational], .rational => do
    let degreeValue ← Term.denote context degree .integer
    let placesValue ← Term.denote context places .integer
    let rationalValue ← Term.denote context rational .rational
    return fun values ↦
      (Primitive.denote.{0} .rationalNthRoot).down (degreeValue values) (placesValue values)
        (rationalValue values)
  | .primitive .rationalLogarithm [base, rational], .integer => do
    let baseValue ← Term.denote context base .natural
    let rationalValue ← Term.denote context rational .rational
    return fun values ↦
      (Primitive.denote.{0} .rationalLogarithm).down (baseValue values) (rationalValue values)
  | .primitive .integerNthRoot [degree, integer], .integer => do
    let degreeValue ← Term.denote context degree .natural
    let integerValue ← Term.denote context integer .integer
    return fun values ↦
      (Primitive.denote.{0} .integerNthRoot).down (degreeValue values) (integerValue values)
  | .primitive .optionBind [option, function], .option codomain => do
    let .option domain ← Term.type? interpretation context option | none
    let optionValue ← Term.denote context option (.option domain)
    let functionValue ← Term.denote context function (.function domain (.option codomain))
    return fun values ↦
      Primitive.denote.{0} .optionBind _ _ (optionValue values) (functionValue values)
  | .primitive .naturalIterate [function, count, initial], type => do
    let functionValue ← Term.denote context function (.function type type)
    let countValue ← Term.denote context count .natural
    let initialValue ← Term.denote context initial type
    return fun values ↦ Primitive.denote.{0} .naturalIterate _ (functionValue values)
      (countValue values) (initialValue values)
  | .primitive .orderingLess [], .ordering =>
    some fun _ ↦ (Primitive.denote.{0} .orderingLess).down
  | .primitive .orderingEqual [], .ordering =>
    some fun _ ↦ (Primitive.denote.{0} .orderingEqual).down
  | .primitive .orderingGreater [], .ordering =>
    some fun _ ↦ (Primitive.denote.{0} .orderingGreater).down
  | .primitive .rationalCompare [left, right], .ordering => do
    let leftValue ← Term.denote context left .rational
    let rightValue ← Term.denote context right .rational
    return fun values ↦
      (Primitive.denote.{0} .rationalCompare).down (leftValue values) (rightValue values)
  | .primitive .orderingCases [ordering, less, equal, greater], type => do
    let orderingValue ← Term.denote context ordering .ordering
    let lessValue ← Term.denote context less type
    let equalValue ← Term.denote context equal type
    let greaterValue ← Term.denote context greater type
    return fun values ↦ Primitive.denote.{0} .orderingCases _ (orderingValue values)
      (lessValue values) (equalValue values) (greaterValue values)
  | .primitive .stringCharacters [string], .array .character => do
    let stringValue ← Term.denote context string .string
    return fun values ↦ (Primitive.denote.{0} .stringCharacters).down (stringValue values)
  | .primitive .stringOfCharacters [characters], .string => do
    let charactersValue ← Term.denote context characters (.array .character)
    return fun values ↦ (Primitive.denote.{0} .stringOfCharacters).down (charactersValue values)
  | .primitive .characterToUpper [letter], .character => do
    let letterValue ← Term.denote context letter .character
    return fun values ↦ (Primitive.denote.{0} .characterToUpper).down (letterValue values)
  | .primitive .characterEquals [left, right], .boolean => do
    let leftValue ← Term.denote context left .character
    let rightValue ← Term.denote context right .character
    return fun values ↦
      (Primitive.denote.{0} .characterEquals).down (leftValue values) (rightValue values)
  | .primitive .characterNotEquals [left, right], .boolean => do
    let leftValue ← Term.denote context left .character
    let rightValue ← Term.denote context right .character
    return fun values ↦
      (Primitive.denote.{0} .characterNotEquals).down (leftValue values) (rightValue values)
  | .primitive .arrayLength [list], .natural => do
    let .array item ← Term.type? interpretation context list | none
    let listValue ← Term.denote context list (.array item)
    return fun values ↦ Primitive.denote.{0} .arrayLength _ (listValue values)
  | .primitive .arrayEvery [list, predicate], .boolean => do
    let .array item ← Term.type? interpretation context list | none
    let listValue ← Term.denote context list (.array item)
    let predicateValue ← Term.denote context predicate (.function item .boolean)
    return fun values ↦
      Primitive.denote.{0} .arrayEvery _ (listValue values) (predicateValue values)
  | .primitive .arrayContains [list, value], .boolean => do
    let .array item ← Term.type? interpretation context list | none
    let equality ← item.equality? interpretation.types
    let listValue ← Term.denote context list (.array item)
    let valueValue ← Term.denote context value item
    return fun values ↦ letI := equality
      Primitive.denote.{0} .arrayContains (item.Denotation interpretation.types)
        (listValue values) (valueValue values)
  | .primitive .arrayHead [list], .option item => do
    let listValue ← Term.denote context list (.array item)
    return fun values ↦ Primitive.denote.{0} .arrayHead _ (listValue values)
  | .primitive .arrayLast [list], .option item => do
    let listValue ← Term.denote context list (.array item)
    return fun values ↦ Primitive.denote.{0} .arrayLast _ (listValue values)
  | .primitive .arrayTakeWhile [predicate, list], .array item => do
    let predicateValue ← Term.denote context predicate (.function item .boolean)
    let listValue ← Term.denote context list (.array item)
    return fun values ↦
      Primitive.denote.{0} .arrayTakeWhile _ (predicateValue values) (listValue values)
  | .primitive .arrayMap [function, list], .array codomain => do
    let .array domain ← Term.type? interpretation context list | none
    let functionValue ← Term.denote context function (.function domain codomain)
    let listValue ← Term.denote context list (.array domain)
    return fun values ↦
      Primitive.denote.{0} .arrayMap _ _ (functionValue values) (listValue values)
  | .primitive .streamMap [function, stream], .stream codomain => do
    let .stream domain ← Term.type? interpretation context stream | none
    let functionValue ← Term.denote context function (.function domain codomain)
    let streamValue ← Term.denote context stream (.stream domain)
    return fun values ↦
      Primitive.denote.{0} .streamMap _ _ (functionValue values) (streamValue values)
  | .primitive .sequenceMap [function, sequence], .sequence codomain => do
    let .sequence domain ← Term.type? interpretation context sequence | none
    let functionValue ← Term.denote context function (.function domain codomain)
    let sequenceValue ← Term.denote context sequence (.sequence domain)
    return fun values ↦
      Primitive.denote.{0} .sequenceMap _ _ (functionValue values) (sequenceValue values)
  | .primitive .streamZip [first, second], .stream (.product none firstType secondType) => do
    let firstValue ← Term.denote context first (.stream firstType)
    let secondValue ← Term.denote context second (.stream secondType)
    return fun values ↦
      Primitive.denote.{0} .streamZip _ _ _ Prod.mk (firstValue values) (secondValue values)
  | .primitive .streamCons [head, tail], .stream item => do
    let headValue ← Term.denote context head item
    let tailValue ← Term.denote context tail (.stream item)
    return fun values ↦ Primitive.denote.{0} .streamCons _ (headValue values) (tailValue values)
  | .primitive .streamTail [stream], .stream item => do
    let streamValue ← Term.denote context stream (.stream item)
    return fun values ↦ Primitive.denote.{0} .streamTail _ (streamValue values)
  | .primitive .streamConst [value], .stream item => do
    let valueValue ← Term.denote context value item
    return fun values ↦ Primitive.denote.{0} .streamConst _ (valueValue values)
  | .primitive .sequenceNil [], .sequence item =>
    return fun _ ↦ Primitive.denote.{0} .sequenceNil (item.Denotation interpretation.types)
  | .primitive .sequenceCons [head, tail], .sequence item => do
    let headValue ← Term.denote context head item
    let tailValue ← Term.denote context tail (.sequence item)
    return fun values ↦
      Primitive.denote.{0} .sequenceCons _ (headValue values) (tailValue values)
  | .primitive .resumptionOutputs [resumption], .sequence item => do
    let .resumption _ result ← Term.type? interpretation context resumption | none
    let resumptionValue ← Term.denote context resumption (.resumption item result)
    return fun values ↦ Primitive.denote.{0} .resumptionOutputs _ _ (resumptionValue values)
  | .primitive .streamMapAccum [step, state, inputs], .stream output => do
    let stateType ← Term.type? interpretation context state
    let .stream input ← Term.type? interpretation context inputs | none
    let stepValue ← Term.denote context step
      (.function stateType (.function input (.product none output stateType)))
    let stateValue ← Term.denote context state stateType
    let inputsValue ← Term.denote context inputs (.stream input)
    return fun values ↦ Primitive.denote.{0} .streamMapAccum _ _ _ (stepValue values)
      (stateValue values) (inputsValue values)
  | .primitive .streamScan [step, state, inputs], .stream stateType => do
    let .stream input ← Term.type? interpretation context inputs | none
    let stepValue ← Term.denote context step (.function stateType (.function input stateType))
    let stateValue ← Term.denote context state stateType
    let inputsValue ← Term.denote context inputs (.stream input)
    return fun values ↦ Primitive.denote.{0} .streamScan _ _ (stepValue values)
      (stateValue values) (inputsValue values)
  | .primitive .streamUnfold [step, state], .stream output => do
    let stateType ← Term.type? interpretation context state
    let stepValue ← Term.denote context step (.function stateType (.product none output stateType))
    let stateValue ← Term.denote context state stateType
    return fun values ↦
      Primitive.denote.{0} .streamUnfold _ _ (stepValue values) (stateValue values)
  | .primitive .sequenceUnfold [step, state], .sequence output => do
    let stateType ← Term.type? interpretation context state
    let stepValue ← Term.denote context step
      (.function stateType (.option (.product none output stateType)))
    let stateValue ← Term.denote context state stateType
    return fun values ↦
      Primitive.denote.{0} .sequenceUnfold _ _ (stepValue values) (stateValue values)
  | .primitive .resumptionUnfold [step, state], .resumption output result => do
    let stateType ← Term.type? interpretation context state
    let stepValue ← Term.denote context step
      (.function stateType (.sum result (.product none output stateType)))
    let stateValue ← Term.denote context state stateType
    return fun values ↦
      Primitive.denote.{0} .resumptionUnfold _ _ _ (stepValue values) (stateValue values)
  | .primitive .monadPure [value], .monadic item => do
    let valueValue ← Term.denote context value item
    return fun values ↦ letI := interpretation.monadInstance
      Primitive.denote.{0} .monadPure interpretation.types.monad _ (valueValue values)
  | .primitive .computationFail [error], .monadic _ =>
    match interpretation.failure with
    | some ⟨errorType, failing⟩ => do
      let errorValue ← Term.denote context error errorType
      return fun values ↦ letI := failing
        Primitive.denote.{0} .computationFail _ interpretation.types.monad _ (errorValue values)
    | none => none
  | .primitive .monadMap [function, computation], .monadic codomain => do
    let .monadic domain ← Term.type? interpretation context computation | none
    let functionValue ← Term.denote context function (.function domain codomain)
    let computationValue ← Term.denote context computation (.monadic domain)
    return fun values ↦ letI := interpretation.monadInstance
      Primitive.denote.{0} .monadMap interpretation.types.monad _ _ (functionValue values)
        (computationValue values)
  | .primitive .monadBind [computation, function], .monadic codomain => do
    let .monadic domain ← Term.type? interpretation context computation | none
    let computationValue ← Term.denote context computation (.monadic domain)
    let functionValue ← Term.denote context function (.function domain (.monadic codomain))
    return fun values ↦ letI := interpretation.monadInstance
      Primitive.denote.{0} .monadBind interpretation.types.monad _ _ (computationValue values)
        (functionValue values)
  | .primitive .monadMap₂ [function, first, second], .monadic codomain => do
    let .monadic firstType ← Term.type? interpretation context first | none
    let .monadic secondType ← Term.type? interpretation context second | none
    let functionValue ←
      Term.denote context function (.function firstType (.function secondType codomain))
    let firstValue ← Term.denote context first (.monadic firstType)
    let secondValue ← Term.denote context second (.monadic secondType)
    return fun values ↦ letI := interpretation.monadInstance
      Primitive.denote.{0} .monadMap₂ interpretation.types.monad _ _ _ (functionValue values)
        (firstValue values) (secondValue values)
  | .primitive .monadMapConst [value, computation], .monadic item => do
    let .monadic discarded ← Term.type? interpretation context computation | none
    let valueValue ← Term.denote context value item
    let computationValue ← Term.denote context computation (.monadic discarded)
    return fun values ↦ letI := interpretation.monadInstance
      Primitive.denote.{0} .monadMapConst interpretation.types.monad _ _ (valueValue values)
        (computationValue values)
  | .primitive .monadSeq [function, thunk], .monadic codomain => do
    let .function .unit (.monadic domain) ← Term.type? interpretation context thunk | none
    let functionValue ← Term.denote context function (.monadic (.function domain codomain))
    let thunkValue ← Term.denote context thunk (.function .unit (.monadic domain))
    return fun values ↦ letI := interpretation.monadInstance
      Primitive.denote.{0} .monadSeq interpretation.types.monad _ _ (functionValue values)
        (thunkValue values)
  | .primitive .monadSeqLeft [first, thunk], .monadic item => do
    let .function .unit (.monadic discarded) ← Term.type? interpretation context thunk | none
    let firstValue ← Term.denote context first (.monadic item)
    let thunkValue ← Term.denote context thunk (.function .unit (.monadic discarded))
    return fun values ↦ letI := interpretation.monadInstance
      Primitive.denote.{0} .monadSeqLeft interpretation.types.monad _ _ (firstValue values)
        (thunkValue values)
  | .primitive .monadSeqRight [first, thunk], .monadic item => do
    let .monadic discarded ← Term.type? interpretation context first | none
    let firstValue ← Term.denote context first (.monadic discarded)
    let thunkValue ← Term.denote context thunk (.function .unit (.monadic item))
    return fun values ↦ letI := interpretation.monadInstance
      Primitive.denote.{0} .monadSeqRight interpretation.types.monad _ _ (firstValue values)
        (thunkValue values)
  | .primitive .computationTryCatch [computation, handler], .monadic item =>
    match interpretation.failure with
    | some ⟨errorType, failing⟩ => do
      let computationValue ← Term.denote context computation (.monadic item)
      let handlerValue ← Term.denote context handler (.function errorType (.monadic item))
      return fun values ↦ letI := failing
        Primitive.denote.{0} .computationTryCatch _ interpretation.types.monad _
          (computationValue values) (handlerValue values)
    | none => none
  | .primitive .monadicStreamUnfold [step, state], .monadicStream output => do
    let stateType ← Term.type? interpretation context state
    let stepValue ← Term.denote context step
      (.function stateType (.monadic (.product none output stateType)))
    let stateValue ← Term.denote context state stateType
    return fun values ↦ letI := interpretation.monadInstance
      Primitive.denote.{0} .monadicStreamUnfold interpretation.types.monad _ _ (stepValue values)
        (stateValue values)
  | .primitive .monadicStreamUnfoldOption [step, state], .monadicStream output => do
    let stateType ← Term.type? interpretation context state
    let stepValue ← Term.denote context step
      (.function stateType (.monadic (.option (.product none output stateType))))
    let stateValue ← Term.denote context state stateType
    return fun values ↦ letI := interpretation.monadInstance
      Primitive.denote.{0} .monadicStreamUnfoldOption interpretation.types.monad _ _
        (stepValue values) (stateValue values)
  | .primitive .monadicStreamMapAccum [step, state, inputs], .monadicStream output => do
    let stateType ← Term.type? interpretation context state
    let .stream input ← Term.type? interpretation context inputs | none
    let stepValue ← Term.denote context step
      (.function stateType (.function input (.monadic (.product none output stateType))))
    let stateValue ← Term.denote context state stateType
    let inputsValue ← Term.denote context inputs (.stream input)
    return fun values ↦ letI := interpretation.monadInstance
      Primitive.denote.{0} .monadicStreamMapAccum interpretation.types.monad _ _ _
        (stepValue values) (stateValue values) (inputsValue values)
  | .primitive .monadicStreamScan [step, state, inputs], .monadicStream stateType => do
    let .stream input ← Term.type? interpretation context inputs | none
    let stepValue ← Term.denote context step
      (.function stateType (.function input (.monadic stateType)))
    let stateValue ← Term.denote context state stateType
    let inputsValue ← Term.denote context inputs (.stream input)
    return fun values ↦ letI := interpretation.monadInstance
      Primitive.denote.{0} .monadicStreamScan interpretation.types.monad _ _ (stepValue values)
        (stateValue values) (inputsValue values)
  | .primitive .monadicStreamMap [function, stream], .monadicStream codomain => do
    let .monadicStream domain ← Term.type? interpretation context stream | none
    let functionValue ← Term.denote context function (.function domain codomain)
    let streamValue ← Term.denote context stream (.monadicStream domain)
    return fun values ↦ letI := interpretation.monadInstance
      Primitive.denote.{0} .monadicStreamMap interpretation.types.monad _ _ (functionValue values)
        (streamValue values)
  | .primitive .monadicResumptionUnfold [step, state], .monadicResumption output result => do
    let stateType ← Term.type? interpretation context state
    let stepValue ← Term.denote context step
      (.function stateType (.monadic (.sum result (.product none output stateType))))
    let stateValue ← Term.denote context state stateType
    return fun values ↦ letI := interpretation.monadInstance
      Primitive.denote.{0} .monadicResumptionUnfold interpretation.types.monad _ _ _
        (stepValue values) (stateValue values)
  | .primitive .monadicResumptionOutputs [resumption], .monadicStream item => do
    let .monadicResumption _ result ← Term.type? interpretation context resumption | none
    let resumptionValue ← Term.denote context resumption (.monadicResumption item result)
    return fun values ↦ letI := interpretation.monadInstance
      Primitive.denote.{0} .monadicResumptionOutputs interpretation.types.monad _ _
        (resumptionValue values)
  | _, _ => none

/-- Gives the list of the values that the elements of a list mean at a semantic type, in order, or
none where one means none. -/
def Term.denoteElements (context : Context) : List Term → (item : SemanticType) →
    Option (context.Denotation interpretation.types → List (item.Denotation interpretation.types))
  | [], _ => some fun _ ↦ []
  | first :: rest, item => do
    let firstValue ← Term.denote context first item
    let restValue ← Term.denoteElements context rest item
    return fun values ↦ firstValue values :: restValue values

/-- Gives the value that a function of a semantic type means applied to arguments, one after
another, at a semantic type, or none where an argument means none at the domain it meets or the
result is of another type. -/
def Term.denoteArguments (context : Context) : List Term → (function type : SemanticType) →
    (context.Denotation interpretation.types → function.Denotation interpretation.types) →
    Option (context.Denotation interpretation.types → type.Denotation interpretation.types)
  | [], function, type, functionValue =>
    if h : function = type then some (h ▸ functionValue) else none
  | argument :: rest, .function domain codomain, type, functionValue => do
    let argumentValue ← Term.denote context argument domain
    Term.denoteArguments context rest codomain type fun values ↦
      functionValue values (argumentValue values)
  | _, _, _, _ => none

/-- Gives the values of the fields of a structure that terms mean at the semantic types of the
fields, each by the name of its field in the order of their declaration, or none where a name
differs or a term means none. -/
def Term.denoteFields (context : Context) : List (String × Term) → (fields : Context) →
    Option (context.Denotation interpretation.types → fields.Denotation interpretation.types)
  | [], [] => some fun _ ↦ ()
  | (name, first) :: rest, (declared, type) :: fields => do
    unless name = declared do none
    let firstValue ← Term.denote context first type
    let restValue ← Term.denoteFields context rest fields
    return fun values ↦ (firstValue values, restValue values)
  | _, _ => none

/-- Gives the record of the values that terms mean at the types of the fields of a record, each by
the name of its field in the order of the record, or none where a name differs or a term means
none. -/
def Term.denoteRecord (context : Context) : List (String × Term) → (record : SemanticType) →
    Option (context.Denotation interpretation.types → record.Denotation interpretation.types)
  | [], .recordNil => some fun _ ↦ ()
  | (name, first) :: rest, .recordCons declared type record => do
    unless name = declared do none
    let firstValue ← Term.denote context first type
    let restValue ← Term.denoteRecord context rest record
    return fun values ↦ (firstValue values, restValue values)
  | _, _ => none

end

/-- Gives the value that the body of a function of the theory means at the semantic type of the
function, the function of its parameters, one after another, that its term means, or none where it
means none. -/
def Body.denote (body : Body) (type : SemanticType) :
    Option (type.Denotation interpretation.types) :=
  (Term.denote interpretation []
    (body.parameters.foldr (fun parameter term ↦ Term.lambda ⟨.name parameter, none⟩ term)
      body.term)
    type).map fun value ↦ value ()

end Translator.Core
