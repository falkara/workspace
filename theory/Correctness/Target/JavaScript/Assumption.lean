/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Core.Semantics.Term
public import Translator.Target.JavaScript.Runtime
public import Translator.Target.JavaScript.Runtime.Operator
public import Translator.Target.JavaScript.Semantics

import all Translator.Target.JavaScript.Runtime
import all Translator.Target.JavaScript.Template

/-!
# Assumption

The module defines what a value of JavaScript represents: the value of Lean of a semantic type of
the covered fragment that it stands for, the data of Effect and the structures of the theory by a
representation that the assumptions constrain and the rest by their values in JavaScript, and, for
every primitive of the covered fragment, the assumption of its rule in a runtime as a proposition:
that the expression that its template takes at the expressions of the arguments evaluates to a
value that represents the
meaning of the primitive at the values that those expressions represent. The module proves the
assumption of every rule whose template is an operator or a literal of JavaScript from the model
alone.

## Implementation Notes

A rational number, an option, a sum, and a structure are values of the host, as Effect makes them
and the model never looks into them, so what they represent is a relation that the representation
gives, the option and the sum by the values that they hold, and every other type of the covered
fragment is represented by the values of JavaScript that the translator writes for it: a boolean, a
natural number as a number, an integer as a bigint, an ordering as the number that Effect holds it
as, a string, a character as the string of its code point, the one value of the type of one value as
{lit}`undefined`, a list as an array, and a pair without names as an array of two elements. A pair
that names its fields and a record are represented by every value whose properties of those names
represent the fields, whatever else it holds, as the lowering writes them as objects and a
constructor of a kind of system may give a value of its own. A type parameter and a computation are
represented as the representation gives, a computation by a relation that lifts what represents its
values, as the model of JavaScript holds no runtime of Effect. A stream, a sequence, and a
resumption, in a monad or not, are represented as the representation gives as well, by a relation
that lifts what represents their elements, as a function of a stream may read more of it than a run
of its result takes, so the prefixes that a run takes say too little of what it reads. What
represents a stream and a sequence is moreover a value of the host, as a function that a stream
pipes into tells the stream apart from {lit}`undefined`.

A function is represented by every value whose call, with any value of {lit}`this` and any further
arguments after its first, gives a value that represents the value of the function at a value that
its first argument represents, as a function of Effect calls a function that it is given with
further arguments, such as the index of an element, and an arrow function ignores them. A function
of the theory that takes several parameters is called with all its arguments at once, which a
representation of a call states apart.

An assumption speaks of the expressions of the arguments rather than of their values, as the
template of a rule may merge an argument that is an arrow function into a function of two
parameters, a change of the syntax of the argument rather than of its value. An assumption speaks
of the meaning of a primitive that {name}`Translator.Core.Primitive.denote` gives, so it states the
sentence of its rule in the terms of the meaning of the core, and holds of every semantic type that
the primitive takes.
An assumption of an operation of a monad, and of a stream or a resumption in a monad, speaks of the
monad of the interpretation and its instance, whichever they are, so what a computation of Effect
is lies in the representation alone, which lifts what represents the values of a computation.

The failure of a computation takes the instance of {name}`MonadExceptOf` that the interpretation
gives where its computations fail, so its assumption speaks of the interpretations whose
computations fail, and holds of the others, whose terms that fail mean nothing. A runtime that
does not implement a primitive, such as the first element and the rest of a sequence, which neither
runtime implements, writes no expression for it, so its assumption holds of every expression.
-/

@[expose] public section

namespace Translator.Correctness.Target.JavaScript

open Core hiding Value
open Translator.Target Translator.Target.JavaScript

/-- The values of the host that represent the data of Effect, the structures of the theory, the type
parameters, and the computations, and what the host observes of a stream and of a resumption. -/
structure Representation (interpretation : Interpretation) where
  /-- The rational number of Lean that a value represents. -/
  rational : Value → ℚ → Prop
  /-- The option of values that a value holds. -/
  option : Value → Option Value → Prop
  /-- The sum of values that a value holds, the failure of a result as the left summand. -/
  result : Value → Value ⊕ Value → Prop
  /-- The structure of the theory that a value represents. -/
  structures : (reference : Lean.Name) → Value → interpretation.types.declared reference → Prop
  /-- The value of a type parameter that a value represents, by the name of the parameter. -/
  parameters : (name : String) → Value → interpretation.types.parameters name → Prop
  /-- The computation that a value represents, given what represents the values that it gives. -/
  monadic : {α : Type} → (Value → α → Prop) → Value → interpretation.types.monad α → Prop
  /-- The stream that a value represents, given what represents its elements. -/
  stream : {α : Type} → (Value → α → Prop) → Value → Stream' α → Prop
  /-- The sequence that a value represents, given what represents its elements. -/
  sequence : {α : Type} → (Value → α → Prop) → Value → Stream'.Seq α → Prop
  /-- The resumption that a value represents, given what represents its outputs and its result. -/
  resumption : {α β : Type} → (Value → α → Prop) → (Value → β → Prop) → Value →
    Falkara.Simulation.Resumption α β → Prop
  /-- The stream in a monad that a value represents, given what represents its elements. -/
  monadicStream : {α : Type} → (Value → α → Prop) → Value →
    Falkara.Simulation.MonadicStream interpretation.types.monad α → Prop
  /-- The resumption in a monad that a value represents, given what represents its outputs and its
  result. -/
  monadicResumption : {α β : Type} → (Value → α → Prop) → (Value → β → Prop) → Value →
    Falkara.Simulation.MonadicResumption interpretation.types.monad α β → Prop

variable {interpretation : Interpretation} (runtime : JavaScript.Runtime) (host : Host)
  (representation : Representation interpretation)

/-- Tells whether a value of JavaScript represents a value of Lean of a semantic type. -/
def Represents : (type : SemanticType) → Value → type.Denotation interpretation.types → Prop
  | .rational, value, x => representation.rational value x
  | .string, value, x => value = .string x
  | .boolean, value, x => value = .boolean x
  | .unit, value, _ => value = .undefined
  | .character, value, x => value = .string (String.singleton x)
  | .natural, value, x => value = .number (Int.ofNat x)
  | .integer, value, x => value = .bigInt x
  | .ordering, value, x => value = .ofLiteral (.ofOrdering x)
  | .declared reference, value, x => representation.structures reference value x
  | .option item, value, x =>
    ∃ inner, representation.option value inner ∧ Option.Rel (Represents item) inner x
  | .array item, value, x =>
    ∃ elements, value = .array elements ∧ List.Forall₂ (Represents item) elements x
  | .product none first second, value, x =>
    ∃ firstValue secondValue, value = .array [firstValue, secondValue] ∧
      Represents first firstValue x.1 ∧ Represents second secondValue x.2
  | .sum left right, value, x =>
    ∃ inner, representation.result value inner ∧
      Sum.LiftRel (Represents left) (Represents right) inner x
  | .function domain codomain, value, f =>
    ∀ this argument x rest, Represents domain argument x →
      ∃ result, Calls host value this (argument :: rest) result ∧ Represents codomain result (f x)
  | .parameter name, value, x => representation.parameters name value x
  | .stream item, value, x => (∃ identity held, value = .host identity held) ∧
    representation.stream (Represents item) value x
  | .sequence item, value, x => (∃ identity held, value = .host identity held) ∧
    representation.sequence (Represents item) value x
  | .resumption item result, value, x =>
    representation.resumption (Represents item) (Represents result) value x
  | .product (some (firstName, secondName)) first second, value, x =>
    ∃ firstValue secondValue, host.Property value firstName firstValue ∧
      host.Property value secondName secondValue ∧
      Represents first firstValue x.1 ∧ Represents second secondValue x.2
  | .morphism domain codomain, value, f =>
    ∀ this argument x rest, Represents domain argument x →
      ∃ result, Calls host value this (argument :: rest) result ∧
        Represents codomain result (CategoryTheory.ConcreteCategory.hom f x)
  | .monadic item, value, x => representation.monadic (Represents item) value x
  | .monadicStream item, value, x => representation.monadicStream (Represents item) value x
  | .monadicResumption item result, value, x =>
    representation.monadicResumption (Represents item) (Represents result) value x
  | .recordNil, _, _ => True
  | .recordCons name type rest, value, x =>
    (∃ field, host.Property value name field ∧ Represents type field x.1) ∧
      Represents rest value x.2

