/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Falkara.Simulation.Coalgebra.MealyMachine

/-!
# Deterministic Automaton

The module defines the deterministic automata, their behavior, as a stream and as a stream in a
monad, the automata that an automaton maps into, and the Mealy machine that an automaton runs as.

## Implementation Notes

The product takes the output before the transition, whereas the section that names the deterministic
automata takes the transition first.

The behavior gives the output of the state itself first and then of every state that the inputs lead
to, whereas the behavior map of the section gives the output after a finite sequence of inputs
alone.

The transition may take an effect, whereas the output of a state is a value, so the behavior in a
monad gives the output of a state before the transition from the state runs. The Mealy machine of an
automaton gives it after the transition, so upon inputs that end it leaves out the last output.
-/

@[expose] public section

namespace Falkara.Simulation

open scoped CategoryTheory

universe u

/-- A deterministic automaton, which gives from every state an output and the next state upon every
input in a monad.

{cite "jacobs2017introduction"}[Section 2.2.3] -/
abbrev DeterministicAutomaton (Input Output : Type u) (m : Type u → Type u := Id) [Monad m]
    [LawfulMonad m] :=
  CategoryTheory.Endofunctor.Coalgebra
    ((CategoryTheory.ofTypeFunctor m ⋙ CategoryTheory.coyoneda.obj (Opposite.op Input)) ⋙
      CategoryTheory.Limits.Types.binaryProductFunctor.obj Output)

/-- The behavior of a deterministic automaton, which gives from every state upon a stream of inputs
the stream of the outputs of the state and of every state that the inputs lead to one after
another.

