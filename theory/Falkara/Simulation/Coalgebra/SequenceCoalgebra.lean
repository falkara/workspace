/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Falkara.Simulation.MonadicStream
public import Mathlib.CategoryTheory.Endofunctor.Algebra
public import Mathlib.CategoryTheory.Limits.Types.Products

import Falkara.Mathlib.Mathlib.Data.Seq.Basic

/-!
# Sequence Coalgebra

The module defines the sequence coalgebras, their behavior and their steps, as sequences and as
streams in a monad, and the coalgebra that maps every output.
-/

@[expose] public section

namespace Falkara.Simulation

open scoped CategoryTheory

universe u

/-- A sequence coalgebra, which gives from every state either nothing or an output and the next
state in a monad.

{cite "jacobs2017introduction"}[Section 2.2.1] -/
abbrev SequenceCoalgebra (Output : Type u) (m : Type u → Type u := Id) [Monad m]
    [LawfulMonad m] :=
  CategoryTheory.Endofunctor.Coalgebra
    ((CategoryTheory.Limits.Types.binaryProductFunctor.obj Output ⋙
      CategoryTheory.ofTypeFunctor Option) ⋙ CategoryTheory.ofTypeFunctor m)

/-- The behavior of a sequence coalgebra, which gives from every state the sequence of the outputs
that the coalgebra gives from the state on until it gives nothing.

{cite "jacobs2017introduction"}[Definition 2.3.1] -/
def SequenceCoalgebra.behavior {Output : Type u} (coalgebra : SequenceCoalgebra Output)
    (state : coalgebra.V) : Stream'.Seq Output :=
  Stream'.Seq.corec coalgebra.str state

/-- The steps of a sequence coalgebra, which gives from every state the sequence of the steps that
the coalgebra takes from the state on until it gives nothing, each an output with the next state,
the behavior of the coalgebra whose output is the whole step.

{cite "jacobs2017introduction"}[generalizes Definition 2.3.1] -/
def SequenceCoalgebra.steps {Output : Type u} (coalgebra : SequenceCoalgebra Output)
    (state : coalgebra.V) :
    Stream'.Seq ((CategoryTheory.Limits.Types.binaryProductFunctor.obj Output).obj coalgebra.V) :=
  Stream'.Seq.corec (fun current ↦
    let step : Option (Output × coalgebra.V) := coalgebra.str current
    step.map fun step ↦ (step, step.2)) state

/-- The coalgebra that maps every output of a sequence coalgebra by a function, upon the state space
of the coalgebra.

{name}`CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans` -/
def SequenceCoalgebra.mapOutput {Output MappedOutput : Type u} {m : Type u → Type u} [Monad m]
    [LawfulMonad m] (coalgebra : SequenceCoalgebra Output m)
    (f : (output : Output) → MappedOutput) : SequenceCoalgebra MappedOutput m where
  V := coalgebra.V
  str := TypeCat.ofHom fun state ↦
    ((fun (step : Option (Output × coalgebra.V)) ↦ step.map fun step ↦ (f step.1, step.2)) <$>
      (coalgebra.str state : m (Option (Output × coalgebra.V))) :
      m (Option (MappedOutput × coalgebra.V)))

/-- The behavior of a sequence coalgebra in a monad, which gives from every state the stream in the
monad of the outputs that the coalgebra gives from the state on until it gives nothing.

{cite "jacobs2017introduction"}[generalizes Definition 2.3.1] -/
def SequenceCoalgebra.behaviorM {Output : Type u} {m : Type u → Type u} [Monad m] [LawfulMonad m]
    (coalgebra : SequenceCoalgebra Output m) (state : coalgebra.V) : MonadicStream m Output :=
  MonadicStream.unfoldOption (fun current ↦
    (fun (step : Option (Output × coalgebra.V)) ↦ step.map fun step ↦ (step.1, step.2)) <$>
      (coalgebra.str current : m (Option (Output × coalgebra.V)))) state

