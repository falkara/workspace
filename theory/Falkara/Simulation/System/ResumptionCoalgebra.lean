/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Falkara.Simulation.Coalgebra.ResumptionCoalgebra
public import Falkara.Simulation.Functor.PolynomialFunctor
public import Falkara.Simulation.System

import Falkara.Linter

/-!
# Resumption Coalgebra

The module defines the resumption coalgebras as the systems that show nothing, take nothing, and
give either a result or an output with one next state, by the system of a resumption coalgebra and
the resumption coalgebra of such a system, which an equivalence of categories gives. Two states have
the same behavior as states of the systems exactly where they give the same resumption.
-/

@[expose] public section

namespace Falkara.Simulation

open CategoryTheory

universe u

/-- The system of a resumption coalgebra, upon the state space of the coalgebra.

{name}`PFunctor.Obj` -/
def ResumptionCoalgebra.toSystem {Output Done : Type u} {m : Type u → Type u} [Monad m]
    [LawfulMonad m] (coalgebra : ResumptionCoalgebra Output Done m) :
    System PFunctor.y.{u, u} (resumptionFunctor Output Done) m where
  V := coalgebra.V
  str := TypeCat.ofHom fun state ↦
    let step : m (Done ⊕ (Output × coalgebra.V)) := coalgebra.str state
    PolynomialFunctor.identityEquiv (m (resumptionFunctor Output Done coalgebra.V))
      (PolynomialFunctor.resumptionEquiv Output Done coalgebra.V <$> step)

/-- The resumption coalgebra of a system that shows nothing, takes nothing, and gives either a
result or an output with one next state, upon the state space of the system.

{name}`PFunctor.Obj` -/
def ResumptionCoalgebra.ofSystem {Output Done : Type u} {m : Type u → Type u} [Monad m]
    [LawfulMonad m] (system : System PFunctor.y.{u, u} (resumptionFunctor Output Done) m) :
    ResumptionCoalgebra Output Done m where
  V := system.V
  str := TypeCat.ofHom fun state ↦
    let step : m (resumptionFunctor Output Done system.V) :=
      (PolynomialFunctor.identityEquiv _).symm (system.step state)
    ((PolynomialFunctor.resumptionEquiv Output Done system.V).symm <$> step :
      m (Done ⊕ (Output × system.V)))

/-- The resumption coalgebras are equivalent to the systems that show nothing, take nothing, and
give either a result or an output with one next state.

{name}`CategoryTheory.Endofunctor.Coalgebra.equivOfNatIso` -/
noncomputable def ResumptionCoalgebra.systemEquivalence (Output Done : Type u)
    (m : Type u → Type u) [Monad m] [LawfulMonad m] :
    ResumptionCoalgebra Output Done m ≌
      System PFunctor.y.{u, u} (resumptionFunctor Output Done) m :=
  Endofunctor.Coalgebra.equivOfNatIso <|
    Functor.isoWhiskerRight (PolynomialFunctor.resumptionIso Output Done) (ofTypeFunctor m) ≪≫
      (Functor.rightUnitor _).symm ≪≫ Functor.isoWhiskerLeft _ PolynomialFunctor.identityIso

namespace ResumptionCoalgebra

variable {Output Done : Type u} {m : Type u → Type u} [Monad m] [LawfulMonad m]

/-- The system of a resumption coalgebra is the one that the equivalence gives. -/
theorem toSystem_eq_systemEquivalence_functor_obj (coalgebra : ResumptionCoalgebra Output Done m) :
    coalgebra.toSystem = (systemEquivalence Output Done m).functor.obj coalgebra :=
  rfl

/-- The resumption coalgebra of a system is the one that the equivalence gives. -/
theorem ofSystem_eq_systemEquivalence_inverse_obj
    (system : System PFunctor.y.{u, u} (resumptionFunctor Output Done) m) :
    ofSystem system = (systemEquivalence Output Done m).inverse.obj system :=
  rfl

