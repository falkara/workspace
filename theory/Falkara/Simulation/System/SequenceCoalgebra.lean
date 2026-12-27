/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Falkara.Simulation.Coalgebra.SequenceCoalgebra
public import Falkara.Simulation.Functor.PolynomialFunctor
public import Falkara.Simulation.System

import Falkara.Linter

/-!
# Sequence Coalgebra

The module defines the sequence coalgebras as the systems that show nothing, take nothing, and give
either nothing or an output with one next state, by the system of a sequence coalgebra and the
sequence coalgebra of such a system, which an equivalence of categories gives. Two states have the
same behavior as states of the systems exactly where they give the same sequence of outputs.
-/

@[expose] public section

namespace Falkara.Simulation

open CategoryTheory

universe u

/-- The system of a sequence coalgebra, upon the state space of the coalgebra.

{name}`PFunctor.linear` -/
def SequenceCoalgebra.toSystem {Output : Type u} {m : Type u → Type u} [Monad m] [LawfulMonad m]
    (coalgebra : SequenceCoalgebra Output m) :
    System PFunctor.y.{u, u} (PFunctor.C.{u, u} PUnit + PFunctor.linear.{u, u} Output) m where
  V := coalgebra.V
  str := TypeCat.ofHom fun state ↦
    let step : m (Option (Output × coalgebra.V)) := coalgebra.str state
    PolynomialFunctor.identityEquiv
      (m ((PFunctor.C.{u, u} PUnit + PFunctor.linear.{u, u} Output) coalgebra.V))
      (PolynomialFunctor.optionEquiv Output coalgebra.V <$> step)

/-- The sequence coalgebra of a system that shows nothing, takes nothing, and gives either nothing
or an output with one next state, upon the state space of the system.

{name}`PFunctor.linear` -/
def SequenceCoalgebra.ofSystem {Output : Type u} {m : Type u → Type u} [Monad m] [LawfulMonad m]
    (system : System PFunctor.y.{u, u}
      (PFunctor.C.{u, u} PUnit + PFunctor.linear.{u, u} Output) m) :
    SequenceCoalgebra Output m where
  V := system.V
  str := TypeCat.ofHom fun state ↦
    let step : m ((PFunctor.C.{u, u} PUnit + PFunctor.linear.{u, u} Output) system.V) :=
      (PolynomialFunctor.identityEquiv _).symm (system.step state)
    ((PolynomialFunctor.optionEquiv Output system.V).symm <$> step :
      m (Option (Output × system.V)))

/-- The sequence coalgebras are equivalent to the systems that show nothing, take nothing, and give
either nothing or an output with one next state.

{name}`CategoryTheory.Endofunctor.Coalgebra.equivOfNatIso` -/
noncomputable def SequenceCoalgebra.systemEquivalence (Output : Type u) (m : Type u → Type u)
    [Monad m] [LawfulMonad m] :
    SequenceCoalgebra Output m ≌ System PFunctor.y.{u, u}
      (PFunctor.C.{u, u} PUnit + PFunctor.linear.{u, u} Output) m :=
  Endofunctor.Coalgebra.equivOfNatIso <|
    Functor.isoWhiskerRight (PolynomialFunctor.optionIso Output) (ofTypeFunctor m) ≪≫
      (Functor.rightUnitor _).symm ≪≫ Functor.isoWhiskerLeft _ PolynomialFunctor.identityIso

namespace SequenceCoalgebra

variable {Output : Type u} {m : Type u → Type u} [Monad m] [LawfulMonad m]

/-- The system of a sequence coalgebra is the one that the equivalence gives. -/
theorem toSystem_eq_systemEquivalence_functor_obj (coalgebra : SequenceCoalgebra Output m) :
    coalgebra.toSystem = (systemEquivalence Output m).functor.obj coalgebra :=
  rfl

/-- The sequence coalgebra of a system is the one that the equivalence gives. -/
theorem ofSystem_eq_systemEquivalence_inverse_obj
    (system : System PFunctor.y.{u, u}
      (PFunctor.C.{u, u} PUnit + PFunctor.linear.{u, u} Output) m) :
    ofSystem system = (systemEquivalence Output m).inverse.obj system :=
  rfl