/-- Tells whether an expression evaluates in an environment to a value that represents a value of
Lean of a semantic type. -/
def Computes (environment : Environment) (expression : JavaScript.Expression) (type : SemanticType)
    (x : type.Denotation interpretation.types) : Prop :=
  ∃ value, Evaluates host environment expression value ∧ Represents host representation type value x

/-- Tells whether an environment binds every variable of a context to a value that represents its
value. -/
def RepresentsContext (environment : Environment) (context : Context)
    (values : context.Denotation interpretation.types) : Prop :=
  ∀ name type value, context.lookup? interpretation.types name = some ⟨type, value⟩ →
    ∃ bound, environment.lookup name = some bound ∧
      Represents host representation type bound (value values)

/-- Tells whether the properties of an object, in order, represent the values of the fields of a
structure, each by the name of its field. -/
def RepresentsFields : List (String × Value) → (fields : Context) →
    fields.Denotation interpretation.types → Prop
  | [], [], _ => True
  | (name, value) :: values, (field, type) :: fields, x =>
    name = field ∧ Represents host representation type value x.1 ∧
      RepresentsFields values fields x.2
  | _, _, _ => False

/-- Tells whether a function, called with arguments and then with as many more as the arity, with
any value of {lit}`this`, gives a value that represents the value of a function of Lean at the
values that the further arguments represent. -/
def RepresentsCall (function : Value) (arguments : List Value) :
    ℕ → (type : SemanticType) → type.Denotation interpretation.types → Prop
  | 0, type, x => ∀ this, ∃ result, Calls host function this arguments result ∧
    Represents host representation type result x
  | arity + 1, .function domain codomain, f => ∀ argument x,
    Represents host representation domain argument x →
      RepresentsCall function (arguments ++ [argument]) arity codomain (f x)
  | _ + 1, _, _ => False

/-- The assumption of {lit}`Function.dual` of Effect: called with a number and a function, it gives
a function that, called with as many arguments as the number and any value of {lit}`this`, gives
what the function gives. -/
def Effect.Dual : Prop :=
  ∀ (arity : ℕ) function, ∃ dual,
    Calls host (host.symbol (.effect "Function" "dual")) .undefined [.number arity, function] dual ∧
      ∀ this arguments result, arguments.length = arity →
        Calls host function this arguments result → Calls host dual this arguments result

/-- Tells whether every function of the host that gives a computation at {lit}`undefined` gives it
without an argument, as a function of JavaScript reads {lit}`undefined` for an argument that a call
leaves out. -/
def OmitsUndefined : Prop :=
  ∀ {α : Type} (value : Value → α → Prop) (function result : Value)
    (c : interpretation.types.monad α), host.call function .undefined [.undefined] result →
    representation.monadic value result c → host.call function .undefined [] result

/-- A value that represents a thunk of a computation gives, called without an argument, a value that
represents the computation: an arrow function by the model, which binds a parameter past the last
argument to {lit}`undefined`, and every other function by the host. -/
theorem calls_thunk (omits : OmitsUndefined host representation) {item : SemanticType}
    {thunk : Value} {t : Unit → interpretation.types.monad (item.Denotation interpretation.types)}
    (represents : Represents host representation (.function .unit (.monadic item)) thunk t) :
    ∃ result, Calls host thunk .undefined [] result ∧
      Represents host representation (.monadic item) result (t ()) := by
  obtain ⟨result, calls, given⟩ := represents .undefined .undefined () [] rfl
  refine ⟨result, ?_, given⟩
  cases calls with
  | @closure _ parameters _ _ _ _ _ binds gives =>
    refine .closure ?_ gives
    rw [← binds]
    cases parameters with
    | nil => rfl
    | cons parameter _ => cases parameter; rfl
  | host notClosure gives => exact .host notClosure (omits _ _ _ _ gives given)

/-- Tells whether the rule of a runtime writes the application of a primitive to the expressions of
its arguments as an expression. -/
def Writes (primitive : Primitive) (arguments : List JavaScript.Expression)
    (expression : JavaScript.Expression) : Prop :=
  ∃ template trust, runtime.rule primitive = .implemented template trust ∧
    template.instantiate arguments = .ok expression

