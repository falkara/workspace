/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Algebra.CharP.Invertible
public import Mathlib.Data.Rat.Floor
public import Mathlib.LinearAlgebra.AffineSpace.Midpoint

import Translator.Source.Lean.Export.Command

/-!
# Arithmetic

The module defines a function for every operation on the booleans, the natural numbers, the
integers, and the rational numbers that the target Python writes, for every function of Mathlib that
the translator reads by an equation, and functions that nest the operations, whose text takes
parentheses in Python.

## Implementation Notes

Every function takes few parameters, as the checks of the target call it at every combination of the
samples of its parameters.
-/

@[expose] public section

namespace Arithmetic

open scoped symmDiff

/-- Gives the negation of a boolean. -/
def negation (value : Bool) : Bool :=
  !value

export_api negation
  r"Gives the negation of a boolean."

/-- Tells whether two booleans both hold. -/
def conjunction (first second : Bool) : Bool :=
  first && second

export_api conjunction
  r"Tells whether two booleans both hold."

/-- Tells whether one of two booleans holds. -/
def disjunction (first second : Bool) : Bool :=
  first || second

export_api disjunction
  r"Tells whether one of two booleans holds."

/-- Tells whether a boolean implies another. -/
def implication (first second : Bool) : Bool :=
  first ⇨ second

export_api implication
  r"Tells whether a boolean implies another."

/-- Tells whether a boolean holds and another does not. -/
def exclusion (first second : Bool) : Bool :=
  first \ second

export_api exclusion
  r"Tells whether a boolean holds and another does not."

/-- Tells whether exactly one of two booleans holds. -/
def exclusiveDisjunction (first second : Bool) : Bool :=
  first ∆ second

export_api exclusiveDisjunction
  r"Tells whether exactly one of two booleans holds."

/-- Tells whether two booleans are equal. -/
def equivalence (first second : Bool) : Bool :=
  first ⇔ second

export_api equivalence
  r"Tells whether two booleans are equal."

/-- Gives one of two integers by a condition. -/
def choice (condition : Bool) (first second : Int) : Int :=
  cond condition first second

export_api choice
  r"Gives one of two integers by a condition."

/-- Nests every connective of the booleans within another. -/
def connectives (first second third : Bool) : Bool :=
  (!(first || second) && (second || !third) || third && false) ⇔ (first && true ⇨ (second ∆ third))

export_api connectives
  r"Nests every connective of the booleans within another."

/-- Gives the sum of two natural numbers. -/
def naturalSum (first second : Nat) : Nat :=
  first + second

export_api naturalSum
  r"Gives the sum of two natural numbers."

/-- Gives the difference of two natural numbers, and 0 where the second is greater. -/
def naturalDifference (first second : Nat) : Nat :=
  first - second

export_api naturalDifference
  r"Gives the difference of two natural numbers, and 0 where the second is greater."

/-- Gives the product of two natural numbers. -/
def naturalProduct (first second : Nat) : Nat :=
  first * second

export_api naturalProduct
  r"Gives the product of two natural numbers."

/-- Tells whether a natural number is at most another. -/
def isNaturalAtMost (first second : Nat) : Bool :=
  decide (first ≤ second)

export_api isNaturalAtMost
  r"Tells whether a natural number is at most another."

/-- Gives the integer of a natural number, shifted below it by 5. -/
def integerOfNatural (value : Nat) : Int :=
  (value : Int) - 5

export_api integerOfNatural
  r"Gives the integer of a natural number, shifted below it by 5."

/-- Gives the natural number of an integer, and 0 where the integer is negative. -/
def naturalOfInteger (value : Int) : Nat :=
  value.toNat

export_api naturalOfInteger
  r"Gives the natural number of an integer, and 0 where the integer is negative."

/-- Gives the negative of an integer. -/
def integerNegative (value : Int) : Int :=
  -value

export_api integerNegative
  r"Gives the negative of an integer."

/-- Gives the sum of two integers. -/
def integerSum (first second : Int) : Int :=
  first + second

export_api integerSum
  r"Gives the sum of two integers."

/-- Gives the difference of two integers. -/
def integerDifference (first second : Int) : Int :=
  first - second

export_api integerDifference
  r"Gives the difference of two integers."

/-- Gives the product of two integers. -/
def integerProduct (first second : Int) : Int :=
  first * second

export_api integerProduct
  r"Gives the product of two integers."

/-- Gives the quotient of two integers rounded toward negative infinity. -/
def integerQuotient (dividend divisor : Int) : Int :=
  dividend.fdiv divisor

export_api integerQuotient
  r"Gives the quotient of two integers rounded toward negative infinity."

/-- Gives the remainder of two integers, which is never negative by a divisor other than 0. -/
def integerRemainder (dividend divisor : Int) : Int :=
  dividend % divisor

export_api integerRemainder
  r"Gives the remainder of two integers, which is never negative by a divisor other than 0."

/-- Gives an integer with its bits shifted to the left. -/
def integerShift (value : Int) (count : Nat) : Int :=
  value <<< count

export_api integerShift
  r"Gives an integer with its bits shifted to the left."

/-- Tells whether an integer is less than another. -/
def isIntegerLess (first second : Int) : Bool :=
  decide (first < second)

export_api isIntegerLess
  r"Tells whether an integer is less than another."

/-- Tells whether an integer is at most another. -/
def isIntegerAtMost (first second : Int) : Bool :=
  decide (first ≤ second)

