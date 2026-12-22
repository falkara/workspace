/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Falkara.Mathlib.Init.Data.Rat.Basic
public import Falkara.Mathlib.Mathlib.Control.Applicative
public import Falkara.Mathlib.Mathlib.Data.Int.Bitwise
public import Falkara.Mathlib.Mathlib.Data.Rat.NthRoot.Defs
public import Falkara.Simulation.MonadicResumption
public import Mathlib.Data.Int.Log

import Translator.Source.Lean.Rule.Command

/-!
# Vectors

The module gives every primitive whose rule assumes a statement of its target a vector: a closed
declaration that applies the primitive to values, whose value the kernel of Lean computes, against
which a target checks the expression that its rule gives the same application. A rational number
takes its value, and a stream and a sequence the values of their first elements.

## Implementation Notes

A vector applies its primitive to literals and to the primitives that build streams and sequences
alone, so a target writes it by its rules and the kernel of Lean computes it, and a vector checks
the rule of its primitive together with the rules of its arguments, each of which its own vector
checks.

A stream repeats a value from its third element on, so a prefix of three elements tells apart the
primitives of the streams, and a sequence ends after two elements, so its prefix holds every one.

A stream or a sequence that a step unfolds takes a step that is a function, so its vector checks as
well the readings of a function that are no primitive: a pattern that takes the seed apart, a value
bound to a name, and a pair nested in a pair. The map of an option takes the vector of the sequence
whose step maps an option, as a vector holds a stream, a sequence, or a rational number, and no
option. The right summand of a sum is structural and checks within the vector of the right summand
as an option, whose sequence goes on without end, so its prefix holds three elements.

The accumulating map and the scan take a step whose two parameters and, for the accumulating map,
whose two components differ, and inputs that differ over the three elements of the prefix, so a
target that swaps the parameters, the components, or the order of the inputs fails its vector.

A computation computes in {lean}`ReaderT PUnit (Except Rat)`, the model by which the theory states
the computations of Effect, at the requirements of one value, which no rule reads, and at the
failures of the rational numbers, as a computation that gives a value alone would be every
computation of a value, so its vectors would tell no order of two computations apart: the map of a
computation that fails fails as well, and a computation after another fails with the first
failure, and with the value that the one before gives where only it fails. The binary map of two
computations fails with the failure of the first where both fail, so a target that runs the second
first fails its vector, and so do the sequential application and its two halves, which fail as
well where the second alone fails, so a target that skips the second fails its vector. The handling
of a failure takes a computation that fails, one that gives its value, and a handler that fails,
so a target that handles a success or swallows the failure of the handler fails its vector.

A stream in the model of Effect takes the results of its prefixes of every count up to four, and
its step reads from the data whether it gives a value or fails, by the default of an option, as
the core has no condition, so that the stream gives its first elements and then fails with a value
that its state gives, and a target that runs a step out of order or beyond the elements that a
prefix takes fails its vector. The default of an option serves these vectors alone, and takes
vectors of its own.

The checked quotient and the binary map of two options give an option, so their vectors read it by
its default, as the vectors of the streams in a monad do: a quotient whose sign lies in the divisor
and whose terms have a common factor, so that a target that divides the wrong way round, leaves the
sign in the denominator, or does not reduce fails its vector, and the quotient by 0, so that a
target that gives it a value fails its vector, and the binary map by a function that tells its two
values apart, with a value in both options and with none in either.

A resumption takes its prefixes of every count of steps up to four, and so does a resumption in the
model of Effect, whose result is the number of the step that gives it rather than a constant, so
that a target that ends a step early or late fails its vector, and whose second vector fails after
an output, so that a target that reads the failure as a result fails its vector. The outputs of a
resumption and of a resumption in that model take the same resumptions, written out, as a vector
names no other vector: the outputs of the first end with the resumption and leave its result out,
and those of the second fail where the resumption fails.

The functions of the strings, the characters, the lists, the natural numbers, and the booleans
take vectors that the usual wrong rule fails: a string of a character beyond the units of UTF-16,
which a target that splits a string into its units fails, the capitals of letters beyond {lit}`a`
to {lit}`z`, which a target that capitalizes every letter fails, a predicate that fails at the last
element and a list that is empty, and a prefix that ends at the first element of which the
predicate fails, which a target that filters fails. A boolean, a character, and a natural number
that a vector compares come from the elements of a list that a function maps, so that a target
compares no two literals, which TypeScript refuses where they are different strings.
-/

@[expose] public section

namespace Translation.Vectors

/-- The rational number of a literal. -/
def rationalLiteral : Rat := 7

/-- The rational number of the fraction of two literals. -/
def rationalFraction : Rat := 3 / 4

/-- The negation of a rational number. -/
def rationalNegate : Rat := -3

/-- The sum of two rational numbers. -/
def rationalAdd : Rat := 2 + 3

/-- The difference of two rational numbers. -/
def rationalSubtract : Rat := 2 - 5

/-- The product of two rational numbers. -/
def rationalMultiply : Rat := 2 * -3

/-- The stream that repeats a rational number. -/
def streamConst : Stream' Rat := Stream'.const 2

/-- The stream of a rational number before a stream that repeats another. -/
def streamCons : Stream' Rat := Stream'.cons 1 (Stream'.const 2)

/-- The stream after the first element of a stream. -/
def streamTail : Stream' Rat := Stream'.tail (Stream'.cons 1 (Stream'.cons 4 (Stream'.const 2)))

/-- The pairs of the elements of two streams. -/
def streamZip : Stream' (Rat × Rat) :=
  Stream'.zip Prod.mk (Stream'.cons 1 (Stream'.const 2)) (Stream'.const 3)

/-- The second components of the pairs of the elements of two streams. -/
def streamMap : Stream' Rat :=
  Stream'.map Prod.snd (Stream'.zip Prod.mk (Stream'.cons (1 : Rat) (Stream'.const 2))
    (Stream'.cons 5 (Stream'.const 3)))

/-- The sequence of two rational numbers. -/
def sequenceCons : Stream'.Seq Rat := Stream'.Seq.cons 1 (Stream'.Seq.cons 2 Stream'.Seq.nil)