-- The assumption of every primitive, as long as the primitives are many.
set_option linter.longDeclaration false in
/-- The assumption of the rule of a runtime of a primitive: the expression that it writes evaluates
to a value that represents the meaning of the primitive at the values that the expressions of its
arguments represent, at every semantic type that it takes. -/
def Assumption : Primitive → Prop
  | .rationalLiteral => ∀ environment (n : ℕ) expression,
    Writes runtime .rationalLiteral [.literal (.bigInt n)] expression →
    Computes host representation environment expression .rational
      ((Primitive.denote.{0} .rationalLiteral).down n)
  | .rationalFraction => ∀ environment (n d : ℕ) expression,
    Writes runtime .rationalFraction [.literal (.bigInt n), .literal (.bigInt (d + 1))] expression →
    Computes host representation environment expression .rational
      ((Primitive.denote.{0} .rationalFraction).down n (d + 1))
  | .rationalNegate => ∀ environment rational x expression,
    Computes host representation environment rational .rational x →
    Writes runtime .rationalNegate [rational] expression →
    Computes host representation environment expression .rational
      ((Primitive.denote.{0} .rationalNegate).down x)
  | .rationalAdd => ∀ environment left right x y expression,
    Computes host representation environment left .rational x →
    Computes host representation environment right .rational y →
    Writes runtime .rationalAdd [left, right] expression →
    Computes host representation environment expression .rational
      ((Primitive.denote.{0} .rationalAdd).down x y)
  | .rationalSubtract => ∀ environment left right x y expression,
    Computes host representation environment left .rational x →
    Computes host representation environment right .rational y →
    Writes runtime .rationalSubtract [left, right] expression →
    Computes host representation environment expression .rational
      ((Primitive.denote.{0} .rationalSubtract).down x y)
  | .rationalMultiply => ∀ environment left right x y expression,
    Computes host representation environment left .rational x →
    Computes host representation environment right .rational y →
    Writes runtime .rationalMultiply [left, right] expression →
    Computes host representation environment expression .rational
      ((Primitive.denote.{0} .rationalMultiply).down x y)
  | .rationalDivide => ∀ environment left right x y expression,
    Computes host representation environment left .rational x →
    Computes host representation environment right .rational y →
    Writes runtime .rationalDivide [left, right] expression →
    Computes host representation environment expression (.option .rational)
      ((Primitive.denote.{0} .rationalDivide).down x y)
  | .rationalQuotient => ∀ environment left right x y expression,
    Computes host representation environment left .rational x →
    Computes host representation environment right .rational y →
    Writes runtime .rationalQuotient [left, right] expression →
    Computes host representation environment expression .rational
      ((Primitive.denote.{0} .rationalQuotient).down x y)
  | .rationalPower => ∀ environment base exponent x n expression,
    Computes host representation environment base .rational x →
    Computes host representation environment exponent .integer n →
    Writes runtime .rationalPower [base, exponent] expression →
    Computes host representation environment expression .rational
      ((Primitive.denote.{0} .rationalPower).down x n)
  | .rationalMinimum => ∀ environment left right x y expression,
    Computes host representation environment left .rational x →
    Computes host representation environment right .rational y →
    Writes runtime .rationalMinimum [left, right] expression →
    Computes host representation environment expression .rational
      ((Primitive.denote.{0} .rationalMinimum).down x y)
  | .rationalMaximum => ∀ environment left right x y expression,
    Computes host representation environment left .rational x →
    Computes host representation environment right .rational y →
    Writes runtime .rationalMaximum [left, right] expression →
    Computes host representation environment expression .rational
      ((Primitive.denote.{0} .rationalMaximum).down x y)
  | .optionSome => ∀ item environment value x expression,
    Computes host representation environment value item x →
    Writes runtime .optionSome [value] expression →
    Computes host representation environment expression (.option item)
      (Primitive.denote.{0} .optionSome _ x)
  | .optionNone => ∀ item environment expression,
    Writes runtime .optionNone [] expression →
    Computes host representation environment expression (.option item)
      (Primitive.denote.{0} .optionNone (item.Denotation interpretation.types))
  | .optionMap => ∀ domain codomain environment function option f o expression,
    Computes host representation environment function (.function domain codomain) f →
    Computes host representation environment option (.option domain) o →
    Writes runtime .optionMap [function, option] expression →
    Computes host representation environment expression (.option codomain)
      (Primitive.denote.{0} .optionMap _ _ f o)
  | .optionMap₂ => ∀ first second codomain environment function left right f x y expression,
    Computes host representation environment function
      (.function first (.function second codomain)) f →
    Computes host representation environment left (.option first) x →
    Computes host representation environment right (.option second) y →
    Writes runtime .optionMap₂ [function, left, right] expression →
    Computes host representation environment expression (.option codomain)
      (Primitive.denote.{0} .optionMap₂ _ _ _ f x y)
  | .optionGetD => ∀ type environment option default o x expression,
    Computes host representation environment option (.option type) o →
    Computes host representation environment default type x →
    Writes runtime .optionGetD [option, default] expression →
    Computes host representation environment expression type
      (Primitive.denote.{0} .optionGetD _ o x)
  | .optionAny => ∀ item environment predicate option p o expression,
    Computes host representation environment predicate (.function item .boolean) p →
    Computes host representation environment option (.option item) o →
    Writes runtime .optionAny [predicate, option] expression →
    Computes host representation environment expression .boolean
      (Primitive.denote.{0} .optionAny _ p o)
  | .sumLeft => ∀ left right environment value x expression,
    Computes host representation environment value left x →
    Writes runtime .sumLeft [value] expression →
    Computes host representation environment expression (.sum left right)
      (Primitive.denote.{0} .sumLeft _ (right.Denotation interpretation.types) x)
  | .sumRight => ∀ left right environment value x expression,
    Computes host representation environment value right x →
    Writes runtime .sumRight [value] expression →
    Computes host representation environment expression (.sum left right)
      (Primitive.denote.{0} .sumRight (left.Denotation interpretation.types) _ x)
  | .sumGetRight => ∀ left right environment sum s expression,
    Computes host representation environment sum (.sum left right) s →
    Writes runtime .sumGetRight [sum] expression →
    Computes host representation environment expression (.option right)
      (Primitive.denote.{0} .sumGetRight _ _ s)
  | .sumMap => ∀ left domain codomain environment function sum f s expression,
    Computes host representation environment function (.function domain codomain) f →
    Computes host representation environment sum (.sum left domain) s →
    Writes runtime .sumMap [function, sum] expression →
    Computes host representation environment expression (.sum left codomain)
      (Primitive.denote.{0} .sumMap _ _ _ f s)
  | .booleanTrue => ∀ environment expression,
    Writes runtime .booleanTrue [] expression →
    Computes host representation environment expression .boolean
      (Primitive.denote.{0} .booleanTrue).down
  | .booleanFalse => ∀ environment expression,
    Writes runtime .booleanFalse [] expression →
    Computes host representation environment expression .boolean
      (Primitive.denote.{0} .booleanFalse).down
  | .booleanAnd => ∀ environment left right x y expression,
    Computes host representation environment left .boolean x →
    Computes host representation environment right .boolean y →
    Writes runtime .booleanAnd [left, right] expression →
    Computes host representation environment expression .boolean
      ((Primitive.denote.{0} .booleanAnd).down x y)
  | .booleanOr => ∀ environment left right x y expression,
    Computes host representation environment left .boolean x →
    Computes host representation environment right .boolean y →
    Writes runtime .booleanOr [left, right] expression →
    Computes host representation environment expression .boolean
      ((Primitive.denote.{0} .booleanOr).down x y)
  | .rationalLessThan => ∀ environment left right x y expression,
    Computes host representation environment left .rational x →
    Computes host representation environment right .rational y →
    Writes runtime .rationalLessThan [left, right] expression →
    Computes host representation environment expression .boolean
      (@decide ((Primitive.denote.{0} .rationalLessThan).down x y) (Rat.instDecidableLt x y))
  | .rationalLessEqual => ∀ environment left right x y expression,
    Computes host representation environment left .rational x →
    Computes host representation environment right .rational y →
    Writes runtime .rationalLessEqual [left, right] expression →
    Computes host representation environment expression .boolean
      (@decide ((Primitive.denote.{0} .rationalLessEqual).down x y) (Rat.instDecidableLe x y))
  | .rationalEquals => ∀ environment left right x y expression,
    Computes host representation environment left .rational x →
    Computes host representation environment right .rational y →
    Writes runtime .rationalEquals [left, right] expression →
    Computes host representation environment expression .boolean
      (@decide ((Primitive.denote.{0} .rationalEquals).down x y) (instDecidableEqRat x y))
  | .booleanCond => ∀ type environment condition whenTrue whenFalse c x y expression,
    Computes host representation environment condition .boolean c →
    Computes host representation environment whenTrue type x →
    Computes host representation environment whenFalse type y →
    Writes runtime .booleanCond [condition, whenTrue, whenFalse] expression →
    Computes host representation environment expression type
      (Primitive.denote.{0} .booleanCond _ c x y)
  | .booleanNot => ∀ environment boolean x expression,
    Computes host representation environment boolean .boolean x →
    Writes runtime .booleanNot [boolean] expression →
    Computes host representation environment expression .boolean
      ((Primitive.denote.{0} .booleanNot).down x)
  | .booleanImplies => ∀ environment left right x y expression,
    Computes host representation environment left .boolean x →
    Computes host representation environment right .boolean y →
    Writes runtime .booleanImplies [left, right] expression →
    Computes host representation environment expression .boolean
      ((Primitive.denote.{0} .booleanImplies).down x y)
  | .booleanExclusiveOr => ∀ environment left right x y expression,
    Computes host representation environment left .boolean x →
    Computes host representation environment right .boolean y →
    Writes runtime .booleanExclusiveOr [left, right] expression →
    Computes host representation environment expression .boolean
      ((Primitive.denote.{0} .booleanExclusiveOr).down x y)
  | .booleanEquivalent => ∀ environment left right x y expression,
    Computes host representation environment left .boolean x →
    Computes host representation environment right .boolean y →
    Writes runtime .booleanEquivalent [left, right] expression →
    Computes host representation environment expression .boolean
      ((Primitive.denote.{0} .booleanEquivalent).down x y)
  | .booleanDifference => ∀ environment left right x y expression,
    Computes host representation environment left .boolean x →
    Computes host representation environment right .boolean y →
    Writes runtime .booleanDifference [left, right] expression →
    Computes host representation environment expression .boolean
      ((Primitive.denote.{0} .booleanDifference).down x y)
  | .naturalLessEqual => ∀ environment left right x y expression,
    Computes host representation environment left .natural x →
    Computes host representation environment right .natural y →
    Writes runtime .naturalLessEqual [left, right] expression →
    Computes host representation environment expression .boolean
      (@decide ((Primitive.denote.{0} .naturalLessEqual).down x y) (Nat.decLe x y))
  | .stringCharacters => ∀ environment string x expression,
    Computes host representation environment string .string x →
    Writes runtime .stringCharacters [string] expression →
    Computes host representation environment expression (.array .character)
      ((Primitive.denote.{0} .stringCharacters).down x)
  | .stringOfCharacters => ∀ environment characters x expression,
    Computes host representation environment characters (.array .character) x →
    Writes runtime .stringOfCharacters [characters] expression →
    Computes host representation environment expression .string
      ((Primitive.denote.{0} .stringOfCharacters).down x)
  | .characterToUpper => ∀ environment letter x expression,
    Computes host representation environment letter .character x →
    Writes runtime .characterToUpper [letter] expression →
    Computes host representation environment expression .character
      ((Primitive.denote.{0} .characterToUpper).down x)
  | .characterEquals => ∀ environment left right x y expression,
    Computes host representation environment left .character x →
    Computes host representation environment right .character y →
    Writes runtime .characterEquals [left, right] expression →
    Computes host representation environment expression .boolean
      ((Primitive.denote.{0} .characterEquals).down x y)
  | .characterNotEquals => ∀ environment left right x y expression,
    Computes host representation environment left .character x →
    Computes host representation environment right .character y →
    Writes runtime .characterNotEquals [left, right] expression →
    Computes host representation environment expression .boolean
      ((Primitive.denote.{0} .characterNotEquals).down x y)
  | .integerLiteral => ∀ environment (n : ℕ) expression,
    Writes runtime .integerLiteral [.literal (.bigInt n)] expression →
    Computes host representation environment expression .integer
      ((Primitive.denote.{0} .integerLiteral).down n)
  | .integerOfNatural => ∀ environment count n expression,
    Computes host representation environment count .natural n →
    Writes runtime .integerOfNatural [count] expression →
    Computes host representation environment expression .integer
      ((Primitive.denote.{0} .integerOfNatural).down n)
  | .integerNegate => ∀ environment integer x expression,
    Computes host representation environment integer .integer x →
    Writes runtime .integerNegate [integer] expression →
    Computes host representation environment expression .integer
      ((Primitive.denote.{0} .integerNegate).down x)
  | .integerAdd => ∀ environment left right x y expression,
    Computes host representation environment left .integer x →
    Computes host representation environment right .integer y →
    Writes runtime .integerAdd [left, right] expression →
    Computes host representation environment expression .integer
      ((Primitive.denote.{0} .integerAdd).down x y)
  | .integerSubtract => ∀ environment left right x y expression,
    Computes host representation environment left .integer x →
    Computes host representation environment right .integer y →
    Writes runtime .integerSubtract [left, right] expression →
    Computes host representation environment expression .integer
      ((Primitive.denote.{0} .integerSubtract).down x y)
  | .integerMultiply => ∀ environment left right x y expression,
    Computes host representation environment left .integer x →
    Computes host representation environment right .integer y →
    Writes runtime .integerMultiply [left, right] expression →
    Computes host representation environment expression .integer
      ((Primitive.denote.{0} .integerMultiply).down x y)
  | .integerFloorDivide => ∀ environment left right x y expression,
    Computes host representation environment left .integer x →
    Computes host representation environment right .integer y →
    Writes runtime .integerFloorDivide [left, right] expression →
    Computes host representation environment expression .integer
      ((Primitive.denote.{0} .integerFloorDivide).down x y)
  | .integerModulo => ∀ environment left right x y expression,
    Computes host representation environment left .integer x →
    Computes host representation environment right .integer y →
    Writes runtime .integerModulo [left, right] expression →
    Computes host representation environment expression .integer
      ((Primitive.denote.{0} .integerModulo).down x y)
  | .integerShiftLeft => ∀ environment integer count x n expression,
    Computes host representation environment integer .integer x →
    Computes host representation environment count .natural n →
    Writes runtime .integerShiftLeft [integer, count] expression →
    Computes host representation environment expression .integer
      ((Primitive.denote.{0} .integerShiftLeft).down x n)
  | .integerLessThan => ∀ environment left right x y expression,
    Computes host representation environment left .integer x →
    Computes host representation environment right .integer y →
    Writes runtime .integerLessThan [left, right] expression →
    Computes host representation environment expression .boolean
      (@decide ((Primitive.denote.{0} .integerLessThan).down x y) (Int.decLt x y))
  | .integerLessEqual => ∀ environment left right x y expression,
    Computes host representation environment left .integer x →
    Computes host representation environment right .integer y →
    Writes runtime .integerLessEqual [left, right] expression →
    Computes host representation environment expression .boolean
      (@decide ((Primitive.denote.{0} .integerLessEqual).down x y) (Int.decLe x y))
  | .integerEquals => ∀ environment left right x y expression,
    Computes host representation environment left .integer x →
    Computes host representation environment right .integer y →
    Writes runtime .integerEquals [left, right] expression →
    Computes host representation environment expression .boolean
      (@decide ((Primitive.denote.{0} .integerEquals).down x y) (Int.decEq x y))
  | .naturalAdd => ∀ environment left right x y expression,
    Computes host representation environment left .natural x →
    Computes host representation environment right .natural y →
    Writes runtime .naturalAdd [left, right] expression →
    Computes host representation environment expression .natural
      ((Primitive.denote.{0} .naturalAdd).down x y)
  | .naturalSubtract => ∀ environment left right x y expression,
    Computes host representation environment left .natural x →
    Computes host representation environment right .natural y →
    Writes runtime .naturalSubtract [left, right] expression →
    Computes host representation environment expression .natural
      ((Primitive.denote.{0} .naturalSubtract).down x y)
  | .naturalMultiply => ∀ environment left right x y expression,
    Computes host representation environment left .natural x →
    Computes host representation environment right .natural y →
    Writes runtime .naturalMultiply [left, right] expression →
    Computes host representation environment expression .natural
      ((Primitive.denote.{0} .naturalMultiply).down x y)
  | .rationalOfInteger => ∀ environment integer x expression,
    Computes host representation environment integer .integer x →
    Writes runtime .rationalOfInteger [integer] expression →
    Computes host representation environment expression .rational
      ((Primitive.denote.{0} .rationalOfInteger).down x)
  | .rationalFloor => ∀ environment rational q expression,
    Computes host representation environment rational .rational q →
    Writes runtime .rationalFloor [rational] expression →
    Computes host representation environment expression .integer
      ((Primitive.denote.{0} .rationalFloor).down q)
  | .rationalCeil => ∀ environment rational q expression,
    Computes host representation environment rational .rational q →
    Writes runtime .rationalCeil [rational] expression →
    Computes host representation environment expression .integer
      ((Primitive.denote.{0} .rationalCeil).down q)
  | .integerSize => ∀ environment integer x expression,
    Computes host representation environment integer .integer x →
    Writes runtime .integerSize [integer] expression →
    Computes host representation environment expression .natural
      ((Primitive.denote.{0} .integerSize).down x)
  | .integerNthRoot => ∀ environment degree integer n x expression,
    Computes host representation environment degree .natural n →
    Computes host representation environment integer .integer x →
    Writes runtime .integerNthRoot [degree, integer] expression →
    Computes host representation environment expression .integer
      ((Primitive.denote.{0} .integerNthRoot).down n x)
  | .integerToNatural => ∀ environment integer x expression,
    Computes host representation environment integer .integer x →
    Writes runtime .integerToNatural [integer] expression →
    Computes host representation environment expression .natural
      ((Primitive.denote.{0} .integerToNatural).down x)
  | .rationalNthRoot => ∀ environment degree places rational n p q expression,
    Computes host representation environment degree .integer n →
    Computes host representation environment places .integer p →
    Computes host representation environment rational .rational q →
    Writes runtime .rationalNthRoot [degree, places, rational] expression →
    Computes host representation environment expression .rational
      ((Primitive.denote.{0} .rationalNthRoot).down n p q)
  | .rationalLogarithm => ∀ environment base rational b q expression,
    Computes host representation environment base .natural b →
    Computes host representation environment rational .rational q →
    Writes runtime .rationalLogarithm [base, rational] expression →
    Computes host representation environment expression .integer
      ((Primitive.denote.{0} .rationalLogarithm).down b q)
  | .optionBind => ∀ domain codomain environment option function o f expression,
    Computes host representation environment option (.option domain) o →
    Computes host representation environment function (.function domain (.option codomain)) f →
    Writes runtime .optionBind [option, function] expression →
    Computes host representation environment expression (.option codomain)
      (Primitive.denote.{0} .optionBind _ _ o f)
  | .naturalIterate => ∀ type environment function count initial f n x expression,
    Computes host representation environment function (.function type type) f →
    Computes host representation environment count .natural n →
    Computes host representation environment initial type x →
    Writes runtime .naturalIterate [function, count, initial] expression →
    Computes host representation environment expression type
      (Primitive.denote.{0} .naturalIterate _ f n x)
  | .orderingLess => ∀ environment expression,
    Writes runtime .orderingLess [] expression →
    Computes host representation environment expression .ordering
      (Primitive.denote.{0} .orderingLess).down
  | .orderingEqual => ∀ environment expression,
    Writes runtime .orderingEqual [] expression →
    Computes host representation environment expression .ordering
      (Primitive.denote.{0} .orderingEqual).down
  | .orderingGreater => ∀ environment expression,
    Writes runtime .orderingGreater [] expression →
    Computes host representation environment expression .ordering
      (Primitive.denote.{0} .orderingGreater).down
  | .rationalCompare => ∀ environment left right x y expression,
    Computes host representation environment left .rational x →
    Computes host representation environment right .rational y →
    Writes runtime .rationalCompare [left, right] expression →
    Computes host representation environment expression .ordering
      ((Primitive.denote.{0} .rationalCompare).down x y)
  | .orderingCases => ∀ type environment ordering less equal greater o x y z expression,
    Computes host representation environment ordering .ordering o →
    Computes host representation environment less type x →
    Computes host representation environment equal type y →
    Computes host representation environment greater type z →
    Writes runtime .orderingCases [ordering, less, equal, greater] expression →
    Computes host representation environment expression type
      (Primitive.denote.{0} .orderingCases _ o x y z)
  | .arrayLength => ∀ item environment list xs expression,
    Computes host representation environment list (.array item) xs →
    Writes runtime .arrayLength [list] expression →
    Computes host representation environment expression .natural
      (Primitive.denote.{0} .arrayLength _ xs)
  | .arrayEvery => ∀ item environment list predicate xs p expression,
    Computes host representation environment list (.array item) xs →
    Computes host representation environment predicate (.function item .boolean) p →
    Writes runtime .arrayEvery [list, predicate] expression →
    Computes host representation environment expression .boolean
      (Primitive.denote.{0} .arrayEvery _ xs p)
  | .arrayContains => ∀ item (equality : BEq (item.Denotation interpretation.types)),
    item.equality? interpretation.types = some equality →
    ∀ environment list value xs x expression,
    Computes host representation environment list (.array item) xs →
    Computes host representation environment value item x →
    Writes runtime .arrayContains [list, value] expression →
    Computes host representation environment expression .boolean
      (letI := equality; Primitive.denote.{0} .arrayContains (item.Denotation interpretation.types)
        xs x)
  | .arrayHead => ∀ item environment list xs expression,
    Computes host representation environment list (.array item) xs →
    Writes runtime .arrayHead [list] expression →
    Computes host representation environment expression (.option item)
      (Primitive.denote.{0} .arrayHead _ xs)
  | .arrayLast => ∀ item environment list xs expression,
    Computes host representation environment list (.array item) xs →
    Writes runtime .arrayLast [list] expression →
    Computes host representation environment expression (.option item)
      (Primitive.denote.{0} .arrayLast _ xs)
  | .arrayTakeWhile => ∀ item environment predicate list p xs expression,
    Computes host representation environment predicate (.function item .boolean) p →
    Computes host representation environment list (.array item) xs →
    Writes runtime .arrayTakeWhile [predicate, list] expression →
    Computes host representation environment expression (.array item)
      (Primitive.denote.{0} .arrayTakeWhile _ p xs)
  | .arrayMap => ∀ domain codomain environment function list f xs expression,
    Computes host representation environment function (.function domain codomain) f →
    Computes host representation environment list (.array domain) xs →
    Writes runtime .arrayMap [function, list] expression →
    Computes host representation environment expression (.array codomain)
      (Primitive.denote.{0} .arrayMap _ _ f xs)
  | .streamMap => ∀ domain codomain environment function stream f s expression,
    Computes host representation environment function (.function domain codomain) f →
    Computes host representation environment stream (.stream domain) s →
    Writes runtime .streamMap [function, stream] expression →
    Computes host representation environment expression (.stream codomain)
      (Primitive.denote.{0} .streamMap _ _ f s)
  | .streamMapAccum => ∀ stateType input output environment step state inputs f s xs expression,
    Computes host representation environment step
      (.function stateType (.function input (.product none output stateType))) f →
    Computes host representation environment state stateType s →
    Computes host representation environment inputs (.stream input) xs →
    Writes runtime .streamMapAccum [step, state, inputs] expression →
    Computes host representation environment expression (.stream output)
      (Primitive.denote.{0} .streamMapAccum _ _ _ f s xs)
  | .streamScan => ∀ stateType input environment step state inputs f s xs expression,
    Computes host representation environment step
      (.function stateType (.function input stateType)) f →
    Computes host representation environment state stateType s →
    Computes host representation environment inputs (.stream input) xs →
    Writes runtime .streamScan [step, state, inputs] expression →
    Computes host representation environment expression (.stream stateType)
      (Primitive.denote.{0} .streamScan _ _ f s xs)
  | .streamUnfold => ∀ stateType output environment step state f s expression,
    Computes host representation environment step
      (.function stateType (.product none output stateType)) f →
    Computes host representation environment state stateType s →
    Writes runtime .streamUnfold [step, state] expression →
    Computes host representation environment expression (.stream output)
      (Primitive.denote.{0} .streamUnfold _ _ f s)
  | .sequenceUnfold => ∀ stateType output environment step state f s expression,
    Computes host representation environment step
      (.function stateType (.option (.product none output stateType))) f →
    Computes host representation environment state stateType s →
    Writes runtime .sequenceUnfold [step, state] expression →
    Computes host representation environment expression (.sequence output)
      (Primitive.denote.{0} .sequenceUnfold _ _ f s)
  | .resumptionUnfold => ∀ stateType output result environment step state f s expression,
    Computes host representation environment step
      (.function stateType (.sum result (.product none output stateType))) f →
    Computes host representation environment state stateType s →
    Writes runtime .resumptionUnfold [step, state] expression →
    Computes host representation environment expression (.resumption output result)
      (Primitive.denote.{0} .resumptionUnfold _ _ _ f s)
  | .monadPure => ∀ item environment value x expression,
    Computes host representation environment value item x →
    Writes runtime .monadPure [value] expression →
    Computes host representation environment expression (.monadic item)
      (letI := interpretation.monadInstance;
        Primitive.denote.{0} .monadPure interpretation.types.monad _ x)
  | .monadMap => ∀ domain codomain environment function computation f c expression,
    Computes host representation environment function (.function domain codomain) f →
    Computes host representation environment computation (.monadic domain) c →
    Writes runtime .monadMap [function, computation] expression →
    Computes host representation environment expression (.monadic codomain)
      (letI := interpretation.monadInstance;
        Primitive.denote.{0} .monadMap interpretation.types.monad _ _ f c)
  | .monadBind => ∀ domain codomain environment computation function c f expression,
    Computes host representation environment computation (.monadic domain) c →
    Computes host representation environment function (.function domain (.monadic codomain)) f →
    Writes runtime .monadBind [computation, function] expression →
    Computes host representation environment expression (.monadic codomain)
      (letI := interpretation.monadInstance;
        Primitive.denote.{0} .monadBind interpretation.types.monad _ _ c f)
  | .monadMap₂ => ∀ first second codomain environment function left right f x y expression,
    Computes host representation environment function
      (.function first (.function second codomain)) f →
    Computes host representation environment left (.monadic first) x →
    Computes host representation environment right (.monadic second) y →
    Writes runtime .monadMap₂ [function, left, right] expression →
    Computes host representation environment expression (.monadic codomain)
      (letI := interpretation.monadInstance;
        Primitive.denote.{0} .monadMap₂ interpretation.types.monad _ _ _ f x y)
  | .monadicStreamUnfold => ∀ stateType output environment step state f s expression,
    Computes host representation environment step
      (.function stateType (.monadic (.product none output stateType))) f →
    Computes host representation environment state stateType s →
    Writes runtime .monadicStreamUnfold [step, state] expression →
    Computes host representation environment expression (.monadicStream output)
      (letI := interpretation.monadInstance;
        Primitive.denote.{0} .monadicStreamUnfold interpretation.types.monad _ _ f s)
  | .monadicStreamUnfoldOption => ∀ stateType output environment step state f s expression,
    Computes host representation environment step
      (.function stateType (.monadic (.option (.product none output stateType)))) f →
    Computes host representation environment state stateType s →
    Writes runtime .monadicStreamUnfoldOption [step, state] expression →
    Computes host representation environment expression (.monadicStream output)
      (letI := interpretation.monadInstance;
        Primitive.denote.{0} .monadicStreamUnfoldOption interpretation.types.monad _ _ f s)
  | .monadicStreamMapAccum =>
    ∀ stateType input output environment step state inputs f s xs expression,
    Computes host representation environment step
      (.function stateType (.function input (.monadic (.product none output stateType)))) f →
    Computes host representation environment state stateType s →
    Computes host representation environment inputs (.stream input) xs →
    Writes runtime .monadicStreamMapAccum [step, state, inputs] expression →
    Computes host representation environment expression (.monadicStream output)
      (letI := interpretation.monadInstance;
        Primitive.denote.{0} .monadicStreamMapAccum interpretation.types.monad _ _ _ f s xs)
  | .monadicStreamScan => ∀ stateType input environment step state inputs f s xs expression,
    Computes host representation environment step
      (.function stateType (.function input (.monadic stateType))) f →
    Computes host representation environment state stateType s →
    Computes host representation environment inputs (.stream input) xs →
    Writes runtime .monadicStreamScan [step, state, inputs] expression →
    Computes host representation environment expression (.monadicStream stateType)
      (letI := interpretation.monadInstance;
        Primitive.denote.{0} .monadicStreamScan interpretation.types.monad _ _ f s xs)
  | .monadicStreamMap => ∀ domain codomain environment function stream f s expression,
    Computes host representation environment function (.function domain codomain) f →
    Computes host representation environment stream (.monadicStream domain) s →
    Writes runtime .monadicStreamMap [function, stream] expression →
    Computes host representation environment expression (.monadicStream codomain)
      (letI := interpretation.monadInstance;
        Primitive.denote.{0} .monadicStreamMap interpretation.types.monad _ _ f s)
  | .monadicResumptionUnfold =>
    ∀ stateType output result environment step state f s expression,
    Computes host representation environment step
      (.function stateType (.monadic (.sum result (.product none output stateType)))) f →
    Computes host representation environment state stateType s →
    Writes runtime .monadicResumptionUnfold [step, state] expression →
    Computes host representation environment expression (.monadicResumption output result)
      (letI := interpretation.monadInstance;
        Primitive.denote.{0} .monadicResumptionUnfold interpretation.types.monad _ _ _ f s)
  | .sequenceMap => ∀ domain codomain environment function sequence f s expression,
    Computes host representation environment function (.function domain codomain) f →
    Computes host representation environment sequence (.sequence domain) s →
    Writes runtime .sequenceMap [function, sequence] expression →
    Computes host representation environment expression (.sequence codomain)
      (Primitive.denote.{0} .sequenceMap _ _ f s)
  | .streamZip => ∀ firstType secondType environment first second s t expression,
    Computes host representation environment first (.stream firstType) s →
    Computes host representation environment second (.stream secondType) t →
    Writes runtime .streamZip [first, second] expression →
    Computes host representation environment expression
      (.stream (.product none firstType secondType))
      (Primitive.denote.{0} .streamZip _ _ _ Prod.mk s t)
  | .streamCons => ∀ item environment head tail x s expression,
    Computes host representation environment head item x →
    Computes host representation environment tail (.stream item) s →
    Writes runtime .streamCons [head, tail] expression →
    Computes host representation environment expression (.stream item)
      (Primitive.denote.{0} .streamCons _ x s)
  | .streamTail => ∀ item environment stream s expression,
    Computes host representation environment stream (.stream item) s →
    Writes runtime .streamTail [stream] expression →
    Computes host representation environment expression (.stream item)
      (Primitive.denote.{0} .streamTail _ s)
  | .sequenceDestruct => ∀ item environment sequence s expression,
    Computes host representation environment sequence (.sequence item) s →
    Writes runtime .sequenceDestruct [sequence] expression →
    Computes host representation environment expression
      (.option (.product none item (.sequence item)))
      (Primitive.denote.{0} .sequenceDestruct _ s)
  | .streamConst => ∀ item environment value x expression,
    Computes host representation environment value item x →
    Writes runtime .streamConst [value] expression →
    Computes host representation environment expression (.stream item)
      (Primitive.denote.{0} .streamConst _ x)
  | .sequenceNil => ∀ item environment expression,
    Writes runtime .sequenceNil [] expression →
    Computes host representation environment expression (.sequence item)
      (Primitive.denote.{0} .sequenceNil (item.Denotation interpretation.types))
  | .sequenceCons => ∀ item environment head tail x s expression,
    Computes host representation environment head item x →
    Computes host representation environment tail (.sequence item) s →
    Writes runtime .sequenceCons [head, tail] expression →
    Computes host representation environment expression (.sequence item)
      (Primitive.denote.{0} .sequenceCons _ x s)
  | .resumptionOutputs => ∀ item result environment resumption r expression,
    Computes host representation environment resumption (.resumption item result) r →
    Writes runtime .resumptionOutputs [resumption] expression →
    Computes host representation environment expression (.sequence item)
      (Primitive.denote.{0} .resumptionOutputs _ _ r)
  | .monadicResumptionOutputs => ∀ item result environment resumption r expression,
    Computes host representation environment resumption (.monadicResumption item result) r →
    Writes runtime .monadicResumptionOutputs [resumption] expression →
    Computes host representation environment expression (.monadicStream item)
      (letI := interpretation.monadInstance;
        Primitive.denote.{0} .monadicResumptionOutputs interpretation.types.monad _ _ r)
  | .computationFail => ∀ errorType failing, interpretation.failure = some ⟨errorType, failing⟩ →
    ∀ item environment error e expression,
    Computes host representation environment error errorType e →
    Writes runtime .computationFail [error] expression →
    Computes host representation environment expression (.monadic item)
      (letI := failing;
        Primitive.denote.{0} .computationFail _ interpretation.types.monad
          (item.Denotation interpretation.types) e)
  | .monadMapConst => ∀ item discarded environment value computation x c expression,
    Computes host representation environment value item x →
    Computes host representation environment computation (.monadic discarded) c →
    Writes runtime .monadMapConst [value, computation] expression →
    Computes host representation environment expression (.monadic item)
      (letI := interpretation.monadInstance;
        Primitive.denote.{0} .monadMapConst interpretation.types.monad _ _ x c)
  | .monadSeq => ∀ domain codomain environment function thunk f t expression,
    Computes host representation environment function (.monadic (.function domain codomain)) f →
    Computes host representation environment thunk (.function .unit (.monadic domain)) t →
    Writes runtime .monadSeq [function, thunk] expression →
    Computes host representation environment expression (.monadic codomain)
      (letI := interpretation.monadInstance;
        Primitive.denote.{0} .monadSeq interpretation.types.monad _ _ f t)
  | .monadSeqLeft => ∀ item discarded environment first thunk x t expression,
    Computes host representation environment first (.monadic item) x →
    Computes host representation environment thunk (.function .unit (.monadic discarded)) t →
    Writes runtime .monadSeqLeft [first, thunk] expression →
    Computes host representation environment expression (.monadic item)
      (letI := interpretation.monadInstance;
        Primitive.denote.{0} .monadSeqLeft interpretation.types.monad _ _ x t)
  | .monadSeqRight => ∀ item discarded environment first thunk x t expression,
    Computes host representation environment first (.monadic discarded) x →
    Computes host representation environment thunk (.function .unit (.monadic item)) t →
    Writes runtime .monadSeqRight [first, thunk] expression →
    Computes host representation environment expression (.monadic item)
      (letI := interpretation.monadInstance;
        Primitive.denote.{0} .monadSeqRight interpretation.types.monad _ _ x t)
  | .computationTryCatch => ∀ errorType failing,
    interpretation.failure = some ⟨errorType, failing⟩ →
    ∀ item environment computation handler c h expression,
    Computes host representation environment computation (.monadic item) c →
    Computes host representation environment handler (.function errorType (.monadic item)) h →
    Writes runtime .computationTryCatch [computation, handler] expression →
    Computes host representation environment expression (.monadic item)
      (letI := failing;
        Primitive.denote.{0} .computationTryCatch _ interpretation.types.monad
          (item.Denotation interpretation.types) c h)

