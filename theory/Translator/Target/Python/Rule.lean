/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.Language
public import Translator.Target.Python.Syntax

/-!
# Rule

The module defines the language Python: the rules by which the target Python writes the primitives
of the booleans, the natural numbers, the integers, and the rational numbers, and the reason why it
writes no other primitive.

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

/-- The failure of a rule of the target at the expressions of arguments. -/
inductive Failure where
  /-- The rule takes another number of arguments. -/
  | argumentCount

/-- Gives the rule of a primitive without arguments by its expression. -/
def nullary (expression : Expression) : Rule Expression Failure :=
  .implemented fun
    | [] => .ok expression
    | _ => .error .argumentCount

/-- Gives the rule of a primitive of one argument by its expression at the argument. -/
def unary (write : Expression → Expression) : Rule Expression Failure :=
  .implemented fun
    | [a] => .ok (write a)
    | _ => .error .argumentCount

/-- Gives the rule of a primitive of two arguments by its expression at the arguments. -/
def binary (write : Expression → Expression → Expression) : Rule Expression Failure :=
  .implemented fun
    | [a, b] => .ok (write a b)
    | _ => .error .argumentCount

/-- Gives the rule of a primitive of three arguments by its expression at the arguments. -/
def ternary (write : Expression → Expression → Expression → Expression) :
    Rule Expression Failure :=
  .implemented fun
    | [a, b, c] => .ok (write a b c)
    | _ => .error .argumentCount

/-- Gives the rule by which the target writes a primitive. -/
def rule : Core.Primitive → Rule Expression Failure
  | .booleanTrue => nullary (.boolean true)
  | .booleanFalse => nullary (.boolean false)
  | .booleanNot => unary .not
  | .booleanAnd => binary .and
  | .booleanOr => binary .or
  | .booleanImplies => binary fun a b ↦ .or (.not a) b
  | .booleanDifference => binary fun a b ↦ .and a (.not b)
  | .booleanExclusiveOr => binary (.compare .notEqual)
  | .booleanEquivalent => binary (.compare .equal)
  | .booleanCond => ternary .conditional
  | .naturalLessEqual => binary (.compare .lessEqual)
  | .naturalAdd => binary (.binary .add)
  | .naturalSubtract => binary fun a b ↦ .library .maximum [.binary .subtract a b, .integer 0]
  | .naturalMultiply => binary (.binary .multiply)
  | .integerLiteral => unary fun a ↦ a
  | .integerOfNatural => unary fun a ↦ a
  | .integerToNatural => unary fun a ↦ .library .maximum [a, .integer 0]
  | .integerNegate => unary .negative
  | .integerAdd => binary (.binary .add)
  | .integerSubtract => binary (.binary .subtract)
  | .integerMultiply => binary (.binary .multiply)
  | .integerFloorDivide =>
    binary fun a b ↦ unlessZero b (.integer 0) (.integer 0) (.binary .floorDivide a b)
  | .integerModulo =>
    binary fun a b ↦ unlessZero b (.integer 0) a (.binary .remainder a (absoluteOf b))
  | .integerShiftLeft => binary (.binary .shiftLeft)
  | .integerLessThan => binary (.compare .lessThan)
  | .integerLessEqual => binary (.compare .lessEqual)
  | .integerEquals => binary (.compare .equal)
  | .rationalLiteral => unary fun a ↦ .library .fraction [a]
  | .rationalFraction => binary fun a b ↦ .library .fraction [a, b]
  | .rationalOfInteger => unary fun a ↦ .library .fraction [a]
  | .rationalNegate => unary .negative
  | .rationalAdd => binary (.binary .add)
  | .rationalSubtract => binary (.binary .subtract)
  | .rationalMultiply => binary (.binary .multiply)
  | .rationalQuotient => binary fun a b ↦ unlessZero b zero zero (.binary .divide a b)
  | .rationalPower => binary powerOf
  | .rationalMinimum => binary fun a b ↦ .library .minimum [a, b]
  | .rationalMaximum => binary fun a b ↦ .library .maximum [a, b]
  | .rationalFloor => unary fun a ↦ .library .floor [a]
  | .rationalCeil => unary fun a ↦ .library .ceiling [a]
  | .rationalLessThan => binary (.compare .lessThan)
  | .rationalLessEqual => binary (.compare .lessEqual)
  | .rationalEquals => binary (.compare .equal)
  | .integerSize | .integerNthRoot | .rationalNthRoot | .rationalLogarithm =>
    .unavailable "no rule writes the size, a root, or a logarithm of a number"
  | .naturalIterate => .unavailable "the target writes no function as an argument"
  | .rationalDivide | .optionSome | .optionNone | .optionMap | .optionMap₂ | .optionGetD
  | .optionAny | .optionBind => .unavailable "the target writes no option"
  | .sumLeft | .sumRight | .sumGetRight | .sumMap => .unavailable "the target writes no sum"
  | .rationalCompare | .orderingLess | .orderingEqual | .orderingGreater | .orderingCases =>
    .unavailable "the target writes no ordering"
  | .characterEquals | .characterNotEquals | .characterToUpper | .stringCharacters
  | .stringOfCharacters => .unavailable "the target writes no character and no string"
  | .arrayLength | .arrayEvery | .arrayContains | .arrayHead | .arrayLast | .arrayTakeWhile
  | .arrayMap => .unavailable "the target writes no list"
  | .streamMap | .streamZip | .streamCons | .streamTail | .streamConst | .streamUnfold
  | .streamMapAccum | .streamScan | .sequenceMap | .sequenceDestruct | .sequenceNil
  | .sequenceCons | .sequenceUnfold | .monadicStreamUnfold | .monadicStreamUnfoldOption
  | .monadicStreamMapAccum | .monadicStreamScan | .monadicStreamMap =>
    .unavailable "the target writes no stream"
  | .resumptionUnfold | .resumptionOutputs | .monadicResumptionUnfold
  | .monadicResumptionOutputs => .unavailable "the target writes no resumption"
  | .monadPure | .monadMap | .monadBind | .monadMap₂ | .monadMapConst | .monadSeq
  | .monadSeqLeft | .monadSeqRight | .computationFail | .computationTryCatch =>
    .unavailable "the target writes no computation"

end Translator.Target.Python

namespace Translator.Target

/-- The language Python, whose expressions take the standard library alone. -/
abbrev Language.python : Language where
  Expression := Python.Expression
  Failure := Python.Failure
  rule := Python.rule

end Translator.Target