/-- Two states of two sequence coalgebras have the same behavior as states of their systems exactly
where the coalgebras give the same sequence of outputs from them. -/
theorem behavior_toSystem_eq_iff {first second : SequenceCoalgebra Output} {firstState : first.V}
    {secondState : second.V} :
    first.toSystem.behavior firstState = second.toSystem.behavior secondState ↔
      first.behavior firstState = second.behavior secondState := by
  constructor
  · intro h
    refine Stream'.Seq.eq_of_bisim' (fun x y ↦ ∃ (s : first.V) (t : second.V),
      first.toSystem.behavior s = second.toSystem.behavior t ∧
        x = first.behavior s ∧ y = second.behavior t) ⟨_, _, h, rfl, rfl⟩ ?_
    rintro _ _ ⟨s, t, hst, rfl, rfl⟩
    have hstep := (PolynomialFunctor.optionEquiv_symm_map first.toSystem.behavior
      (first.str s : Option (Output × first.V))).symm.trans <| (congrArg
        (fun opened ↦ (PolynomialFunctor.optionEquiv Output _).symm
          ((PolynomialFunctor.identityEquiv _).symm opened))
        (System.map_step_eq_of_behavior_eq hst)).trans <|
      PolynomialFunctor.optionEquiv_symm_map second.toSystem.behavior
        (second.str t : Option (Output × second.V))
    have hfirst := behavior_destruct first s
    have hsecond := behavior_destruct second t
    rcases hs : (first.str s : Option (Output × first.V)) with _ | ⟨output, next⟩ <;>
      rcases ht : (second.str t : Option (Output × second.V)) with _ | ⟨output', next'⟩ <;>
      rw [hs] at hfirst <;> rw [ht] at hsecond <;> rw [hs, ht] at hstep
    · exact .inl ⟨Stream'.Seq.destruct_eq_none hfirst, Stream'.Seq.destruct_eq_none hsecond⟩
    · cases hstep
    · cases hstep
    · obtain ⟨houtput, hnext⟩ := Prod.mk.inj (Option.some.inj hstep)
      cases houtput
      exact .inr ⟨output, first.behavior next, second.behavior next',
        Stream'.Seq.destruct_eq_cons hfirst, Stream'.Seq.destruct_eq_cons hsecond,
        next, next', hnext, rfl, rfl⟩
  · refine System.behavior_eq_of_bisim (first := first.toSystem) (second := second.toSystem)
      (fun (s : first.V) (t : second.V) ↦ first.behavior s = second.behavior t)
      fun (s : first.V) (t : second.V) h ↦ ?_
    have hstep := (behavior_destruct first s).symm.trans
      ((congrArg Stream'.Seq.destruct h).trans (behavior_destruct second t))
    rcases hs : (first.str s : Option (Output × first.V)) with _ | ⟨output, next⟩ <;>
      rcases ht : (second.str t : Option (Output × second.V)) with _ | ⟨output', next'⟩ <;>
      rw [hs, ht] at hstep
    · exact ⟨PUnit.unit, fun _ ↦ .inl PUnit.unit, fun _ ↦ PEmpty.elim, fun _ ↦ PEmpty.elim,
        congrArg (fun step ↦ PolynomialFunctor.identityEquiv _
          (PolynomialFunctor.optionEquiv Output first.V step)) hs,
        congrArg (fun step ↦ PolynomialFunctor.identityEquiv _
          (PolynomialFunctor.optionEquiv Output second.V step)) ht,
        fun _ position ↦ position.elim⟩
    · cases hstep
    · cases hstep
    · obtain ⟨houtput, hnext⟩ := Prod.mk.inj (Option.some.inj hstep)
      cases houtput
      exact ⟨PUnit.unit, fun _ ↦ .inr output, fun _ _ ↦ next, fun _ _ ↦ next',
        congrArg (fun step ↦ PolynomialFunctor.identityEquiv _
          (PolynomialFunctor.optionEquiv Output first.V step)) hs,
        congrArg (fun step ↦ PolynomialFunctor.identityEquiv _
          (PolynomialFunctor.optionEquiv Output second.V step)) ht,
        fun _ _ ↦ hnext⟩

end SequenceCoalgebra

end Falkara.Simulation
