/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Semantics
public import Translator.Target.JavaScript.Erasure

/-!
# Erasure

The module defines the erasure of the types of a value of JavaScript, which erases the code of
every closure that the value holds, and of a host, whose functions give the erasure of what the
host gives, and proves that the erasure of the types keeps the evaluation: where an expression
evaluates to a value, its erasure evaluates, in the erasure of the environment and of the host, to
the erasure of the value, and alike for a call, the body of a function, the statements of a block,
and a declaration of a module.

## Implementation Notes

A closure holds the code of an arrow function, and a host receives closures as arguments, so the
theorem relates the values up to their erasure rather than by their equality, and the erased host
gives a call of the erasure of a function the erasure of what the host gives the function.

The erased host gives a call its value whatever the value of {lit}`this`, as the erasure of a call
of a generic method, which the model calls with {lit}`undefined` as {lit}`this`, is the call of
the method, which JavaScript calls with its object, and an arrow function reads no {lit}`this`.
-/

@[expose] public section

namespace Translator.Target.JavaScript

open JavaScript

mutual

/-- Gives a value with the code of every closure that it holds without its types. -/
def Value.erase : Value → Value
  | .undefined => .undefined
  | .boolean value => .boolean value
  | .number value => .number value
  | .bigInt value => .bigInt value
  | .string value => .string value
  | .array elements => .array (Value.eraseAll elements)
  | .object properties => .object (Value.eraseBindings properties)
  | .closure environment parameters body =>
    .closure (Value.eraseBindings environment) (parameters.map Parameter.erase) body.erase
  | .host identity held => .host identity (Value.eraseAll held)

/-- Gives values without their types, in order. -/
def Value.eraseAll : List Value → List Value
  | [] => []
  | value :: rest => value.erase :: Value.eraseAll rest

/-- Gives the values of names without their types, in order. -/
def Value.eraseBindings : List (String × Value) → List (String × Value)
  | [] => []
  | (name, value) :: rest => (name, value.erase) :: Value.eraseBindings rest

end

/-- The host whose functions and properties give, at the erasures of what the host takes, the
erasure of what it gives, whatever the value of {lit}`this`. -/
def Host.erase (host : Host) : Host where
  symbol symbol := (host.symbol symbol).erase
  call function _ arguments result := ∃ original this originals given,
    host.call original this originals given ∧ function = original.erase ∧
      arguments = Value.eraseAll originals ∧ result = given.erase
  member value name result := ∃ original given,
    host.member original name given ∧ value = original.erase ∧ result = given.erase

variable {host : Host}

/-- The erasure of an environment binds every name to the erasure of its value. -/
theorem lookup_eraseBindings {environment : Environment} {name : String} :
    (Value.eraseBindings environment).lookup name = (environment.lookup name).map Value.erase := by
  induction environment with
  | nil => rfl
  | cons binding rest ih =>
    obtain ⟨bound, value⟩ := binding
    simp only [Value.eraseBindings, List.lookup]
    split <;> simp_all

/-- The erasure of two environments one after the other is the erasures one after the other. -/
theorem eraseBindings_append {first second : Environment} :
    Value.eraseBindings (first ++ second) =
      Value.eraseBindings first ++ Value.eraseBindings second := by
  induction first with
  | nil => rfl
  | cons binding rest ih =>
    obtain ⟨_, _⟩ := binding
    simp [Value.eraseBindings, ih]

/-- The erasure of the reverse of bindings is the reverse of their erasure. -/
theorem eraseBindings_reverse {bindings : Environment} :
    Value.eraseBindings bindings.reverse = (Value.eraseBindings bindings).reverse := by
  induction bindings with
  | nil => rfl
  | cons binding rest ih =>
    obtain ⟨_, _⟩ := binding
    simp [Value.eraseBindings, eraseBindings_append, ih]

/-- The erasure of an element of values, {lit}`undefined` past their end, is the element of their
erasure. -/
theorem getD_eraseAll {values : List Value} {position : ℕ} :
    (Value.eraseAll values).getD position .undefined = (values.getD position .undefined).erase := by
  induction values generalizing position with
  | nil => rfl
  | cons value rest ih =>
    cases position with
    | zero => rfl
    | succ position => exact ih

/-- The value of a literal is its own erasure. -/
theorem erase_ofLiteral {literal : Literal} :
    (Value.ofLiteral literal).erase = .ofLiteral literal := by
  cases literal <;> rfl