/-- The rule of the operators of the boolean that holds writes the literal {lit}`true`, so its
assumption holds in the model in every runtime that takes it. -/
theorem assumption_booleanTrue
    (operator : runtime.rule .booleanTrue = Operator.rule .booleanTrue) :
    Assumption runtime host representation .booleanTrue := by
  intro environment expression ⟨template, trust, ruled, instantiated⟩
  rw [operator] at ruled
  simp only [Operator.rule, Realization.implemented.injEq] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  exact ⟨_, .literal, rfl⟩

/-- The rule of the operators of the boolean that does not hold writes the literal {lit}`false`, so
its assumption holds in the model in every runtime that takes it. -/
theorem assumption_booleanFalse
    (operator : runtime.rule .booleanFalse = Operator.rule .booleanFalse) :
    Assumption runtime host representation .booleanFalse := by
  intro environment expression ⟨template, trust, ruled, instantiated⟩
  rw [operator] at ruled
  simp only [Operator.rule, Realization.implemented.injEq] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  exact ⟨_, .literal, rfl⟩

/-- The rule of the operators of the ordering less than writes the literal {lit}`-1`, so its
assumption holds in the model in every runtime that takes it. -/
theorem assumption_orderingLess
    (operator : runtime.rule .orderingLess = Operator.rule .orderingLess) :
    Assumption runtime host representation .orderingLess := by
  intro environment expression ⟨template, trust, ruled, instantiated⟩
  rw [operator] at ruled
  simp only [Operator.rule, Realization.implemented.injEq] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  exact ⟨_, .literal, rfl⟩

