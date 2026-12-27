/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Core.Semantics.Term
public import Translator.Target.Python.Rule
public import Translator.Target.Python.Semantics

/-!
# Rule

The module defines the value of Python that represents a value of Lean, and proves that every rule
of the target Python keeps the meaning of its primitive.

## Implementation Notes

A boolean, a natural number, an integer, and a rational number take a value of Python, and a value
of every other semantic type takes none, so a statement about a term of another type holds of no
expression. A natural number and an integer take the integers of Python alike.

The integer of a literal means nothing outside its literal in the core, so the relation of a term
to its expression states the expression of such an integer beside the meaning that it keeps.
-/

@[expose] public section

namespace Translator.Correctness.Target.Python

open Core hiding Value
open Translator.Target Translator.Target.Python

/-- Gives the value of Python that represents a value of Lean of a semantic type, or none where the
target writes no value of the type. -/
def represent? {types : Types} : (type : SemanticType) → type.Denotation types → Option Value
  | .boolean, x => some (.boolean x)
  | .natural, x => some (.integer (Int.ofNat x))
  | .integer, x => some (.integer x)
  | .rational, x => some (.fraction x)
  | _, _ => none

variable {interpretation : Interpretation}

/-- Tells whether an expression keeps the meaning of a term in a context: wherever the term means a
value of Lean, the expression evaluates in an environment to the value of Python that represents
it. -/
def Keeps (functions : Functions) (environment : Environment) (context : Context)
    (values : context.Denotation interpretation.types) (term : Term) (expression : Expression) :
    Prop :=
  ∀ type meaning, Term.denote interpretation context term type = some meaning →
    ∃ value, represent? type (meaning values) = some value ∧
      expression.evaluate? functions environment = some value

/-- Tells whether an expression keeps the meaning of a term in a context and is the integer of the
term where the term is the integer of a literal. -/
def Writes (functions : Functions) (environment : Environment) (context : Context)
    (values : context.Denotation interpretation.types) (term : Term) (expression : Expression) :
    Prop :=
  Keeps functions environment context values term expression ∧
    ∀ value, term = .natural value → expression = .integer value

/-- The remainder of two integers in Lean is the remainder that takes the sign of the divisor at the
absolute value of the divisor, $`x \bmod y = x \bmod \lvert y \rvert`. -/
theorem fmod_abs (x y : ℤ) : x.fmod |y| = x % y := by
  rw [Int.fmod_eq_emod_of_nonneg _ (abs_nonneg y), Int.emod_abs]

/-- The difference of two natural numbers in Lean is the difference of the integers that is at least
zero, $`\max(x - y, 0)`. -/
theorem max_natCast_sub (x y : ℕ) : max ((x : ℤ) - y) 0 = ((x - y : ℕ) : ℤ) := by
  omega

section Zero

variable {functions : Functions} {environment : Environment} {divisor whenZero divided : Expression}
  {result : Option Value}

/-- The integer of the literal of a positive number is positive. -/
theorem pos_of_isPositiveLiteral {y : ℤ} (literal : isPositiveLiteral divisor)
    (evaluated : divisor.evaluate? functions environment = some (.integer y)) : 0 < y := by
  revert evaluated
  fun_cases isPositiveLiteral divisor
  · simp [Expression.evaluate?]
    omega
  · simp [Expression.evaluate?, Expression.evaluateAll?, LibraryFunction.apply?]
  · simp_all [isPositiveLiteral]

/-- The rational number of the literal of a positive number is not zero. -/
theorem ne_zero_of_isPositiveLiteral {y : ℚ} (literal : isPositiveLiteral divisor)
    (evaluated : divisor.evaluate? functions environment = some (.fraction y)) : y ≠ 0 := by
  revert evaluated
  fun_cases isPositiveLiteral divisor
  · simp [Expression.evaluate?]
  · simp only [Expression.evaluate?, Expression.evaluateAll?, LibraryFunction.apply?,
      Option.bind_some, Option.some.injEq, Value.fraction.injEq]
    rintro rfl
    positivity
  · simp_all [isPositiveLiteral]

