/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Core.Vocabulary
public import Falkara.Mathlib.Init.Data.Rat.Basic
public import Falkara.Mathlib.Mathlib.Control.Applicative
public import Falkara.Mathlib.Mathlib.Data.Int.Bitwise
public import Falkara.Mathlib.Mathlib.Data.Rat.NthRoot.Defs
public import Falkara.Simulation.MonadicResumption
public import Mathlib.Data.Int.Log

/-!
# Primitive

The module defines the meaning of every primitive of the core, the value of Lean that the primitive
stands for, such as the sum of two rational numbers or the accumulating map of a stream, by cases
on the primitive, with the type of that value.

## Implementation Notes

The primitives take values of different types, so the meaning of a primitive is a value of a type
that the primitive gives, a dependent function rather than a function into one type. A primitive
whose value is polymorphic, such as the map of a stream, means the whole family of its values, a
function of its type parameters, each an explicit parameter in the order in which its constant of
Lean takes it as an implicit one, so a reading instantiates the family at the types of a term, and
every type parameter lies in one universe, as the streams and the resumptions in a monad of the
theory take theirs.

A family over types lies one universe above them, while a primitive of fixed types, such as the
sum of two rational numbers, gives a value of a type in the lowest universe, which Lean lifts to
the universe of the families by {name}`ULift`, as the universes of Lean are not cumulative.

An operation of a monad holds at every monad, whatever class its constant of Lean asks for, such as
{name}`Pure` for the value of a computation, as the core states every function in a monad for a
monad, and a failure holds at every monad that fails with a type, as its constant asks for no
more.

Whether a natural number is at most another means the proposition, as Lean states the order of the
natural numbers by a proposition that a reading decides.

The material implication, the exclusive or, and the equivalence of two booleans mean the Heyting
implication, the symmetric difference, and the bi-implication of the Boolean algebra of the
booleans of Mathlib, which are those of logic at the booleans.

The map of a sum is the map of the functor of the sums of Mathlib, rather than the map of both
summands, {name}`Sum.map`, with the identity on the left summand, as the two are equal at every
sum but not by definition.
-/

@[expose] public section

namespace Translator.Core

universe u

