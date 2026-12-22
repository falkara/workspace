/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Falkara.Mathlib.Mathlib.CategoryTheory.Types.Basic
public import Falkara.Simulation.Coalgebra.SequenceCoalgebra
public import Falkara.Simulation.MonadicResumption

/-!
# Resumption Coalgebra

The module defines the resumption coalgebras, the sequence coalgebra that a resumption coalgebra
runs as once it leaves its result out, their behavior and their steps, which the sequence coalgebra
gives, and their channel, the resumption of the outputs and of the result, whose outputs are the
behavior.

## Implementation Notes

Jacobs gives the functor no name. The coalgebra cites the section of the sequence coalgebras, whose
functor $`1 + (A \times X)` is the case of the type with one value as the type of results, and is
named after the resumptions, {lit}`Resumption`, the final coalgebra of its functor.
-/

@[expose] public section

namespace Falkara.Simulation

open scoped CategoryTheory

universe u

/-- A resumption coalgebra, which gives from every state either a result or an output and the next
state in a monad.

{cite "jacobs2017introduction"}[Section 2.2.1] -/
abbrev ResumptionCoalgebra (Output Done : Type u) (m : Type u → Type u := Id) [Monad m]
    [LawfulMonad m] :=
  CategoryTheory.Endofunctor.Coalgebra
    ((CategoryTheory.Limits.Types.binaryProductFunctor.obj Output ⋙
      CategoryTheory.binaryCoproductFunctor Done) ⋙ CategoryTheory.ofTypeFunctor m)

/-- The sequence coalgebra that a resumption coalgebra runs as without its result, which gives
nothing where the resumption coalgebra gives a result, upon the state space of the coalgebra.

{name}`CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans` -/
def ResumptionCoalgebra.toSequenceCoalgebra {Output Done : Type u} {m : Type u → Type u}
    [Monad m] [LawfulMonad m] (coalgebra : ResumptionCoalgebra Output Done m) :
    SequenceCoalgebra Output m where
  V := coalgebra.V
  str := TypeCat.ofHom fun state ↦
    ((fun (step : Done ⊕ (Output × coalgebra.V)) ↦ step.getRight?) <$>
      (coalgebra.str state : m (Done ⊕ (Output × coalgebra.V))) :
      m (Option (Output × coalgebra.V)))

/-- The behavior of a resumption coalgebra, which gives from every state the sequence of the outputs
that the coalgebra gives from the state on until it gives a result.

{cite "jacobs2017introduction"}[Definition 2.3.1] -/
def ResumptionCoalgebra.behavior {Output Done : Type u}
    (coalgebra : ResumptionCoalgebra Output Done) (state : coalgebra.V) : Stream'.Seq Output :=
  coalgebra.toSequenceCoalgebra.behavior state

/-- The steps of a resumption coalgebra, which gives from every state the sequence of the steps that
the coalgebra takes from the state on until it gives a result, each an output with the next state.

{cite "jacobs2017introduction"}[generalizes Definition 2.3.1] -/
def ResumptionCoalgebra.steps {Output Done : Type u}
    (coalgebra : ResumptionCoalgebra Output Done) (state : coalgebra.V) :
    Stream'.Seq ((CategoryTheory.Limits.Types.binaryProductFunctor.obj Output).obj coalgebra.V) :=
  coalgebra.toSequenceCoalgebra.steps state

/-- The behavior of a resumption coalgebra in a monad, which gives from every state the stream in
the monad of the outputs that the coalgebra gives from the state on until it gives a result.

{cite "jacobs2017introduction"}[generalizes Definition 2.3.1] -/
def ResumptionCoalgebra.behaviorM {Output Done : Type u} {m : Type u → Type u} [Monad m]
    [LawfulMonad m] (coalgebra : ResumptionCoalgebra Output Done m) (state : coalgebra.V) :
    MonadicStream m Output :=
  coalgebra.toSequenceCoalgebra.behaviorM state

/-- The steps of a resumption coalgebra in a monad, which gives from every state the stream in the
monad of the steps that the coalgebra takes from the state on until it gives a result, each an
output with the next state.

{cite "jacobs2017introduction"}[generalizes Definition 2.3.1] -/
def ResumptionCoalgebra.stepsM {Output Done : Type u} {m : Type u → Type u} [Monad m]
    [LawfulMonad m] (coalgebra : ResumptionCoalgebra Output Done m) (state : coalgebra.V) :
    MonadicStream m
      ((CategoryTheory.Limits.Types.binaryProductFunctor.obj Output).obj coalgebra.V) :=
  coalgebra.toSequenceCoalgebra.stepsM state

/-- The channel of a resumption coalgebra, which gives from every state the resumption of the
outputs that the coalgebra gives from the state on and of the result that it gives at last.

{cite "jacobs2017introduction"}[Definition 2.3.1] -/
def ResumptionCoalgebra.channel {Output Done : Type u}
    (coalgebra : ResumptionCoalgebra Output Done) (state : coalgebra.V) : Resumption Output Done :=
  Resumption.corec (fun current ↦
    (fun (step : Output × coalgebra.V) ↦ (step.1, step.2)) <$>
      (coalgebra.str current : Done ⊕ (Output × coalgebra.V))) state

