/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Falkara.Simulation.Coalgebra.MealyMachine
public import Falkara.Simulation.Functor.PolynomialFunctor
public import Falkara.Simulation.System

import Falkara.Linter

/-!
# Mealy Machine

The module defines the Mealy machines as the systems that show nothing, take an input, and give an
output with one next state, by the system of a Mealy machine and the Mealy machine of such a system,
which an equivalence of categories gives. Two states have the same behavior as states of the systems
exactly where they give the same outputs upon every stream of inputs.
-/

@[expose] public section

namespace Falkara.Simulation

open CategoryTheory

universe u

/-- The system of a Mealy machine, upon the state space of the machine.

{name}`PFunctor.purePower` -/
def MealyMachine.toSystem {Input Output : Type u} {m : Type u → Type u} [Monad m] [LawfulMonad m]
    (machine : MealyMachine Input Output m) :
    System (PFunctor.purePower.{u, u} Input) (PFunctor.linear.{u, u} Output) m where
  V := machine.V
  str := TypeCat.ofHom fun state ↦
    let step : Input ⟶ m (Output × machine.V) := machine.str state
    PolynomialFunctor.purePowerEquiv Input (m (PFunctor.linear.{u, u} Output machine.V)) <|
      TypeCat.ofHom fun input ↦ PolynomialFunctor.linearEquiv Output machine.V <$> step input

/-- The Mealy machine of a system that shows nothing, takes an input, and gives an output with one
next state, upon the state space of the system.

{name}`PFunctor.purePower` -/
def MealyMachine.ofSystem {Input Output : Type u} {m : Type u → Type u} [Monad m] [LawfulMonad m]
    (system : System (PFunctor.purePower.{u, u} Input) (PFunctor.linear.{u, u} Output) m) :
    MealyMachine Input Output m where
  V := system.V
  str := TypeCat.ofHom fun state ↦
    (TypeCat.ofHom fun input ↦
      (PolynomialFunctor.linearEquiv Output system.V).symm <$> (system.step state).snd input :
      Input ⟶ m (Output × system.V))

/-- The Mealy machines are equivalent to the systems that show nothing, take an input, and give an
output with one next state.

{name}`CategoryTheory.Endofunctor.Coalgebra.equivOfNatIso` -/
noncomputable def MealyMachine.systemEquivalence (Input Output : Type u) (m : Type u → Type u)
    [Monad m] [LawfulMonad m] :
    MealyMachine Input Output m ≌
      System (PFunctor.purePower.{u, u} Input) (PFunctor.linear.{u, u} Output) m :=
  Endofunctor.Coalgebra.equivOfNatIso <|
    Functor.isoWhiskerRight
        (Functor.isoWhiskerRight (PolynomialFunctor.linearIso Output) (ofTypeFunctor m)) _ ≪≫
      Functor.isoWhiskerLeft _ (PolynomialFunctor.purePowerIso Input)

namespace MealyMachine

variable {Input Output : Type u} {m : Type u → Type u} [Monad m] [LawfulMonad m]

/-- The system of a Mealy machine is the one that the equivalence gives. -/
theorem toSystem_eq_systemEquivalence_functor_obj (machine : MealyMachine Input Output m) :
    machine.toSystem = (systemEquivalence Input Output m).functor.obj machine :=
  rfl

/-- The Mealy machine of a system is the one that the equivalence gives. -/
theorem ofSystem_eq_systemEquivalence_inverse_obj
    (system : System (PFunctor.purePower.{u, u} Input) (PFunctor.linear.{u, u} Output) m) :
    ofSystem system = (systemEquivalence Input Output m).inverse.obj system :=
  rfl

/-- Two states of two Mealy machines have the same behavior as states of their systems exactly where
the machines give the same stream of outputs from them upon every stream of inputs. -/
theorem behavior_toSystem_eq_iff {first second : MealyMachine Input Output} {firstState : first.V}
    {secondState : second.V} :
    first.toSystem.behavior firstState = second.toSystem.behavior secondState ↔
      first.behavior firstState = second.behavior secondState := by
  constructor
  · refine fun h ↦ funext fun inputs ↦ Stream'.eq_of_bisim
      (fun x y ↦ ∃ (s : first.V) (t : second.V) (rest : Stream' Input),
        first.toSystem.behavior s = second.toSystem.behavior t ∧
          x = first.behavior s rest ∧ y = second.behavior t rest) ?_ ⟨_, _, inputs, h, rfl, rfl⟩
    rintro _ _ ⟨s, t, rest, hst, rfl, rfl⟩
    obtain ⟨houtput, hnext⟩ := Prod.mk.inj <| congrArg
      (fun opened ↦ (PolynomialFunctor.linearEquiv Output _).symm (opened.snd rest.head))
      (System.map_step_eq_of_behavior_eq hst)
    exact ⟨houtput, _, _, rest.tail, hnext, congrArg Stream'.tail (behavior_eq first s rest),
      congrArg Stream'.tail (behavior_eq second t rest)⟩
  · refine System.behavior_eq_of_bisim (first := first.toSystem) (second := second.toSystem)
      (fun (s : first.V) (t : second.V) ↦ first.behavior s = second.behavior t)
      fun (s : first.V) (t : second.V) h ↦ ?_
    let firstStep : Input ⟶ Output × first.V := first.str s
    let secondStep : Input ⟶ Output × second.V := second.str t
    have houtput : (fun input ↦ (firstStep input).1) = fun input ↦ (secondStep input).1 :=
      funext fun input ↦ congrArg Stream'.head (congrFun h (Stream'.const input))
    refine ⟨PUnit.unit, fun input ↦ (firstStep input).1, fun input _ ↦ (firstStep input).2,
      fun input _ ↦ (secondStep input).2, rfl, ?_, fun input _ ↦ funext fun rest ↦ ?_⟩
    · rw [houtput]
      rfl
    · have hrest := congrFun h (Stream'.cons input rest)
      exact (congrArg Stream'.tail (behavior_eq first s (Stream'.cons input rest))).symm.trans
        ((congrArg Stream'.tail hrest).trans
          (congrArg Stream'.tail (behavior_eq second t (Stream'.cons input rest))))

end MealyMachine

end Falkara.Simulation
