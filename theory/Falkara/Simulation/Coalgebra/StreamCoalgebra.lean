/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Falkara.Simulation.Coalgebra.MealyMachine

/-!
# Stream Coalgebra

The module defines the stream coalgebras, their behavior and their steps, as streams and as streams
in a monad, the coalgebra that maps every output, and the Mealy machine that a coalgebra runs as,
which takes inputs that carry nothing, so that a coalgebra composes with a machine.

## Implementation Notes

The product takes the output before the state, whereas the corollary that names the stream
coalgebras takes the state first.
-/

@[expose] public section

namespace Falkara.Simulation

open scoped CategoryTheory

universe u

/-- A stream coalgebra, which gives from every state an output and the next state in a monad.

{cite "jacobs2017introduction"}[Corollary 2.3.6.1] -/
abbrev StreamCoalgebra (Output : Type u) (m : Type u → Type u := Id) [Monad m] [LawfulMonad m] :=
  CategoryTheory.Endofunctor.Coalgebra
    (CategoryTheory.Limits.Types.binaryProductFunctor.obj Output ⋙ CategoryTheory.ofTypeFunctor m)

/-- The behavior of a stream coalgebra, which gives from every state the stream of the outputs that
the coalgebra gives from the state on.

{cite "jacobs2017introduction"}[Definition 2.3.1] -/
def StreamCoalgebra.behavior {Output : Type u} (coalgebra : StreamCoalgebra Output)
    (state : coalgebra.V) : Stream' Output :=
  Stream'.corec' coalgebra.str state

/-- The steps of a stream coalgebra, which gives from every state the stream of the steps that the
coalgebra takes from the state on, each an output with the next state, the behavior of the
coalgebra whose output is the whole step.

{cite "jacobs2017introduction"}[generalizes Definition 2.3.1] -/
def StreamCoalgebra.steps {Output : Type u} (coalgebra : StreamCoalgebra Output)
    (state : coalgebra.V) :
    Stream' ((CategoryTheory.Limits.Types.binaryProductFunctor.obj Output).obj coalgebra.V) :=
  Stream'.corec' (fun current ↦
    let step : Output × coalgebra.V := coalgebra.str current
    (step, step.2)) state

/-- The coalgebra that maps every output of a stream coalgebra by a function, upon the state space
of the coalgebra.

{name}`CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans` -/
def StreamCoalgebra.mapOutput {Output MappedOutput : Type u} {m : Type u → Type u} [Monad m]
    [LawfulMonad m] (coalgebra : StreamCoalgebra Output m)
    (f : (output : Output) → MappedOutput) : StreamCoalgebra MappedOutput m where
  V := coalgebra.V
  str := TypeCat.ofHom fun state ↦
    ((fun (step : Output × coalgebra.V) ↦ (f step.1, step.2)) <$>
      (coalgebra.str state : m (Output × coalgebra.V)) : m (MappedOutput × coalgebra.V))

/-- The Mealy machine that a stream coalgebra runs as, which takes inputs that carry nothing and
gives upon every one of them the step of the coalgebra, upon the state space of the coalgebra.

{name}`CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans` -/
def StreamCoalgebra.toMealyMachine {Output : Type u} {m : Type u → Type u} [Monad m]
    [LawfulMonad m] (coalgebra : StreamCoalgebra Output m) : MealyMachine PUnit Output m where
  V := coalgebra.V
  str := TypeCat.ofHom fun state ↦
    (TypeCat.ofHom fun _ ↦ (coalgebra.str state : m (Output × coalgebra.V)) :
      PUnit ⟶ m (Output × coalgebra.V))

/-- The behavior of a stream coalgebra in a monad, which gives from every state the stream in the
monad of the outputs that the coalgebra gives from the state on.

