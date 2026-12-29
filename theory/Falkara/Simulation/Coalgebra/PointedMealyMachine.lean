/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Aesop.BuiltinRules
public import Falkara.Simulation.Coalgebra.MealyMachine

/-!
# Pointed Mealy Machine

The module defines the pointed Mealy machines, the Mealy machines with an initial state, their
behavior, the pointed machines that a pointed machine maps into or that two of them compose into,
the pointed machine of a function, the pointed identity machine, and the pointed machine that feeds
a part of every output back into its next input.

## Implementation Notes

A pointed machine keeps its machine as it is, so every operation is that of the machines beside the
initial state that it gives: the pair of the initial states where two machines compose, the one
state of the machine of a function, and the initial state with the first value fed back where a
machine feeds back. The laws are those of the machines at the initial states, and speak of no state.
-/

@[expose] public section

namespace Falkara.Simulation

open scoped CategoryTheory

universe u

/-- A pointed Mealy machine, a Mealy machine with an initial state.

{name}`CategoryTheory.Endofunctor.Coalgebra.V` -/
structure PointedMealyMachine (Input Output : Type u) (m : Type u → Type u := Id) [Monad m]
    [LawfulMonad m] where
  /-- The machine that starts from the initial state.

  {cite "jacobs2017introduction"}[Exercise 2.3.2] -/
  machine : MealyMachine Input Output m
  /-- The state that the machine starts from.

  {name}`CategoryTheory.Endofunctor.Coalgebra.V` -/
  initialState : machine.V

/-- The behavior of a pointed Mealy machine, which gives upon a stream of inputs the stream of the
outputs that the machine gives from its initial state upon the inputs one after another.

