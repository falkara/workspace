/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Falkara.Mathlib.Mathlib.Control.Applicative
public import Falkara.Simulation.MonadicStream
public import Mathlib.CategoryTheory.Endofunctor.Algebra
public import Mathlib.CategoryTheory.Limits.Types.Products

/-!
# Mealy Machine

The module defines the Mealy machines, their behavior and their steps, as streams and as streams in
a monad, the machines that a machine maps into or that two machines compose into, the machine of a
function, and the machine with feedback, and proves the laws of their behaviors.

## Implementation Notes

The product takes the output before the state, whereas the exercise that names the Mealy machines
takes the state first.

The machine of a function, the identity machine, the two compositions, and the feedback are the
operations of the category of the circuits of Katis, Sabadini, and Walters. The theory takes no
quotient by the isomorphisms of the state spaces, so its laws are equations of the behaviors from
given states. The feedback starts from a first value fed back, a part of its state, so it always
passes through a delay of one step.

In a monad, a machine in series runs the effects of its machines input by input, so its behavior is
the composite of their behaviors, which run every effect of the first machine before those of the
second, only where the order of the effects makes no difference, as in the identity monad.
-/

@[expose] public section

namespace Falkara.Simulation

open scoped CategoryTheory

universe u

/-- A Mealy machine, which gives from every state upon every input an output and the next state in a
monad.

{cite "jacobs2017introduction"}[Exercise 2.3.2] -/
abbrev MealyMachine (Input Output : Type u) (m : Type u → Type u := Id) [Monad m]
    [LawfulMonad m] :=
  CategoryTheory.Endofunctor.Coalgebra
    ((CategoryTheory.Limits.Types.binaryProductFunctor.obj Output ⋙
      CategoryTheory.ofTypeFunctor m) ⋙ CategoryTheory.coyoneda.obj (Opposite.op Input))

/-- The behavior of a Mealy machine, which gives from every state upon a stream of inputs the stream
of the outputs that the machine gives upon the inputs one after another.

