/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Falkara.Simulation.Coalgebra.MooreMachine

import Translator.Source.Lean.Rule.Command

/-!
# Moore Machine

The module gives every function of {module}`Falkara.Simulation.Coalgebra.MooreMachine`
that the library exports a vector: a closed declaration that applies the function to values, whose
value the kernel of Lean computes, against which a target checks the function that it writes from
the definition.

## Implementation Notes

A vector observes a Moore machine as a vector of a Mealy machine observes it, by its first
three outputs at the identity monad and by the results of the prefixes of every count up to four in
the model of the computations.

The machine of a vector gives twice its state as its output and the sum of its state and the
input as its next state, from 1, so that a target that gives the output of the next state rather
than of the state, or that swaps the state and the input, fails its vector. In the model of the
computations its input is an option, and it fails with its state upon an input that holds none.
-/

@[expose] public section

namespace Translation.Vectors.Simulation.MooreMachine

open Falkara.Simulation

/-- The outputs of the machine of doubled sums from 1 upon 1, 2, and then 3 without end. -/
def behavior : Stream' Rat :=
  Falkara.Simulation.MooreMachine.behavior
    ({ V := Rat
       str := TypeCat.ofHom fun state ↦ (state * 2, TypeCat.ofHom fun input ↦ state + input) } :
      MooreMachine Rat Rat)
    (1 : Rat) (Stream'.cons 1 (Stream'.cons 2 (Stream'.const 3)))

/-- The outputs of the machine of doubled sums from 1, each less 1, upon 1, 2, and then 3 without
end. -/
def mapOutput : Stream' Rat :=
  Falkara.Simulation.MooreMachine.behavior
    (Falkara.Simulation.MooreMachine.mapOutput
      ({ V := Rat
         str := TypeCat.ofHom fun state ↦ (state * 2, TypeCat.ofHom fun input ↦ state + input) } :
        MooreMachine Rat Rat)
      fun output ↦ output - 1)
    (1 : Rat) (Stream'.cons 1 (Stream'.cons 2 (Stream'.const 3)))

/-- The outputs of the machine of doubled sums from 1 upon 1, 2, and then 3 without end, each
tripled before the machine takes it. -/
def mapInput : Stream' Rat :=
  Falkara.Simulation.MooreMachine.behavior
    (Falkara.Simulation.MooreMachine.mapInput
      ({ V := Rat
         str := TypeCat.ofHom fun state ↦ (state * 2, TypeCat.ofHom fun input ↦ state + input) } :
        MooreMachine Rat Rat)
      fun input ↦ input * 3)
    (1 : Rat) (Stream'.cons 1 (Stream'.cons 2 (Stream'.const 3)))

/-- The outputs of the Mealy machine of the machine of doubled sums from 1 upon 1, 2, and then 3
without end. -/
def toMealyMachine : Stream' Rat :=
  Falkara.Simulation.MealyMachine.behavior
    (Falkara.Simulation.MooreMachine.toMealyMachine
      ({ V := Rat
         str := TypeCat.ofHom fun state ↦ (state * 2, TypeCat.ofHom fun input ↦ state + input) } :
        MooreMachine Rat Rat))
    (1 : Rat) (Stream'.cons 1 (Stream'.cons 2 (Stream'.const 3)))

/-- The outputs of the machine of doubled sums from 1 whose every transition is a computation upon
1, 2, and then none, which fails with its state upon none. -/
def behaviorM : MonadicStream (ReaderT PUnit (Except Rat)) Rat :=
  Falkara.Simulation.MooreMachine.behaviorM
    ({ V := Rat
       str := TypeCat.ofHom fun state ↦
         (state * 2, TypeCat.ofHom fun (input : Option Rat) ↦
           ((input.map fun number ↦ (pure (state + number) : ReaderT PUnit (Except Rat) Rat)).getD
             (throw state) : ReaderT PUnit (Except Rat) Rat)) } :
      MooreMachine (Option Rat) Rat (ReaderT PUnit (Except Rat)))
    (1 : Rat) (Stream'.cons (some 1) (Stream'.cons (some 2) (Stream'.const none)))

/-- The outputs of the Mealy machine of the machine of doubled sums from 1 whose every transition is
a computation upon 1, 2, and then none, which fails with its state upon none. -/
def toMealyMachineEffect : MonadicStream (ReaderT PUnit (Except Rat)) Rat :=
  Falkara.Simulation.MealyMachine.behaviorM
    (Falkara.Simulation.MooreMachine.toMealyMachine
      ({ V := Rat
         str := TypeCat.ofHom fun state ↦
           (state * 2, TypeCat.ofHom fun (input : Option Rat) ↦
             ((input.map fun number ↦
                 (pure (state + number) : ReaderT PUnit (Except Rat) Rat)).getD
               (throw state) : ReaderT PUnit (Except Rat) Rat)) } :
        MooreMachine (Option Rat) Rat (ReaderT PUnit (Except Rat))))
    (1 : Rat) (Stream'.cons (some 1) (Stream'.cons (some 2) (Stream'.const none)))

end Translation.Vectors.Simulation.MooreMachine

translation_vector Falkara.Simulation.MooreMachine.behavior
  Translation.Vectors.Simulation.MooreMachine.behavior
translation_vector Falkara.Simulation.MooreMachine.mapOutput
  Translation.Vectors.Simulation.MooreMachine.mapOutput
translation_vector Falkara.Simulation.MooreMachine.mapInput
  Translation.Vectors.Simulation.MooreMachine.mapInput
translation_vector Falkara.Simulation.MooreMachine.toMealyMachine
  Translation.Vectors.Simulation.MooreMachine.toMealyMachine
translation_vector Falkara.Simulation.MooreMachine.toMealyMachine
  Translation.Vectors.Simulation.MooreMachine.toMealyMachineEffect
translation_vector Falkara.Simulation.MooreMachine.behaviorM
  Translation.Vectors.Simulation.MooreMachine.behaviorM