/-- Gives the type of the value of Lean that a primitive stands for, a function of its type
parameters where the value is polymorphic. -/
def Primitive.Denotation : Primitive → Type (u + 1)
  | .rationalLiteral => ULift (ℕ → Rat)
  | .rationalFraction => ULift (ℕ → ℕ → Rat)
  | .rationalNegate => ULift (Rat → Rat)
  | .rationalAdd => ULift (Rat → Rat → Rat)
  | .rationalSubtract => ULift (Rat → Rat → Rat)
  | .rationalMultiply => ULift (Rat → Rat → Rat)
  | .optionSome => (α : Type u) → α → Option α
  | .optionNone => (α : Type u) → Option α
  | .streamMap => (α β : Type u) → (α → β) → Stream' α → Stream' β
  | .sequenceMap => (α β : Type u) → (α → β) → Stream'.Seq α → Stream'.Seq β
  | .streamZip => (α β δ : Type u) → (α → β → δ) → Stream' α → Stream' β → Stream' δ
  | .streamCons => (α : Type u) → α → Stream' α → Stream' α
  | .streamTail => (α : Type u) → Stream' α → Stream' α
  | .sequenceDestruct => (α : Type u) → Stream'.Seq α → Option (Stream'.Seq1 α)
  | .streamConst => (α : Type u) → α → Stream' α
  | .sequenceNil => (α : Type u) → Stream'.Seq α
  | .sequenceCons => (α : Type u) → α → Stream'.Seq α → Stream'.Seq α
  | .optionMap => (α β : Type u) → (α → β) → Option α → Option β
  | .streamUnfold => (α β : Type u) → (α → β × α) → α → Stream' β
  | .sequenceUnfold => (α β : Type u) → (β → Option (α × β)) → β → Stream'.Seq α
  | .sumGetRight => (α β : Type u) → α ⊕ β → Option β
  | .sumRight => (α β : Type u) → β → α ⊕ β
  | .streamMapAccum => (σ α β : Type u) → (σ → α → β × σ) → σ → Stream' α → Stream' β
  | .streamScan => (σ α : Type u) → (σ → α → σ) → σ → Stream' α → Stream' σ
  | .monadPure => (m : Type u → Type u) → [Monad m] → (α : Type u) → α → m α
  | .monadMap => (m : Type u → Type u) → [Monad m] → (α β : Type u) → (α → β) → m α → m β
  | .monadBind => (m : Type u → Type u) → [Monad m] → (α β : Type u) → m α → (α → m β) → m β
  | .computationFail =>
    (ε : Type u) → (m : Type u → Type u) → [MonadExcept ε m] → (α : Type u) → ε → m α
  | .monadicStreamUnfold => (m : Type u → Type u) → [Monad m] → (σ β : Type u) →
    (σ → m (β × σ)) → σ → Falkara.Simulation.MonadicStream m β
  | .monadicStreamUnfoldOption => (m : Type u → Type u) → [Monad m] → (σ β : Type u) →
    (σ → m (Option (β × σ))) → σ → Falkara.Simulation.MonadicStream m β
  | .monadicStreamMapAccum => (m : Type u → Type u) → [Monad m] → (σ α β : Type u) →
    (σ → α → m (β × σ)) → σ → Stream' α → Falkara.Simulation.MonadicStream m β
  | .monadicStreamScan => (m : Type u → Type u) → [Monad m] → (σ α : Type u) →
    (σ → α → m σ) → σ → Stream' α → Falkara.Simulation.MonadicStream m σ
  | .monadicStreamMap => (m : Type u → Type u) → [Monad m] → (α β : Type u) →
    (α → β) → Falkara.Simulation.MonadicStream m α → Falkara.Simulation.MonadicStream m β
  | .optionGetD => (α : Type u) → Option α → α → α
  | .sumMap => (ε α β : Type u) → (α → β) → ε ⊕ α → ε ⊕ β
  | .sumLeft => (α β : Type u) → α → α ⊕ β
  | .resumptionUnfold => (α β σ : Type u) →
    (σ → β ⊕ (α × σ)) → σ → Falkara.Simulation.Resumption α β
  | .monadicResumptionUnfold => (m : Type u → Type u) → [Monad m] → (α β σ : Type u) →
    (σ → m (β ⊕ (α × σ))) → σ → Falkara.Simulation.MonadicResumption m α β
  | .rationalDivide => ULift (Rat → Rat → Option Rat)
  | .rationalQuotient => ULift (Rat → Rat → Rat)
  | .rationalPower => ULift (Rat → ℤ → Rat)
  | .rationalMinimum => ULift (Rat → Rat → Rat)
  | .rationalMaximum => ULift (Rat → Rat → Rat)
  | .rationalLessThan => ULift (Rat → Rat → Prop)
  | .rationalLessEqual => ULift (Rat → Rat → Prop)
  | .rationalEquals => ULift (Rat → Rat → Prop)
  | .booleanOr => ULift (Bool → Bool → Bool)
  | .booleanCond => (α : Type u) → Bool → α → α → α
  | .optionMap₂ => (α β γ : Type u) → (α → β → γ) → Option α → Option β → Option γ
  | .monadMap₂ => (m : Type u → Type u) → [Monad m] → (α β γ : Type u) →
    (α → β → γ) → m α → m β → m γ
  | .resumptionOutputs => (α β : Type u) → Falkara.Simulation.Resumption α β → Stream'.Seq α
  | .monadicResumptionOutputs => (m : Type u → Type u) → [Monad m] → (α β : Type u) →
    Falkara.Simulation.MonadicResumption m α β → Falkara.Simulation.MonadicStream m α
  | .booleanTrue => ULift Bool
  | .booleanFalse => ULift Bool
  | .stringCharacters => ULift (String → List Char)
  | .stringOfCharacters => ULift (List Char → String)
  | .arrayLength => (α : Type u) → List α → ℕ
  | .naturalLessEqual => ULift (ℕ → ℕ → Prop)
  | .booleanAnd => ULift (Bool → Bool → Bool)
  | .booleanNot => ULift (Bool → Bool)
  | .booleanImplies => ULift (Bool → Bool → Bool)
  | .booleanExclusiveOr => ULift (Bool → Bool → Bool)
  | .booleanEquivalent => ULift (Bool → Bool → Bool)
  | .booleanDifference => ULift (Bool → Bool → Bool)
  | .arrayEvery => (α : Type u) → List α → (α → Bool) → Bool
  | .arrayContains => (α : Type u) → [BEq α] → List α → α → Bool
  | .arrayHead => (α : Type u) → List α → Option α
  | .arrayLast => (α : Type u) → List α → Option α
  | .optionAny => (α : Type u) → (α → Bool) → Option α → Bool
  | .arrayTakeWhile => (α : Type u) → (α → Bool) → List α → List α
  | .arrayMap => (α β : Type u) → (α → β) → List α → List β
  | .characterToUpper => ULift (Char → Char)
  | .characterEquals => ULift (Char → Char → Bool)
  | .characterNotEquals => ULift (Char → Char → Bool)
  | .integerLiteral => ULift (ℕ → ℤ)
  | .integerOfNatural => ULift (ℕ → ℤ)
  | .integerNegate => ULift (ℤ → ℤ)
  | .integerAdd => ULift (ℤ → ℤ → ℤ)
  | .integerSubtract => ULift (ℤ → ℤ → ℤ)
  | .integerMultiply => ULift (ℤ → ℤ → ℤ)
  | .integerFloorDivide => ULift (ℤ → ℤ → ℤ)
  | .integerModulo => ULift (ℤ → ℤ → ℤ)
  | .integerShiftLeft => ULift (ℤ → ℕ → ℤ)
  | .integerLessThan => ULift (ℤ → ℤ → Prop)
  | .integerLessEqual => ULift (ℤ → ℤ → Prop)
  | .integerEquals => ULift (ℤ → ℤ → Prop)
  | .naturalAdd => ULift (ℕ → ℕ → ℕ)
  | .naturalSubtract => ULift (ℕ → ℕ → ℕ)
  | .naturalMultiply => ULift (ℕ → ℕ → ℕ)
  | .rationalOfInteger => ULift (ℤ → ℚ)
  | .rationalFloor => ULift (ℚ → ℤ)
  | .rationalCeil => ULift (ℚ → ℤ)
  | .integerSize => ULift (ℤ → ℕ)
  | .integerNthRoot => ULift (ℕ → ℤ → ℤ)
  | .integerToNatural => ULift (ℤ → ℕ)
  | .rationalNthRoot => ULift (ℤ → ℤ → ℚ → ℚ)
  | .rationalLogarithm => ULift (ℕ → ℚ → ℤ)
  | .optionBind => (α β : Type u) → Option α → (α → Option β) → Option β
  | .naturalIterate => (α : Type u) → (α → α) → ℕ → α → α
  | .orderingLess | .orderingEqual | .orderingGreater => ULift Ordering
  | .rationalCompare => ULift (Rat → Rat → Ordering)
  | .orderingCases => (α : Type u) → Ordering → α → α → α → α
  | .monadMapConst => (m : Type u → Type u) → [Monad m] → (α β : Type u) → α → m β → m α
  | .monadSeq =>
    (m : Type u → Type u) → [Monad m] → (α β : Type u) → m (α → β) → (Unit → m α) → m β
  | .monadSeqLeft => (m : Type u → Type u) → [Monad m] → (α β : Type u) → m α → (Unit → m β) → m α
  | .monadSeqRight =>
    (m : Type u → Type u) → [Monad m] → (α β : Type u) → m α → (Unit → m β) → m β
  | .computationTryCatch =>
    (ε : Type u) → (m : Type u → Type u) → [MonadExcept ε m] → (α : Type u) → m α → (ε → m α) →
      m α

