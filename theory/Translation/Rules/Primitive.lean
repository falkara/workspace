/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

import Aesop.BuiltinRules
import Falkara.Mathlib.Init.Data.Rat.Basic
import Falkara.Mathlib.Mathlib.Control.Applicative
import Falkara.Mathlib.Mathlib.Data.Int.Bitwise
import Falkara.Mathlib.Mathlib.Data.Rat.NthRoot.Defs
import Falkara.Simulation.MonadicResumption
import Mathlib.CategoryTheory.Category.Init
import Mathlib.Data.Int.Log
import Translator.Source.Lean.Rule.Command

/-!
# Primitive

The module lists the rules by which a translator reads the constants of Lean that are the primitives
of a target, each at the number of arguments that an application of its constant takes: the
arithmetic, the order, and the comparison of the rational numbers, of the integers, and of the
natural numbers, the options, the streams, the sequences, and the sums, the operations of a monad,
the streams in a monad and the resumptions, the booleans, the characters, the strings, the lists,
and the orderings.

## Implementation Notes

The arithmetic of the rational numbers holds at {name}`Rat` alone, as the operators of Lean are
generic over their types and a target implements the arithmetic of the rational numbers alone.

The accumulating map and the scan of a stream are the combinators of the theory,
{name}`Stream'.mapAccum` and {name}`Stream'.scanl`, which Mathlib lacks, and so are the streams in a
monad and their combinators and the resumptions, so the module imports the modules of the theory
that state them, and no other. The theory states the accumulating map and the scan upon streams that
never end, and what they give upon a stream that opens with a list,
{name}`Stream'.take_mapAccum_append` and {name}`Stream'.take_scanl_append`, which the rules of a
target assume of its streams that end, and which no vector checks, as no vector holds a stream that
ends, while inputs that fail or need services lie outside the theory. The checked quotient of two
rational numbers, {name}`Rat.div?`, is a combinator of the theory as well, as Mathlib divides by 0
and gives 0, and its module builds on the rational numbers of the core of Lean alone, so the rules
bring no notation of Mathlib into the reading of the theory of another package, while the binary
map of two options is that of Mathlib, {name}`Option.map₂`, which a target implements as the
function of its own that takes both options and a function of two parameters.

The operations of a monad, {name}`pure`, {lit}`<$>`, {lit}`>>=`, and the binary map of the theory,
{name}`Applicative.map₂`, which Mathlib lacks, hold at a monad that is a parameter, as the theory
states every function in a monad for every lawful monad, and at {name}`ReaderT`, the monad by which
the theory states the computations of Effect, at which their vectors compute, and at no other monad,
so the map of the options is never read as the map of a monad. A failure and its handling hold at
every monad, as their first argument is the type of the failures rather than the monad. The rest of
the class of monads of Lean, the map to a constant value and the sequential application and its
two halves, holds at {name}`ReaderT` alone, where their vectors compute, as no function of the
theory takes them at a monad that is a parameter, and a rule that nothing reads is deleted rather
than kept.
-/

-- The rational numbers, the options, the streams, the sequences, and the sums.
translation_rule OfNat.ofNat 3 at Rat primitive rationalLiteral
translation_rule Neg.neg 3 at Rat primitive rationalNegate
translation_rule HAdd.hAdd 6 at Rat primitive rationalAdd
translation_rule HSub.hSub 6 at Rat primitive rationalSubtract
translation_rule HMul.hMul 6 at Rat primitive rationalMultiply
translation_rule HDiv.hDiv 6 at Rat primitive rationalQuotient
translation_rule HPow.hPow 6 at Rat primitive rationalPower
translation_rule Min.min 4 at Rat primitive rationalMinimum
translation_rule Max.max 4 at Rat primitive rationalMaximum
translation_rule Option.some 2 primitive optionSome
translation_rule Option.none 1 primitive optionNone
translation_rule Stream'.map 4 primitive streamMap
translation_rule Stream'.Seq.map 4 primitive sequenceMap
translation_rule Stream'.zip 6 primitive streamZip
translation_rule Stream'.cons 3 primitive streamCons
translation_rule Stream'.tail 2 primitive streamTail
translation_rule Stream'.Seq.destruct 2 primitive sequenceDestruct
translation_rule Stream'.const 2 primitive streamConst
translation_rule Stream'.Seq.nil 1 primitive sequenceNil
translation_rule Stream'.Seq.cons 3 primitive sequenceCons
translation_rule Option.map 4 primitive optionMap
translation_rule Stream'.corec' 4 primitive streamUnfold
translation_rule Stream'.Seq.corec 4 primitive sequenceUnfold
translation_rule Sum.getRight? 3 primitive sumGetRight
translation_rule Sum.inr 3 primitive sumRight
translation_rule Sum.inl 3 primitive sumLeft
translation_rule Functor.map 6 at Sum primitive sumMap
translation_rule Stream'.mapAccum 6 primitive streamMapAccum
translation_rule Stream'.scanl 5 primitive streamScan

-- The operations of the monad that a function takes as a parameter, and of the model of Effect,
-- at which their vectors compute.
translation_rule Pure.pure 4 at parameter primitive monadPure
translation_rule Functor.map 6 at parameter primitive monadMap
translation_rule Bind.bind 6 at parameter primitive monadBind
translation_rule Pure.pure 4 at ReaderT primitive monadPure
translation_rule Functor.map 6 at ReaderT primitive monadMap
translation_rule Bind.bind 6 at ReaderT primitive monadBind
translation_rule Applicative.map₂ 8 at parameter primitive monadMap₂
translation_rule Applicative.map₂ 8 at ReaderT primitive monadMap₂
translation_rule MonadExcept.throw 5 primitive computationFail
translation_rule Functor.mapConst 6 at ReaderT primitive monadMapConst
translation_rule Seq.seq 6 at ReaderT primitive monadSeq
translation_rule SeqLeft.seqLeft 6 at ReaderT primitive monadSeqLeft
translation_rule SeqRight.seqRight 6 at ReaderT primitive monadSeqRight
translation_rule MonadExcept.tryCatch 6 primitive computationTryCatch
translation_rule Option.getD 3 primitive optionGetD