{cite "jacobs2017introduction"}[generalizes Definition 2.3.1] -/
def StreamCoalgebra.behaviorM {Output : Type u} {m : Type u → Type u} [Monad m] [LawfulMonad m]
    (coalgebra : StreamCoalgebra Output m) (state : coalgebra.V) : MonadicStream m Output :=
  MonadicStream.unfold (fun current ↦
    (fun (step : Output × coalgebra.V) ↦ (step.1, step.2)) <$>
      (coalgebra.str current : m (Output × coalgebra.V))) state

/-- The steps of a stream coalgebra in a monad, which gives from every state the stream in the monad
of the steps that the coalgebra takes from the state on, each an output with the next state.

{cite "jacobs2017introduction"}[generalizes Definition 2.3.1] -/
def StreamCoalgebra.stepsM {Output : Type u} {m : Type u → Type u} [Monad m] [LawfulMonad m]
    (coalgebra : StreamCoalgebra Output m) (state : coalgebra.V) :
    MonadicStream m
      ((CategoryTheory.Limits.Types.binaryProductFunctor.obj Output).obj coalgebra.V) :=
  MonadicStream.unfold (fun current ↦
    (fun (step : Output × coalgebra.V) ↦ (step, step.2)) <$>
      (coalgebra.str current : m (Output × coalgebra.V))) state

namespace StreamCoalgebra

/-- The coalgebra that maps every output of a stream coalgebra by a function is the image of the
coalgebra under the functor of coalgebras of the natural transformation that maps every output by
the function.

{name}`CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans` -/
theorem mapOutput_eq_functorOfNatTrans_obj {Output MappedOutput : Type u} {m : Type u → Type u}
    [Monad m] [LawfulMonad m] (coalgebra : StreamCoalgebra Output m)
    (f : (output : Output) → MappedOutput) :
    coalgebra.mapOutput f = (CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans
      (CategoryTheory.Functor.whiskerRight
        (CategoryTheory.Limits.Types.binaryProductFunctor.map (TypeCat.ofHom f))
        (CategoryTheory.ofTypeFunctor m))).obj coalgebra :=
  rfl

/-- The Mealy machine of a stream coalgebra is the image of the coalgebra under the functor of
coalgebras of the natural transformation into the functions from the type with one value.

{name}`CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans` -/
theorem toMealyMachine_eq_functorOfNatTrans_obj {Output : Type u} {m : Type u → Type u}
    [Monad m] [LawfulMonad m] (coalgebra : StreamCoalgebra Output m) :
    coalgebra.toMealyMachine = (CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans
      (CategoryTheory.CategoryStruct.comp (CategoryTheory.Functor.rightUnitor _).inv
        (CategoryTheory.Functor.whiskerLeft _ CategoryTheory.Coyoneda.punitIso.inv))).obj
      coalgebra :=
  rfl

/-- In the identity monad, every prefix of the behavior of a stream coalgebra in a monad is the
prefix of its behavior. -/
theorem behaviorM_take {Output : Type u} (coalgebra : StreamCoalgebra Output)
    (state : coalgebra.V) (count : ℕ) :
    coalgebra.behaviorM state count = (coalgebra.behavior state).take count :=
  MonadicStream.unfold_id _ _ _

/-- In the identity monad, every prefix of the steps of a stream coalgebra in a monad is the prefix
of its steps. -/
theorem stepsM_take {Output : Type u} (coalgebra : StreamCoalgebra Output)
    (state : coalgebra.V) (count : ℕ) :
    coalgebra.stepsM state count = (coalgebra.steps state).take count :=
  MonadicStream.unfold_id _ _ _

/-- In every lawful monad, the behavior of a stream coalgebra is the stream of the outputs of its
steps. -/
theorem behaviorM_eq_map_stepsM {Output : Type u} {m : Type u → Type u} [Monad m]
    [LawfulMonad m] (coalgebra : StreamCoalgebra Output m) (state : coalgebra.V) (count : ℕ) :
    coalgebra.behaviorM state count =
      MonadicStream.map (fun (step : Output × coalgebra.V) ↦ step.1) (coalgebra.stepsM state)
        count :=
  MonadicStream.unfold_map id Prod.fst (fun _ ↦ (Functor.map_map
    (fun (step : Output × coalgebra.V) ↦ (step, step.2)) (fun step ↦ (step.1.1, step.2)) _).symm)
    state count