/-- The steps of a sequence coalgebra in a monad, which gives from every state the stream in the
monad of the steps that the coalgebra takes from the state on until it gives nothing, each an
output with the next state.

{cite "jacobs2017introduction"}[generalizes Definition 2.3.1] -/
def SequenceCoalgebra.stepsM {Output : Type u} {m : Type u → Type u} [Monad m] [LawfulMonad m]
    (coalgebra : SequenceCoalgebra Output m) (state : coalgebra.V) :
    MonadicStream m
      ((CategoryTheory.Limits.Types.binaryProductFunctor.obj Output).obj coalgebra.V) :=
  MonadicStream.unfoldOption (fun current ↦
    (fun (step : Option (Output × coalgebra.V)) ↦ step.map fun step ↦ (step, step.2)) <$>
      (coalgebra.str current : m (Option (Output × coalgebra.V)))) state

/-- The map of a computation of an option by the identity function is the computation. -/
private theorem map_map_id {m : Type u → Type u} [Monad m] [LawfulMonad m] {α : Type u}
    (step : m (Option α)) : Option.map id <$> step = step := by
  simp

namespace SequenceCoalgebra

/-- The coalgebra that maps every output of a sequence coalgebra by a function is the image of the
coalgebra under the functor of coalgebras of the natural transformation that maps every output by
the function.

{name}`CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans` -/
theorem mapOutput_eq_functorOfNatTrans_obj {Output MappedOutput : Type u} {m : Type u → Type u}
    [Monad m] [LawfulMonad m] (coalgebra : SequenceCoalgebra Output m)
    (f : (output : Output) → MappedOutput) :
    coalgebra.mapOutput f = (CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans
      (CategoryTheory.Functor.whiskerRight
        (CategoryTheory.Functor.whiskerRight
          (CategoryTheory.Limits.Types.binaryProductFunctor.map (TypeCat.ofHom f))
          (CategoryTheory.ofTypeFunctor Option))
        (CategoryTheory.ofTypeFunctor m))).obj coalgebra :=
  rfl