/-- The channel of a resumption coalgebra in a monad, which gives from every state the resumption in
the monad of the outputs that the coalgebra gives from the state on and of the result that it gives
at last.

{cite "jacobs2017introduction"}[generalizes Definition 2.3.1] -/
def ResumptionCoalgebra.channelM {Output Done : Type u} {m : Type u → Type u} [Monad m]
    [LawfulMonad m] (coalgebra : ResumptionCoalgebra Output Done m) (state : coalgebra.V) :
    MonadicResumption m Output Done :=
  MonadicResumption.unfold (fun current ↦
    (fun (step : Done ⊕ (Output × coalgebra.V)) ↦
      (fun (step : Output × coalgebra.V) ↦ (step.1, step.2)) <$> step) <$>
      (coalgebra.str current : m (Done ⊕ (Output × coalgebra.V)))) state

namespace ResumptionCoalgebra

/-- The sequence coalgebra of a resumption coalgebra is the image of the coalgebra under the functor
of coalgebras of the natural transformation that gives nothing in place of a result.

{name}`CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans` -/
theorem toSequenceCoalgebra_eq_functorOfNatTrans_obj {Output Done : Type u}
    {m : Type u → Type u} [Monad m] [LawfulMonad m]
    (coalgebra : ResumptionCoalgebra Output Done m) :
    coalgebra.toSequenceCoalgebra = (CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans
      (CategoryTheory.Functor.whiskerRight
        (CategoryTheory.Functor.whiskerLeft
          (CategoryTheory.Limits.Types.binaryProductFunctor.obj Output)
          { app := fun _ ↦ TypeCat.ofHom Sum.getRight?
            naturality := fun _ _ _ ↦ by
              ext step
              rcases step with result | next <;> rfl } :
          CategoryTheory.Limits.Types.binaryProductFunctor.obj Output ⋙
              CategoryTheory.binaryCoproductFunctor Done ⟶
            CategoryTheory.Limits.Types.binaryProductFunctor.obj Output ⋙
              CategoryTheory.ofTypeFunctor Option)
        (CategoryTheory.ofTypeFunctor m))).obj coalgebra :=
  rfl

/-- In the identity monad, every prefix of the channel of a resumption coalgebra in a monad is the
prefix of its channel. -/
theorem channelM_take {Output Done : Type u} (coalgebra : ResumptionCoalgebra Output Done)
    (state : coalgebra.V) (count : ℕ) :
    coalgebra.channelM state count = (coalgebra.channel state).take count :=
  MonadicResumption.unfold_id _ _ _

/-- In every lawful monad, the outputs of the channel of a resumption coalgebra are its behavior. -/
theorem channelM_outputs {Output Done : Type u} {m : Type u → Type u} [Monad m] [LawfulMonad m]
    (coalgebra : ResumptionCoalgebra Output Done m) (state : coalgebra.V) (count : ℕ) :
    (coalgebra.channelM state).outputs count = coalgebra.behaviorM state count := by
  refine (MonadicResumption.outputs_unfold _ _ _).trans <|
    congrArg (MonadicStream.unfoldOption · state count) <| funext fun _ ↦
      (Functor.map_map _ _ _).trans <| .trans (congrArg (· <$> _) <| funext fun result ↦ ?_)
        (Functor.map_map _ _ _).symm
  cases result <;> rfl

/-- In the identity monad, every prefix of the behavior of a resumption coalgebra in a monad is the
prefix of its behavior. -/
theorem behaviorM_take {Output Done : Type u} (coalgebra : ResumptionCoalgebra Output Done)
    (state : coalgebra.V) (count : ℕ) :
    coalgebra.behaviorM state count = (coalgebra.behavior state).take count :=
  coalgebra.toSequenceCoalgebra.behaviorM_take state count

/-- In the identity monad, every prefix of the steps of a resumption coalgebra in a monad is the
prefix of its steps. -/
theorem stepsM_take {Output Done : Type u} (coalgebra : ResumptionCoalgebra Output Done)
    (state : coalgebra.V) (count : ℕ) :
    coalgebra.stepsM state count = (coalgebra.steps state).take count :=
  coalgebra.toSequenceCoalgebra.stepsM_take state count

/-- The outputs of the channel of a resumption coalgebra are its behavior. -/
theorem channel_outputs {Output Done : Type u} (coalgebra : ResumptionCoalgebra Output Done)
    (state : coalgebra.V) :
    (coalgebra.channel state).outputs = coalgebra.behavior state := by
  refine (Resumption.outputs_corec _ _).trans <|
    congrArg (Stream'.Seq.corec · state) <| funext fun current ↦ ?_
  change Sum.getRight? (_ <$> (coalgebra.str current : Done ⊕ (Output × coalgebra.V))) =
    Sum.getRight? _
  cases (coalgebra.str current : Done ⊕ (Output × coalgebra.V)) <;> rfl

/-- The behavior of a resumption coalgebra at a state is the sequence of the outputs of its steps.
-/
theorem behavior_eq_map_steps {Output Done : Type u}
    (coalgebra : ResumptionCoalgebra Output Done) (state : coalgebra.V) :
    coalgebra.behavior state = (coalgebra.steps state).map Prod.fst :=
  coalgebra.toSequenceCoalgebra.behavior_eq_map_steps state

end ResumptionCoalgebra

end Falkara.Simulation