/-- The second components of a sequence of two pairs. -/
def sequenceMap : Stream'.Seq Rat :=
  Stream'.Seq.map Prod.snd
    (Stream'.Seq.cons ((1 : Rat), 2) (Stream'.Seq.cons (3, 4) Stream'.Seq.nil))

/-- The squares of the rational numbers from 0 on, which a step gives from a seed on. -/
def streamUnfold : Stream' Rat :=
  Stream'.corec' (fun (number : Rat) ↦ (number * number, number + 1)) 0

/-- The numbers of Fibonacci, which a step that takes its seed apart and binds a value gives. -/
def streamUnfoldPattern : Stream' Rat :=
  Stream'.corec' (fun ((first, second) : Rat × Rat) ↦
    let sum := first + second
    (first, second, sum)) (0, 1)

/-- The sequence of a rational number, which a step that maps an option gives once and then ends. -/
def sequenceUnfold : Stream'.Seq Rat :=
  Stream'.Seq.corec
    (fun (option : Option Rat) ↦ Option.map (fun number ↦ (number, (none : Option Rat))) option)
    (some 1)

/-- The differences and the sums that a step gives from 0 upon 1, 2, and then 3 without end. -/
def streamMapAccum : Stream' Rat :=
  Stream'.mapAccum (fun (total number : Rat) ↦ (total - number, total + 2 * number)) 0
    (Stream'.cons 1 (Stream'.cons 2 (Stream'.const 3)))

/-- The states that a step gives from 1 upon 1, 2, and then 3 without end. -/
def streamScan : Stream' Rat :=
  Stream'.scanl (fun (total number : Rat) ↦ total * 2 + number) 1
    (Stream'.cons 1 (Stream'.cons 2 (Stream'.const 3)))

/-- The rational numbers from 0 on, which a step gives as the right summand of a sum. -/
def sumGetRight : Stream'.Seq Rat :=
  Stream'.Seq.corec
    (fun (number : Rat) ↦ (Sum.inr (number, number + 1) : Rat ⊕ (Rat × Rat)).getRight?) 0

/-- The computation that gives a rational number. -/
def monadPure : ReaderT PUnit (Except Rat) Rat := pure 7

/-- The computation that gives the difference of the value that a computation gives and 3. -/
def monadMap : ReaderT PUnit (Except Rat) Rat :=
  (fun number ↦ number - 3) <$> (pure 2 : ReaderT PUnit (Except Rat) Rat)

/-- The computation that maps a computation that fails, and fails as it does. -/
def monadMapFails : ReaderT PUnit (Except Rat) Rat :=
  (fun number ↦ number - 3) <$> (throw 4 : ReaderT PUnit (Except Rat) Rat)

/-- The computation that gives the difference of two values that computations give one after
another, the second of which reads the value of the first. -/
def monadBind : ReaderT PUnit (Except Rat) Rat :=
  (pure 2 : ReaderT PUnit (Except Rat) Rat) >>= fun number ↦
    (fun other ↦ number - other) <$> (pure (number + 3) : ReaderT PUnit (Except Rat) Rat)

/-- The computation that gives the difference of the values that two computations give one after
another. -/
def monadMap₂ : ReaderT PUnit (Except Rat) Rat :=
  Applicative.map₂ (fun (first second : Rat) ↦ first - second)
    (pure 2 : ReaderT PUnit (Except Rat) Rat) (pure 5)

/-- The binary map of two computations that fail, which fails with the failure of the first. -/
def monadMap₂FirstFails : ReaderT PUnit (Except Rat) Rat :=
  Applicative.map₂ (fun (first second : Rat) ↦ first - second)
    (throw 1 : ReaderT PUnit (Except Rat) Rat) (throw 2)

/-- The binary map of a computation that gives a value and a computation that fails, which fails
with the failure of the second. -/
def monadMap₂SecondFails : ReaderT PUnit (Except Rat) Rat :=
  Applicative.map₂ (fun (first second : Rat) ↦ first - second)
    (pure 2 : ReaderT PUnit (Except Rat) Rat) (throw 3)

/-- The computation that runs a computation that fails, and fails with its failure rather than
with the failure of the computation after it. -/
def monadBindFirstFails : ReaderT PUnit (Except Rat) Rat :=
  (throw 1 : ReaderT PUnit (Except Rat) Rat) >>= fun number ↦ throw (number + 1)

/-- The computation that fails with a failure that the value of the computation before it gives. -/
def monadBindSecondFails : ReaderT PUnit (Except Rat) Rat :=
  (pure 1 : ReaderT PUnit (Except Rat) Rat) >>= fun number ↦ throw (number + 1)

/-- The computation that runs a computation and gives a rational number in place of its value. -/
def monadMapConst : ReaderT PUnit (Except Rat) Rat :=
  Functor.mapConst (7 : Rat) (pure 2 : ReaderT PUnit (Except Rat) Rat)

/-- The computation that gives a rational number in place of the value of a computation that
fails, and fails as it does. -/
def monadMapConstFails : ReaderT PUnit (Except Rat) Rat :=
  Functor.mapConst (7 : Rat) (throw 4 : ReaderT PUnit (Except Rat) Rat)

/-- The computation that gives the difference of the value of a computation and 3, by a function
that a computation gives first. -/
def monadSeq : ReaderT PUnit (Except Rat) Rat :=
  (pure (fun (number : Rat) ↦ number - 3) : ReaderT PUnit (Except Rat) (Rat → Rat)) <*>
    (pure 5 : ReaderT PUnit (Except Rat) Rat)

/-- The sequential application of two computations that fail, which fails with the failure of the
first, whose function a map of a failing computation gives, so the computation of the function has
the type of a function in a target as well. -/
def monadSeqFirstFails : ReaderT PUnit (Except Rat) Rat :=
  ((fun (number other : Rat) ↦ other - number) <$> (throw 1 : ReaderT PUnit (Except Rat) Rat)) <*>
    (throw 2 : ReaderT PUnit (Except Rat) Rat)

/-- The sequential application of a computation of a function and a computation that fails, which
fails with the failure of the second. -/
def monadSeqSecondFails : ReaderT PUnit (Except Rat) Rat :=
  (pure (fun (number : Rat) ↦ number - 3) : ReaderT PUnit (Except Rat) (Rat → Rat)) <*>
    (throw 3 : ReaderT PUnit (Except Rat) Rat)

/-- The computation that runs two computations and gives the value of the first. -/
def monadSeqLeft : ReaderT PUnit (Except Rat) Rat :=
  (pure 2 : ReaderT PUnit (Except Rat) Rat) <* (pure 5 : ReaderT PUnit (Except Rat) Rat)

/-- The computation that runs two computations that fail, and fails with the failure of the
first. -/
def monadSeqLeftFirstFails : ReaderT PUnit (Except Rat) Rat :=
  (throw 1 : ReaderT PUnit (Except Rat) Rat) <* (throw 2 : ReaderT PUnit (Except Rat) Rat)

/-- The computation that runs a computation and then one that fails, and fails with the failure of
the second although it gives the value of the first. -/
def monadSeqLeftSecondFails : ReaderT PUnit (Except Rat) Rat :=
  (pure 2 : ReaderT PUnit (Except Rat) Rat) <* (throw 3 : ReaderT PUnit (Except Rat) Rat)

/-- The computation that runs two computations and gives the value of the second. -/
def monadSeqRight : ReaderT PUnit (Except Rat) Rat :=
  (pure 2 : ReaderT PUnit (Except Rat) Rat) *> (pure 5 : ReaderT PUnit (Except Rat) Rat)

/-- The computation that runs two computations that fail, and fails with the failure of the
first. -/
def monadSeqRightFirstFails : ReaderT PUnit (Except Rat) Rat :=
  (throw 1 : ReaderT PUnit (Except Rat) Rat) *> (throw 2 : ReaderT PUnit (Except Rat) Rat)

/-- The computation that runs a computation and then one that fails, and fails with the failure of
the second. -/
def monadSeqRightSecondFails : ReaderT PUnit (Except Rat) Rat :=
  (pure 2 : ReaderT PUnit (Except Rat) Rat) *> (throw 3 : ReaderT PUnit (Except Rat) Rat)

/-- The computation that handles the failure of a computation by one that gives the error and 1. -/
def computationTryCatch : ReaderT PUnit (Except Rat) Rat :=
  tryCatch (throw 4 : ReaderT PUnit (Except Rat) Rat) fun error ↦ pure (error + 1)

/-- The computation that handles no failure of a computation that gives its value. -/
def computationTryCatchSucceeds : ReaderT PUnit (Except Rat) Rat :=
  tryCatch (pure 2 : ReaderT PUnit (Except Rat) Rat) fun error ↦ pure (error + 1)

/-- The computation that handles the failure of a computation by one that fails with the error
and 1. -/
def computationTryCatchFails : ReaderT PUnit (Except Rat) Rat :=
  tryCatch (throw 4 : ReaderT PUnit (Except Rat) Rat) fun error ↦ throw (error + 1)

/-- The rational numbers from 0 on, which a step gives as the right summand of a sum that a
function maps. -/
def sumMap : Stream'.Seq Rat :=
  Stream'.Seq.corec (fun (number : Rat) ↦
    (@Functor.map (Sum Rat) _ _ _ (fun (other : Rat) ↦ (other * 2, other + 1))
      (Sum.inr number)).getRight?) 0

/-- The sequence of 0 alone, as a step gives the left summand of a sum that a function maps from the
second state on, which stays as it is. -/
def sumMapLeft : Stream'.Seq Rat :=
  Stream'.Seq.corec (fun (state : Rat ⊕ Rat) ↦
    (@Functor.map (Sum Rat) _ _ _
      (fun (number : Rat) ↦ ((number, Sum.inl number) : Rat × (Rat ⊕ Rat))) state).getRight?)
    (Sum.inr 0)

/-- The rational number that an option holds. -/
def optionGetD : Rat := (some (1 : Rat)).getD 2

/-- The default of an option that holds none. -/
def optionGetDNone : Rat := (none : Option Rat).getD 2

/-- The quotient of two rational numbers by the division of Mathlib, in lowest terms with its sign
in the numerator. -/
def rationalQuotient : Rat := 4 / -6

/-- The quotient by 0 by the division of Mathlib, which is 0. -/
def rationalQuotientZero : Rat := 4 / 0

/-- The power of a negative fraction to an odd exponent, which keeps the sign. -/
def rationalPower : Rat := (-2 / 3) ^ (3 : ℤ)

/-- The power of a negative fraction to a negative exponent, the power of its inverse. -/
def rationalPowerNegative : Rat := (-2 / 3) ^ (-3 : ℤ)

/-- The power of 0 to the exponent 0, which is 1. -/
def rationalPowerZero : Rat := 0 ^ (0 : ℤ)

/-- The power of 0 to a negative exponent, which is 0. -/
def rationalPowerZeroNegative : Rat := 0 ^ (-1 : ℤ)

/-- The lesser of two rational numbers, the second. -/
def rationalMinimum : Rat := min 2 (-3)

/-- The lesser of two rational numbers, the first. -/
def rationalMinimumFirst : Rat := min (1 / 2) (2 / 3)

/-- The greater of two rational numbers, the first. -/
def rationalMaximum : Rat := max 2 (-3)

/-- The greater of two rational numbers, the second. -/
def rationalMaximumSecond : Rat := max (1 / 2) (2 / 3)

/-- Whether 1, 2, and 3 are each less than 2. -/
def rationalLessThan : List Bool := [(1 : Rat), 2, 3].map fun x ↦ decide (x < 2)

/-- Whether 1, 2, and 3 are each at most 2. -/
def rationalLessEqual : List Bool := [(1 : Rat), 2, 3].map fun x ↦ decide (x ≤ 2)

/-- Whether 1, 2, and 3 are each equal to 2. -/
def rationalEquals : List Bool := [(1 : Rat), 2, 3].map fun x ↦ decide (x = 2)

/-- The ordering less than. -/
def orderingLess : Ordering := .lt

/-- The ordering equal to. -/
def orderingEqual : Ordering := .eq

/-- The ordering greater than. -/
def orderingGreater : Ordering := .gt

/-- The orderings of 1/3, 1/2, and 2/3 relative to 1/2. -/
def rationalCompare : List Ordering := [(1 / 3 : Rat), 1 / 2, 2 / 3].map fun x ↦ compare x (1 / 2)

/-- The first of 1, 2, and 3 where the ordering of a rational number relative to 1/2 is less than,
the second where it is equal to, and the third where it is greater than, at 1/3, 1/2, and 2/3. -/
def orderingCases : List Rat :=
  [(1 / 3 : Rat), 1 / 2, 2 / 3].map fun x ↦ Ordering.casesOn (compare x (1 / 2)) 1 2 3

/-- The disjunction of every pair of booleans. -/
def booleanOr : List Bool :=
  [(false, false), (false, true), (true, false), (true, true)].map fun (a, b) ↦ a || b

/-- The first of 1 and 2 where a boolean holds, and the second where it does not. -/
def booleanCond : List Rat := [true, false].map fun c ↦ cond c 1 2

/-- The quotient of two rational numbers, in lowest terms with its sign in the numerator. -/
def rationalDivide : Rat := (Rat.div? 4 (-6)).getD 7

/-- The default of the quotient by 0, which is none. -/
def rationalDivideZero : Rat := (Rat.div? 4 0).getD 7

/-- The difference of the values of two options, which tells the first value from the second. -/
def optionMap₂ : Rat :=
  (Option.map₂ (fun (first second : Rat) ↦ first - second) (some 5) (some 2)).getD 7

/-- The default of the binary map of two options whose first holds none. -/
def optionMap₂First : Rat :=
  (Option.map₂ (fun (first second : Rat) ↦ first - second) none (some 2)).getD 7

/-- The default of the binary map of two options whose second holds none. -/
def optionMap₂Second : Rat :=
  (Option.map₂ (fun (first second : Rat) ↦ first - second) (some 5) none).getD 7

/-- The stream of effects of the numbers that the first of two options holds, each step moving the
second option first, which fails once the first option holds none. -/
def monadicStreamUnfold : Falkara.Simulation.MonadicStream (ReaderT PUnit (Except Rat)) Rat :=
  Falkara.Simulation.MonadicStream.unfold (fun ((current, following) : Option Rat × Option Rat) ↦
    (fun (number : Rat) ↦ (number, following, (none : Option Rat))) <$>
      (current.map fun number ↦ (pure number : ReaderT PUnit (Except Rat) Rat)).getD (throw 7))
    (some 1, some 2)

/-- The stream of effects of a rational number, which a step that maps an option gives once and then
ends. -/
def monadicStreamUnfoldOption : Falkara.Simulation.MonadicStream (ReaderT PUnit (Except Rat)) Rat :=
  Falkara.Simulation.MonadicStream.unfoldOption (fun (option : Option Rat) ↦
    (pure (option.map fun number ↦ (number, (none : Option Rat))) :
      ReaderT PUnit (Except Rat) (Option (Rat × Option Rat))))
    (some 1)

/-- The stream of effects of the numbers that the first of two options holds, each step moving the
second option first, which fails once the first option holds none, while no step gives none. -/
def monadicStreamUnfoldOptionFails :
    Falkara.Simulation.MonadicStream (ReaderT PUnit (Except Rat)) Rat :=
  Falkara.Simulation.MonadicStream.unfoldOption
    (fun ((current, following) : Option Rat × Option Rat) ↦
      (fun (number : Rat) ↦ some (number, following, (none : Option Rat))) <$>
        (current.map fun number ↦ (pure number : ReaderT PUnit (Except Rat) Rat)).getD (throw 7))
    (some 1, some 2)

/-- The stream of effects of the differences that a step gives from 0 upon the numbers that the
inputs 1, 2, and then none hold, and the sums after them, which fails with the state where an input
holds none. -/
def monadicStreamMapAccum : Falkara.Simulation.MonadicStream (ReaderT PUnit (Except Rat)) Rat :=
  Falkara.Simulation.MonadicStream.mapAccum (fun (total : Rat) (input : Option Rat) ↦
    (fun (number : Rat) ↦ (total - number, total + 2 * number)) <$>
      (input.map fun number ↦ (pure number : ReaderT PUnit (Except Rat) Rat)).getD (throw total))
    0 (Stream'.cons (some 1) (Stream'.cons (some 2) (Stream'.const none)))

/-- The stream of effects of the states that a step gives from 1 upon the numbers that the inputs
1, 2, and then none hold, which fails with the state where an input holds none. -/
def monadicStreamScan : Falkara.Simulation.MonadicStream (ReaderT PUnit (Except Rat)) Rat :=
  Falkara.Simulation.MonadicStream.scan (fun (total : Rat) (input : Option Rat) ↦
    (fun (number : Rat) ↦ total * 2 + number) <$>
      (input.map fun number ↦ (pure number : ReaderT PUnit (Except Rat) Rat)).getD (throw total))
    1 (Stream'.cons (some 1) (Stream'.cons (some 2) (Stream'.const none)))

/-- The stream of effects of the states of the scan of the inputs 1, 2, and then none, each less
1. -/
def monadicStreamMap : Falkara.Simulation.MonadicStream (ReaderT PUnit (Except Rat)) Rat :=
  Falkara.Simulation.MonadicStream.map (fun (number : Rat) ↦ number - 1)
    (Falkara.Simulation.MonadicStream.scan (fun (total : Rat) (input : Option Rat) ↦
      (fun (number : Rat) ↦ total * 2 + number) <$>
        (input.map fun number ↦ (pure number : ReaderT PUnit (Except Rat) Rat)).getD (throw total))
      1 (Stream'.cons (some 1) (Stream'.cons (some 2) (Stream'.const none))))

/-- The resumption of the numbers that the first of two options holds, each step moving the second
option first, which ends with a result once the first option holds none. -/
def resumptionUnfold : Falkara.Simulation.Resumption Rat Rat :=
  Falkara.Simulation.Resumption.corec (fun ((current, following) : Option Rat × Option Rat) ↦
    (current.map fun number ↦
      (Sum.inr (number, following, (none : Option Rat)) :
        Rat ⊕ (Rat × Option Rat × Option Rat))).getD (Sum.inl 7))
    (some 1, some 2)

/-- The resumption of effects of the number that the first of two options holds, which ends with
the number of the second step as its result, as the second option holds no option of its own. -/
def monadicResumptionUnfold :
    Falkara.Simulation.MonadicResumption (ReaderT PUnit (Except Rat)) Rat Rat :=
  Falkara.Simulation.MonadicResumption.unfold
    (fun ((current, following) : Option Rat × Option (Option Rat)) ↦
      (fun (number : Rat) ↦
        (following.map fun (next : Option Rat) ↦
          (Sum.inr (number, next, (none : Option (Option Rat))) :
            Rat ⊕ (Rat × Option Rat × Option (Option Rat)))).getD (Sum.inl number)) <$>
        (current.map fun number ↦ (pure number : ReaderT PUnit (Except Rat) Rat)).getD (throw 7))
    (some 1, some (some 2))

/-- The resumption of effects of the number that the first of two options holds, which fails in its
second step, as the second option leaves the first option of the next state none. -/
def monadicResumptionUnfoldFails :
    Falkara.Simulation.MonadicResumption (ReaderT PUnit (Except Rat)) Rat Rat :=
  Falkara.Simulation.MonadicResumption.unfold
    (fun ((current, following) : Option Rat × Option (Option Rat)) ↦
      (fun (number : Rat) ↦
        (following.map fun (next : Option Rat) ↦
          (Sum.inr (number, next, (none : Option (Option Rat))) :
            Rat ⊕ (Rat × Option Rat × Option (Option Rat)))).getD (Sum.inl number)) <$>
        (current.map fun number ↦ (pure number : ReaderT PUnit (Except Rat) Rat)).getD (throw 7))
    (some 1, some none)

/-- The outputs of the resumption of the numbers that the first of two options holds, each step
moving the second option first, which end once the first option holds none. -/
def resumptionOutputs : Stream'.Seq Rat :=
  Falkara.Simulation.Resumption.outputs
    (Falkara.Simulation.Resumption.corec (fun ((current, following) : Option Rat × Option Rat) ↦
      (current.map fun number ↦
        (Sum.inr (number, following, (none : Option Rat)) :
          Rat ⊕ (Rat × Option Rat × Option Rat))).getD (Sum.inl 7))
      (some 1, some 2))

/-- The outputs of the resumption of effects of the number that the first of two options holds,
which end with the second step, as the second option holds no option of its own. -/
def monadicResumptionOutputs : Falkara.Simulation.MonadicStream (ReaderT PUnit (Except Rat)) Rat :=
  Falkara.Simulation.MonadicResumption.outputs
    (Falkara.Simulation.MonadicResumption.unfold
      (fun ((current, following) : Option Rat × Option (Option Rat)) ↦
        (fun (number : Rat) ↦
          (following.map fun (next : Option Rat) ↦
            (Sum.inr (number, next, (none : Option (Option Rat))) :
              Rat ⊕ (Rat × Option Rat × Option (Option Rat)))).getD (Sum.inl number)) <$>
          (current.map fun number ↦ (pure number : ReaderT PUnit (Except Rat) Rat)).getD
            (throw 7))
      (some 1, some (some 2)))

/-- The outputs of the resumption of effects of the number that the first of two options holds,
which fail in its second step, after an output, as the second option leaves the first option of the
next state none. -/
def monadicResumptionOutputsFails :
    Falkara.Simulation.MonadicStream (ReaderT PUnit (Except Rat)) Rat :=
  Falkara.Simulation.MonadicResumption.outputs
    (Falkara.Simulation.MonadicResumption.unfold
      (fun ((current, following) : Option Rat × Option (Option Rat)) ↦
        (fun (number : Rat) ↦
          (following.map fun (next : Option Rat) ↦
            (Sum.inr (number, next, (none : Option (Option Rat))) :
              Rat ⊕ (Rat × Option Rat × Option (Option Rat)))).getD (Sum.inl number)) <$>
          (current.map fun number ↦ (pure number : ReaderT PUnit (Except Rat) Rat)).getD
            (throw 7))
      (some 1, some none))

/-- The characters of a string of a letter, a character beyond the units of UTF-16, and a
period. -/
def stringCharacters : List Char := "a😀.".toList

/-- The string of a letter and a character beyond the units of UTF-16. -/
def stringOfCharacters : String := String.ofList ['C', '😀']

/-- The number of the characters of a string of a letter and a character beyond the units of
UTF-16. -/
def arrayLength : ℕ := "a😀".toList.length

/-- Whether 2 and 3 are at most 2. -/
def naturalLessEqual : List Bool := [2, 3].map fun (number : ℕ) ↦ decide (number ≤ 2)

/-- Whether both of two booleans hold, for three pairs of them. -/
def booleanAnd : List Bool :=
  [(true, false), (true, true), (false, true)].map fun ((first, second) : Bool × Bool) ↦
    first && second

/-- Whether two booleans do not hold. -/
def booleanNot : List Bool := [true, false].map fun (value : Bool) ↦ !value

/-- The infimum of every pair of booleans in their Boolean algebra, their conjunction. -/
def booleanInf : List Bool :=
  [(false, false), (false, true), (true, false), (true, true)].map
    fun ((first, second) : Bool × Bool) ↦ first ⊓ second

/-- The supremum of every pair of booleans in their Boolean algebra, their disjunction. -/
def booleanSup : List Bool :=
  [(false, false), (false, true), (true, false), (true, true)].map
    fun ((first, second) : Bool × Bool) ↦ first ⊔ second

/-- The complement of two booleans in their Boolean algebra, their negation. -/
def booleanCompl : List Bool := [true, false].map fun (value : Bool) ↦ valueᶜ

/-- Whether the first of two booleans implies the second, for every pair of them. -/
def booleanImplies : List Bool :=
  [(false, false), (false, true), (true, false), (true, true)].map
    fun ((first, second) : Bool × Bool) ↦ first ⇨ second

/-- Whether exactly one of two booleans holds, for every pair of them. -/
def booleanExclusiveOr : List Bool :=
  [(false, false), (false, true), (true, false), (true, true)].map
    fun ((first, second) : Bool × Bool) ↦ symmDiff first second

/-- Whether two booleans are equivalent, for every pair of them. -/
def booleanEquivalent : List Bool :=
  [(false, false), (false, true), (true, false), (true, true)].map
    fun ((first, second) : Bool × Bool) ↦ bihimp first second

/-- Whether the first of two booleans holds and the second does not, for every pair of them. -/
def booleanDifference : List Bool :=
  [(false, false), (false, true), (true, false), (true, true)].map
    fun ((first, second) : Bool × Bool) ↦ first \ second

/-- Whether every character of three lists is no period: of a list without one, of a list that
ends with one, and of the empty list. -/
def arrayEvery : List Bool :=
  [['a', 'b'], ['a', '.'], []].map fun (characters : List Char) ↦
    characters.all fun character ↦ character != '.'

/-- Whether two names, one in capitals, are names of devices. -/
def arrayContainsString : List Bool :=
  ["NUL", "nul"].map fun (name : String) ↦ ["CON", "NUL"].contains name

/-- Whether two characters are elements of a list of characters. -/
def arrayContainsCharacter : List Bool :=
  "bc".toList.map fun character ↦ ['a', 'b'].contains character

/-- Whether three lists start with a hyphen-minus: one that does, one that ends with it, and the
empty list. -/
def arrayHead : List Bool :=
  [['-', 'a'], ['a', '-'], []].map fun (characters : List Char) ↦
    characters.head?.any fun character ↦ character == '-'

/-- Whether three lists end with a hyphen-minus: one that starts with it, one that does, and the
empty list. -/
def arrayLast : List Bool :=
  [['-', 'a'], ['a', '-'], []].map fun (characters : List Char) ↦
    characters.getLast?.any fun character ↦ character == '-'

/-- The characters of a string before its first period. -/
def arrayTakeWhile : List Char := "a.b.c".toList.takeWhile fun character ↦ character != '.'

/-- The capitals of the letters {lit}`a` and {lit}`z`, of a capital, of letters beyond {lit}`a` to
{lit}`z`, and of the characters after {lit}`z` and before {lit}`a`. -/
def arrayMap : List Char :=
  ['a', 'z', 'A', 'ı', 'ß', '{', '`'].map fun character ↦ character.toUpper

/-- Whether the characters of a string are the letter {lit}`a`. -/
def characterEquals : List Bool := "aA".toList.map fun character ↦ character == 'a'

/-- Whether the characters of a string differ from the letter {lit}`a`. -/
def characterNotEquals : List Bool := "aA".toList.map fun character ↦ character != 'a'

/-- An integer of a literal beyond the integers that a number holds exactly. -/
def integerLiteral : ℤ := 123456789012345678901234567890

/-- The integer of a natural number. -/
def integerOfNatural : ℤ := ((42 : ℕ) : ℤ)

/-- The negation of an integer. -/
def integerNegate : ℤ := -(7 : ℤ)

/-- The sum of two integers. -/
def integerAdd : ℤ := (2 : ℤ) + 3

/-- The difference of two integers, below 0. -/
def integerSubtract : ℤ := (2 : ℤ) - 5

/-- The product of two integers. -/
def integerMultiply : ℤ := (6 : ℤ) * 7

/-- The quotients of 7 and of its negation by 2 and by its negation, rounded toward negative
infinity, of 6 by 3, which is exact, and of 7 by 0, which is 0. -/
def integerFloorDivide : List ℤ :=
  [(7, 2), (-7, 2), (7, -2), (-7, -2), (6, 3), (7, 0)].map fun ((x, y) : ℤ × ℤ) ↦ Int.fdiv x y

/-- The remainders of 7 and of its negation by 3 and by its negation, none of which is negative, of
its negation by 7, which divides it, and of 7 by 0, which is 7. -/
def integerModulo : List ℤ :=
  [(7, 3), (-7, 3), (7, -3), (-7, -3), (-7, 7), (7, 0)].map fun ((x, y) : ℤ × ℤ) ↦ x % y

/-- An integer times 2 to the power of 70, beyond the integers that a number holds exactly, and of
its negation. -/
def integerShiftLeft : List ℤ := [(3 : ℤ), -3].map fun (x : ℤ) ↦ x <<< (70 : ℕ)

/-- Whether -1, 2, and 3 are less than 2. -/
def integerLessThan : List Bool := [(-1 : ℤ), 2, 3].map fun x ↦ decide (x < 2)

/-- Whether -1, 2, and 3 are at most 2. -/
def integerLessEqual : List Bool := [(-1 : ℤ), 2, 3].map fun x ↦ decide (x ≤ 2)

/-- Whether -1, 2, and 3 are 2. -/
def integerEquals : List Bool := [(-1 : ℤ), 2, 3].map fun x ↦ decide (x = 2)

/-- The sum of two natural numbers. -/
def naturalAdd : ℕ := (2 : ℕ) + 3

/-- The differences of 5 and 2 and of 2 and 5, which is 0. -/
def naturalSubtract : List ℕ := [((5 : ℕ), (2 : ℕ)), (2, 5)].map fun ((a, b) : ℕ × ℕ) ↦ a - b

/-- The product of two natural numbers. -/
def naturalMultiply : ℕ := (6 : ℕ) * 7

/-- The rational numbers of an integer and of its negation. -/
def rationalOfInteger : List ℚ := [(7 : ℤ), -7].map fun (x : ℤ) ↦ (x : ℚ)

/-- The floors of 7/2, of its negation, and of the integer -3. -/
def rationalFloor : List ℤ := [(7 / 2 : ℚ), -7 / 2, -3].map fun (q : ℚ) ↦ ⌊q⌋

/-- The ceilings of 7/2, of its negation, and of the integer 3. -/
def rationalCeil : List ℤ := [(7 / 2 : ℚ), -7 / 2, 3].map fun (q : ℚ) ↦ ⌈q⌉

/-- The numbers of the bits of 0, of 255, of its negation, and of 2 to the power of 70, beyond the
integers that a number holds exactly. -/
def integerSize : List ℕ :=
  [(0 : ℤ), 255, -255, 1180591620717411303424].map fun (x : ℤ) ↦ x.size

/-- The floors of the roots of 10 to the power of 30, beyond the integers that a number holds
exactly, of the degrees 0, 1, 2, and 5, of 30 of the degree 3, and of -8 of the degree 3, which is
0. -/
def integerNthRoot : List ℤ :=
  [((0 : ℕ), (1000000000000000000000000000000 : ℤ)), (1, 1000000000000000000000000000000),
    (2, 1000000000000000000000000000000), (5, 1000000000000000000000000000000), (3, 30),
    (3, -8)].map fun ((n, x) : ℕ × ℤ) ↦ Int.nthRoot n x

/-- The natural numbers of 42, of 0, and of -42, which is 0. -/
def integerToNatural : List ℕ := [(42 : ℤ), 0, -42].map fun (x : ℤ) ↦ x.toNat

/-- The square roots of 2 to 3 and to 30 decimal places, the cube root of 27/8, which is exact, the
square roots of 12345 to the tens and of 0, and of -8, of the degree 0, and of the degree -2, each
0. -/
def rationalNthRoot : List ℚ :=
  [Rat.nthRoot 2 3 2, Rat.nthRoot 2 30 2, Rat.nthRoot 3 5 (27 / 8), Rat.nthRoot 2 (-1) 12345,
    Rat.nthRoot 2 2 0, Rat.nthRoot 3 2 (-8), Rat.nthRoot 0 2 8, Rat.nthRoot (-2) 2 8]

/-- The floors of the logarithms to the base 2 of 7, of 8, which is a power of it, of 1, of 1/3, of
1/4, which is a power of it, and of 2 to the power of 70, beyond the integers that a number holds
exactly, of 1/1000 to the base 10, and of 0, of -5, of 5 to the base 1, and of 1/5 to the base 0,
each 0. -/
def rationalLogarithm : List ℤ :=
  [((2 : ℕ), (7 : ℚ)), (2, 8), (2, 1), (2, 1 / 3), (2, 1 / 4), (2, 1180591620717411303424),
    (10, 1 / 1000), (2, 0), (2, -5), (1, 5), (0, 1 / 5)].map
    fun ((b, q) : ℕ × ℚ) ↦ Int.log b q

/-- The reciprocal of 2, and none, read as -1, for 0, which has none, and for none. -/
def optionBind : List ℚ :=
  [some (2 : ℚ), some 0, none].map fun (o : Option ℚ) ↦ (o.bind fun x ↦ Rat.div? 1 x).getD (-1)

/-- The double of 3 applied 0, 1, and 70 times, beyond the integers that a number holds exactly. -/
def naturalIterate : List ℤ := [(0 : ℕ), 1, 70].map fun (n : ℕ) ↦ (fun (x : ℤ) ↦ 2 * x)^[n] 3

end Translation.Vectors

translation_vector rationalLiteral Translation.Vectors.rationalLiteral
translation_vector rationalFraction Translation.Vectors.rationalFraction
translation_vector rationalNegate Translation.Vectors.rationalNegate
translation_vector rationalAdd Translation.Vectors.rationalAdd
translation_vector rationalSubtract Translation.Vectors.rationalSubtract
translation_vector rationalMultiply Translation.Vectors.rationalMultiply
translation_vector streamConst Translation.Vectors.streamConst
translation_vector streamCons Translation.Vectors.streamCons
translation_vector streamTail Translation.Vectors.streamTail
translation_vector streamZip Translation.Vectors.streamZip
translation_vector streamMap Translation.Vectors.streamMap
translation_vector sequenceCons Translation.Vectors.sequenceCons
translation_vector sequenceMap Translation.Vectors.sequenceMap
translation_vector streamUnfold Translation.Vectors.streamUnfold
translation_vector streamUnfold Translation.Vectors.streamUnfoldPattern
translation_vector optionMap Translation.Vectors.sequenceUnfold
translation_vector sequenceUnfold Translation.Vectors.sequenceUnfold
translation_vector sumGetRight Translation.Vectors.sumGetRight
translation_vector streamMapAccum Translation.Vectors.streamMapAccum
translation_vector streamScan Translation.Vectors.streamScan
translation_vector monadPure Translation.Vectors.monadPure
translation_vector monadMap Translation.Vectors.monadMap
translation_vector monadMap Translation.Vectors.monadMapFails
translation_vector monadBind Translation.Vectors.monadBind
translation_vector monadBind Translation.Vectors.monadBindFirstFails
translation_vector monadBind Translation.Vectors.monadBindSecondFails
translation_vector computationFail Translation.Vectors.monadBindSecondFails
translation_vector monadMap₂ Translation.Vectors.monadMap₂
translation_vector monadMap₂ Translation.Vectors.monadMap₂FirstFails
translation_vector monadMap₂ Translation.Vectors.monadMap₂SecondFails
translation_vector monadMapConst Translation.Vectors.monadMapConst
translation_vector monadMapConst Translation.Vectors.monadMapConstFails
translation_vector monadSeq Translation.Vectors.monadSeq
translation_vector monadSeq Translation.Vectors.monadSeqFirstFails
translation_vector monadSeq Translation.Vectors.monadSeqSecondFails
translation_vector monadSeqLeft Translation.Vectors.monadSeqLeft
translation_vector monadSeqLeft Translation.Vectors.monadSeqLeftFirstFails
translation_vector monadSeqLeft Translation.Vectors.monadSeqLeftSecondFails
translation_vector monadSeqRight Translation.Vectors.monadSeqRight
translation_vector monadSeqRight Translation.Vectors.monadSeqRightFirstFails
translation_vector monadSeqRight Translation.Vectors.monadSeqRightSecondFails
translation_vector computationTryCatch Translation.Vectors.computationTryCatch
translation_vector computationTryCatch Translation.Vectors.computationTryCatchSucceeds
translation_vector computationTryCatch Translation.Vectors.computationTryCatchFails
translation_vector sumMap Translation.Vectors.sumMap
translation_vector sumMap Translation.Vectors.sumMapLeft
translation_vector optionGetD Translation.Vectors.optionGetD
translation_vector optionGetD Translation.Vectors.optionGetDNone
translation_vector monadicStreamUnfold Translation.Vectors.monadicStreamUnfold
translation_vector monadicStreamUnfoldOption
  Translation.Vectors.monadicStreamUnfoldOption
translation_vector monadicStreamUnfoldOption
  Translation.Vectors.monadicStreamUnfoldOptionFails
translation_vector monadicStreamMapAccum Translation.Vectors.monadicStreamMapAccum
translation_vector monadicStreamScan Translation.Vectors.monadicStreamScan
translation_vector monadicStreamMap Translation.Vectors.monadicStreamMap
translation_vector resumptionUnfold Translation.Vectors.resumptionUnfold
translation_vector monadicResumptionUnfold Translation.Vectors.monadicResumptionUnfold
translation_vector monadicResumptionUnfold
  Translation.Vectors.monadicResumptionUnfoldFails
translation_vector rationalDivide Translation.Vectors.rationalDivide
translation_vector rationalDivide Translation.Vectors.rationalDivideZero
translation_vector rationalQuotient Translation.Vectors.rationalQuotient
translation_vector rationalQuotient Translation.Vectors.rationalQuotientZero
translation_vector rationalPower Translation.Vectors.rationalPower
translation_vector rationalPower Translation.Vectors.rationalPowerNegative
translation_vector rationalPower Translation.Vectors.rationalPowerZero
translation_vector rationalPower Translation.Vectors.rationalPowerZeroNegative
translation_vector rationalMinimum Translation.Vectors.rationalMinimum
translation_vector rationalMinimum Translation.Vectors.rationalMinimumFirst
translation_vector rationalMaximum Translation.Vectors.rationalMaximum
translation_vector rationalMaximum Translation.Vectors.rationalMaximumSecond
translation_vector rationalLessThan Translation.Vectors.rationalLessThan
translation_vector rationalLessEqual Translation.Vectors.rationalLessEqual
translation_vector rationalEquals Translation.Vectors.rationalEquals
translation_vector booleanOr Translation.Vectors.booleanOr
translation_vector booleanCond Translation.Vectors.booleanCond
translation_vector optionMap₂ Translation.Vectors.optionMap₂
translation_vector optionMap₂ Translation.Vectors.optionMap₂First
translation_vector optionMap₂ Translation.Vectors.optionMap₂Second
translation_vector resumptionOutputs Translation.Vectors.resumptionOutputs
translation_vector monadicResumptionOutputs Translation.Vectors.monadicResumptionOutputs
translation_vector monadicResumptionOutputs
  Translation.Vectors.monadicResumptionOutputsFails
translation_vector stringCharacters Translation.Vectors.stringCharacters
translation_vector stringOfCharacters Translation.Vectors.stringOfCharacters
translation_vector arrayLength Translation.Vectors.arrayLength
translation_vector naturalLessEqual Translation.Vectors.naturalLessEqual
translation_vector booleanAnd Translation.Vectors.booleanAnd
translation_vector booleanNot Translation.Vectors.booleanNot
translation_vector booleanAnd Translation.Vectors.booleanInf
translation_vector booleanOr Translation.Vectors.booleanSup
translation_vector booleanNot Translation.Vectors.booleanCompl
translation_vector booleanImplies Translation.Vectors.booleanImplies
translation_vector booleanExclusiveOr Translation.Vectors.booleanExclusiveOr
translation_vector booleanEquivalent Translation.Vectors.booleanEquivalent
translation_vector booleanDifference Translation.Vectors.booleanDifference
translation_vector arrayEvery Translation.Vectors.arrayEvery
translation_vector arrayContains Translation.Vectors.arrayContainsString
translation_vector arrayContains Translation.Vectors.arrayContainsCharacter
translation_vector arrayHead Translation.Vectors.arrayHead
translation_vector arrayLast Translation.Vectors.arrayLast
translation_vector optionAny Translation.Vectors.arrayHead
translation_vector optionAny Translation.Vectors.arrayLast
translation_vector arrayTakeWhile Translation.Vectors.arrayTakeWhile
translation_vector arrayMap Translation.Vectors.arrayMap
translation_vector characterToUpper Translation.Vectors.arrayMap
translation_vector characterEquals Translation.Vectors.characterEquals
translation_vector characterNotEquals Translation.Vectors.characterNotEquals
translation_vector integerLiteral Translation.Vectors.integerLiteral
translation_vector integerOfNatural Translation.Vectors.integerOfNatural
translation_vector integerNegate Translation.Vectors.integerNegate
translation_vector integerAdd Translation.Vectors.integerAdd
translation_vector integerSubtract Translation.Vectors.integerSubtract
translation_vector integerMultiply Translation.Vectors.integerMultiply
translation_vector integerFloorDivide Translation.Vectors.integerFloorDivide
translation_vector integerModulo Translation.Vectors.integerModulo
translation_vector integerShiftLeft Translation.Vectors.integerShiftLeft
translation_vector integerLessThan Translation.Vectors.integerLessThan
translation_vector integerLessEqual Translation.Vectors.integerLessEqual
translation_vector integerEquals Translation.Vectors.integerEquals
translation_vector naturalAdd Translation.Vectors.naturalAdd
translation_vector naturalSubtract Translation.Vectors.naturalSubtract
translation_vector naturalMultiply Translation.Vectors.naturalMultiply
translation_vector rationalOfInteger Translation.Vectors.rationalOfInteger
translation_vector rationalFloor Translation.Vectors.rationalFloor
translation_vector rationalCeil Translation.Vectors.rationalCeil
translation_vector integerSize Translation.Vectors.integerSize
translation_vector integerNthRoot Translation.Vectors.integerNthRoot
translation_vector integerToNatural Translation.Vectors.integerToNatural
translation_vector rationalNthRoot Translation.Vectors.rationalNthRoot
translation_vector rationalLogarithm Translation.Vectors.rationalLogarithm
translation_vector optionBind Translation.Vectors.optionBind
translation_vector naturalIterate Translation.Vectors.naturalIterate
translation_vector orderingLess Translation.Vectors.orderingLess
translation_vector orderingEqual Translation.Vectors.orderingEqual
translation_vector orderingGreater Translation.Vectors.orderingGreater
translation_vector rationalCompare Translation.Vectors.rationalCompare
translation_vector orderingCases Translation.Vectors.orderingCases