{cite "jacobs2017introduction"}[Definition 2.3.1] -/
def MealyMachine.behavior {Input Output : Type u} (machine : MealyMachine Input Output)
    (state : machine.V) (inputs : Stream' Input) : Stream' Output :=
  Stream'.mapAccum
    (fun current input ↦
      let step : Input ⟶ Output × machine.V := machine.str current
      let result : Output × machine.V := step input
      (result.1, result.2))
    state inputs

/-- The steps of a Mealy machine, which gives from every state upon a stream of inputs the stream of
the steps that the machine takes upon the inputs one after another, each an output with the next
state, the behavior of the machine whose output is the whole step.

{cite "jacobs2017introduction"}[generalizes Definition 2.3.1] -/
def MealyMachine.steps {Input Output : Type u} (machine : MealyMachine Input Output)
    (state : machine.V) (inputs : Stream' Input) :
    Stream' ((CategoryTheory.Limits.Types.binaryProductFunctor.obj Output).obj machine.V) :=
  Stream'.mapAccum
    (fun current input ↦
      let step : Input ⟶ Output × machine.V := machine.str current
      let result : Output × machine.V := step input
      (result, result.2))
    state inputs

/-- The machine that maps every output of a Mealy machine by a function, upon the state space of
the machine.

{name}`CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans` -/
def MealyMachine.mapOutput {Input Output MappedOutput : Type u} {m : Type u → Type u} [Monad m]
    [LawfulMonad m] (machine : MealyMachine Input Output m) (f : (output : Output) → MappedOutput) :
    MealyMachine Input MappedOutput m where
  V := machine.V
  str := TypeCat.ofHom fun state ↦
    let step : Input ⟶ m (Output × machine.V) := machine.str state
    (TypeCat.ofHom fun input ↦
      (fun (result : Output × machine.V) ↦ (f result.1, result.2)) <$> step input :
      Input ⟶ m (MappedOutput × machine.V))

/-- The machine that maps every input by a function before a Mealy machine takes it, upon the state
space of the machine.

{name}`CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans` -/
def MealyMachine.mapInput {Input MappedInput Output : Type u} {m : Type u → Type u} [Monad m]
    [LawfulMonad m] (machine : MealyMachine Input Output m) (f : (input : MappedInput) → Input) :
    MealyMachine MappedInput Output m where
  V := machine.V
  str := TypeCat.ofHom fun state ↦
    let step : Input ⟶ m (Output × machine.V) := machine.str state
    (TypeCat.ofHom fun input ↦ step (f input) : MappedInput ⟶ m (Output × machine.V))

/-- The machine that feeds every output of a Mealy machine into another as its input, upon the pairs
of the states of the two machines.

{cite "katis2002feedback"}[Definition 2.4] -/
def MealyMachine.series {Input Middle Output : Type u} {m : Type u → Type u} [Monad m]
    [LawfulMonad m] (first : MealyMachine Input Middle m) (second : MealyMachine Middle Output m) :
    MealyMachine Input Output m where
  V := first.V × second.V
  str := TypeCat.ofHom fun (firstState, secondState) ↦
    let firstStep : Input ⟶ m (Middle × first.V) := first.str firstState
    let secondStep : Middle ⟶ m (Output × second.V) := second.str secondState
    (TypeCat.ofHom fun input ↦
      firstStep input >>= fun (firstResult : Middle × first.V) ↦
        (fun (secondResult : Output × second.V) ↦
          (secondResult.1, firstResult.2, secondResult.2)) <$> secondStep firstResult.1 :
      Input ⟶ m (Output × first.V × second.V))

/-- The machine that runs two Mealy machines side by side, each upon its part of every input, upon
the pairs of the states of the two machines.

{cite "katis2002feedback"}[Definition 2.4] -/
def MealyMachine.parallel {FirstInput FirstOutput SecondInput SecondOutput : Type u}
    {m : Type u → Type u} [Monad m] [LawfulMonad m]
    (first : MealyMachine FirstInput FirstOutput m)
    (second : MealyMachine SecondInput SecondOutput m) :
    MealyMachine (FirstInput × SecondInput) (FirstOutput × SecondOutput) m where
  V := first.V × second.V
  str := TypeCat.ofHom fun (firstState, secondState) ↦
    let firstStep : FirstInput ⟶ m (FirstOutput × first.V) := first.str firstState
    let secondStep : SecondInput ⟶ m (SecondOutput × second.V) := second.str secondState
    (TypeCat.ofHom fun (firstInput, secondInput) ↦
      Applicative.map₂
        (fun (firstResult : FirstOutput × first.V) (secondResult : SecondOutput × second.V) ↦
          ((firstResult.1, secondResult.1), firstResult.2, secondResult.2))
        (firstStep firstInput) (secondStep secondInput) :
      FirstInput × SecondInput ⟶ m ((FirstOutput × SecondOutput) × first.V × second.V))

/-- The machine of a function, which gives upon every input the value of the function at the input,
upon the type of one state.

{cite "katis2002feedback"}[Section 2.2] -/
def MealyMachine.ofFunction {Input Output : Type u} {m : Type u → Type u} [Monad m]
    [LawfulMonad m] (f : (input : Input) → Output) : MealyMachine Input Output m where
  V := PUnit
  str := TypeCat.ofHom fun state ↦
    (TypeCat.ofHom fun input ↦ pure (f input, state) : Input ⟶ m (Output × PUnit))

/-- The identity machine, which gives every input as its output, the machine of the identity
function.

{cite "katis2002feedback"}[Definition 2.4] -/
def MealyMachine.identity {Value : Type u} {m : Type u → Type u} [Monad m] [LawfulMonad m] :
    MealyMachine Value Value m :=
  MealyMachine.ofFunction fun value ↦ value

/-- The machine that feeds the second part of every output of a Mealy machine back as the second
part of its next input, upon the pairs of a state of the machine and the value fed back, so the
first value fed back is a part of the state that it starts from.

{cite "katis2002feedback"}[Proposition 2.5] -/
def MealyMachine.feedback {Input Output Loop : Type u} {m : Type u → Type u} [Monad m]
    [LawfulMonad m] (machine : MealyMachine (Input × Loop) (Output × Loop) m) :
    MealyMachine Input Output m where
  V := machine.V × Loop
  str := TypeCat.ofHom fun (state, loop) ↦
    let step : Input × Loop ⟶ m ((Output × Loop) × machine.V) := machine.str state
    (TypeCat.ofHom fun input ↦
      (fun (result : (Output × Loop) × machine.V) ↦ (result.1.1, result.2, result.1.2)) <$>
        step (input, loop) :
      Input ⟶ m (Output × machine.V × Loop))

/-- The behavior of a Mealy machine in a monad, which gives from every state upon a stream of inputs
the stream in the monad of the outputs that the machine gives upon the inputs one after another.

{cite "jacobs2017introduction"}[generalizes Definition 2.3.1] -/
def MealyMachine.behaviorM {Input Output : Type u} {m : Type u → Type u} [Monad m]
    [LawfulMonad m] (machine : MealyMachine Input Output m) (state : machine.V)
    (inputs : Stream' Input) : MonadicStream m Output :=
  MonadicStream.mapAccum
    (fun current input ↦
      let step : Input ⟶ m (Output × machine.V) := machine.str current
      (fun (result : Output × machine.V) ↦ (result.1, result.2)) <$> step input)
    state inputs

/-- The steps of a Mealy machine in a monad, which gives from every state upon a stream of inputs
the stream in the monad of the steps that the machine takes upon the inputs one after another, each
an output with the next state.

{cite "jacobs2017introduction"}[generalizes Definition 2.3.1] -/
def MealyMachine.stepsM {Input Output : Type u} {m : Type u → Type u} [Monad m] [LawfulMonad m]
    (machine : MealyMachine Input Output m) (state : machine.V) (inputs : Stream' Input) :
    MonadicStream m ((CategoryTheory.Limits.Types.binaryProductFunctor.obj Output).obj machine.V) :=
  MonadicStream.mapAccum
    (fun current input ↦
      let step : Input ⟶ m (Output × machine.V) := machine.str current
      (fun (result : Output × machine.V) ↦ (result, result.2)) <$> step input)
    state inputs

namespace MealyMachine

/-- The machine that maps every output of a Mealy machine by a function is the image of the machine
under the functor of coalgebras of the natural transformation that maps every output by the
function.

{name}`CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans` -/
theorem mapOutput_eq_functorOfNatTrans_obj {Input Output MappedOutput : Type u}
    {m : Type u → Type u} [Monad m] [LawfulMonad m] (machine : MealyMachine Input Output m)
    (f : (output : Output) → MappedOutput) :
    machine.mapOutput f = (CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans
      (CategoryTheory.Functor.whiskerRight
        (CategoryTheory.Functor.whiskerRight
          (CategoryTheory.Limits.Types.binaryProductFunctor.map (TypeCat.ofHom f))
          (CategoryTheory.ofTypeFunctor m))
        (CategoryTheory.coyoneda.obj (Opposite.op Input)))).obj machine :=
  rfl

/-- The machine that maps every input by a function before a Mealy machine takes it is the image of
the machine under the functor of coalgebras of the natural transformation that maps every input by
the function.

{name}`CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans` -/
theorem mapInput_eq_functorOfNatTrans_obj {Input MappedInput Output : Type u}
    {m : Type u → Type u} [Monad m] [LawfulMonad m] (machine : MealyMachine Input Output m)
    (f : (input : MappedInput) → Input) :
    machine.mapInput f = (CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans
      (CategoryTheory.Functor.whiskerLeft
        (CategoryTheory.Limits.Types.binaryProductFunctor.obj Output ⋙
          CategoryTheory.ofTypeFunctor m)
        (CategoryTheory.coyoneda.map (TypeCat.ofHom f).op))).obj machine :=
  rfl

/-- In the identity monad, every prefix of the behavior of a Mealy machine in a monad is the prefix
of its behavior. -/
theorem behaviorM_take {Input Output : Type u} (machine : MealyMachine Input Output)
    (state : machine.V) (inputs : Stream' Input) (count : ℕ) :
    machine.behaviorM state inputs count = (machine.behavior state inputs).take count :=
  MonadicStream.mapAccum_id _ _ _ _

/-- In the identity monad, every prefix of the steps of a Mealy machine in a monad is the prefix of
its steps. -/
theorem stepsM_take {Input Output : Type u} (machine : MealyMachine Input Output)
    (state : machine.V) (inputs : Stream' Input) (count : ℕ) :
    machine.stepsM state inputs count = (machine.steps state inputs).take count :=
  MonadicStream.mapAccum_id _ _ _ _

/-- In every lawful monad, the behavior of a Mealy machine upon a stream of inputs is the stream of
the outputs of its steps. -/
theorem behaviorM_eq_map_stepsM {Input Output : Type u} {m : Type u → Type u} [Monad m]
    [LawfulMonad m] (machine : MealyMachine Input Output m) (state : machine.V)
    (inputs : Stream' Input) (count : ℕ) :
    machine.behaviorM state inputs count =
      MonadicStream.map (fun (step : Output × machine.V) ↦ step.1) (machine.stepsM state inputs)
        count :=
  MonadicStream.mapAccum_map id id Prod.fst (fun _ _ ↦ (Functor.map_map
    (fun (step : Output × machine.V) ↦ (step, step.2)) (fun step ↦ (step.1.1, step.2)) _).symm)
    state inputs count

/-- Where a map of the states and a map of the inputs take the steps of one Mealy machine to those
of another and a function takes its outputs to those of the other, the function takes the behavior
of the one upon the mapped inputs to that of the other. -/
theorem behaviorM_map {Input Output MappedInput MappedOutput : Type u} {m : Type u → Type u}
    [Monad m] [LawfulMonad m] (machine : MealyMachine Input Output m)
    (mapped : MealyMachine MappedInput MappedOutput m) (g : machine.V → mapped.V)
    (k : MappedInput → Input) (f : Output → MappedOutput)
    (h : ∀ state input,
      let step : Input ⟶ m (Output × machine.V) := machine.str state
      let mappedStep : MappedInput ⟶ m (MappedOutput × mapped.V) := mapped.str (g state)
      mappedStep input = (fun result ↦ (f result.1, g result.2)) <$> step (k input))
    (state : machine.V) (inputs : Stream' MappedInput) (count : ℕ) :
    mapped.behaviorM (g state) inputs count =
      MonadicStream.map f (machine.behaviorM state (inputs.map k)) count :=
  MonadicStream.mapAccum_map g k f
    (fun _ _ ↦ (id_map _).trans ((h _ _).trans (congrArg _ (id_map _).symm))) state inputs count

/-- In every lawful monad, the behavior of the machine that maps every output of a Mealy machine
maps every output of the behavior of the machine. -/
theorem behaviorM_mapOutput {Input Output MappedOutput : Type u} {m : Type u → Type u} [Monad m]
    [LawfulMonad m] (machine : MealyMachine Input Output m)
    (f : (output : Output) → MappedOutput) (state : machine.V) (inputs : Stream' Input)
    (count : ℕ) :
    (machine.mapOutput f).behaviorM state inputs count =
      MonadicStream.map f (machine.behaviorM state inputs) count :=
  machine.behaviorM_map (machine.mapOutput f) id id f (fun _ _ ↦ rfl) state inputs count

/-- In every lawful monad, the behavior of the machine that maps every input of a Mealy machine is
the behavior of the machine upon the mapped inputs. -/
theorem behaviorM_mapInput {Input MappedInput Output : Type u} {m : Type u → Type u} [Monad m]
    [LawfulMonad m] (machine : MealyMachine Input Output m)
    (f : (input : MappedInput) → Input) (state : machine.V) (inputs : Stream' MappedInput)
    (count : ℕ) :
    (machine.mapInput f).behaviorM state inputs count =
      machine.behaviorM state (inputs.map f) count :=
  (machine.behaviorM_map (machine.mapInput f) id f id (fun _ _ ↦ (id_map _).symm) state inputs
    count).trans (MonadicStream.map_id _ _)

/-- In every lawful monad, the behavior of the machine of a function maps every input by the
function and takes no effect. -/
theorem behaviorM_ofFunction {Input Output : Type u} {m : Type u → Type u} [Monad m]
    [LawfulMonad m] (f : (input : Input) → Output) (state : PUnit) (inputs : Stream' Input)
    (count : ℕ) :
    (ofFunction (m := m) f).behaviorM state inputs count = pure ((inputs.map f).take count) := by
  induction count generalizing inputs with
  | zero => rfl
  | succ count ih =>
    exact (MonadicStream.mapAccum_succ _ _ _ _).trans <| (bind_map_left _ _ _).trans <|
      (pure_bind _ _).trans <| (congrArg _ (ih _)).trans (map_pure _ _)

/-- In every lawful monad, the behavior of the machine of a function in series with a Mealy machine
is the behavior of the machine that maps every input by the function before the machine takes it.
-/
theorem behaviorM_ofFunction_series {Input MappedInput Output : Type u} {m : Type u → Type u}
    [Monad m] [LawfulMonad m] (machine : MealyMachine Input Output m)
    (f : (input : MappedInput) → Input) (functionState : PUnit) (state : machine.V)
    (inputs : Stream' MappedInput) (count : ℕ) :
    ((ofFunction f).series machine).behaviorM (functionState, state) inputs count =
      (machine.mapInput f).behaviorM state inputs count :=
  ((machine.mapInput f).behaviorM_map ((ofFunction f).series machine) (functionState, ·) id id
    (fun _ _ ↦ pure_bind _ _) state inputs count).trans (MonadicStream.map_id _ _)

/-- In every lawful monad, the behavior of a Mealy machine in series with the machine of a function
is the behavior of the machine that maps every output of the machine by the function. -/
theorem behaviorM_series_ofFunction {Input Output MappedOutput : Type u} {m : Type u → Type u}
    [Monad m] [LawfulMonad m] (machine : MealyMachine Input Output m)
    (f : (output : Output) → MappedOutput) (state : machine.V) (functionState : PUnit)
    (inputs : Stream' Input) (count : ℕ) :
    (machine.series (ofFunction f)).behaviorM (state, functionState) inputs count =
      (machine.mapOutput f).behaviorM state inputs count :=
  (machine.behaviorM_map (machine.series (ofFunction f)) (·, functionState) id f
    (fun _ _ ↦ (congrArg _ (funext fun _ ↦ map_pure _ _)).trans (bind_pure_comp _ _)) state inputs
    count).trans (machine.behaviorM_mapOutput f state inputs count).symm

/-- In every lawful monad, the behavior of the identity machine in series with a Mealy machine is
the behavior of the machine. -/
theorem behaviorM_identity_series {Input Output : Type u} {m : Type u → Type u} [Monad m]
    [LawfulMonad m] (machine : MealyMachine Input Output m) (identityState : PUnit)
    (state : machine.V) (inputs : Stream' Input) (count : ℕ) :
    (identity.series machine).behaviorM (identityState, state) inputs count =
      machine.behaviorM state inputs count :=
  behaviorM_ofFunction_series machine _ identityState state inputs count

/-- In every lawful monad, the behavior of a Mealy machine in series with the identity machine is
the behavior of the machine. -/
theorem behaviorM_series_identity {Input Output : Type u} {m : Type u → Type u} [Monad m]
    [LawfulMonad m] (machine : MealyMachine Input Output m) (state : machine.V)
    (identityState : PUnit) (inputs : Stream' Input) (count : ℕ) :
    (machine.series identity).behaviorM (state, identityState) inputs count =
      machine.behaviorM state inputs count :=
  (machine.behaviorM_series_ofFunction id state identityState inputs count).trans <|
    (machine.behaviorM_mapOutput id state inputs count).trans (MonadicStream.map_id _ _)

/-- In every lawful monad, the behavior of three Mealy machines in series is the same whichever two
of them compose first. -/
theorem behaviorM_series_assoc {Input FirstMiddle SecondMiddle Output : Type u}
    {m : Type u → Type u} [Monad m] [LawfulMonad m] (first : MealyMachine Input FirstMiddle m)
    (second : MealyMachine FirstMiddle SecondMiddle m) (third : MealyMachine SecondMiddle Output m)
    (firstState : first.V) (secondState : second.V) (thirdState : third.V)
    (inputs : Stream' Input) (count : ℕ) :
    ((first.series second).series third).behaviorM ((firstState, secondState), thirdState) inputs
      count =
      (first.series (second.series third)).behaviorM (firstState, secondState, thirdState) inputs
        count :=
  ((first.series (second.series third)).behaviorM_map ((first.series second).series third)
    (fun state ↦ ((state.1, state.2.1), state.2.2)) id id
    -- Both sides bind the steps of the three machines in one order.
    (fun _ _ ↦ (bind_assoc _ _ _).trans <| .trans
      (congrArg _ <| funext fun _ ↦ (bind_map_left _ _ _).trans <| .symm <|
        (congrArg _ (map_bind _ _ _)).trans <| (map_bind _ _ _).trans <| congrArg _ <|
          funext fun _ ↦ (Functor.map_map _ _ _).trans (Functor.map_map _ _ _))
      (map_bind _ _ _).symm)
    (firstState, secondState, thirdState) inputs count).trans (MonadicStream.map_id _ _)

/-- The behavior of a Mealy machine at a state upon a stream of inputs opens with the output that
the machine gives upon the first input and goes on with the behavior at the next state upon the rest
of the inputs.

{cite "jacobs2017introduction"}[Exercise 2.3.2.3] -/
theorem behavior_eq {Input Output : Type u} (machine : MealyMachine Input Output)
    (state : machine.V) (inputs : Stream' Input) :
    let step : Input ⟶ Output × machine.V := machine.str state
    machine.behavior state inputs =
      Stream'.cons (step inputs.head).1 (machine.behavior (step inputs.head).2 inputs.tail) :=
  Stream'.mapAccum_eq _ _ _

/-- The steps of a Mealy machine at a state upon a stream of inputs open with the step that the
machine takes upon the first input and go on with the steps from the next state upon the rest of
the inputs. -/
theorem steps_eq {Input Output : Type u} (machine : MealyMachine Input Output)
    (state : machine.V) (inputs : Stream' Input) :
    let step : Input ⟶ Output × machine.V := machine.str state
    machine.steps state inputs =
      Stream'.cons (step inputs.head) (machine.steps (step inputs.head).2 inputs.tail) :=
  Stream'.mapAccum_eq _ _ _

/-- The behavior of a Mealy machine at the next state is the tail of its behavior. -/
theorem behavior_tail {Input Output : Type u} (machine : MealyMachine Input Output)
    (state : machine.V) (inputs : Stream' Input) :
    let step : Input ⟶ Output × machine.V := machine.str state
    machine.behavior (step inputs.head).2 inputs.tail = (machine.behavior state inputs).tail :=
  (congrArg Stream'.tail (machine.behavior_eq _ _)).symm

/-- The steps of a Mealy machine from the next state are the tail of its steps. -/
theorem steps_tail {Input Output : Type u} (machine : MealyMachine Input Output)
    (state : machine.V) (inputs : Stream' Input) :
    let step : Input ⟶ Output × machine.V := machine.str state
    machine.steps (step inputs.head).2 inputs.tail = (machine.steps state inputs).tail :=
  (congrArg Stream'.tail (machine.steps_eq _ _)).symm

/-- Every function from the states and the streams of inputs whose streams open with the output of a
Mealy machine and go on at its next state is the behavior of the machine. -/
theorem behavior_unique {Input Output : Type u} (machine : MealyMachine Input Output)
    (f : machine.V → Stream' Input → Stream' Output)
    (head : ∀ state inputs,
      let step : Input ⟶ Output × machine.V := machine.str state
      (step inputs.head).1 = (f state inputs).head)
    (tail : ∀ state inputs,
      let step : Input ⟶ Output × machine.V := machine.str state
      f (step inputs.head).2 inputs.tail = (f state inputs).tail)
    (state : machine.V) (inputs : Stream' Input) :
    machine.behavior state inputs = f state inputs := by
  funext n
  induction n generalizing state inputs with
  | zero => exact head state inputs
  | succ n ih =>
    exact (congrFun (machine.behavior_tail state inputs) n).symm.trans <|
      (ih _ _).trans (congrFun (tail state inputs) n)

/-- The behavior of a Mealy machine at a state upon a stream of inputs is the stream of the outputs
of its steps. -/
theorem behavior_eq_map_steps {Input Output : Type u}
    (machine : MealyMachine Input Output) (state : machine.V) (inputs : Stream' Input) :
    machine.behavior state inputs = (machine.steps state inputs).map Prod.fst :=
  rfl

/-- The behavior of the machine that maps every output of a Mealy machine maps every output of the
behavior of the machine. -/
theorem behavior_mapOutput {Input Output MappedOutput : Type u}
    (machine : MealyMachine Input Output) (f : (output : Output) → MappedOutput)
    (state : machine.V) (inputs : Stream' Input) :
    (machine.mapOutput f).behavior state inputs = (machine.behavior state inputs).map f :=
  rfl

/-- The behavior of the machine that maps every input before a Mealy machine takes it is the
behavior of the machine upon the mapped inputs. -/
theorem behavior_mapInput {Input MappedInput Output : Type u}
    (machine : MealyMachine Input Output) (f : (input : MappedInput) → Input)
    (state : machine.V) (inputs : Stream' MappedInput) :
    (machine.mapInput f).behavior state inputs = machine.behavior state (inputs.map f) :=
  (machine.mapInput f).behavior_unique (fun state inputs ↦ machine.behavior state (inputs.map f))
    (fun _ _ ↦ rfl) (fun state inputs ↦ machine.behavior_tail state (inputs.map f)) state inputs

/-- The behavior of two Mealy machines in series is the behavior of the second upon the behavior of
the first. -/
theorem behavior_series {Input Middle Output : Type u}
    (first : MealyMachine Input Middle) (second : MealyMachine Middle Output)
    (firstState : first.V) (secondState : second.V) (inputs : Stream' Input) :
    (first.series second).behavior (firstState, secondState) inputs =
      second.behavior secondState (first.behavior firstState inputs) :=
  (first.series second).behavior_unique
    (fun state inputs ↦ second.behavior state.2 (first.behavior state.1 inputs)) (fun _ _ ↦ rfl)
    (fun state inputs ↦ (congrArg _ (first.behavior_tail state.1 inputs)).trans
      (second.behavior_tail state.2 (first.behavior state.1 inputs))) _ inputs

/-- The behavior of two Mealy machines side by side pairs the behavior of the first upon the first
parts of the inputs with the behavior of the second upon the second parts. -/
theorem behavior_parallel {FirstInput FirstOutput SecondInput SecondOutput : Type u}
    (first : MealyMachine FirstInput FirstOutput) (second : MealyMachine SecondInput SecondOutput)
    (firstState : first.V) (secondState : second.V)
    (inputs : Stream' (FirstInput × SecondInput)) :
    (first.parallel second).behavior (firstState, secondState) inputs =
      Stream'.zip Prod.mk (first.behavior firstState (inputs.map Prod.fst))
        (second.behavior secondState (inputs.map Prod.snd)) :=
  (first.parallel second).behavior_unique
    (fun state inputs ↦ Stream'.zip Prod.mk (first.behavior state.1 (inputs.map Prod.fst))
      (second.behavior state.2 (inputs.map Prod.snd))) (fun _ _ ↦ rfl)
    (fun state inputs ↦ congrArg₂ (Stream'.zip Prod.mk)
      (first.behavior_tail state.1 (inputs.map Prod.fst))
      (second.behavior_tail state.2 (inputs.map Prod.snd))) _ inputs

/-- The behavior of the machine of a function maps every input by the function. -/
theorem behavior_ofFunction {Input Output : Type u} (f : (input : Input) → Output)
    (state : PUnit) (inputs : Stream' Input) :
    (ofFunction f).behavior state inputs = inputs.map f :=
  (ofFunction f).behavior_unique (fun _ inputs ↦ inputs.map f) (fun _ _ ↦ rfl) (fun _ _ ↦ rfl) _ _

/-- The behavior of the identity machine gives the inputs as they are. -/
theorem behavior_identity {Value : Type u} (state : PUnit) (inputs : Stream' Value) :
    (identity : MealyMachine Value Value).behavior state inputs = inputs :=
  behavior_ofFunction _ state inputs

/-- The behavior of the identity machine in series with a Mealy machine is the behavior of the
machine.

{cite "katis2002feedback"}[Definition 2.4 for behaviors rather than up to an isomorphism of the
state spaces] -/
theorem behavior_identity_series {Input Output : Type u} (machine : MealyMachine Input Output)
    (identityState : PUnit) (state : machine.V) (inputs : Stream' Input) :
    (identity.series machine).behavior (identityState, state) inputs =
      machine.behavior state inputs :=
  (behavior_series _ _ _ _ _).trans (congrArg _ (behavior_identity _ _))

/-- The behavior of a Mealy machine in series with the identity machine is the behavior of the
machine.

{cite "katis2002feedback"}[Definition 2.4 for behaviors rather than up to an isomorphism of the
state spaces] -/
theorem behavior_series_identity {Input Output : Type u} (machine : MealyMachine Input Output)
    (state : machine.V) (identityState : PUnit) (inputs : Stream' Input) :
    (machine.series identity).behavior (state, identityState) inputs =
      machine.behavior state inputs :=
  (behavior_series _ _ _ _ _).trans (behavior_identity _ _)

/-- The behavior of the machine of a function in series with a Mealy machine is the behavior of the
machine that maps every input by the function before the machine takes it. -/
theorem behavior_ofFunction_series {Input MappedInput Output : Type u}
    (machine : MealyMachine Input Output) (f : (input : MappedInput) → Input)
    (functionState : PUnit) (state : machine.V) (inputs : Stream' MappedInput) :
    ((ofFunction f).series machine).behavior (functionState, state) inputs =
      (machine.mapInput f).behavior state inputs :=
  ((behavior_series _ _ _ _ _).trans (congrArg _ (behavior_ofFunction _ _ _))).trans
    (behavior_mapInput _ _ _ _).symm

/-- The behavior of a Mealy machine in series with the machine of a function is the behavior of the
machine that maps every output of the machine by the function. -/
theorem behavior_series_ofFunction {Input Output MappedOutput : Type u}
    (machine : MealyMachine Input Output) (f : (output : Output) → MappedOutput)
    (state : machine.V) (functionState : PUnit) (inputs : Stream' Input) :
    (machine.series (ofFunction f)).behavior (state, functionState) inputs =
      (machine.mapOutput f).behavior state inputs :=
  (behavior_series _ _ _ _ _).trans (behavior_ofFunction _ _ _)

/-- The behavior of three Mealy machines in series is the same whichever two of them compose
first.

{cite "dilavore2022span"}[Proposition 3.10 for behaviors rather than up to an isomorphism of the
state spaces] -/
theorem behavior_series_assoc {Input FirstMiddle SecondMiddle Output : Type u}
    (first : MealyMachine Input FirstMiddle) (second : MealyMachine FirstMiddle SecondMiddle)
    (third : MealyMachine SecondMiddle Output) (firstState : first.V) (secondState : second.V)
    (thirdState : third.V) (inputs : Stream' Input) :
    ((first.series second).series third).behavior ((firstState, secondState), thirdState) inputs =
      (first.series (second.series third)).behavior (firstState, secondState, thirdState)
        inputs :=
  ((behavior_series _ _ _ _ _).trans (congrArg _ (behavior_series _ _ _ _ _))).trans
    ((behavior_series _ _ _ _ _).trans (behavior_series _ _ _ _ _)).symm

/-- The values that a Mealy machine with feedback feeds back are the second parts of the outputs
that the machine gives upon the inputs paired with them, the first value first. -/
theorem loops_feedback {Input Output Loop : Type u}
    (machine : MealyMachine (Input × Loop) (Output × Loop)) (state : machine.V) (initial : Loop)
    (inputs : Stream' Input) :
    (machine.feedback.steps (state, initial) inputs).map (fun step ↦ step.2.2) =
      (machine.behavior state (Stream'.zip Prod.mk inputs (Stream'.cons initial
        ((machine.feedback.steps (state, initial) inputs).map fun step ↦ step.2.2)))).map
          Prod.snd := by
  funext n
  induction n generalizing state initial inputs with
  | zero => rfl
  | succ n ih =>
    have rest := (congrArg (Stream'.map fun step ↦ step.2.2)
      (machine.feedback.steps_eq (state, initial) inputs)).trans (Stream'.map_cons _ _ _)
    refine (congrFun rest (n + 1)).trans <| (ih _ _ _).trans <| congrArg Prod.snd <|
      .trans ?_ (congrFun (machine.behavior_tail state _) n)
    exact congrArg (fun loops ↦ machine.behavior _ (Stream'.zip Prod.mk inputs.tail loops) n)
      rest.symm

/-- Upon every stream that goes on with the second parts of the outputs that a Mealy machine gives
upon the inputs paired with it, the steps of the machine are those of the machine with feedback,
each with the value fed back in its output rather than in its state. -/
theorem steps_feedback_of_tail_eq {Input Output Loop : Type u}
    (machine : MealyMachine (Input × Loop) (Output × Loop)) (state : machine.V)
    (inputs : Stream' Input) (loops : Stream' Loop)
    (h : loops.tail = (machine.behavior state (Stream'.zip Prod.mk inputs loops)).map Prod.snd) :
    machine.feedback.steps (state, loops.head) inputs =
      (machine.steps state (Stream'.zip Prod.mk inputs loops)).map
        fun step ↦ (step.1.1, step.2, step.1.2) := by
  funext n
  induction n generalizing state inputs loops with
  | zero => rfl
  | succ n ih =>
    have next := ih _ inputs.tail loops.tail ((congrArg Stream'.tail h).trans
      (congrArg (Stream'.map _) (machine.behavior_tail state _).symm))
    rw [show loops.tail.head = _ from congrArg Stream'.head h] at next
    exact (congrFun (machine.feedback.steps_tail (state, loops.head) inputs) n).symm.trans <|
      next.trans (congrFun (congrArg (Stream'.map _) (machine.steps_tail state _)) n)

/-- Upon every state of a Mealy machine, first value fed back, and stream of inputs, exactly one
stream of the values fed back opens with the first value and goes on with the second parts of the
outputs that the machine gives upon the inputs paired with the stream. -/
theorem existsUnique_loops_feedback {Input Output Loop : Type u}
    (machine : MealyMachine (Input × Loop) (Output × Loop)) (state : machine.V)
    (initial : Loop) (inputs : Stream' Input) :
    ∃! loops : Stream' Loop, loops = Stream'.cons initial
      ((machine.behavior state (Stream'.zip Prod.mk inputs loops)).map Prod.snd) := by
  refine ⟨_, congrArg _ (machine.loops_feedback state initial inputs), fun loops h ↦ ?_⟩
  obtain rfl : loops.head = initial := congrArg Stream'.head h
  rw [steps_feedback_of_tail_eq _ _ _ _ (congrArg Stream'.tail h)]
  exact h

/-- The behavior of the machine that feeds back the second part of every output of a Mealy machine
gives the first parts of the outputs that the machine gives upon the inputs paired with the stream
of the values fed back, the stream that opens with the first value and goes on with the second
parts of those outputs. -/
theorem behavior_feedback_of_eq {Input Output Loop : Type u}
    (machine : MealyMachine (Input × Loop) (Output × Loop)) (state : machine.V)
    (initial : Loop) (inputs : Stream' Input) (loops : Stream' Loop)
    (h : loops = Stream'.cons initial
      ((machine.behavior state (Stream'.zip Prod.mk inputs loops)).map Prod.snd)) :
    machine.feedback.behavior (state, initial) inputs =
      (machine.behavior state (Stream'.zip Prod.mk inputs loops)).map Prod.fst := by
  obtain rfl : loops.head = initial := congrArg Stream'.head h
  exact congrArg (Stream'.map Prod.fst)
    (steps_feedback_of_tail_eq _ _ _ _ (congrArg Stream'.tail h))

/-- Upon inputs that open with a list, the behavior of a Mealy machine opens with as many outputs
as the list, the same whatever follows the list.

{cite "jacobs2017introduction"}[Exercise 2.3.2.3] -/
theorem take_behavior_append {Input Output : Type u} (machine : MealyMachine Input Output)
    (state : machine.V) (inputs : List Input) (rest other : Stream' Input) :
    (machine.behavior state (inputs ++ₛ rest)).take inputs.length =
      (machine.behavior state (inputs ++ₛ other)).take inputs.length :=
  Stream'.take_mapAccum_append _ state inputs rest other

end MealyMachine

end Falkara.Simulation