/-- The rule of the operators of the ordering equal to writes the literal {lit}`0`, so its
assumption holds in the model in every runtime that takes it. -/
theorem assumption_orderingEqual
    (operator : runtime.rule .orderingEqual = Operator.rule .orderingEqual) :
    Assumption runtime host representation .orderingEqual := by
  intro environment expression ⟨template, trust, ruled, instantiated⟩
  rw [operator] at ruled
  simp only [Operator.rule, Realization.implemented.injEq] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  exact ⟨_, .literal, rfl⟩

/-- The rule of the operators of the ordering greater than writes the literal {lit}`1`, so its
assumption holds in the model in every runtime that takes it. -/
theorem assumption_orderingGreater
    (operator : runtime.rule .orderingGreater = Operator.rule .orderingGreater) :
    Assumption runtime host representation .orderingGreater := by
  intro environment expression ⟨template, trust, ruled, instantiated⟩
  rw [operator] at ruled
  simp only [Operator.rule, Realization.implemented.injEq] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  exact ⟨_, .literal, rfl⟩

/-- The rule of the operators of the choice of three values by an ordering writes {lit}`===` at the
literals of the orderings and {lit}`? :`, so its assumption holds in the model in every runtime
that takes it. -/
theorem assumption_orderingCases
    (operator : runtime.rule .orderingCases = Operator.rule .orderingCases) :
    Assumption runtime host representation .orderingCases := by
  intro type environment ordering less equal greater o x y z expression
    ⟨orderingValue, orderingEvaluates, orderingRepresents⟩
    ⟨lessValue, lessEvaluates, lessRepresents⟩ ⟨equalValue, equalEvaluates, equalRepresents⟩
    ⟨greaterValue, greaterEvaluates, greaterRepresents⟩ ⟨template, trust, ruled, instantiated⟩
  rw [operator] at ruled
  simp only [Operator.rule, Realization.implemented.injEq] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  obtain rfl : orderingValue = .ofLiteral (.ofOrdering o) := orderingRepresents
  cases o
  · exact ⟨_, .conditionalTrue (.compare orderingEvaluates .literal rfl) lessEvaluates,
      lessRepresents⟩
  · exact ⟨_, .conditionalFalse (.compare orderingEvaluates .literal rfl)
      (.conditionalTrue (.compare orderingEvaluates .literal rfl) equalEvaluates),
      equalRepresents⟩
  · exact ⟨_, .conditionalFalse (.compare orderingEvaluates .literal rfl)
      (.conditionalFalse (.compare orderingEvaluates .literal rfl) greaterEvaluates),
      greaterRepresents⟩