/-- An operator of comparison gives at the erasures of two values what it gives at the values. -/
theorem compare?_erase {operator : BinaryOperator} {left right : Value} :
    compare? operator left.erase right.erase = compare? operator left right := by
  cases operator <;> cases left <;> cases right <;> rfl

mutual

/-- A pattern binds the erasure of a value to the erasures of the values that it binds the value
to. -/
theorem bind?_erase : ∀ {binding : Binding} {value : Value},
    bind? binding value.erase = (bind? binding value).map Value.eraseBindings
  | .identifier _, _ => rfl
  | .array _, .array _ => bindElements?_erase
  | .object _, .object _ => bindProperties?_erase
  | .array _, .undefined | .array _, .boolean _ | .array _, .number _ | .array _, .bigInt _
  | .array _, .string _ | .array _, .object _ | .array _, .closure .. | .array _, .host ..
  | .object _, .undefined | .object _, .boolean _ | .object _, .number _
  | .object _, .bigInt _ | .object _, .string _ | .object _, .array _ | .object _, .closure ..
  | .object _, .host .. => rfl

/-- The patterns of the elements of an array bind the erasures of values to the erasures of the
values that they bind the values to. -/
theorem bindElements?_erase : ∀ {bindings : List Binding} {values : List Value},
    bindElements? bindings (Value.eraseAll values) =
      (bindElements? bindings values).map Value.eraseBindings
  | [], _ => rfl
  | binding :: rest, values => by
    have head : (Value.eraseAll values).headD .undefined = (values.headD .undefined).erase := by
      cases values <;> rfl
    have tail : (Value.eraseAll values).tail = Value.eraseAll values.tail := by
      cases values <;> rfl
    simp only [bindElements?, head, tail, bind?_erase, bindElements?_erase]
    cases bind? binding (values.headD .undefined) <;>
      cases bindElements? rest values.tail <;> simp [eraseBindings_append]

/-- The patterns of the properties of an object bind the erasures of properties to the erasures of
the values that they bind the properties to. -/
theorem bindProperties?_erase : ∀ {bindings : List (String × Binding)} {values : Environment},
    bindProperties? bindings (Value.eraseBindings values) =
      (bindProperties? bindings values).map Value.eraseBindings
  | [], _ => rfl
  | (name, binding) :: rest, values => by
    simp only [bindProperties?, lookup_eraseBindings]
    cases values.lookup name with
    | none => rfl
    | some value =>
      simp only [Option.map_some, Option.bind_eq_bind, Option.bind_some, bind?_erase,
        bindProperties?_erase]
      cases bind? binding value <;> cases bindProperties? rest values <;>
        simp [eraseBindings_append]

end

/-- The parameters of a function without their types bind the erasures of arguments to the
erasures of the values that the parameters bind the arguments to. -/
theorem bindParameters?_erase : ∀ {parameters : List Parameter} {values : List Value},
    bindParameters? (parameters.map Parameter.erase) (Value.eraseAll values) =
      (bindParameters? parameters values).map Value.eraseBindings
  | [], _ => rfl
  | .mk binding _ :: rest, values => by
    have head : (Value.eraseAll values).headD .undefined = (values.headD .undefined).erase := by
      cases values <;> rfl
    have tail : (Value.eraseAll values).tail = Value.eraseAll values.tail := by
      cases values <;> rfl
    simp only [List.map_cons, Parameter.erase, bindParameters?, head, tail, bind?_erase,
      bindParameters?_erase]
    cases bind? binding (values.headD .undefined) <;>
      cases bindParameters? rest values.tail <;> simp [eraseBindings_append]

/-- The erasure of a value holds a property of a name of the erasure of the value of the property
of the value, in the erased host. -/
theorem property_erase {whole : Value} {name : String} {value : Value}
    (held : host.Property whole name value) : host.erase.Property whole.erase name value.erase := by
  cases whole with
  | object properties =>
    change (Value.eraseBindings properties).lookup name = some value.erase
    rw [lookup_eraseBindings, show properties.lookup name = some value from held]
    rfl
  | _ => exact ⟨_, _, held, rfl, rfl⟩