/-- In every lawful monad, the behavior of the coalgebra that maps every output of a stream
coalgebra maps every output of the behavior of the coalgebra. -/
theorem behaviorM_mapOutput {Output MappedOutput : Type u} {m : Type u → Type u} [Monad m]
    [LawfulMonad m] (coalgebra : StreamCoalgebra Output m)
    (f : (output : Output) → MappedOutput) (state : coalgebra.V) (count : ℕ) :
    (coalgebra.mapOutput f).behaviorM state count =
      MonadicStream.map f (coalgebra.behaviorM state) count :=
  MonadicStream.unfold_map id f
    (fun _ ↦ (id_map _).trans (congrArg (_ <$> ·) (id_map _).symm)) state count

/-- In every lawful monad, the Mealy machine of a stream coalgebra behaves upon any inputs as the
coalgebra. -/
theorem behaviorM_toMealyMachine {Output : Type u} {m : Type u → Type u} [Monad m]
    [LawfulMonad m] (coalgebra : StreamCoalgebra Output m) (state : coalgebra.V)
    (inputs : Stream' PUnit) (count : ℕ) :
    coalgebra.toMealyMachine.behaviorM state inputs count = coalgebra.behaviorM state count :=
  MonadicStream.mapAccum_eq_unfold (fun current ↦
    (fun (step : Output × coalgebra.V) ↦ (step.1, step.2)) <$>
      (coalgebra.str current : m (Output × coalgebra.V))) state inputs count

/-- The behavior of a stream coalgebra at a state opens with the output that the coalgebra gives
from the state and goes on with the behavior at the next state.

{cite "jacobs2017introduction"}[Corollary 2.3.6.1] -/
theorem behavior_eq {Output : Type u} (coalgebra : StreamCoalgebra Output)
    (state : coalgebra.V) :
    coalgebra.behavior state =
      Stream'.cons (coalgebra.str state).1 (coalgebra.behavior (coalgebra.str state).2) :=
  Stream'.corec'_eq _ _

/-- The steps of a stream coalgebra at a state open with the step that the coalgebra takes from the
state and go on with the steps from the next state. -/
theorem steps_eq {Output : Type u} (coalgebra : StreamCoalgebra Output) (state : coalgebra.V) :
    coalgebra.steps state =
      Stream'.cons (coalgebra.str state) (coalgebra.steps (coalgebra.str state).2) :=
  Stream'.corec'_eq _ _

/-- The behavior of a stream coalgebra at a state is the stream of the outputs of its steps. -/
theorem behavior_eq_map_steps {Output : Type u}
    (coalgebra : StreamCoalgebra Output) (state : coalgebra.V) :
    coalgebra.behavior state = (coalgebra.steps state).map Prod.fst :=
  rfl

/-- The behavior of the coalgebra that maps every output of a stream coalgebra maps every output of
the behavior of the coalgebra. -/
theorem behavior_mapOutput {Output MappedOutput : Type u}
    (coalgebra : StreamCoalgebra Output) (f : (output : Output) → MappedOutput)
    (state : coalgebra.V) :
    (coalgebra.mapOutput f).behavior state = (coalgebra.behavior state).map f :=
  rfl

/-- The Mealy machine of a stream coalgebra behaves upon any inputs as the coalgebra. -/
theorem behavior_toMealyMachine {Output : Type u}
    (coalgebra : StreamCoalgebra Output) (state : coalgebra.V) (inputs : Stream' PUnit) :
    coalgebra.toMealyMachine.behavior state inputs = coalgebra.behavior state :=
  coalgebra.toMealyMachine.behavior_unique (fun state _ ↦ coalgebra.behavior state) (fun _ _ ↦ rfl)
    (fun _ _ ↦ (congrArg Stream'.tail (coalgebra.behavior_eq _)).symm) _ inputs

end StreamCoalgebra

end Falkara.Simulation