export_api isIntegerAtMost
  r"Tells whether an integer is at most another."

/-- Tells whether two integers are equal. -/
def isIntegerEqual (first second : Int) : Bool :=
  decide (first = second)

export_api isIntegerEqual
  r"Tells whether two integers are equal."

/-- Nests the operators of the integers within each other on either side. -/
def integerNesting (first second : Int) : Int :=
  let sum := first - (second - 3) * -(first + second)
  (sum - first).fdiv (second * 2) - (-sum % (first - second) - (2 * first).fdiv 5 * 7)

export_api integerNesting
  r"Nests the operators of the integers within each other on either side."

/-- Tells whether two comparisons of integers agree. -/
def isOrderEqual (first second : Int) : Bool :=
  decide (first < second) ⇔ decide (second ≤ 0)

export_api isOrderEqual
  r"Tells whether two comparisons of integers agree."

/-- Gives the rational number of an integer. -/
def rationalOfInteger (value : Int) : Rat :=
  value

export_api rationalOfInteger
  r"Gives the rational number of an integer."

/-- Gives the negative of a rational number. -/
def rationalNegative (value : Rat) : Rat :=
  -value

export_api rationalNegative
  r"Gives the negative of a rational number."

/-- Gives the sum of two rational numbers. -/
def rationalSum (first second : Rat) : Rat :=
  first + second

export_api rationalSum
  r"Gives the sum of two rational numbers."

/-- Gives the difference of two rational numbers. -/
def rationalDifference (first second : Rat) : Rat :=
  first - second

export_api rationalDifference
  r"Gives the difference of two rational numbers."

/-- Gives the product of two rational numbers. -/
def rationalProduct (first second : Rat) : Rat :=
  first * second

export_api rationalProduct
  r"Gives the product of two rational numbers."

/-- Gives the quotient of two rational numbers, and 0 by a divisor of 0. -/
def rationalQuotient (dividend divisor : Rat) : Rat :=
  dividend / divisor

export_api rationalQuotient
  r"Gives the quotient of two rational numbers, and 0 by a divisor of 0."

/-- Gives the power of a rational number, and 0 for a negative power of 0. -/
def rationalPower (base : Rat) (exponent : Int) : Rat :=
  base ^ exponent

export_api rationalPower
  r"Gives the power of a rational number, and 0 for a negative power of 0."

/-- Gives the least of two rational numbers. -/
def rationalMinimum (first second : Rat) : Rat :=
  min first second

export_api rationalMinimum
  r"Gives the least of two rational numbers."

/-- Gives the greatest of two rational numbers. -/
def rationalMaximum (first second : Rat) : Rat :=
  max first second

export_api rationalMaximum
  r"Gives the greatest of two rational numbers."

/-- Gives the absolute value of a rational number. -/
def absoluteValue (value : Rat) : Rat :=
  |value|

export_api absoluteValue
  r"Gives the absolute value of a rational number."

/-- Gives the point at a ratio of the way from a rational number to another. -/
def lineMap (first second ratio : Rat) : Rat :=
  (AffineMap.lineMap first second : Rat →ᵃ[Rat] Rat) ratio

export_api lineMap
  r"Gives the point at a ratio of the way from a rational number to another."

/-- Gives the midpoint of two rational numbers. -/
def midpoint (first second : Rat) : Rat :=
  _root_.midpoint Rat first second

export_api midpoint
  r"Gives the midpoint of two rational numbers."

/-- Gives the reflection of a rational number in a center. -/
def pointReflection (center point : Rat) : Rat :=
  Equiv.pointReflection center point

export_api pointReflection
  r"Gives the reflection of a rational number in a center."

/-- Gives the image of a rational number by the homothety of a center and a ratio. -/
def homothety (center ratio point : Rat) : Rat :=
  (AffineMap.homothety center ratio : Rat →ᵃ[Rat] Rat) point

export_api homothety
  r"Gives the image of a rational number by the homothety of a center and a ratio."

/-- Gives the greatest integer that is at most a rational number. -/
def rationalFloor (value : Rat) : Int :=
  ⌊value⌋

export_api rationalFloor
  r"Gives the greatest integer that is at most a rational number."

/-- Gives the least integer that is at least a rational number. -/
def rationalCeiling (value : Rat) : Int :=
  ⌈value⌉

export_api rationalCeiling
  r"Gives the least integer that is at least a rational number."

/-- Tells whether a rational number is less than another. -/
def isRationalLess (first second : Rat) : Bool :=
  decide (first < second)

export_api isRationalLess
  r"Tells whether a rational number is less than another."

/-- Tells whether a rational number is at most another. -/
def isRationalAtMost (first second : Rat) : Bool :=
  decide (first ≤ second)

export_api isRationalAtMost
  r"Tells whether a rational number is at most another."

/-- Tells whether two rational numbers are equal. -/
def isRationalEqual (first second : Rat) : Bool :=
  decide (first = second)

export_api isRationalEqual
  r"Tells whether two rational numbers are equal."

/-- Nests the operators of the rational numbers within each other on either side. -/
def rationalNesting (firstValue secondValue : Rat) : Rat :=
  let quotientOfBoth := firstValue / (secondValue / (firstValue - 3 / 4))
  (-firstValue) ^ (3 : Int) - -(secondValue ^ (2 : Int)) - (quotientOfBoth - secondValue / 7) * 2

export_api rationalNesting
  r"Nests the operators of the rational numbers within each other on either side."

end Arithmetic