{cite "jacobs2017introduction"}[Definition 2.3.1 on streams rather than lists] -/
def DeterministicAutomaton.behavior {Input Output : Type u}
    (automaton : DeterministicAutomaton Input Output) (state : automaton.V)
    (inputs : Stream' Input) : Stream' Output :=
  (Stream'.scanl
    (fun current input ↦
      let step : Output × (Input ⟶ automaton.V) := automaton.str current
      step.2 input)
    state inputs).map fun current ↦
      let step : Output × (Input ⟶ automaton.V) := automaton.str current
      step.1

/-- The automaton that maps every output of a deterministic automaton by a function, upon the state
space of the automaton.

{name}`CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans` -/
def DeterministicAutomaton.mapOutput {Input Output MappedOutput : Type u} {m : Type u → Type u}
    [Monad m] [LawfulMonad m] (automaton : DeterministicAutomaton Input Output m)
    (f : (output : Output) → MappedOutput) : DeterministicAutomaton Input MappedOutput m where
  V := automaton.V
  str := TypeCat.ofHom fun state ↦
    let step : Output × (Input ⟶ m automaton.V) := automaton.str state
    (f step.1, step.2)

/-- The automaton that maps every input by a function before a deterministic automaton takes it,
upon the state space of the automaton.

{name}`CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans` -/
def DeterministicAutomaton.mapInput {Input MappedInput Output : Type u} {m : Type u → Type u}
    [Monad m] [LawfulMonad m] (automaton : DeterministicAutomaton Input Output m)
    (f : (input : MappedInput) → Input) : DeterministicAutomaton MappedInput Output m where
  V := automaton.V
  str := TypeCat.ofHom fun state ↦
    let step : Output × (Input ⟶ m automaton.V) := automaton.str state
    (step.1, TypeCat.ofHom fun input ↦ step.2 (f input))

/-- The Mealy machine that a deterministic automaton runs as, which gives upon every input the
output of the state and the state that the input leads to, upon the state space of the automaton.

{name}`CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans` -/
def DeterministicAutomaton.toMealyMachine {Input Output : Type u} {m : Type u → Type u} [Monad m]
    [LawfulMonad m] (automaton : DeterministicAutomaton Input Output m) :
    MealyMachine Input Output m where
  V := automaton.V
  str := TypeCat.ofHom fun state ↦
    let step : Output × (Input ⟶ m automaton.V) := automaton.str state
    (TypeCat.ofHom fun input ↦ (fun (next : automaton.V) ↦ (step.1, next)) <$> step.2 input :
      Input ⟶ m (Output × automaton.V))

/-- The behavior of a deterministic automaton in a monad, which gives from every state upon a
stream of inputs the stream in the monad of the outputs of the state and of every state that the
inputs lead to one after another.

{cite "jacobs2017introduction"}[generalizes Definition 2.3.1] -/
def DeterministicAutomaton.behaviorM {Input Output : Type u} {m : Type u → Type u} [Monad m]
    [LawfulMonad m] (automaton : DeterministicAutomaton Input Output m) (state : automaton.V)
    (inputs : Stream' Input) : MonadicStream m Output :=
  MonadicStream.map (fun current ↦
      let step : Output × (Input ⟶ m automaton.V) := automaton.str current
      step.1)
    (MonadicStream.scan
      (fun current input ↦
        let step : Output × (Input ⟶ m automaton.V) := automaton.str current
        step.2 input)
      state inputs)

namespace DeterministicAutomaton

/-- The automaton that maps every output of a deterministic automaton by a function is the image of
the automaton under the functor of coalgebras of the natural transformation that maps every output
by the function.

{name}`CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans` -/
theorem mapOutput_eq_functorOfNatTrans_obj {Input Output MappedOutput : Type u}
    {m : Type u → Type u} [Monad m] [LawfulMonad m]
    (automaton : DeterministicAutomaton Input Output m) (f : (output : Output) → MappedOutput) :
    automaton.mapOutput f = (CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans
      (CategoryTheory.Functor.whiskerLeft
        (CategoryTheory.ofTypeFunctor m ⋙ CategoryTheory.coyoneda.obj (Opposite.op Input))
        (CategoryTheory.Limits.Types.binaryProductFunctor.map (TypeCat.ofHom f)))).obj automaton :=
  rfl

/-- The automaton that maps every input by a function before a deterministic automaton takes it is
the image of the automaton under the functor of coalgebras of the natural transformation that maps
every input by the function before the transition takes it.

{name}`CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans` -/
theorem mapInput_eq_functorOfNatTrans_obj {Input MappedInput Output : Type u}
    {m : Type u → Type u} [Monad m] [LawfulMonad m]
    (automaton : DeterministicAutomaton Input Output m) (f : (input : MappedInput) → Input) :
    automaton.mapInput f = (CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans
      (CategoryTheory.Functor.whiskerRight
        (CategoryTheory.Functor.whiskerLeft (CategoryTheory.ofTypeFunctor m)
          (CategoryTheory.coyoneda.map (TypeCat.ofHom f).op))
        (CategoryTheory.Limits.Types.binaryProductFunctor.obj Output))).obj automaton :=
  rfl

/-- The Mealy machine of a deterministic automaton is the image of the automaton under the functor
of coalgebras of the natural transformation that gives upon every input the output of a state
beside every next state.

{name}`CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans` -/
theorem toMealyMachine_eq_functorOfNatTrans_obj {Input Output : Type u} {m : Type u → Type u}
    [Monad m] [LawfulMonad m] (automaton : DeterministicAutomaton Input Output m) :
    automaton.toMealyMachine = (CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans
      ({ app := fun State ↦ TypeCat.ofHom fun (step : Output × (Input ⟶ m State)) ↦
            (TypeCat.ofHom fun input ↦ (fun (next : State) ↦ (step.1, next)) <$> step.2 input :
              Input ⟶ m (Output × State))
         naturality := fun State _ g ↦ by
            ext (step : Output × (Input ⟶ m State))
            refine CategoryTheory.ConcreteCategory.hom_ext _ _ fun input ↦ ?_
            -- Both sides map the next state by the morphism and pair it with the output.
            exact (Functor.map_map _ _ _).trans (Functor.map_map
              (fun (next : State) ↦ (step.1, next))
              (fun (pair : Output × State) ↦ (pair.1, g pair.2)) (step.2 input)).symm } :
        (CategoryTheory.ofTypeFunctor m ⋙ CategoryTheory.coyoneda.obj (Opposite.op Input)) ⋙
            CategoryTheory.Limits.Types.binaryProductFunctor.obj Output ⟶
          (CategoryTheory.Limits.Types.binaryProductFunctor.obj Output ⋙
            CategoryTheory.ofTypeFunctor m) ⋙
            CategoryTheory.coyoneda.obj (Opposite.op Input))).obj automaton :=
  rfl

/-- In the identity monad, every prefix of the behavior of a deterministic automaton in a monad is
the prefix of its behavior. -/
theorem behaviorM_take {Input Output : Type u} (automaton : DeterministicAutomaton Input Output)
    (state : automaton.V) (inputs : Stream' Input) (count : ℕ) :
    automaton.behaviorM state inputs count = (automaton.behavior state inputs).take count :=
  (congrArg (List.map _) (MonadicStream.scan_id _ _ _ _)).trans (Stream'.map_take _ _ _)

/-- In every lawful monad, the behavior of the automaton that maps every output of a deterministic
automaton maps every output of the behavior of the automaton. -/
theorem behaviorM_mapOutput {Input Output MappedOutput : Type u} {m : Type u → Type u}
    [Monad m] [LawfulMonad m] (automaton : DeterministicAutomaton Input Output m)
    (f : (output : Output) → MappedOutput) (state : automaton.V) (inputs : Stream' Input)
    (count : ℕ) :
    (automaton.mapOutput f).behaviorM state inputs count =
      MonadicStream.map f (automaton.behaviorM state inputs) count :=
  (MonadicStream.map_map f _ _ count).symm

/-- In every lawful monad, the behavior of the automaton that maps every input of a deterministic
automaton is the behavior of the automaton upon the mapped inputs. -/
theorem behaviorM_mapInput {Input MappedInput Output : Type u} {m : Type u → Type u}
    [Monad m] [LawfulMonad m] (automaton : DeterministicAutomaton Input Output m)
    (f : (input : MappedInput) → Input) (state : automaton.V) (inputs : Stream' MappedInput)
    (count : ℕ) :
    (automaton.mapInput f).behaviorM state inputs count =
      automaton.behaviorM state (inputs.map f) count :=
  congrArg (List.map _ <$> ·) (MonadicStream.scan_inputs_map _ f state inputs count)

/-- The behavior of a deterministic automaton at a state upon a stream of inputs opens with the
output of the state and goes on with the behavior at the state that the first input leads to upon
the rest of the inputs.

{cite "jacobs2017introduction"}[Exercise 2.2.8.1 on streams rather than lists] -/
theorem behavior_eq {Input Output : Type u}
    (automaton : DeterministicAutomaton Input Output) (state : automaton.V)
    (inputs : Stream' Input) :
    let step : Output × (Input ⟶ automaton.V) := automaton.str state
    automaton.behavior state inputs =
      Stream'.cons step.1 (automaton.behavior (step.2 inputs.head) inputs.tail) :=
  -- The map of the scan is the unfold of the output and the next state of every state, which the
  -- equation of the unfold opens.
  Stream'.corec'_eq
    (fun (pair : automaton.V × Stream' Input) ↦
      let step : Output × (Input ⟶ automaton.V) := automaton.str pair.1
      (step.1, step.2 pair.2.head, pair.2.tail))
    (state, inputs)

/-- The behavior of the automaton that maps every output of a deterministic automaton maps every
output of the behavior of the automaton. -/
theorem behavior_mapOutput {Input Output MappedOutput : Type u}
    (automaton : DeterministicAutomaton Input Output) (f : (output : Output) → MappedOutput)
    (state : automaton.V) (inputs : Stream' Input) :
    (automaton.mapOutput f).behavior state inputs = (automaton.behavior state inputs).map f :=
  rfl

/-- The behavior of the automaton that maps every input before a deterministic automaton takes it
is the behavior of the automaton upon the mapped inputs. -/
theorem behavior_mapInput {Input MappedInput Output : Type u}
    (automaton : DeterministicAutomaton Input Output) (f : (input : MappedInput) → Input)
    (state : automaton.V) (inputs : Stream' MappedInput) :
    (automaton.mapInput f).behavior state inputs = automaton.behavior state (inputs.map f) :=
  automaton.toMealyMachine.behavior_mapInput f state inputs

/-- The Mealy machine of a deterministic automaton behaves upon every stream of inputs as the
automaton. -/
theorem behavior_toMealyMachine {Input Output : Type u}
    (automaton : DeterministicAutomaton Input Output) (state : automaton.V)
    (inputs : Stream' Input) :
    automaton.toMealyMachine.behavior state inputs = automaton.behavior state inputs :=
  rfl

/-- In every lawful monad, every prefix of the behavior of the Mealy machine of a deterministic
automaton is the prefix of the behavior of the automaton that is one longer, without its last
output. -/
theorem behaviorM_toMealyMachine {Input Output : Type u} {m : Type u → Type u} [Monad m]
    [LawfulMonad m] (automaton : DeterministicAutomaton Input Output m) (state : automaton.V)
    (inputs : Stream' Input) (count : ℕ) :
    automaton.toMealyMachine.behaviorM state inputs count =
      List.dropLast <$> automaton.behaviorM state inputs (count + 1) :=
  (congrArg (MonadicStream.mapAccum · state inputs count)
    (funext fun _ ↦ funext fun _ ↦ id_map _)).trans
    (MonadicStream.mapAccum_eq_dropLast_scan _ _ state inputs count)

/-- Upon inputs that open with a list, the behavior of a deterministic automaton opens with one
output more than the list, the outputs of the state and of every state that the list leads to.

{cite "jacobs2017introduction"}[(2.23) at every prefix of a list rather than at one list] -/
theorem take_behavior_append {Input Output : Type u}
    (automaton : DeterministicAutomaton Input Output) (state : automaton.V) (inputs : List Input)
    (rest : Stream' Input) :
    (automaton.behavior state (inputs ++ₛ rest)).take (inputs.length + 1) =
      (inputs.scanl
        (fun current input ↦
          let step : Output × (Input ⟶ automaton.V) := automaton.str current
          step.2 input)
        state).map fun current ↦
          let step : Output × (Input ⟶ automaton.V) := automaton.str current
          step.1 :=
  (Stream'.map_take _ _ _).symm.trans (congrArg (List.map _) (Stream'.take_scanl_append _ _ _ _))

end DeterministicAutomaton

end Falkara.Simulation