/-- The erasure of a value is no closure where the value is none. -/
theorem erase_ne_closure {function : Value}
    (notClosure : ∀ captured parameters body, function ≠ .closure captured parameters body) :
    ∀ captured parameters body, function.erase ≠ .closure captured parameters body := by
  cases function with
  | closure captured parameters body => exact absurd rfl (notClosure captured parameters body)
  | _ => intro _ _ _ equal; cases equal

/-- The call of an expression evaluates to what the call of the value of the expression gives at
every value of {lit}`this`. -/
theorem evaluates_call_of_calls {environment : Environment} :
    ∀ {callee : Expression} {arguments : List Expression} {function result : Value}
      {values : List Value},
    Evaluates host environment callee function → EvaluatesAll host environment arguments values →
    (∀ this, Calls host function this values result) →
    Evaluates host environment (.call callee arguments) result
  | .member _ _, _, _, _, _, evaluated, arguments, calls => by
    cases evaluated with
    | member whole held => exact .method whole held arguments (calls _)
  | .parenthesized _, _, _, _, _, evaluated, arguments, calls => by
    cases evaluated with
    | parenthesized evaluated =>
      exact .callParenthesized (evaluates_call_of_calls evaluated arguments calls)
  | .identifier _, _, _, _, _, evaluated, arguments, calls
  | .symbol _, _, _, _, _, evaluated, arguments, calls
  | .literal _, _, _, _, _, evaluated, arguments, calls
  | .element _ _, _, _, _, _, evaluated, arguments, calls
  | .call _ _, _, _, _, _, evaluated, arguments, calls
  | .instantiation _ _, _, _, _, _, evaluated, arguments, calls
  | .arrow _ _ _ _ _, _, _, _, _, evaluated, arguments, calls
  | .object _, _, _, _, _, evaluated, arguments, calls
  | .array _, _, _, _, _, evaluated, arguments, calls
  | .not _, _, _, _, _, evaluated, arguments, calls
  | .asConst _, _, _, _, _, evaluated, arguments, calls
  | .binary _ _ _, _, _, _, _, evaluated, arguments, calls
  | .conditional _ _ _, _, _, _, _, evaluated, arguments, calls =>
    .call (by simp) (by simp) evaluated arguments (calls .undefined)

mutual

/-- The erasure of an expression evaluates, in the erasures of the environment and of the host, to
the erasure of the value that the expression evaluates to. -/
theorem evaluates_erase : ∀ {environment : Environment} {expression : Expression} {value : Value},
    Evaluates host environment expression value →
      Evaluates host.erase (Value.eraseBindings environment) expression.erase value.erase
  | _, _, _, .identifier looked => .identifier (by rw [lookup_eraseBindings, looked]; rfl)
  | _, _, _, .undefined looked => .undefined (by rw [lookup_eraseBindings, looked]; rfl)
  | _, _, _, .symbol => .symbol
  | _, _, _, .literal => by
    rw [erase_ofLiteral]
    exact .literal
  | _, _, _, .member whole held => .member (evaluates_erase whole) (property_erase held)
  | _, _, _, .element object index => getD_eraseAll ▸
    .element (evaluates_erase object) (evaluates_erase index)
  | _, _, _, .call _ _ callee arguments called =>
    evaluates_call_of_calls (evaluates_erase callee) (evaluatesAll_erase arguments)
      (calls_erase called)
  | _, _, _, .method whole held arguments called =>
    .method (evaluates_erase whole) (property_erase held) (evaluatesAll_erase arguments)
      (calls_erase called _)
  | _, _, _, .callParenthesized called => .callParenthesized (evaluates_erase called)
  | _, _, _, .instantiation evaluated => (evaluates_erase evaluated :)
  | _, _, _, .arrow => .arrow
  | _, _, _, .object properties => by
    have evaluated := Evaluates.object (evaluatesProperties_erase properties)
    rw [← eraseBindings_reverse] at evaluated
    exact evaluated
  | _, _, _, .array elements => .array (evaluatesAll_erase elements)
  | _, _, _, .not operand => .not (evaluates_erase operand)
  | _, _, _, .parenthesized evaluated => .parenthesized (evaluates_erase evaluated)
  | _, _, _, .asConst evaluated => (evaluates_erase evaluated :)
  | _, _, _, .andFalse left => .andFalse (evaluates_erase left)
  | _, _, _, .andTrue left right => .andTrue (evaluates_erase left) (evaluates_erase right)
  | _, _, _, .orTrue left => .orTrue (evaluates_erase left)
  | _, _, _, .orFalse left right => .orFalse (evaluates_erase left) (evaluates_erase right)
  | _, _, _, .compare left right compared =>
    .compare (evaluates_erase left) (evaluates_erase right) (compare?_erase.trans compared)
  | _, _, _, .conditionalTrue condition whenTrue =>
    .conditionalTrue (evaluates_erase condition) (evaluates_erase whenTrue)
  | _, _, _, .conditionalFalse condition whenFalse =>
    .conditionalFalse (evaluates_erase condition) (evaluates_erase whenFalse)