/-- The rule of the operators of the conjunction of two booleans writes {lit}`&&`, so its
assumption holds in the model in every runtime that takes it. -/
theorem assumption_booleanAnd
    (operator : runtime.rule .booleanAnd = Operator.rule .booleanAnd) :
    Assumption runtime host representation .booleanAnd := by
  intro environment left right x y expression ⟨leftValue, leftEvaluates, leftRepresents⟩
    ⟨rightValue, rightEvaluates, rightRepresents⟩ ⟨template, trust, ruled, instantiated⟩
  rw [operator] at ruled
  simp only [Operator.rule, Realization.implemented.injEq] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  obtain rfl : leftValue = .boolean x := leftRepresents
  cases x
  · exact ⟨_, .andFalse leftEvaluates, rfl⟩
  · exact ⟨_, .andTrue leftEvaluates rightEvaluates, rightRepresents⟩

/-- The rule of the operators of the disjunction of two booleans writes {lit}`||`, so its
assumption holds in the model in every runtime that takes it. -/
theorem assumption_booleanOr
    (operator : runtime.rule .booleanOr = Operator.rule .booleanOr) :
    Assumption runtime host representation .booleanOr := by
  intro environment left right x y expression ⟨leftValue, leftEvaluates, leftRepresents⟩
    ⟨rightValue, rightEvaluates, rightRepresents⟩ ⟨template, trust, ruled, instantiated⟩
  rw [operator] at ruled
  simp only [Operator.rule, Realization.implemented.injEq] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  obtain rfl : leftValue = .boolean x := leftRepresents
  cases x
  · exact ⟨_, .orFalse leftEvaluates rightEvaluates, rightRepresents⟩
  · exact ⟨_, .orTrue leftEvaluates, rfl⟩