/-- Two states of two resumption coalgebras have the same behavior as states of their systems
exactly where the coalgebras give the same resumption from them. -/
theorem behavior_toSystem_eq_iff {first second : ResumptionCoalgebra Output Done}
    {firstState : first.V} {secondState : second.V} :
    first.toSystem.behavior firstState = second.toSystem.behavior secondState ↔
      first.channel firstState = second.channel secondState := by
  constructor
  · intro h
    refine PFunctor.M.bisim (fun x y ↦ ∃ (s : first.V) (t : second.V),
      first.toSystem.behavior s = second.toSystem.behavior t ∧
        x = first.channel s ∧ y = second.channel t) ?_ _ _ ⟨_, _, h, rfl, rfl⟩
    rintro _ _ ⟨s, t, hst, rfl, rfl⟩
    have hstep := (PolynomialFunctor.resumptionEquiv_symm_map first.toSystem.behavior
      (first.str s : Done ⊕ (Output × first.V))).symm.trans <| (congrArg
        (fun opened ↦ (PolynomialFunctor.resumptionEquiv Output Done _).symm
          ((PolynomialFunctor.identityEquiv _).symm opened))
        (System.map_step_eq_of_behavior_eq hst)).trans <|
      PolynomialFunctor.resumptionEquiv_symm_map second.toSystem.behavior
        (second.str t : Done ⊕ (Output × second.V))
    have hopen (coalgebra : ResumptionCoalgebra Output Done) (state : coalgebra.V)
        (step : Done ⊕ (Output × coalgebra.V)) (h : coalgebra.str state = step) :
        PFunctor.M.dest (coalgebra.channel state) = PFunctor.map _ coalgebra.channel
          (PolynomialFunctor.resumptionEquiv Output Done coalgebra.V step) := by
      refine (PolynomialFunctor.dest_corec _ state).trans ?_
      refine (congrArg (fun (step : Done ⊕ (Output × coalgebra.V)) ↦
        PFunctor.map _ coalgebra.channel (PolynomialFunctor.resumptionEquiv Output Done coalgebra.V
          ((fun (step : Output × coalgebra.V) ↦ (step.1, step.2)) <$> step))) h).trans ?_
      rcases step with _ | _ <;> rfl
    rcases hs : (first.str s : Done ⊕ (Output × first.V)) with result | ⟨output, next⟩ <;>
      rcases ht : (second.str t : Done ⊕ (Output × second.V)) with result' | ⟨output', next'⟩ <;>
      rw [hs, ht] at hstep
    · cases hstep
      exact ⟨.inl result, _, _, hopen first s _ hs, hopen second t _ ht,
        fun position ↦ position.elim⟩
    · cases hstep
    · cases hstep
    · obtain ⟨houtput, hnext⟩ := Prod.mk.inj (Sum.inr.inj hstep)
      cases houtput
      exact ⟨.inr output, _, _, hopen first s _ hs, hopen second t _ ht,
        fun _ ↦ ⟨next, next', hnext, rfl, rfl⟩⟩
  · refine System.behavior_eq_of_bisim (first := first.toSystem) (second := second.toSystem)
      (fun (s : first.V) (t : second.V) ↦ first.channel s = second.channel t)
      fun (s : first.V) (t : second.V) h ↦ ?_
    have hstep := (Resumption.destruct_corec _ s).symm.trans
      ((congrArg Resumption.destruct h).trans (Resumption.destruct_corec _ t))
    rcases hs : (first.str s : Done ⊕ (Output × first.V)) with result | ⟨output, next⟩ <;>
      rcases ht : (second.str t : Done ⊕ (Output × second.V)) with result' | ⟨output', next'⟩ <;>
      rw [hs, ht] at hstep
    · cases hstep
      exact ⟨PUnit.unit, fun _ ↦ .inl result, fun _ ↦ PEmpty.elim, fun _ ↦ PEmpty.elim,
        congrArg (fun step ↦ PolynomialFunctor.identityEquiv _
          (PolynomialFunctor.resumptionEquiv Output Done first.V step)) hs,
        congrArg (fun step ↦ PolynomialFunctor.identityEquiv _
          (PolynomialFunctor.resumptionEquiv Output Done second.V step)) ht,
        fun _ position ↦ position.elim⟩
    · cases hstep
    · cases hstep
    · obtain ⟨houtput, hnext⟩ := Prod.mk.inj (Sum.inr.inj hstep)
      cases houtput
      exact ⟨PUnit.unit, fun _ ↦ .inr output, fun _ _ ↦ next, fun _ _ ↦ next',
        congrArg (fun step ↦ PolynomialFunctor.identityEquiv _
          (PolynomialFunctor.resumptionEquiv Output Done first.V step)) hs,
        congrArg (fun step ↦ PolynomialFunctor.identityEquiv _
          (PolynomialFunctor.resumptionEquiv Output Done second.V step)) ht,
        fun _ _ ↦ hnext⟩

end ResumptionCoalgebra

end Falkara.Simulation