/-- An expression that divides by an integer gives the value of the division where the integer is
not zero, and the value of the other expression where it is. -/
theorem evaluate?_unlessZero_integer {y : ℤ}
    (evaluated : divisor.evaluate? functions environment = some (.integer y))
    (zero : y = 0 → whenZero.evaluate? functions environment = result)
    (nonzero : y ≠ 0 → divided.evaluate? functions environment = result) :
    (unlessZero divisor (.integer 0) whenZero divided).evaluate? functions environment =
      result := by
  unfold unlessZero
  split
  · rename_i literal
    exact nonzero (pos_of_isPositiveLiteral literal evaluated).ne'
  · by_cases equal : y = 0
    · simpa [Expression.evaluate?, evaluated, Comparison.apply?, equal] using zero equal
    · simpa [Expression.evaluate?, evaluated, Comparison.apply?, equal] using nonzero equal

/-- An expression that divides by a rational number gives the value of the division where the number
is not zero, and the value of the other expression where it is. -/
theorem evaluate?_unlessZero_fraction {y : ℚ}
    (evaluated : divisor.evaluate? functions environment = some (.fraction y))
    (isZero : y = 0 → whenZero.evaluate? functions environment = result)
    (nonzero : y ≠ 0 → divided.evaluate? functions environment = result) :
    (unlessZero divisor zero whenZero divided).evaluate? functions environment = result := by
  unfold unlessZero
  split
  · rename_i literal
    exact nonzero (ne_zero_of_isPositiveLiteral literal evaluated)
  · by_cases equal : y = 0
    · simpa [Expression.evaluate?, Expression.evaluateAll?, LibraryFunction.apply?, evaluated,
        Comparison.apply?, zero, equal] using isZero equal
    · simpa [Expression.evaluate?, Expression.evaluateAll?, LibraryFunction.apply?, evaluated,
        Comparison.apply?, zero, equal] using nonzero equal

/-- The absolute value of an integer has the value $`\lvert y \rvert`. -/
theorem evaluate?_absoluteOf {y : ℤ}
    (evaluated : divisor.evaluate? functions environment = some (.integer y)) :
    (absoluteOf divisor).evaluate? functions environment = some (.integer |y|) := by
  unfold absoluteOf
  split
  · rename_i literal
    rw [evaluated, abs_of_pos (pos_of_isPositiveLiteral literal evaluated)]
  · simp [Expression.evaluate?, Expression.evaluateAll?, LibraryFunction.apply?, evaluated]

/-- The power of a rational number has the value of the power of Lean, $`x ^ n`, which is zero where
the number is zero and the exponent is negative. -/
theorem evaluate?_powerOf {base exponent : Expression} {x : ℚ} {n : ℤ}
    (baseEvaluated : base.evaluate? functions environment = some (.fraction x))
    (exponentEvaluated : exponent.evaluate? functions environment = some (.integer n)) :
    (powerOf base exponent).evaluate? functions environment = some (.fraction (x ^ n)) := by
  fun_cases powerOf base exponent
  · cases exponentEvaluated
    simp [Expression.evaluate?, baseEvaluated, BinaryOperator.apply?]
  · by_cases isZero : x = 0 <;> by_cases negative : n < 0
    · simp [Expression.evaluate?, Expression.evaluateAll?, LibraryFunction.apply?,
        Comparison.apply?, zero, baseEvaluated, exponentEvaluated, isZero, negative,
        zero_zpow n negative.ne]
    all_goals simp [Expression.evaluate?, Expression.evaluateAll?, LibraryFunction.apply?,
      BinaryOperator.apply?, Comparison.apply?, zero, baseEvaluated, exponentEvaluated, isZero,
      negative]

end Zero

variable {functions : Functions} {environment : Environment} {context : Context}
  {values : context.Denotation interpretation.types}

