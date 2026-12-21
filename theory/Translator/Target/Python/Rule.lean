/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Core.Vocabulary
public import Translator.Target.Python.Syntax

/-!
# Rule

The module defines the rules by which the target Python writes the primitives of the booleans, the
natural numbers, the integers, and the rational numbers.

## Implementation Notes

A rule gives an expression rather than an expression with the trust that it earns, as the
correctness of the target proves every rule in the model of Python and assumes none.

A quotient by zero and a negative power of zero are zero in Lean, and a remainder by zero is the
dividend, while Python raises an exception at each, so the rules of these primitives compare the
operand with zero first, which repeats the operand. A literal tells its sign, so a rule compares no
literal with zero.

The remainder of two integers is never negative in Lean and takes the sign of the divisor in Python,
so its rule divides by the absolute value of the divisor. The difference of two natural numbers is
zero in Lean where the second is greater, so its rule takes the greatest of the difference and zero.

A natural number is an integer of Python, so the rule of the integer of a natural number gives its
argument.

The target has no runtimes to choose from, unlike the target JavaScript, as every program of Python
holds the standard library, which these rules write alone. The rules of the operations of a monad
belong in a module for every operation, {lit}`Runtime/<Operation>`, once the target writes a
function in a monad.
-/

@[expose] public section

namespace Translator.Target.Python

/-- The rational number zero. -/
def zero : Expression :=
  .library .fraction [.integer 0]

/-- Tells whether an expression is the literal of a positive number. -/
def isPositiveLiteral : Expression → Bool
  | .integer (_ + 1) | .library .fraction [.integer (_ + 1)] => true
  | _ => false

/-- Gives an expression that divides by a divisor, or another expression where the divisor equals a
zero. -/
def unlessZero (divisor zero whenZero divided : Expression) : Expression :=
  if isPositiveLiteral divisor then divided
  else .conditional (.compare .equal divisor zero) whenZero divided

/-- Gives the absolute value of an integer. -/
def absoluteOf (operand : Expression) : Expression :=
  if isPositiveLiteral operand then operand else .library .absolute [operand]

/-- Gives the power of a rational number, or zero where the number is zero and the exponent is
negative. -/
def powerOf (base : Expression) : Expression → Expression
  | .integer exponent => .binary .power base (.integer exponent)
  | exponent =>
    .conditional (.and (.compare .equal base zero) (.compare .lessThan exponent (.integer 0))) zero
      (.binary .power base exponent)

/-- Gives the expression that a primitive takes at the expressions of its arguments, or none where no
rule writes it. -/
def write? : Core.Primitive → List Expression → Option Expression
  | .booleanTrue, [] => some (.boolean true)
  | .booleanFalse, [] => some (.boolean false)
  | .booleanNot, [a] => some (.not a)
  | .booleanAnd, [a, b] => some (.and a b)
  | .booleanOr, [a, b] => some (.or a b)
  | .booleanImplies, [a, b] => some (.or (.not a) b)
  | .booleanDifference, [a, b] => some (.and a (.not b))
  | .booleanExclusiveOr, [a, b] => some (.compare .notEqual a b)
  | .booleanEquivalent, [a, b] => some (.compare .equal a b)
  | .booleanCond, [condition, a, b] => some (.conditional condition a b)
  | .naturalLessEqual, [a, b] => some (.compare .lessEqual a b)
  | .naturalAdd, [a, b] => some (.binary .add a b)
  | .naturalSubtract, [a, b] => some (.library .maximum [.binary .subtract a b, .integer 0])
  | .naturalMultiply, [a, b] => some (.binary .multiply a b)
  | .integerLiteral, [a] => some a
  | .integerOfNatural, [a] => some a
  | .integerToNatural, [a] => some (.library .maximum [a, .integer 0])
  | .integerNegate, [a] => some (.negative a)
  | .integerAdd, [a, b] => some (.binary .add a b)
  | .integerSubtract, [a, b] => some (.binary .subtract a b)
  | .integerMultiply, [a, b] => some (.binary .multiply a b)
  | .integerFloorDivide, [a, b] =>
    some (unlessZero b (.integer 0) (.integer 0) (.binary .floorDivide a b))
  | .integerModulo, [a, b] =>
    some (unlessZero b (.integer 0) a (.binary .remainder a (absoluteOf b)))
  | .integerShiftLeft, [a, b] => some (.binary .shiftLeft a b)
  | .integerLessThan, [a, b] => some (.compare .lessThan a b)
  | .integerLessEqual, [a, b] => some (.compare .lessEqual a b)
  | .integerEquals, [a, b] => some (.compare .equal a b)
  | .rationalLiteral, [a] => some (.library .fraction [a])
  | .rationalFraction, [a, b] => some (.library .fraction [a, b])
  | .rationalOfInteger, [a] => some (.library .fraction [a])
  | .rationalNegate, [a] => some (.negative a)
  | .rationalAdd, [a, b] => some (.binary .add a b)
  | .rationalSubtract, [a, b] => some (.binary .subtract a b)
  | .rationalMultiply, [a, b] => some (.binary .multiply a b)
  | .rationalQuotient, [a, b] => some (unlessZero b zero zero (.binary .divide a b))
  | .rationalPower, [a, b] => some (powerOf a b)
  | .rationalMinimum, [a, b] => some (.library .minimum [a, b])
  | .rationalMaximum, [a, b] => some (.library .maximum [a, b])
  | .rationalFloor, [a] => some (.library .floor [a])
  | .rationalCeil, [a] => some (.library .ceiling [a])
  | .rationalLessThan, [a, b] => some (.compare .lessThan a b)
  | .rationalLessEqual, [a, b] => some (.compare .lessEqual a b)
  | .rationalEquals, [a, b] => some (.compare .equal a b)
  | _, _ => none

end Translator.Target.Python