/-- The rule of the operators of the choice of two values by a boolean writes {lit}`? :`, so its
assumption holds in the model in every runtime that takes it. -/
theorem assumption_booleanCond
    (operator : runtime.rule .booleanCond = Operator.rule .booleanCond) :
    Assumption runtime host representation .booleanCond := by
  intro type environment condition whenTrue whenFalse c x y expression
    ⟨conditionValue, conditionEvaluates, conditionRepresents⟩
    ⟨trueValue, trueEvaluates, trueRepresents⟩ ⟨falseValue, falseEvaluates, falseRepresents⟩
    ⟨template, trust, ruled, instantiated⟩
  rw [operator] at ruled
  simp only [Operator.rule, Realization.implemented.injEq] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  obtain rfl : conditionValue = .boolean c := conditionRepresents
  cases c
  · exact ⟨_, .conditionalFalse conditionEvaluates falseEvaluates, falseRepresents⟩
  · exact ⟨_, .conditionalTrue conditionEvaluates trueEvaluates, trueRepresents⟩

/-- The rule of the operators of the negation of a boolean writes {lit}`!`, so its assumption holds
in the model in every runtime that takes it. -/
theorem assumption_booleanNot
    (operator : runtime.rule .booleanNot = Operator.rule .booleanNot) :
    Assumption runtime host representation .booleanNot := by
  intro environment boolean x expression ⟨value, evaluates, represents⟩
    ⟨template, trust, ruled, instantiated⟩
  rw [operator] at ruled
  simp only [Operator.rule, Realization.implemented.injEq] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  obtain rfl : value = .boolean x := represents
  exact ⟨_, .not evaluates, rfl⟩

/-- The rule of the operators of the material implication of two booleans writes {lit}`!a || b`, so
its assumption holds in the model in every runtime that takes it. -/
theorem assumption_booleanImplies
    (operator : runtime.rule .booleanImplies = Operator.rule .booleanImplies) :
    Assumption runtime host representation .booleanImplies := by
  intro environment left right x y expression ⟨leftValue, leftEvaluates, leftRepresents⟩
    ⟨rightValue, rightEvaluates, rightRepresents⟩ ⟨template, trust, ruled, instantiated⟩
  rw [operator] at ruled
  simp only [Operator.rule, Realization.implemented.injEq] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  obtain rfl : leftValue = .boolean x := leftRepresents
  obtain rfl : rightValue = .boolean y := rightRepresents
  cases x
  · exact ⟨_, .orTrue (.not leftEvaluates),
      congrArg JavaScript.Value.boolean (by cases y <;> decide)⟩
  · exact ⟨_, .orFalse (.not leftEvaluates) rightEvaluates,
      congrArg JavaScript.Value.boolean (by cases y <;> decide)⟩

/-- The rule of the operators of the exclusive or of two booleans writes {lit}`!==`, so its
assumption holds in the model in every runtime that takes it. -/
theorem assumption_booleanExclusiveOr
    (operator : runtime.rule .booleanExclusiveOr = Operator.rule .booleanExclusiveOr) :
    Assumption runtime host representation .booleanExclusiveOr := by
  intro environment left right x y expression ⟨leftValue, leftEvaluates, leftRepresents⟩
    ⟨rightValue, rightEvaluates, rightRepresents⟩ ⟨template, trust, ruled, instantiated⟩
  rw [operator] at ruled
  simp only [Operator.rule, Realization.implemented.injEq] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  obtain rfl : leftValue = .boolean x := leftRepresents
  obtain rfl : rightValue = .boolean y := rightRepresents
  exact ⟨_, .compare leftEvaluates rightEvaluates rfl,
    congrArg JavaScript.Value.boolean (by cases x <;> cases y <;> decide)⟩