/-- The expression that a rule gives a primitive keeps the meaning of the primitive, given that the
expressions of its arguments keep the meanings of its arguments. -/
theorem keeps_of_write? {primitive : Primitive} {terms : List Term} {written : List Expression}
    {expression : Expression}
    (arguments : List.Forall₂ (Writes functions environment context values) terms written)
    (rule : (Language.python.rule primitive).write? written = some expression) :
    Keeps functions environment context values (.primitive primitive terms) expression := by
  intro type meaning denoted
  cases primitive
  case booleanTrue | booleanFalse =>
    cases arguments <;> cases rule
    cases type <;> cases denoted
    exact ⟨_, rfl, rfl⟩
  case integerLiteral | rationalLiteral =>
    rcases arguments with _ | @⟨term, _, _, _, ⟨-, first⟩, _ | _⟩ <;> cases rule
    cases term <;> cases type <;> cases denoted
    cases first _ rfl
    exact ⟨_, rfl, by simp [Expression.evaluate?, Expression.evaluateAll?,
      LibraryFunction.apply?, Primitive.denote]⟩
  case rationalFraction =>
    rcases arguments with _ | @⟨left, _, _, _, ⟨-, first⟩,
      _ | @⟨right, _, _, _, ⟨-, second⟩, _ | _⟩⟩ <;> cases rule
    cases left <;> try cases denoted
    cases right <;> try cases denoted
    rename_i numerator denominator
    cases denominator <;> cases type <;> cases denoted
    cases first _ rfl
    cases second _ rfl
    refine ⟨_, rfl, ?_⟩
    have positive (n : ℕ) : (n : ℤ) + 1 ≠ 0 := by omega
    simp [Expression.evaluate?, Expression.evaluateAll?, LibraryFunction.apply?, Primitive.denote,
      positive]
  case integerOfNatural =>
    rcases arguments with _ | ⟨⟨first, -⟩, _ | _⟩ <;> cases rule
    cases type <;> try cases denoted
    obtain ⟨firstMeaning, firstDenoted, denoted⟩ := Option.bind_eq_some_iff.mp denoted
    cases denoted
    obtain ⟨_, represented, firstEvaluated⟩ := first _ _ firstDenoted
    cases represented
    exact ⟨_, rfl, firstEvaluated⟩
  case booleanNot | integerNegate | rationalOfInteger | rationalNegate | rationalFloor
      | rationalCeil =>
    rcases arguments with _ | ⟨⟨first, -⟩, _ | _⟩ <;> cases rule
    cases type <;> try cases denoted
    obtain ⟨firstMeaning, firstDenoted, denoted⟩ := Option.bind_eq_some_iff.mp denoted
    cases denoted
    obtain ⟨_, represented, firstEvaluated⟩ := first _ _ firstDenoted
    cases represented
    refine ⟨_, rfl, ?_⟩
    simp [Expression.evaluate?, Expression.evaluateAll?, LibraryFunction.apply?,
      firstEvaluated, Primitive.denote]
  case integerToNatural =>
    rcases arguments with _ | ⟨⟨first, -⟩, _ | _⟩ <;> cases rule
    cases type <;> try cases denoted
    obtain ⟨firstMeaning, firstDenoted, denoted⟩ := Option.bind_eq_some_iff.mp denoted
    cases denoted
    obtain ⟨_, represented, firstEvaluated⟩ := first _ _ firstDenoted
    cases represented
    refine ⟨_, rfl, ?_⟩
    beta_reduce
    generalize firstMeaning values = x at firstEvaluated ⊢
    change ℤ at x
    simp [Expression.evaluate?, Expression.evaluateAll?, LibraryFunction.apply?, firstEvaluated,
      Primitive.denote]
  case booleanCond =>
    rcases arguments with _ | ⟨⟨first, -⟩, _ | ⟨⟨second, -⟩, _ | ⟨⟨third, -⟩, _ | _⟩⟩⟩ <;>
      cases rule
    obtain ⟨firstMeaning, firstDenoted, denoted⟩ := Option.bind_eq_some_iff.mp denoted
    obtain ⟨secondMeaning, secondDenoted, denoted⟩ := Option.bind_eq_some_iff.mp denoted
    obtain ⟨thirdMeaning, thirdDenoted, denoted⟩ := Option.bind_eq_some_iff.mp denoted
    cases denoted
    obtain ⟨_, represented, firstEvaluated⟩ := first _ _ firstDenoted
    cases represented
    obtain ⟨second, secondRepresented, secondEvaluated⟩ := second _ _ secondDenoted
    obtain ⟨third, thirdRepresented, thirdEvaluated⟩ := third _ _ thirdDenoted
    simp only [Expression.evaluate?, firstEvaluated, Primitive.denote]
    cases firstMeaning values
    · exact ⟨third, thirdRepresented, thirdEvaluated⟩
    · exact ⟨second, secondRepresented, secondEvaluated⟩
  case booleanAnd | booleanOr | booleanImplies | booleanDifference | booleanExclusiveOr
      | booleanEquivalent =>
    rcases arguments with _ | ⟨⟨first, -⟩, _ | ⟨⟨second, -⟩, _ | _⟩⟩ <;> cases rule
    cases type <;> try cases denoted
    obtain ⟨firstMeaning, firstDenoted, denoted⟩ := Option.bind_eq_some_iff.mp denoted
    obtain ⟨secondMeaning, secondDenoted, ⟨⟩⟩ := Option.bind_eq_some_iff.mp denoted
    obtain ⟨_, ⟨⟩, firstEvaluated⟩ := first _ _ firstDenoted
    obtain ⟨_, ⟨⟩, secondEvaluated⟩ := second _ _ secondDenoted
    refine ⟨_, rfl, ?_⟩
    simp only [Expression.evaluate?, firstEvaluated, secondEvaluated]
    cases firstMeaning values <;> cases secondMeaning values <;> rfl
  case naturalLessEqual | naturalAdd | naturalSubtract | naturalMultiply =>
    rcases arguments with _ | ⟨⟨first, -⟩, _ | ⟨⟨second, -⟩, _ | _⟩⟩ <;> cases rule
    cases type <;> try cases denoted
    obtain ⟨firstMeaning, firstDenoted, denoted⟩ := Option.bind_eq_some_iff.mp denoted
    obtain ⟨secondMeaning, secondDenoted, ⟨⟩⟩ := Option.bind_eq_some_iff.mp denoted
    obtain ⟨_, ⟨⟩, firstEvaluated⟩ := first _ _ firstDenoted
    obtain ⟨_, ⟨⟩, secondEvaluated⟩ := second _ _ secondDenoted
    refine ⟨_, rfl, ?_⟩
    beta_reduce
    generalize firstMeaning values = x at firstEvaluated ⊢
    generalize secondMeaning values = y at secondEvaluated ⊢
    change ℕ at x y
    simp [Expression.evaluate?, Expression.evaluateAll?, LibraryFunction.apply?,
      BinaryOperator.apply?, Comparison.apply?, firstEvaluated, secondEvaluated,
      Primitive.denote, max_natCast_sub]
  case integerFloorDivide | integerModulo =>
    rcases arguments with _ | ⟨⟨first, -⟩, _ | ⟨⟨second, -⟩, _ | _⟩⟩ <;> cases rule
    cases type <;> try cases denoted
    obtain ⟨firstMeaning, firstDenoted, denoted⟩ := Option.bind_eq_some_iff.mp denoted
    obtain ⟨secondMeaning, secondDenoted, ⟨⟩⟩ := Option.bind_eq_some_iff.mp denoted
    obtain ⟨_, ⟨⟩, firstEvaluated⟩ := first _ _ firstDenoted
    obtain ⟨_, ⟨⟩, secondEvaluated⟩ := second _ _ secondDenoted
    refine ⟨_, rfl, evaluate?_unlessZero_integer secondEvaluated ?_ ?_⟩ <;> beta_reduce <;>
      generalize firstMeaning values = x at firstEvaluated ⊢ <;>
      generalize secondMeaning values = y at secondEvaluated ⊢ <;> change ℤ at x y <;>
      intro divisor
    all_goals simp [Expression.evaluate?, BinaryOperator.apply?, firstEvaluated, secondEvaluated,
      evaluate?_absoluteOf secondEvaluated, Primitive.denote, divisor, fmod_abs]
  case integerAdd | integerSubtract | integerMultiply | integerLessThan | integerLessEqual
      | integerEquals =>
    rcases arguments with _ | ⟨⟨first, -⟩, _ | ⟨⟨second, -⟩, _ | _⟩⟩ <;> cases rule
    cases type <;> try cases denoted
    obtain ⟨firstMeaning, firstDenoted, denoted⟩ := Option.bind_eq_some_iff.mp denoted
    obtain ⟨secondMeaning, secondDenoted, ⟨⟩⟩ := Option.bind_eq_some_iff.mp denoted
    obtain ⟨_, ⟨⟩, firstEvaluated⟩ := first _ _ firstDenoted
    obtain ⟨_, ⟨⟩, secondEvaluated⟩ := second _ _ secondDenoted
    refine ⟨_, rfl, ?_⟩
    beta_reduce
    generalize firstMeaning values = x at firstEvaluated ⊢
    generalize secondMeaning values = y at secondEvaluated ⊢
    change ℤ at x y
    simp [Expression.evaluate?, BinaryOperator.apply?, Comparison.apply?, firstEvaluated,
      secondEvaluated, Primitive.denote]
  case integerShiftLeft =>
    rcases arguments with _ | ⟨⟨first, -⟩, _ | ⟨⟨second, -⟩, _ | _⟩⟩ <;> cases rule
    cases type <;> try cases denoted
    obtain ⟨firstMeaning, firstDenoted, denoted⟩ := Option.bind_eq_some_iff.mp denoted
    obtain ⟨secondMeaning, secondDenoted, ⟨⟩⟩ := Option.bind_eq_some_iff.mp denoted
    obtain ⟨_, ⟨⟩, firstEvaluated⟩ := first _ _ firstDenoted
    obtain ⟨_, ⟨⟩, secondEvaluated⟩ := second _ _ secondDenoted
    refine ⟨_, rfl, ?_⟩
    beta_reduce
    generalize firstMeaning values = x at firstEvaluated ⊢
    generalize secondMeaning values = n at secondEvaluated ⊢
    change ℤ at x
    change ℕ at n
    simp [Expression.evaluate?, BinaryOperator.apply?, firstEvaluated, secondEvaluated,
      Primitive.denote, Int.shiftLeft_eq]
  case rationalQuotient =>
    rcases arguments with _ | ⟨⟨first, -⟩, _ | ⟨⟨second, -⟩, _ | _⟩⟩ <;> cases rule
    cases type <;> try cases denoted
    obtain ⟨firstMeaning, firstDenoted, denoted⟩ := Option.bind_eq_some_iff.mp denoted
    obtain ⟨secondMeaning, secondDenoted, ⟨⟩⟩ := Option.bind_eq_some_iff.mp denoted
    obtain ⟨_, ⟨⟩, firstEvaluated⟩ := first _ _ firstDenoted
    obtain ⟨_, ⟨⟩, secondEvaluated⟩ := second _ _ secondDenoted
    refine ⟨_, rfl, evaluate?_unlessZero_fraction secondEvaluated ?_ ?_⟩ <;> beta_reduce <;>
      generalize firstMeaning values = x at firstEvaluated ⊢ <;>
      generalize secondMeaning values = y at secondEvaluated ⊢ <;> change ℚ at x y <;>
      intro divisor
    all_goals simp [Expression.evaluate?, Expression.evaluateAll?, LibraryFunction.apply?,
      BinaryOperator.apply?, zero, firstEvaluated, secondEvaluated, Primitive.denote, divisor]
  case rationalAdd | rationalSubtract | rationalMultiply | rationalMinimum | rationalMaximum
      | rationalLessThan | rationalLessEqual | rationalEquals =>
    rcases arguments with _ | ⟨⟨first, -⟩, _ | ⟨⟨second, -⟩, _ | _⟩⟩ <;> cases rule
    cases type <;> try cases denoted
    obtain ⟨firstMeaning, firstDenoted, denoted⟩ := Option.bind_eq_some_iff.mp denoted
    obtain ⟨secondMeaning, secondDenoted, ⟨⟩⟩ := Option.bind_eq_some_iff.mp denoted
    obtain ⟨_, ⟨⟩, firstEvaluated⟩ := first _ _ firstDenoted
    obtain ⟨_, ⟨⟩, secondEvaluated⟩ := second _ _ secondDenoted
    refine ⟨_, rfl, ?_⟩
    beta_reduce
    generalize firstMeaning values = x at firstEvaluated ⊢
    generalize secondMeaning values = y at secondEvaluated ⊢
    change ℚ at x y
    simp [Expression.evaluate?, Expression.evaluateAll?, LibraryFunction.apply?,
      BinaryOperator.apply?, Comparison.apply?, firstEvaluated, secondEvaluated, Primitive.denote]
  case rationalPower =>
    rcases arguments with _ | ⟨⟨first, -⟩, _ | ⟨⟨second, -⟩, _ | _⟩⟩ <;> cases rule
    cases type <;> try cases denoted
    obtain ⟨firstMeaning, firstDenoted, denoted⟩ := Option.bind_eq_some_iff.mp denoted
    obtain ⟨secondMeaning, secondDenoted, ⟨⟩⟩ := Option.bind_eq_some_iff.mp denoted
    obtain ⟨_, ⟨⟩, firstEvaluated⟩ := first _ _ firstDenoted
    obtain ⟨_, ⟨⟩, secondEvaluated⟩ := second _ _ secondDenoted
    exact ⟨_, rfl, evaluate?_powerOf firstEvaluated secondEvaluated⟩
  all_goals cases rule

end Translator.Correctness.Target.Python
