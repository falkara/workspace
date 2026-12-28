/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Falkara.Simulation.Coalgebra.MealyMachine

/-!
# Moore Machine

The module defines the Moore machines, the coalgebras of the binary products of a type of outputs
with the functions from a type of inputs, their behavior, which maps a stream of inputs to the
stream of the outputs of the states that the inputs lead through, the machines that a machine maps
into, and the Mealy machine that a Moore machine runs as.

## Implementation Notes

Jacobs calls a Moore machine a deterministic automaton. The theory takes the other name of it, as
the name stands beside that of the Mealy machine and tells the two apart: a state alone gives the
output of a Moore machine, whereas a state and an input give that of a Mealy machine.

The product takes the output before the transition, as {lit}`StreamCoalgebra` does, whereas the
section that defines the deterministic automata takes the transition first. The two products are
isomorphic.

The behavior takes its name from the behavior map of Jacobs, as that of a stream coalgebra does.
It gives the output of every state that the inputs lead through, the output of the state itself
first, as the machine gives an output from a state before any input, whereas the behavior map
of the section gives the output after a finite sequence of inputs alone.

The behavior is the output of every state of the scan of the transitions, {name}`Stream'.scanl`, the
state itself first. The behavior is stated on infinite streams, and what it gives upon inputs that
end is stated by its prefix upon every stream that opens with them, {lit}`take_behavior_append`: the
output of the state and of every state that the inputs lead to, one output more than the inputs,
as the machine gives an output from every state it reaches. At every prefix of the inputs it is
the behavior map of Jacobs, (2.23) of Section 2.2.3, the output of the state that the iterated
transition gives.

The machine gives the next state upon an input in a lawful monad, the identity monad {name}`Id`
unless a monad is given, and its output without one, so that a transition may take an effect,
whereas the output of a state stays a value that observing the state never runs twice. The machines
in the identity monad are those of the section. The behavior in a monad, {lit}`behaviorM`, is the
map of the scan of the transitions in the monad, so it gives the output of a state before the
transition from the state runs, and the output of the state whose transition fails before the
failure. The laws of the maps of the outputs and of the inputs hold in every lawful monad as well,
and so does the law of the Mealy machine of a Moore machine: every prefix of its behavior is the
prefix of the behavior of the Moore machine that is one longer, without its last output, as the
Mealy machine gives the output of a state after its transition runs.

The Mealy machine of a Moore machine gives upon every input the output of its state, so that it
gives on infinite streams the behavior of the Moore machine, and its steps and its compositions are
those of the module {lit}`MealyMachine`. On a stream of inputs that ends, it leaves out the output
of the state that the last input leads to, which no input asks for.
-/

@[expose] public section

namespace Falkara.Simulation

open scoped CategoryTheory

universe u

/-- A Moore machine, also called a deterministic automaton, which gives from every state an output
and the next state upon every input in a monad.

{cite "jacobs2017introduction"}[Section 2.2.3] -/
abbrev MooreMachine (Input Output : Type u) (m : Type u → Type u := Id) [Monad m]
    [LawfulMonad m] :=
  CategoryTheory.Endofunctor.Coalgebra
    ((CategoryTheory.ofTypeFunctor m ⋙ CategoryTheory.coyoneda.obj (Opposite.op Input)) ⋙
      CategoryTheory.Limits.Types.binaryProductFunctor.obj Output)

/-- The behavior of a Moore machine, which gives from every state upon a stream of inputs
the stream of the outputs of the state and of every state that the inputs lead to one after
another.