{cite "jacobs2017introduction"}[Definition 2.3.1 at the initial state] -/
def PointedMealyMachine.behavior {Input Output : Type u}
    (machine : PointedMealyMachine Input Output) (inputs : Stream' Input) : Stream' Output :=
  machine.machine.behavior machine.initialState inputs

/-- The behavior of a pointed Mealy machine in a monad, which gives upon a stream of inputs the
stream in the monad of the outputs that the machine gives from its initial state upon the inputs one
after another.

{cite "jacobs2017introduction"}[generalizes Definition 2.3.1 at the initial state] -/
def PointedMealyMachine.behaviorM {Input Output : Type u} {m : Type u → Type u} [Monad m]
    [LawfulMonad m] (machine : PointedMealyMachine Input Output m) (inputs : Stream' Input) :
    MonadicStream m Output :=
  machine.machine.behaviorM machine.initialState inputs

/-- The pointed machine that maps every output of a pointed Mealy machine by a function, from the
same initial state.

{name}`CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans` -/
def PointedMealyMachine.mapOutput {Input Output MappedOutput : Type u} {m : Type u → Type u}
    [Monad m] [LawfulMonad m] (machine : PointedMealyMachine Input Output m)
    (f : (output : Output) → MappedOutput) : PointedMealyMachine Input MappedOutput m where
  machine := machine.machine.mapOutput f
  initialState := machine.initialState

/-- The pointed machine that maps every input by a function before a pointed Mealy machine takes it,
from the same initial state.

{name}`CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans` -/
def PointedMealyMachine.mapInput {Input MappedInput Output : Type u} {m : Type u → Type u}
    [Monad m] [LawfulMonad m] (machine : PointedMealyMachine Input Output m)
    (f : (input : MappedInput) → Input) : PointedMealyMachine MappedInput Output m where
  machine := machine.machine.mapInput f
  initialState := machine.initialState

/-- The pointed machine that feeds every output of a pointed Mealy machine into another as its
input, from the pair of their initial states.

{cite "katis2002feedback"}[Definition 2.4 with initial states] -/
def PointedMealyMachine.series {Input Middle Output : Type u} {m : Type u → Type u} [Monad m]
    [LawfulMonad m] (first : PointedMealyMachine Input Middle m)
    (second : PointedMealyMachine Middle Output m) : PointedMealyMachine Input Output m where
  machine := first.machine.series second.machine
  initialState := (first.initialState, second.initialState)

/-- The pointed machine that runs two pointed Mealy machines side by side, each upon its part of
every input, from the pair of their initial states.

{cite "katis2002feedback"}[Definition 2.4 with initial states] -/
def PointedMealyMachine.parallel {FirstInput FirstOutput SecondInput SecondOutput : Type u}
    {m : Type u → Type u} [Monad m] [LawfulMonad m]
    (first : PointedMealyMachine FirstInput FirstOutput m)
    (second : PointedMealyMachine SecondInput SecondOutput m) :
    PointedMealyMachine (FirstInput × SecondInput) (FirstOutput × SecondOutput) m where
  machine := first.machine.parallel second.machine
  initialState := (first.initialState, second.initialState)

/-- The pointed machine of a function, which gives upon every input the value of the function at the
input, from the one state that it has.

{cite "katis2002feedback"}[Section 2.2 with initial states] -/
def PointedMealyMachine.ofFunction {Input Output : Type u} {m : Type u → Type u} [Monad m]
    [LawfulMonad m] (f : (input : Input) → Output) : PointedMealyMachine Input Output m where
  machine := MealyMachine.ofFunction f
  initialState := PUnit.unit

/-- The pointed identity machine, which gives every input as its output, the pointed machine of the
identity function.

{cite "katis2002feedback"}[Definition 2.4 with initial states] -/
def PointedMealyMachine.identity {Value : Type u} {m : Type u → Type u} [Monad m]
    [LawfulMonad m] : PointedMealyMachine Value Value m :=
  PointedMealyMachine.ofFunction fun value ↦ value

/-- The pointed machine that feeds the second part of every output of a pointed Mealy machine back
as the second part of its next input, from the initial state of the machine and the first value fed
back.

{cite "katis2002feedback"}[Proposition 2.5 with initial states] -/
def PointedMealyMachine.feedback {Input Output Loop : Type u} {m : Type u → Type u} [Monad m]
    [LawfulMonad m] (machine : PointedMealyMachine (Input × Loop) (Output × Loop) m)
    (initialLoop : Loop) : PointedMealyMachine Input Output m where
  machine := machine.machine.feedback
  initialState := (machine.initialState, initialLoop)

namespace PointedMealyMachine

/-- The pointed machine that maps every output of a pointed Mealy machine by a function holds the
image of the machine under the functor of coalgebras of the natural transformation that maps every
output by the function.

{name}`CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans` -/
theorem machine_mapOutput {Input Output MappedOutput : Type u} {m : Type u → Type u} [Monad m]
    [LawfulMonad m] (machine : PointedMealyMachine Input Output m)
    (f : (output : Output) → MappedOutput) :
    (machine.mapOutput f).machine = (CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans
      (CategoryTheory.Functor.whiskerRight
        (CategoryTheory.Functor.whiskerRight
          (CategoryTheory.Limits.Types.binaryProductFunctor.map (TypeCat.ofHom f))
          (CategoryTheory.ofTypeFunctor m))
        (CategoryTheory.coyoneda.obj (Opposite.op Input)))).obj machine.machine :=
  MealyMachine.mapOutput_eq_functorOfNatTrans_obj _ _

/-- The pointed machine that maps every input by a function before a pointed Mealy machine takes it
holds the image of the machine under the functor of coalgebras of the natural transformation that
maps every input by the function.

{name}`CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans` -/
theorem machine_mapInput {Input MappedInput Output : Type u} {m : Type u → Type u} [Monad m]
    [LawfulMonad m] (machine : PointedMealyMachine Input Output m)
    (f : (input : MappedInput) → Input) :
    (machine.mapInput f).machine = (CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans
      (CategoryTheory.Functor.whiskerLeft
        (CategoryTheory.Limits.Types.binaryProductFunctor.obj Output ⋙
          CategoryTheory.ofTypeFunctor m)
        (CategoryTheory.coyoneda.map (TypeCat.ofHom f).op))).obj machine.machine :=
  MealyMachine.mapInput_eq_functorOfNatTrans_obj _ _

/-- In the identity monad, every prefix of the behavior of a pointed Mealy machine in a monad is the
prefix of its behavior. -/
theorem behaviorM_take {Input Output : Type u} (machine : PointedMealyMachine Input Output)
    (inputs : Stream' Input) (count : ℕ) :
    machine.behaviorM inputs count = (machine.behavior inputs).take count :=
  MealyMachine.behaviorM_take _ _ _ _

/-- The behavior of the pointed machine that maps every output of a pointed Mealy machine maps every
output of the behavior of the machine. -/
theorem behavior_mapOutput {Input Output MappedOutput : Type u}
    (machine : PointedMealyMachine Input Output) (f : (output : Output) → MappedOutput)
    (inputs : Stream' Input) :
    (machine.mapOutput f).behavior inputs = (machine.behavior inputs).map f :=
  MealyMachine.behavior_mapOutput _ _ _ _

/-- The behavior of the pointed machine that maps every input before a pointed Mealy machine takes
it is the behavior of the machine upon the mapped inputs. -/
theorem behavior_mapInput {Input MappedInput Output : Type u}
    (machine : PointedMealyMachine Input Output) (f : (input : MappedInput) → Input)
    (inputs : Stream' MappedInput) :
    (machine.mapInput f).behavior inputs = machine.behavior (inputs.map f) :=
  MealyMachine.behavior_mapInput _ _ _ _

/-- The behavior of two pointed Mealy machines in series is the behavior of the second upon the
behavior of the first. -/
theorem behavior_series {Input Middle Output : Type u} (first : PointedMealyMachine Input Middle)
    (second : PointedMealyMachine Middle Output) (inputs : Stream' Input) :
    (first.series second).behavior inputs = second.behavior (first.behavior inputs) :=
  MealyMachine.behavior_series _ _ _ _ _

/-- The behavior of two pointed Mealy machines side by side pairs the behavior of the first upon the
first parts of the inputs with the behavior of the second upon the second parts. -/
theorem behavior_parallel {FirstInput FirstOutput SecondInput SecondOutput : Type u}
    (first : PointedMealyMachine FirstInput FirstOutput)
    (second : PointedMealyMachine SecondInput SecondOutput)
    (inputs : Stream' (FirstInput × SecondInput)) :
    (first.parallel second).behavior inputs =
      Stream'.zip Prod.mk (first.behavior (inputs.map Prod.fst))
        (second.behavior (inputs.map Prod.snd)) :=
  MealyMachine.behavior_parallel _ _ _ _ _

/-- The behavior of the pointed machine of a function maps every input by the function. -/
theorem behavior_ofFunction {Input Output : Type u} (f : (input : Input) → Output)
    (inputs : Stream' Input) : (ofFunction f).behavior inputs = inputs.map f :=
  MealyMachine.behavior_ofFunction _ _ _

/-- The behavior of the pointed identity machine gives the inputs as they are. -/
theorem behavior_identity {Value : Type u} (inputs : Stream' Value) :
    (identity : PointedMealyMachine Value Value).behavior inputs = inputs :=
  MealyMachine.behavior_identity _ _

/-- The behavior of three pointed Mealy machines in series is the same whichever two of them compose
first. -/
theorem behavior_series_assoc {Input FirstMiddle SecondMiddle Output : Type u}
    (first : PointedMealyMachine Input FirstMiddle)
    (second : PointedMealyMachine FirstMiddle SecondMiddle)
    (third : PointedMealyMachine SecondMiddle Output) (inputs : Stream' Input) :
    ((first.series second).series third).behavior inputs =
      (first.series (second.series third)).behavior inputs :=
  MealyMachine.behavior_series_assoc _ _ _ _ _ _ _

/-- The behavior of the pointed machine that feeds back the second part of every output of a pointed
Mealy machine gives the first parts of the outputs that the machine gives upon the inputs paired
with the stream of the values fed back, the stream that opens with the first value and goes on with
the second parts of those outputs. -/
theorem behavior_feedback_of_eq {Input Output Loop : Type u}
    (machine : PointedMealyMachine (Input × Loop) (Output × Loop)) (initialLoop : Loop)
    (inputs : Stream' Input) (loops : Stream' Loop)
    (h : loops = Stream'.cons initialLoop
      ((machine.behavior (Stream'.zip Prod.mk inputs loops)).map Prod.snd)) :
    (machine.feedback initialLoop).behavior inputs =
      (machine.behavior (Stream'.zip Prod.mk inputs loops)).map Prod.fst :=
  MealyMachine.behavior_feedback_of_eq _ _ _ _ _ h

/-- In a commutative lawful monad, the behavior of two pointed Mealy machines in series is the
behavior of the second upon the behavior of the first, whatever follows it. -/
theorem behaviorM_series {Input Middle Output : Type u} {m : Type u → Type u} [Monad m]
    [LawfulMonad m] [CommApplicative m] (first : PointedMealyMachine Input Middle m)
    (second : PointedMealyMachine Middle Output m) (inputs : Stream' Input)
    (rest : Stream' Middle) (count : ℕ) :
    (first.series second).behaviorM inputs count =
      first.behaviorM inputs count >>= fun middles ↦
        second.behaviorM (middles ++ₛ rest) count :=
  MealyMachine.behaviorM_series _ _ _ _ _ _ _

/-- In every lawful monad, the behavior of three pointed Mealy machines in series is the same
whichever two of them compose first. -/
theorem behaviorM_series_assoc {Input FirstMiddle SecondMiddle Output : Type u}
    {m : Type u → Type u} [Monad m] [LawfulMonad m]
    (first : PointedMealyMachine Input FirstMiddle m)
    (second : PointedMealyMachine FirstMiddle SecondMiddle m)
    (third : PointedMealyMachine SecondMiddle Output m) (inputs : Stream' Input) (count : ℕ) :
    ((first.series second).series third).behaviorM inputs count =
      (first.series (second.series third)).behaviorM inputs count :=
  MealyMachine.behaviorM_series_assoc _ _ _ _ _ _ _ _

end PointedMealyMachine

end Falkara.Simulation
