/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Falkara.Simulation.Coalgebra.StreamCoalgebra
public import Falkara.Simulation.Functor.PolynomialFunctor
public import Falkara.Simulation.System

import Falkara.Linter

/-!
# Stream Coalgebra

The module defines the stream coalgebras as the systems that show nothing, take nothing, and give an
output with one next state, by the system of a stream coalgebra and the stream coalgebra of such a
system, which an equivalence of categories gives. Two states have the same behavior as states of the
systems exactly where they give the same stream of outputs.
-/

@[expose] public section

namespace Falkara.Simulation

open CategoryTheory

universe u

/-- The system of a stream coalgebra, upon the state space of the coalgebra.

{name}`PFunctor.linear` -/
def StreamCoalgebra.toSystem {Output : Type u} {m : Type u → Type u} [Monad m] [LawfulMonad m]
    (coalgebra : StreamCoalgebra Output m) :
    System PFunctor.y.{u, u} (PFunctor.linear.{u, u} Output) m where
  V := coalgebra.V
  str := TypeCat.ofHom fun state ↦
    let step : m (Output × coalgebra.V) := coalgebra.str state
    PolynomialFunctor.identityEquiv (m (PFunctor.linear.{u, u} Output coalgebra.V))
      (PolynomialFunctor.linearEquiv Output coalgebra.V <$> step)

/-- The stream coalgebra of a system that shows nothing, takes nothing, and gives an output with one
next state, upon the state space of the system.

{name}`PFunctor.linear` -/
def StreamCoalgebra.ofSystem {Output : Type u} {m : Type u → Type u} [Monad m] [LawfulMonad m]
    (system : System PFunctor.y.{u, u} (PFunctor.linear.{u, u} Output) m) :
    StreamCoalgebra Output m where
  V := system.V
  str := TypeCat.ofHom fun state ↦
    let step : m (PFunctor.linear.{u, u} Output system.V) :=
      (PolynomialFunctor.identityEquiv _).symm (system.step state)
    ((PolynomialFunctor.linearEquiv Output system.V).symm <$> step : m (Output × system.V))

/-- The stream coalgebras are equivalent to the systems that show nothing, take nothing, and give an
output with one next state.

{name}`CategoryTheory.Endofunctor.Coalgebra.equivOfNatIso` -/
noncomputable def StreamCoalgebra.systemEquivalence (Output : Type u) (m : Type u → Type u)
    [Monad m] [LawfulMonad m] :
    StreamCoalgebra Output m ≌ System PFunctor.y.{u, u} (PFunctor.linear.{u, u} Output) m :=
  Endofunctor.Coalgebra.equivOfNatIso <|
    Functor.isoWhiskerRight (PolynomialFunctor.linearIso Output) (ofTypeFunctor m) ≪≫
      (Functor.rightUnitor _).symm ≪≫ Functor.isoWhiskerLeft _ PolynomialFunctor.identityIso

namespace StreamCoalgebra

variable {Output : Type u} {m : Type u → Type u} [Monad m] [LawfulMonad m]

/-- The system of a stream coalgebra is the one that the equivalence gives. -/
theorem toSystem_eq_systemEquivalence_functor_obj (coalgebra : StreamCoalgebra Output m) :
    coalgebra.toSystem = (systemEquivalence Output m).functor.obj coalgebra :=
  rfl

/-- The stream coalgebra of a system is the one that the equivalence gives. -/
theorem ofSystem_eq_systemEquivalence_inverse_obj
    (system : System PFunctor.y.{u, u} (PFunctor.linear.{u, u} Output) m) :
    ofSystem system = (systemEquivalence Output m).inverse.obj system :=
  rfl

/-- Two states of two stream coalgebras have the same behavior as states of their systems exactly
where the coalgebras give the same stream of outputs from them. -/
theorem behavior_toSystem_eq_iff {first second : StreamCoalgebra Output} {firstState : first.V}
    {secondState : second.V} :
    first.toSystem.behavior firstState = second.toSystem.behavior secondState ↔
      first.behavior firstState = second.behavior secondState := by
  constructor
  · intro h
    refine Stream'.eq_of_bisim (fun x y ↦ ∃ (s : first.V) (t : second.V),
      first.toSystem.behavior s = second.toSystem.behavior t ∧
        x = first.behavior s ∧ y = second.behavior t) ?_ ⟨_, _, h, rfl, rfl⟩
    rintro _ _ ⟨s, t, hst, rfl, rfl⟩
    obtain ⟨houtput, hnext⟩ := Prod.mk.inj <| congrArg
      (fun opened ↦ (PolynomialFunctor.linearEquiv Output _).symm
        ((PolynomialFunctor.identityEquiv _).symm opened))
      (System.map_step_eq_of_behavior_eq hst)
    exact ⟨houtput, _, _, hnext, congrArg Stream'.tail (behavior_eq first s),
      congrArg Stream'.tail (behavior_eq second t)⟩
  · refine System.behavior_eq_of_bisim (first := first.toSystem) (second := second.toSystem)
      (fun (s : first.V) (t : second.V) ↦ first.behavior s = second.behavior t)
      fun (s : first.V) (t : second.V) h ↦ ?_
    have houtput : (first.str s : Output × first.V).1 = (second.str t : Output × second.V).1 :=
      congrArg Stream'.head h
    refine ⟨PUnit.unit, fun _ ↦ (first.str s : Output × first.V).1,
      fun _ _ ↦ (first.str s : Output × first.V).2,
      fun _ _ ↦ (second.str t : Output × second.V).2, rfl, ?_, fun _ _ ↦ ?_⟩
    · rw [houtput]
      rfl
    · exact (congrArg Stream'.tail (behavior_eq first s)).symm.trans
        ((congrArg Stream'.tail h).trans (congrArg Stream'.tail (behavior_eq second t)))

end StreamCoalgebra

end Falkara.Simulation