-- The checked quotient of two rational numbers, and the binary map of two options.
translation_rule Rat.div? 2 primitive rationalDivide
translation_rule Option.map₂ 6 primitive optionMap₂

-- The streams in a monad.
translation_rule Falkara.Simulation.MonadicStream.unfold 6 primitive monadicStreamUnfold
translation_rule Falkara.Simulation.MonadicStream.unfoldOption 6 primitive
  monadicStreamUnfoldOption
translation_rule Falkara.Simulation.MonadicStream.mapAccum 8 primitive monadicStreamMapAccum
translation_rule Falkara.Simulation.MonadicStream.scan 7 primitive monadicStreamScan
translation_rule Falkara.Simulation.MonadicStream.map 6 primitive monadicStreamMap

-- The resumptions, and the resumptions in a monad.
translation_rule Falkara.Simulation.Resumption.corec 5 primitive resumptionUnfold
translation_rule Falkara.Simulation.MonadicResumption.unfold 7 primitive monadicResumptionUnfold
translation_rule Falkara.Simulation.Resumption.outputs 3 primitive resumptionOutputs
translation_rule Falkara.Simulation.MonadicResumption.outputs 5 primitive monadicResumptionOutputs

-- The booleans, the natural numbers, the characters, the strings, and the lists.
translation_rule Bool.true 0 primitive booleanTrue
translation_rule Bool.false 0 primitive booleanFalse
translation_rule String.toList 1 primitive stringCharacters
translation_rule String.ofList 1 primitive stringOfCharacters
translation_rule List.length 2 primitive arrayLength
translation_rule LE.le 4 at Nat primitive naturalLessEqual
translation_rule Bool.and 2 primitive booleanAnd
translation_rule Bool.not 1 primitive booleanNot
translation_rule Bool.or 2 primitive booleanOr
translation_rule HImp.himp 4 at Bool primitive booleanImplies
translation_rule symmDiff 5 at Bool primitive booleanExclusiveOr
translation_rule bihimp 5 at Bool primitive booleanEquivalent
translation_rule SDiff.sdiff 4 at Bool primitive booleanDifference
translation_rule Min.min 4 at Bool primitive booleanAnd
translation_rule Max.max 4 at Bool primitive booleanOr
translation_rule Compl.compl 3 at Bool primitive booleanNot
translation_rule cond 4 primitive booleanCond
translation_rule LT.lt 4 at Rat primitive rationalLessThan
translation_rule LE.le 4 at Rat primitive rationalLessEqual
translation_rule Eq 3 at Rat primitive rationalEquals
translation_rule List.all 3 primitive arrayEvery
translation_rule List.contains 4 at String primitive arrayContains
translation_rule List.contains 4 at Char primitive arrayContains
translation_rule List.head? 2 primitive arrayHead
translation_rule List.getLast? 2 primitive arrayLast
translation_rule Option.any 3 primitive optionAny
translation_rule List.takeWhile 3 primitive arrayTakeWhile
translation_rule List.map 4 primitive arrayMap
translation_rule Char.toUpper 1 primitive characterToUpper
translation_rule BEq.beq 4 at Char primitive characterEquals
translation_rule bne 4 at Char primitive characterNotEquals

-- The integers.
translation_rule OfNat.ofNat 3 at Int primitive integerLiteral
translation_rule Nat.cast 3 at Int primitive integerOfNatural
translation_rule Neg.neg 3 at Int primitive integerNegate
translation_rule HAdd.hAdd 6 at Int primitive integerAdd
translation_rule HSub.hSub 6 at Int primitive integerSubtract
translation_rule HMul.hMul 6 at Int primitive integerMultiply
translation_rule Int.fdiv 2 primitive integerFloorDivide
translation_rule HMod.hMod 6 at Int primitive integerModulo
translation_rule HShiftLeft.hShiftLeft 6 at Int primitive integerShiftLeft
translation_rule LT.lt 4 at Int primitive integerLessThan
translation_rule LE.le 4 at Int primitive integerLessEqual
translation_rule Eq 3 at Int primitive integerEquals
translation_rule Int.cast 3 at Rat primitive rationalOfInteger
translation_rule Int.floor 5 at Rat primitive rationalFloor
translation_rule Int.ceil 5 at Rat primitive rationalCeil
translation_rule Int.size 1 primitive integerSize
translation_rule Int.nthRoot 2 primitive integerNthRoot
translation_rule Int.toNat 1 primitive integerToNatural
translation_rule Rat.nthRoot 3 primitive rationalNthRoot
translation_rule Int.log 6 at Rat primitive rationalLogarithm
translation_rule Option.bind 4 primitive optionBind
translation_rule Nat.iterate 4 primitive naturalIterate

-- The orderings.
translation_rule Ordering.lt 0 primitive orderingLess
translation_rule Ordering.eq 0 primitive orderingEqual
translation_rule Ordering.gt 0 primitive orderingGreater
translation_rule Ord.compare 4 at Rat primitive rationalCompare
translation_rule Ordering.casesOn 5 primitive orderingCases

-- The arithmetic of the natural numbers.
translation_rule HAdd.hAdd 6 at Nat primitive naturalAdd
translation_rule HSub.hSub 6 at Nat primitive naturalSubtract
translation_rule HMul.hMul 6 at Nat primitive naturalMultiply