/-- In the identity monad, every prefix of the behavior of a sequence coalgebra in a monad is the
prefix of its behavior. -/
theorem behaviorM_take {Output : Type u} (coalgebra : SequenceCoalgebra Output)
    (state : coalgebra.V) (count : ℕ) :
    coalgebra.behaviorM state count = (coalgebra.behavior state).take count :=
  (MonadicStream.unfoldOption_id _ _ _).trans <|
    congrArg (Stream'.Seq.take count <| Stream'.Seq.corec · state) (funext fun _ ↦ Option.map_id')

/-- In the identity monad, every prefix of the steps of a sequence coalgebra in a monad is the
prefix of its steps. -/
theorem stepsM_take {Output : Type u} (coalgebra : SequenceCoalgebra Output)
    (state : coalgebra.V) (count : ℕ) :
    coalgebra.stepsM state count = (coalgebra.steps state).take count :=
  MonadicStream.unfoldOption_id _ _ _

/-- In every lawful monad, the behavior of a sequence coalgebra is the stream of the outputs of its
steps. -/
theorem behaviorM_eq_map_stepsM {Output : Type u} {m : Type u → Type u} [Monad m]
    [LawfulMonad m] (coalgebra : SequenceCoalgebra Output m) (state : coalgebra.V) (count : ℕ) :
    coalgebra.behaviorM state count =
      MonadicStream.map (fun (step : Output × coalgebra.V) ↦ step.1) (coalgebra.stepsM state)
        count :=
  MonadicStream.unfoldOption_map Prod.fst (fun _ ↦ .symm <|
    (Functor.map_map (Option.map fun (step : Output × coalgebra.V) ↦ (step, step.2)) _ _).trans <|
      congrArg (· <$> _) <| funext <| Option.map_map _ _) state count

/-- In every lawful monad, the behavior of the coalgebra that maps every output of a sequence
coalgebra maps every output of the behavior of the coalgebra. -/
theorem behaviorM_mapOutput {Output MappedOutput : Type u} {m : Type u → Type u} [Monad m]
    [LawfulMonad m] (coalgebra : SequenceCoalgebra Output m)
    (f : (output : Output) → MappedOutput) (state : coalgebra.V) (count : ℕ) :
    (coalgebra.mapOutput f).behaviorM state count =
      MonadicStream.map f (coalgebra.behaviorM state) count :=
  MonadicStream.unfoldOption_map f
    (fun _ ↦ (map_map_id _).trans (congrArg (_ <$> ·) (map_map_id _).symm)) state count

/-- The behavior of a sequence coalgebra at a state ends where the coalgebra gives nothing from the
state, and otherwise opens with the output that the coalgebra gives and goes on with the behavior at
the next state.

{cite "jacobs2017introduction"}[Proposition 1.2.1] -/
theorem behavior_destruct {Output : Type u}
    (coalgebra : SequenceCoalgebra Output) (state : coalgebra.V) :
    (coalgebra.behavior state).destruct =
      Stream'.Seq.omap coalgebra.behavior (coalgebra.str state) :=
  Stream'.Seq.corec_eq _ _

/-- The behavior of a sequence coalgebra at a state ends where the coalgebra gives nothing, and
otherwise opens with the output that the coalgebra gives and goes on with the behavior at the next
state.

{cite "jacobs2017introduction"}[Proposition 1.2.1] -/
theorem behavior_eq {Output : Type u} (coalgebra : SequenceCoalgebra Output)
    (state : coalgebra.V) :
    let step : Option (Output × coalgebra.V) := coalgebra.str state
    coalgebra.behavior state =
      (step.map fun step ↦ Stream'.Seq.cons step.1 (coalgebra.behavior step.2)).getD
        Stream'.Seq.nil := by
  rcases h : (coalgebra.str state : Option (Output × coalgebra.V)) with _ | step
  exacts [Stream'.Seq.corec_nil _ _ h, Stream'.Seq.corec_cons h]

/-- The steps of a sequence coalgebra at a state end where the coalgebra gives nothing, and
otherwise open with the step that the coalgebra takes and go on with the steps from the next
state. -/
theorem steps_eq {Output : Type u} (coalgebra : SequenceCoalgebra Output)
    (state : coalgebra.V) :
    let step : Option (Output × coalgebra.V) := coalgebra.str state
    coalgebra.steps state =
      (step.map fun step ↦ Stream'.Seq.cons step (coalgebra.steps step.2)).getD
        Stream'.Seq.nil := by
  rcases h : (coalgebra.str state : Option (Output × coalgebra.V)) with _ | step
  exacts [Stream'.Seq.corec_nil _ _ (congrArg (Option.map _) h),
    Stream'.Seq.corec_cons (congrArg (Option.map _) h)]

/-- The behavior of a sequence coalgebra at a state is the sequence of the outputs of its steps. -/
theorem behavior_eq_map_steps {Output : Type u}
    (coalgebra : SequenceCoalgebra Output) (state : coalgebra.V) :
    coalgebra.behavior state = (coalgebra.steps state).map Prod.fst :=
  .symm <| (Stream'.Seq.map_corec _ _ state).trans <| congrArg (Stream'.Seq.corec · state) <|
    funext fun _ ↦ (Option.map_map _ _ _).trans Option.map_id'

/-- The behavior of the coalgebra that maps every output of a sequence coalgebra maps every output
of the behavior of the coalgebra. -/
theorem behavior_mapOutput {Output MappedOutput : Type u}
    (coalgebra : SequenceCoalgebra Output) (f : (output : Output) → MappedOutput)
    (state : coalgebra.V) :
    (coalgebra.mapOutput f).behavior state = (coalgebra.behavior state).map f :=
  (Stream'.Seq.map_corec _ f state).symm

end SequenceCoalgebra

end Falkara.Simulation