{cite "jacobs2017introduction"}[Definition 2.3.1 on streams rather than lists] -/
def MooreMachine.behavior {Input Output : Type u}
    (machine : MooreMachine Input Output) (state : machine.V)
    (inputs : Stream' Input) : Stream' Output :=
  (Stream'.scanl
    (fun current input ↦
      let step : Output × (Input ⟶ machine.V) := machine.str current
      step.2 input)
    state inputs).map fun current ↦
      let step : Output × (Input ⟶ machine.V) := machine.str current
      step.1

/-- The machine that maps every output of a Moore machine by a function, upon the state
space of the machine.

{name}`CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans` -/
def MooreMachine.mapOutput {Input Output MappedOutput : Type u} {m : Type u → Type u}
    [Monad m] [LawfulMonad m] (machine : MooreMachine Input Output m)
    (f : (output : Output) → MappedOutput) : MooreMachine Input MappedOutput m where
  V := machine.V
  str := TypeCat.ofHom fun state ↦
    let step : Output × (Input ⟶ m machine.V) := machine.str state
    (f step.1, step.2)

/-- The machine that maps every input by a function before a Moore machine takes it,
upon the state space of the machine.

{name}`CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans` -/
def MooreMachine.mapInput {Input MappedInput Output : Type u} {m : Type u → Type u}
    [Monad m] [LawfulMonad m] (machine : MooreMachine Input Output m)
    (f : (input : MappedInput) → Input) : MooreMachine MappedInput Output m where
  V := machine.V
  str := TypeCat.ofHom fun state ↦
    let step : Output × (Input ⟶ m machine.V) := machine.str state
    (step.1, TypeCat.ofHom fun input ↦ step.2 (f input))

/-- The Mealy machine that a Moore machine runs as, which gives upon every input the output of the
state and the state that the input leads to, upon the state space of the Moore machine.

{name}`CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans` -/
def MooreMachine.toMealyMachine {Input Output : Type u} {m : Type u → Type u} [Monad m]
    [LawfulMonad m] (machine : MooreMachine Input Output m) :
    MealyMachine Input Output m where
  V := machine.V
  str := TypeCat.ofHom fun state ↦
    let step : Output × (Input ⟶ m machine.V) := machine.str state
    (TypeCat.ofHom fun input ↦ (fun (next : machine.V) ↦ (step.1, next)) <$> step.2 input :
      Input ⟶ m (Output × machine.V))

/-- The behavior of a Moore machine in a monad, which gives from every state upon a
stream of inputs the stream in the monad of the outputs of the state and of every state that the
inputs lead to one after another.

{cite "jacobs2017introduction"}[generalizes Definition 2.3.1] -/
def MooreMachine.behaviorM {Input Output : Type u} {m : Type u → Type u} [Monad m]
    [LawfulMonad m] (machine : MooreMachine Input Output m) (state : machine.V)
    (inputs : Stream' Input) : MonadicStream m Output :=
  MonadicStream.map (fun current ↦
      let step : Output × (Input ⟶ m machine.V) := machine.str current
      step.1)
    (MonadicStream.scan
      (fun current input ↦
        let step : Output × (Input ⟶ m machine.V) := machine.str current
        step.2 input)
      state inputs)

namespace MooreMachine

/-- The machine that maps every output of a Moore machine by a function is the image of
the machine under the functor of coalgebras of the natural transformation that maps every output
by the function.

{name}`CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans` -/
theorem mapOutput_eq_functorOfNatTrans_obj {Input Output MappedOutput : Type u}
    {m : Type u → Type u} [Monad m] [LawfulMonad m]
    (machine : MooreMachine Input Output m) (f : (output : Output) → MappedOutput) :
    machine.mapOutput f = (CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans
      (CategoryTheory.Functor.whiskerLeft
        (CategoryTheory.ofTypeFunctor m ⋙ CategoryTheory.coyoneda.obj (Opposite.op Input))
        (CategoryTheory.Limits.Types.binaryProductFunctor.map (TypeCat.ofHom f)))).obj machine :=
  rfl

/-- The machine that maps every input by a function before a Moore machine takes it is
the image of the machine under the functor of coalgebras of the natural transformation that maps
every input by the function before the transition takes it.

{name}`CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans` -/
theorem mapInput_eq_functorOfNatTrans_obj {Input MappedInput Output : Type u}
    {m : Type u → Type u} [Monad m] [LawfulMonad m]
    (machine : MooreMachine Input Output m) (f : (input : MappedInput) → Input) :
    machine.mapInput f = (CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans
      (CategoryTheory.Functor.whiskerRight
        (CategoryTheory.Functor.whiskerLeft (CategoryTheory.ofTypeFunctor m)
          (CategoryTheory.coyoneda.map (TypeCat.ofHom f).op))
        (CategoryTheory.Limits.Types.binaryProductFunctor.obj Output))).obj machine :=
  rfl

/-- The Mealy machine of a Moore machine is the image of the Moore machine under the functor of
coalgebras of the natural transformation that gives upon every input the output of a state beside
every next state.

{name}`CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans` -/
theorem toMealyMachine_eq_functorOfNatTrans_obj {Input Output : Type u} {m : Type u → Type u}
    [Monad m] [LawfulMonad m] (machine : MooreMachine Input Output m) :
    machine.toMealyMachine = (CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans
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
            CategoryTheory.coyoneda.obj (Opposite.op Input))).obj machine :=
  rfl

/-- In the identity monad, every prefix of the behavior of a Moore machine in a monad is
the prefix of its behavior. -/
theorem behaviorM_take {Input Output : Type u} (machine : MooreMachine Input Output)
    (state : machine.V) (inputs : Stream' Input) (count : ℕ) :
    machine.behaviorM state inputs count = (machine.behavior state inputs).take count := by
  unfold MooreMachine.behaviorM MooreMachine.behavior
  rw [← Stream'.map_take]
  simp only [MonadicStream.map]
  rw [MonadicStream.scan_id]
  rfl

/-- In every lawful monad, the behavior of the machine that maps every output of a Moore
machine maps every output of the behavior of the machine. -/
theorem behaviorM_mapOutput {Input Output MappedOutput : Type u} {m : Type u → Type u}
    [Monad m] [LawfulMonad m] (machine : MooreMachine Input Output m)
    (f : (output : Output) → MappedOutput) (state : machine.V) (inputs : Stream' Input)
    (count : ℕ) :
    (machine.mapOutput f).behaviorM state inputs count =
      MonadicStream.map f (machine.behaviorM state inputs) count :=
  (MonadicStream.map_map f
    (fun current ↦
      let step : Output × (Input ⟶ m machine.V) := machine.str current
      step.1)
    (MonadicStream.scan
      (fun current input ↦
        let step : Output × (Input ⟶ m machine.V) := machine.str current
        step.2 input)
      state inputs) count).symm

/-- In every lawful monad, the behavior of the machine that maps every input of a Moore
machine is the behavior of the machine upon the mapped inputs. -/
theorem behaviorM_mapInput {Input MappedInput Output : Type u} {m : Type u → Type u}
    [Monad m] [LawfulMonad m] (machine : MooreMachine Input Output m)
    (f : (input : MappedInput) → Input) (state : machine.V) (inputs : Stream' MappedInput)
    (count : ℕ) :
    (machine.mapInput f).behaviorM state inputs count =
      machine.behaviorM state (inputs.map f) count :=
  congrArg (List.map _ <$> ·) (MonadicStream.scan_inputs_map _ f state inputs count)

/-- The behavior of a Moore machine at a state upon a stream of inputs opens with the
output of the state and goes on with the behavior at the state that the first input leads to upon
the rest of the inputs.

{cite "jacobs2017introduction"}[Exercise 2.2.8.1 on streams rather than lists] -/
theorem behavior_eq {Input Output : Type u}
    (machine : MooreMachine Input Output) (state : machine.V)
    (inputs : Stream' Input) :
    let step : Output × (Input ⟶ machine.V) := machine.str state
    machine.behavior state inputs =
      Stream'.cons step.1 (machine.behavior (step.2 inputs.head) inputs.tail) :=
  -- The map of the scan is the unfold of the output and the next state of every state, which the
  -- equation of the unfold opens.
  Stream'.corec'_eq
    (fun (pair : machine.V × Stream' Input) ↦
      let step : Output × (Input ⟶ machine.V) := machine.str pair.1
      (step.1, step.2 pair.2.head, pair.2.tail))
    (state, inputs)

/-- The behavior of the machine that maps every output of a Moore machine maps every
output of the behavior of the machine. -/
theorem behavior_mapOutput {Input Output MappedOutput : Type u}
    (machine : MooreMachine Input Output) (f : (output : Output) → MappedOutput)
    (state : machine.V) (inputs : Stream' Input) :
    (machine.mapOutput f).behavior state inputs = (machine.behavior state inputs).map f := by
  refine Stream'.eq_of_bisim (fun first second ↦ ∃ current rest,
    first = (machine.mapOutput f).behavior current rest ∧
      second = (machine.behavior current rest).map f) ?_ ⟨state, inputs, rfl, rfl⟩
  rintro _ _ ⟨current, rest, rfl, rfl⟩
  refine ⟨rfl, _, rest.tail,
    congrArg Stream'.tail (MooreMachine.behavior_eq _ _ _), ?_⟩
  -- The state of the mapped machine is one of the machine, which a rewrite finds by unfolding.
  erw [MooreMachine.behavior_eq machine current rest, Stream'.map_cons]
  rfl

/-- The behavior of the machine that maps every input before a Moore machine takes it
is the behavior of the machine upon the mapped inputs. -/
theorem behavior_mapInput {Input MappedInput Output : Type u}
    (machine : MooreMachine Input Output) (f : (input : MappedInput) → Input)
    (state : machine.V) (inputs : Stream' MappedInput) :
    (machine.mapInput f).behavior state inputs = machine.behavior state (inputs.map f) := by
  refine Stream'.eq_of_bisim (fun first second ↦ ∃ current rest,
    first = (machine.mapInput f).behavior current rest ∧
      second = machine.behavior current (rest.map f)) ?_ ⟨state, inputs, rfl, rfl⟩
  rintro _ _ ⟨current, rest, rfl, rfl⟩
  refine ⟨rfl, _, rest.tail,
    congrArg Stream'.tail (MooreMachine.behavior_eq _ _ _), ?_⟩
  -- The state of the mapped machine is one of the machine, which a rewrite finds by unfolding.
  erw [MooreMachine.behavior_eq machine current (rest.map f)]
  rfl

/-- The Mealy machine of a Moore machine behaves upon every stream of inputs as the Moore
machine. -/
theorem behavior_toMealyMachine {Input Output : Type u}
    (machine : MooreMachine Input Output) (state : machine.V)
    (inputs : Stream' Input) :
    machine.toMealyMachine.behavior state inputs = machine.behavior state inputs := by
  refine Stream'.eq_of_bisim (fun first second ↦ ∃ current rest,
    first = machine.toMealyMachine.behavior current rest ∧
      second = machine.behavior current rest) ?_ ⟨state, inputs, rfl, rfl⟩
  rintro _ _ ⟨current, rest, rfl, rfl⟩
  refine ⟨rfl, _, rest.tail, congrArg Stream'.tail (MealyMachine.behavior_eq _ _ _), ?_⟩
  -- The state of the Mealy machine is one of the Moore machine, which a rewrite finds by unfolding.
  erw [MooreMachine.behavior_eq machine current rest]
  rfl

/-- In every lawful monad, every prefix of the behavior of the Mealy machine of a Moore
machine is the prefix of the behavior of the Moore machine that is one longer, without its last
output. -/
theorem behaviorM_toMealyMachine {Input Output : Type u} {m : Type u → Type u} [Monad m]
    [LawfulMonad m] (machine : MooreMachine Input Output m) (state : machine.V)
    (inputs : Stream' Input) (count : ℕ) :
    machine.toMealyMachine.behaviorM state inputs count =
      List.dropLast <$> machine.behaviorM state inputs (count + 1) := by
  -- The step of the Mealy machine is the step that gives the state it leaves, with its output
  -- mapped.
  have h (current : machine.V) (next : m machine.V) :
      (fun (result : Output × machine.V) ↦ (result.1, result.2)) <$>
        (fun (next : machine.V) ↦ ((machine.str current : Output × (Input ⟶ m machine.V)).1,
          next)) <$> next =
      (fun (result : machine.V × machine.V) ↦
        ((machine.str result.1 : Output × (Input ⟶ m machine.V)).1, result.2)) <$>
        (fun next ↦ (current, next)) <$> next := by
    rw [Functor.map_map, Functor.map_map]
  refine (congrArg (MonadicStream.mapAccum · state inputs count)
    (funext fun current ↦ funext fun input ↦ h current _)).trans
    ((MonadicStream.mapAccum_map
      (fun current input ↦
        let step : Output × (Input ⟶ m machine.V) := machine.str current
        (fun next ↦ (current, next)) <$> step.2 input)
      (fun current ↦ (machine.str current : Output × (Input ⟶ m machine.V)).1)
      state inputs count).trans ?_)
  rw [MonadicStream.map, MonadicStream.mapAccum_eq_dropLast_scan, Functor.map_map]
  simp only [MooreMachine.behaviorM, MonadicStream.map, Functor.map_map]
  congr 1
  funext states
  exact List.map_dropLast ..

/-- Upon inputs that open with a list, the behavior of a Moore machine opens with one
output more than the list, the outputs of the state and of every state that the list leads to.

{cite "jacobs2017introduction"}[(2.23) at every prefix of a list rather than at one list] -/
theorem take_behavior_append {Input Output : Type u}
    (machine : MooreMachine Input Output) (state : machine.V) (inputs : List Input)
    (rest : Stream' Input) :
    (machine.behavior state (inputs ++ₛ rest)).take (inputs.length + 1) =
      (inputs.scanl
        (fun current input ↦
          let step : Output × (Input ⟶ machine.V) := machine.str current
          step.2 input)
        state).map fun current ↦
          let step : Output × (Input ⟶ machine.V) := machine.str current
          step.1 := by
  rw [MooreMachine.behavior, ← Stream'.map_take, Stream'.take_scanl_append]

end MooreMachine

end Falkara.Simulation
