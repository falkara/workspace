/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Falkara.Simulation.Coalgebra.MooreMachine
public import Falkara.Simulation.Functor.PolynomialFunctor
public import Falkara.Simulation.System

/-!
# Moore Machine

The module defines the Moore machines as the systems that show an output, take an input, and give
one next state, by the system of a Moore machine and the machine of such a system, which an
equivalence of categories gives. Two states have the same behavior as states of the systems exactly
where they give the same outputs upon every stream of inputs, wherever there is an input.

## Implementation Notes

The behavior of a machine takes a stream of inputs, which a type without a value lacks, so the
machine gives no output there, whereas the system still shows the output of the state. The theorem
on the behaviors therefore asks for an input.
-/

@[expose] public section

namespace Falkara.Simulation

open CategoryTheory

universe u

/-- The system of a Moore machine, upon the state space of the machine.

{name}`PFunctor.monomial` -/
def MooreMachine.toSystem {Input Output : Type u} {m : Type u → Type u} [Monad m]
    [LawfulMonad m] (machine : MooreMachine Input Output m) :
    System (PFunctor.monomial.{u, u} Output Input) PFunctor.y.{u, u} m where
  V := machine.V
  str := TypeCat.ofHom fun state ↦
    let step : Output × (Input ⟶ m machine.V) := machine.str state
    PolynomialFunctor.monomialEquiv Output Input (m (PFunctor.y.{u, u} machine.V))
      (step.1,TypeCat.ofHom fun input ↦
        PolynomialFunctor.identityEquiv machine.V <$> step.2 input)

/-- The Moore machine of a system that shows an output, takes an input, and gives one next
state, upon the state space of the system.

{name}`PFunctor.monomial` -/
def MooreMachine.ofSystem {Input Output : Type u} {m : Type u → Type u} [Monad m]
    [LawfulMonad m] (system : System (PFunctor.monomial.{u, u} Output Input) PFunctor.y.{u, u} m) :
    MooreMachine Input Output m where
  V := system.V
  str := TypeCat.ofHom fun state ↦
    (((system.step state).fst, TypeCat.ofHom fun input ↦
      (PolynomialFunctor.identityEquiv system.V).symm <$> (system.step state).snd input) :
      Output × (Input ⟶ m system.V))

/-- The Moore machines are equivalent to the systems that show an output, take an input, and
give one next state.

{name}`CategoryTheory.Endofunctor.Coalgebra.equivOfNatIso` -/
noncomputable def MooreMachine.systemEquivalence (Input Output : Type u)
    (m : Type u → Type u) [Monad m] [LawfulMonad m] :
    MooreMachine Input Output m ≌
      System (PFunctor.monomial.{u, u} Output Input) PFunctor.y.{u, u} m :=
  Endofunctor.Coalgebra.equivOfNatIso <|
    Functor.associator _ _ _ ≪≫
      Functor.isoWhiskerRight ((Functor.leftUnitor _).symm ≪≫
        Functor.isoWhiskerRight PolynomialFunctor.identityIso (ofTypeFunctor m)) _ ≪≫
      Functor.isoWhiskerLeft _ (PolynomialFunctor.monomialIso Output Input)

namespace MooreMachine

variable {Input Output : Type u} {m : Type u → Type u} [Monad m] [LawfulMonad m]

/-- The system of a Moore machine is the one that the equivalence gives. -/
theorem toSystem_eq_systemEquivalence_functor_obj
    (machine : MooreMachine Input Output m) :
    machine.toSystem = (systemEquivalence Input Output m).functor.obj machine :=
  rfl

/-- The Moore machine of a system is the one that the equivalence gives. -/
theorem ofSystem_eq_systemEquivalence_inverse_obj
    (system : System (PFunctor.monomial.{u, u} Output Input) PFunctor.y.{u, u} m) :
    ofSystem system = (systemEquivalence Input Output m).inverse.obj system :=
  rfl

/-- Two states of two Moore machines that take an input have the same behavior as states of
their systems exactly where the machines give the same stream of outputs from them upon every stream
of inputs. -/
theorem behavior_toSystem_eq_iff [Nonempty Input]
    {first second : MooreMachine Input Output} {firstState : first.V}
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
      (fun opened ↦ (opened.fst, (opened.snd rest.head).snd PUnit.unit))
      (System.map_step_eq_of_behavior_eq hst)
    exact ⟨houtput, _, _, rest.tail, hnext, congrArg Stream'.tail (behavior_eq first s rest),
      congrArg Stream'.tail (behavior_eq second t rest)⟩
  · refine System.behavior_eq_of_bisim (first := first.toSystem) (second := second.toSystem)
      (fun (s : first.V) (t : second.V) ↦ first.behavior s = second.behavior t)
      fun (s : first.V) (t : second.V) h ↦ ?_
    let firstStep : Output × (Input ⟶ first.V) := first.str s
    let secondStep : Output × (Input ⟶ second.V) := second.str t
    have houtput : firstStep.1 = secondStep.1 :=
      congrArg Stream'.head (congrFun h (Stream'.const (Classical.arbitrary Input)))
    refine ⟨firstStep.1, fun _ ↦ PUnit.unit, fun input _ ↦ firstStep.2 input,
      fun input _ ↦ secondStep.2 input, rfl, ?_, fun input _ ↦ funext fun rest ↦ ?_⟩
    · rw [houtput]
      rfl
    · have hrest := congrFun h (Stream'.cons input rest)
      exact (congrArg Stream'.tail (behavior_eq first s (Stream'.cons input rest))).symm.trans
        ((congrArg Stream'.tail hrest).trans
          (congrArg Stream'.tail (behavior_eq second t (Stream'.cons input rest))))

end MooreMachine

end Falkara.Simulation