/-- Gives the value of Lean that a primitive stands for. -/
def Primitive.denote : (primitive : Primitive) → primitive.Denotation.{u}
  | .rationalLiteral => ULift.up fun n ↦ (n : Rat)
  | .rationalFraction => ULift.up fun n d ↦ (n : Rat) / d
  | .rationalNegate => ULift.up fun x ↦ -x
  | .rationalAdd => ULift.up fun x y ↦ x + y
  | .rationalSubtract => ULift.up fun x y ↦ x - y
  | .rationalMultiply => ULift.up fun x y ↦ x * y
  | .optionSome => @Option.some
  | .optionNone => @Option.none
  | .streamMap => @Stream'.map
  | .sequenceMap => @Stream'.Seq.map
  | .streamZip => @Stream'.zip
  | .streamCons => @Stream'.cons
  | .streamTail => @Stream'.tail
  | .sequenceDestruct => @Stream'.Seq.destruct
  | .streamConst => @Stream'.const
  | .sequenceNil => @Stream'.Seq.nil
  | .sequenceCons => @Stream'.Seq.cons
  | .optionMap => @Option.map
  | .streamUnfold => @Stream'.corec'
  | .sequenceUnfold => @Stream'.Seq.corec
  | .sumGetRight => @Sum.getRight?
  | .sumRight => @Sum.inr
  | .streamMapAccum => @Stream'.mapAccum
  | .streamScan => @Stream'.scanl
  | .monadPure => fun _ _ _ ↦ pure
  | .monadMap => fun _ _ _ _ f x ↦ f <$> x
  | .monadBind => fun _ _ _ _ ↦ bind
  | .computationFail => fun _ _ _ _ ↦ throw
  | .monadicStreamUnfold => @Falkara.Simulation.MonadicStream.unfold
  | .monadicStreamUnfoldOption => @Falkara.Simulation.MonadicStream.unfoldOption
  | .monadicStreamMapAccum => @Falkara.Simulation.MonadicStream.mapAccum
  | .monadicStreamScan => @Falkara.Simulation.MonadicStream.scan
  | .monadicStreamMap => @Falkara.Simulation.MonadicStream.map
  | .optionGetD => @Option.getD
  | .sumMap => fun _ _ _ f s ↦ f <$> s
  | .sumLeft => @Sum.inl
  | .resumptionUnfold => @Falkara.Simulation.Resumption.corec
  | .monadicResumptionUnfold => @Falkara.Simulation.MonadicResumption.unfold
  | .rationalDivide => ULift.up Rat.div?
  | .rationalQuotient => ULift.up fun x y ↦ x / y
  | .rationalPower => ULift.up fun x n ↦ x ^ n
  | .rationalMinimum => ULift.up fun x y ↦ min x y
  | .rationalMaximum => ULift.up fun x y ↦ max x y
  | .rationalLessThan => ULift.up fun x y ↦ x < y
  | .rationalLessEqual => ULift.up fun x y ↦ x ≤ y
  | .rationalEquals => ULift.up fun x y ↦ x = y
  | .booleanOr => ULift.up fun a b ↦ a || b
  | .booleanCond => @cond
  | .optionMap₂ => @Option.map₂
  | .monadMap₂ => fun _ _ _ _ _ ↦ Applicative.map₂
  | .resumptionOutputs => @Falkara.Simulation.Resumption.outputs
  | .monadicResumptionOutputs => @Falkara.Simulation.MonadicResumption.outputs
  | .booleanTrue => ULift.up true
  | .booleanFalse => ULift.up false
  | .stringCharacters => ULift.up String.toList
  | .stringOfCharacters => ULift.up String.ofList
  | .arrayLength => @List.length
  | .naturalLessEqual => ULift.up fun a b ↦ a ≤ b
  | .booleanAnd => ULift.up fun a b ↦ a && b
  | .booleanNot => ULift.up fun a ↦ !a
  | .booleanImplies => ULift.up fun a b ↦ a ⇨ b
  | .booleanExclusiveOr => ULift.up fun a b ↦ symmDiff a b
  | .booleanEquivalent => ULift.up fun a b ↦ bihimp a b
  | .booleanDifference => ULift.up fun a b ↦ a \ b
  | .arrayEvery => @List.all
  | .arrayContains => @List.contains
  | .arrayHead => @List.head?
  | .arrayLast => @List.getLast?
  | .optionAny => @Option.any
  | .arrayTakeWhile => @List.takeWhile
  | .arrayMap => @List.map
  | .characterToUpper => ULift.up Char.toUpper
  | .characterEquals => ULift.up fun a b ↦ a == b
  | .characterNotEquals => ULift.up fun a b ↦ a != b
  | .integerLiteral => ULift.up fun n ↦ (n : ℤ)
  | .integerOfNatural => ULift.up fun n ↦ (n : ℤ)
  | .integerNegate => ULift.up fun x ↦ -x
  | .integerAdd => ULift.up fun x y ↦ x + y
  | .integerSubtract => ULift.up fun x y ↦ x - y
  | .integerMultiply => ULift.up fun x y ↦ x * y
  | .integerFloorDivide => ULift.up fun x y ↦ Int.fdiv x y
  | .integerModulo => ULift.up fun x y ↦ x % y
  | .integerShiftLeft => ULift.up fun x n ↦ x <<< n
  | .integerLessThan => ULift.up fun x y ↦ x < y
  | .integerLessEqual => ULift.up fun x y ↦ x ≤ y
  | .integerEquals => ULift.up fun x y ↦ x = y
  | .naturalAdd => ULift.up fun a b ↦ a + b
  | .naturalSubtract => ULift.up fun a b ↦ a - b
  | .naturalMultiply => ULift.up fun a b ↦ a * b
  | .rationalOfInteger => ULift.up fun x ↦ (x : ℚ)
  | .rationalFloor => ULift.up fun q ↦ ⌊q⌋
  | .rationalCeil => ULift.up fun q ↦ ⌈q⌉
  | .integerSize => ULift.up Int.size
  | .integerNthRoot => ULift.up Int.nthRoot
  | .integerToNatural => ULift.up Int.toNat
  | .rationalNthRoot => ULift.up Rat.nthRoot
  | .rationalLogarithm => ULift.up fun b q ↦ Int.log b q
  | .optionBind => @Option.bind
  | .naturalIterate => @Nat.iterate
  | .orderingLess => ULift.up .lt
  | .orderingEqual => ULift.up .eq
  | .orderingGreater => ULift.up .gt
  | .rationalCompare => ULift.up fun x y ↦ compare x y
  | .orderingCases => fun _ o less equal greater ↦ Ordering.casesOn o less equal greater
  | .monadMapConst => fun _ _ _ _ ↦ Functor.mapConst
  | .monadSeq => fun _ _ _ _ ↦ Seq.seq
  | .monadSeqLeft => fun _ _ _ _ ↦ SeqLeft.seqLeft
  | .monadSeqRight => fun _ _ _ _ ↦ SeqRight.seqRight
  | .computationTryCatch => fun _ _ _ _ ↦ tryCatch

/-- The fraction of two natural number literals is the quotient of their rational numbers, which
the reading of Lean gives the fraction in place of, as {name}`Primitive.readFrom?` names it. -/
theorem Primitive.denote_rationalFraction (n d : ℕ) :
    (Primitive.denote.{u} .rationalFraction).down n d =
      (Primitive.denote.{u} .rationalQuotient).down n d :=
  rfl

end Translator.Core