/-- The rule of the operators of the equivalence of two booleans writes {lit}`===`, so its
assumption holds in the model in every runtime that takes it. -/
theorem assumption_booleanEquivalent
    (operator : runtime.rule .booleanEquivalent = Operator.rule .booleanEquivalent) :
    Assumption runtime host representation .booleanEquivalent := by
  intro environment left right x y expression ⟨leftValue, leftEvaluates, leftRepresents⟩
    ⟨rightValue, rightEvaluates, rightRepresents⟩ ⟨template, trust, ruled, instantiated⟩
  rw [operator] at ruled
  simp only [Operator.rule, Realization.implemented.injEq] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  obtain rfl : leftValue = .boolean x := leftRepresents
  obtain rfl : rightValue = .boolean y := rightRepresents
  exact ⟨_, .compare leftEvaluates rightEvaluates rfl,
    congrArg JavaScript.Value.boolean (by cases x <;> cases y <;> decide)⟩

/-- The rule of the operators of the difference of two booleans writes {lit}`a && !b`, so its
assumption holds in the model in every runtime that takes it. -/
theorem assumption_booleanDifference
    (operator : runtime.rule .booleanDifference = Operator.rule .booleanDifference) :
    Assumption runtime host representation .booleanDifference := by
  intro environment left right x y expression ⟨leftValue, leftEvaluates, leftRepresents⟩
    ⟨rightValue, rightEvaluates, rightRepresents⟩ ⟨template, trust, ruled, instantiated⟩
  rw [operator] at ruled
  simp only [Operator.rule, Realization.implemented.injEq] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  obtain rfl : leftValue = .boolean x := leftRepresents
  obtain rfl : rightValue = .boolean y := rightRepresents
  cases x
  · exact ⟨_, .andFalse leftEvaluates,
      congrArg JavaScript.Value.boolean (by cases y <;> decide)⟩
  · exact ⟨_, .andTrue leftEvaluates (.not rightEvaluates),
      congrArg JavaScript.Value.boolean (by cases y <;> decide)⟩

/-- The rule of the operators of the order of two natural numbers writes {lit}`<=`, so its
assumption holds in the model in every runtime that takes it. -/
theorem assumption_naturalLessEqual
    (operator : runtime.rule .naturalLessEqual = Operator.rule .naturalLessEqual) :
    Assumption runtime host representation .naturalLessEqual := by
  intro environment left right x y expression ⟨leftValue, leftEvaluates, leftRepresents⟩
    ⟨rightValue, rightEvaluates, rightRepresents⟩ ⟨template, trust, ruled, instantiated⟩
  rw [operator] at ruled
  simp only [Operator.rule, Realization.implemented.injEq] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  obtain rfl : leftValue = .number (Int.ofNat x) := leftRepresents
  obtain rfl : rightValue = .number (Int.ofNat y) := rightRepresents
  exact ⟨_, .compare leftEvaluates rightEvaluates rfl,
    congrArg JavaScript.Value.boolean (decide_eq_decide.mpr Int.ofNat_le)⟩

/-- The rule of the operators of the equality of two characters writes {lit}`===`, so its
assumption holds in the model in every runtime that takes it. -/
theorem assumption_characterEquals
    (operator : runtime.rule .characterEquals = Operator.rule .characterEquals) :
    Assumption runtime host representation .characterEquals := by
  intro environment left right (x : Char) (y : Char) expression
    ⟨leftValue, leftEvaluates, leftRepresents⟩ ⟨rightValue, rightEvaluates, rightRepresents⟩
    ⟨template, trust, ruled, instantiated⟩
  rw [operator] at ruled
  simp only [Operator.rule, Realization.implemented.injEq] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  obtain rfl : leftValue = .string (String.singleton x) := leftRepresents
  obtain rfl : rightValue = .string (String.singleton y) := rightRepresents
  refine ⟨_, .compare leftEvaluates rightEvaluates rfl, ?_⟩
  change JavaScript.Value.boolean (String.singleton x == String.singleton y) =
    .boolean (x == y)
  simp [String.singleton_inj]

/-- The rule of the operators of the inequality of two characters writes {lit}`!==`, so its
assumption holds in the model in every runtime that takes it. -/
theorem assumption_characterNotEquals
    (operator : runtime.rule .characterNotEquals = Operator.rule .characterNotEquals) :
    Assumption runtime host representation .characterNotEquals := by
  intro environment left right (x : Char) (y : Char) expression
    ⟨leftValue, leftEvaluates, leftRepresents⟩ ⟨rightValue, rightEvaluates, rightRepresents⟩
    ⟨template, trust, ruled, instantiated⟩
  rw [operator] at ruled
  simp only [Operator.rule, Realization.implemented.injEq] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  obtain rfl : leftValue = .string (String.singleton x) := leftRepresents
  obtain rfl : rightValue = .string (String.singleton y) := rightRepresents
  refine ⟨_, .compare leftEvaluates rightEvaluates rfl, ?_⟩
  change JavaScript.Value.boolean (!(String.singleton x == String.singleton y)) =
    .boolean (x != y)
  by_cases same : x = y
  · simp [same]
  · have differ : String.singleton x ≠ String.singleton y := fun equal ↦
      same (String.singleton_inj.mp equal)
    rw [beq_eq_false_iff_ne.mpr differ, bne_iff_ne.mpr same]
    rfl

/-- The assumption of a primitive holds in a runtime where it holds in another runtime whose rule of
the primitive is the same. -/
theorem assumption_iff_of_rule_eq {other : JavaScript.Runtime} {primitive : Primitive}
    (same : runtime.rule primitive = other.rule primitive) :
    Assumption runtime host representation primitive ↔
      Assumption other host representation primitive := by
  have writes : ∀ arguments expression, Writes runtime primitive arguments expression ↔
      Writes other primitive arguments expression := fun _ _ ↦ by simp only [Writes, same]
  cases primitive <;> simp only [Assumption, writes]

/-- The assumption of a primitive that a runtime does not implement holds, as its rule writes no
expression. -/
theorem assumption_of_unavailable {primitive : Primitive} {reason : String}
    (unavailable : runtime.rule primitive = .unavailable reason) :
    Assumption runtime host representation primitive := by
  have writes : ∀ arguments expression, ¬Writes runtime primitive arguments expression :=
    fun _ _ ⟨_, _, ruled, _⟩ ↦ by rw [unavailable] at ruled; cases ruled
  cases primitive
  case computationFail =>
    simp [JavaScript.Runtime.rule, Implementation.realization] at unavailable
  all_goals simp [Assumption, writes]

/-- The assumption of a primitive holds in a runtime whose rule of the primitive is the rule of the
operators, as the model proves the rule of every primitive that an operator or a literal implements
and the rule of the operators writes no expression of any other. -/
theorem assumption_of_operator {primitive : Primitive}
    (operator : runtime.rule primitive = Operator.rule primitive) :
    Assumption runtime host representation primitive := by
  cases primitive
  case booleanTrue => exact assumption_booleanTrue runtime host representation operator
  case booleanFalse => exact assumption_booleanFalse runtime host representation operator
  case booleanAnd => exact assumption_booleanAnd runtime host representation operator
  case booleanOr => exact assumption_booleanOr runtime host representation operator
  case booleanCond => exact assumption_booleanCond runtime host representation operator
  case booleanNot => exact assumption_booleanNot runtime host representation operator
  case booleanImplies => exact assumption_booleanImplies runtime host representation operator
  case booleanExclusiveOr =>
    exact assumption_booleanExclusiveOr runtime host representation operator
  case booleanEquivalent =>
    exact assumption_booleanEquivalent runtime host representation operator
  case booleanDifference =>
    exact assumption_booleanDifference runtime host representation operator
  case naturalLessEqual => exact assumption_naturalLessEqual runtime host representation operator
  case characterEquals => exact assumption_characterEquals runtime host representation operator
  case characterNotEquals =>
    exact assumption_characterNotEquals runtime host representation operator
  case orderingLess => exact assumption_orderingLess runtime host representation operator
  case orderingEqual => exact assumption_orderingEqual runtime host representation operator
  case orderingGreater => exact assumption_orderingGreater runtime host representation operator
  case orderingCases => exact assumption_orderingCases runtime host representation operator
  all_goals exact assumption_of_unavailable runtime host representation operator

end Translator.Correctness.Target.JavaScript