/-- The erasures of expressions evaluate to the erasures of their values, in order. -/
theorem evaluatesAll_erase : ∀ {environment : Environment} {expressions : List Expression}
    {values : List Value},
    EvaluatesAll host environment expressions values →
      EvaluatesAll host.erase (Value.eraseBindings environment) (Expression.eraseAll expressions)
        (Value.eraseAll values)
  | _, _, _, .nil => .nil
  | _, _, _, .cons first rest => .cons (evaluates_erase first) (evaluatesAll_erase rest)

/-- The erasures of properties evaluate to the erasures of their values, in order. -/
theorem evaluatesProperties_erase : ∀ {environment : Environment} {properties : List Property}
    {values : List (String × Value)},
    EvaluatesProperties host environment properties values →
      EvaluatesProperties host.erase (Value.eraseBindings environment)
        (Property.eraseAll properties) (Value.eraseBindings values)
  | _, _, _, .nil => .nil
  | _, _, _, .cons first rest => .cons (evaluates_erase first) (evaluatesProperties_erase rest)

/-- The call of the erasure of a function at the erasures of arguments gives, in the erased host
and at every value of {lit}`this`, the erasure of what the call of the function gives. -/
theorem calls_erase : ∀ {function this : Value} {arguments : List Value} {result : Value},
    Calls host function this arguments result →
      ∀ other, Calls host.erase function.erase other (Value.eraseAll arguments) result.erase
  | _, _, _, _, .closure bound gives, _ =>
    .closure (by rw [bindParameters?_erase, bound]; rfl)
      (eraseBindings_append ▸ evaluatesBody_erase gives)
  | _, _, _, _, .host notClosure called, _ =>
    .host (erase_ne_closure notClosure) ⟨_, _, _, _, called, rfl, rfl, rfl⟩

/-- The erasure of the body of an arrow function gives the erasure of what the body gives. -/
theorem evaluatesBody_erase : ∀ {environment : Environment} {body : Body} {value : Value},
    EvaluatesBody host environment body value →
      EvaluatesBody host.erase (Value.eraseBindings environment) body.erase value.erase
  | _, _, _, .expression evaluated => .expression (evaluates_erase evaluated)
  | _, _, _, .block statements => .block (evaluatesStatements_erase statements)

/-- The erasures of statements return the erasure of what the statements return. -/
theorem evaluatesStatements_erase : ∀ {environment : Environment} {statements : List Statement}
    {value : Value},
    EvaluatesStatements host environment statements value →
      EvaluatesStatements host.erase (Value.eraseBindings environment)
        (Statement.eraseAll statements) value.erase
  | _, _, _, .constant evaluated rest =>
    .constant (evaluates_erase evaluated) (evaluatesStatements_erase rest)
  | _, _, _, .return evaluated => .return (evaluates_erase evaluated)
  | _, _, _, .returnWhenTrue condition evaluated =>
    .returnWhenTrue (evaluates_erase condition) (evaluates_erase evaluated)
  | _, _, _, .returnWhenFalse condition rest =>
    .returnWhenFalse (evaluates_erase condition) (evaluatesStatements_erase rest)

end

/-- The erasure of a declaration of a module gives its name, in the erasures of the environment
and of the host, the erasure of the value that the declaration gives it. -/
theorem declares_erase {environment : Environment} {statement erased : Statement} {value : Value}
    (declared : Declares host environment statement value)
    (erasure : statement.erase = some erased) :
    Declares host.erase (Value.eraseBindings environment) erased value.erase := by
  cases declared with
  | constant evaluated =>
    cases erasure
    exact .constant (evaluates_erase evaluated)
  | function =>
    cases erasure
    exact .function

end Translator.Target.JavaScript
