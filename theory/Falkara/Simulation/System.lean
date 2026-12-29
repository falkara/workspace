/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.CategoryTheory.Endofunctor.Algebra
public import Mathlib.Data.PFunctor.Univariate.M

/-!
# System

The module defines the systems over two polynomial functors, the coalgebras of the first functor
after a monad after the second, their step, the system of a step, their behavior, which is the tree
of everything that a system can still do from a state, the final system, whose states are the
behaviors, and the systems that a map of either functor gives.

## Implementation Notes

A polynomial functor is a type of shapes with a type of positions at every shape. The first functor
is what a system offers before its effect: the shape is what a state shows, and the positions are
the inputs that the state takes, which may differ from state to state. The second functor is what a
system gives after its effect: the shape is the output of the step, and the positions are the next
states, of which there is none where the system ends. A stream coalgebra, a Mealy machine, a
Moore machine, a sequence coalgebra, and a resumption coalgebra are each the systems over two such
functors, as the modules beside this one state.

The monad stands between two functors, as a monad is no polynomial functor in general, and an effect
of a step may read the input while a state shows its shape without an effect.

In the identity monad, the functor of a system is the composite of the two polynomial functors,
{name}`PFunctor.comp`, whose final coalgebra Mathlib constructs as {name}`PFunctor.M`, so the
behavior is the corecursor {name}`PFunctor.M.corec` of the step, and the final system is that
coalgebra. In another monad the functor need not have a final coalgebra, and the module states no
behavior.
-/

@[expose] public section

namespace Falkara.Simulation

open CategoryTheory

universe u

/-- A system over two polynomial functors, which gives from every state a shape of the first, and
upon every position of the shape, in a monad, a shape of the second with a next state at every
position of it.

{name}`CategoryTheory.Endofunctor.Coalgebra` -/
abbrev System (P Q : PFunctor.{u, u}) (m : Type u → Type u := Id) [Monad m] [LawfulMonad m] :=
  Endofunctor.Coalgebra ((ofTypeFunctor Q.Obj ⋙ ofTypeFunctor m) ⋙ ofTypeFunctor P.Obj)

namespace System

variable {P P' Q Q' : PFunctor.{u, u}} {m : Type u → Type u} [Monad m] [LawfulMonad m]

/-- The step of a system from a state.

{name}`CategoryTheory.Endofunctor.Coalgebra.str` -/
def step (system : System P Q m) (state : system.V) : P (m (Q system.V)) :=
  system.str state

/-- The system of a step, upon the type of states that the step takes.

{name}`CategoryTheory.Endofunctor.Coalgebra.mk` -/
def ofStep {State : Type u} (step : (state : State) → P (m (Q State))) : System P Q m where
  V := State
  str := TypeCat.ofHom step

/-- The behavior of a system, which gives from every state the tree of the shapes that the system
gives from the state on, with a branch for every position.

{name}`PFunctor.M.corec` -/
def behavior (system : System P Q) (state : system.V) : PFunctor.M (P.comp Q) :=
  PFunctor.M.corec (fun current ↦ PFunctor.comp.mk P Q (system.step current)) state

/-- The final system, whose states are the behaviors and whose step opens a behavior.

{name}`PFunctor.M.dest` -/
def final (P Q : PFunctor.{u, u}) : System P Q where
  V := PFunctor.M (P.comp Q)
  str := TypeCat.ofHom fun behavior ↦ PFunctor.comp.get P Q (PFunctor.M.dest behavior)

/-- The system that shows a shape of another functor in place of every shape that a system shows,
and takes the positions of the other shape as positions of the shape, upon the state space of the
system.

{name}`CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans` -/
def mapInterface (system : System P Q m) (shape : P.A → P'.A)
    (position : (a : P.A) → P'.B (shape a) → P.B a) : System P' Q m where
  V := system.V
  str := TypeCat.ofHom fun state ↦
    let step : P (m (Q system.V)) := system.step state
    (.mk (shape step.fst) fun given ↦ step.snd (position step.fst given) : P' (m (Q system.V)))

/-- The system that gives a shape of another functor in place of every shape that a system gives
after its effect, and the next states at the positions of the shape that the positions of the other
shape name, upon the state space of the system.

{name}`CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans` -/
def mapResult (system : System P Q m) (shape : Q.A → Q'.A)
    (position : (a : Q.A) → Q'.B (shape a) → Q.B a) : System P Q' m where
  V := system.V
  str := TypeCat.ofHom fun state ↦
    let step : P (m (Q system.V)) := system.step state
    (.mk step.fst fun given ↦
      (fun (result : Q system.V) ↦
        (.mk (shape result.fst) fun next ↦ result.snd (position result.fst next) :
          Q' system.V)) <$> step.snd given : P (m (Q' system.V)))

/-- The step of the system of a step is the step. -/
theorem step_ofStep {State : Type u} (step : (state : State) → P (m (Q State))) :
    (ofStep step).step = step :=
  rfl

/-- The system of the step of a system is the system. -/
theorem ofStep_step (system : System P Q m) : ofStep system.step = system :=
  rfl

/-- The behavior of a system at a state opens with the step of the system from the state, with the
behavior of every next state in its place.

{name}`PFunctor.M.dest_corec` -/
theorem get_dest_behavior (system : System P Q) (state : system.V) :
    PFunctor.comp.get P Q (PFunctor.M.dest (system.behavior state)) =
      P.map (Q.map system.behavior) (system.step state) := by
  unfold behavior
  rw [PFunctor.M.dest_corec]
  rfl

/-- Two states of two systems with the same behavior give the same step up to the behaviors of the
next states. -/
theorem map_step_eq_of_behavior_eq {first second : System P Q} {firstState : first.V}
    {secondState : second.V} (h : first.behavior firstState = second.behavior secondState) :
    P.map (Q.map first.behavior) (first.step firstState) =
      P.map (Q.map second.behavior) (second.step secondState) :=
  (get_dest_behavior first firstState).symm.trans
    ((congrArg (fun behavior ↦ PFunctor.comp.get P Q (PFunctor.M.dest behavior)) h).trans
      (get_dest_behavior second secondState))

/-- Every map from the states of a system that opens as the step of the system is its behavior.

{name}`PFunctor.M.corec_unique` -/
theorem eq_behavior (system : System P Q) (f : system.V → PFunctor.M (P.comp Q))
    (h : ∀ state, PFunctor.comp.get P Q (PFunctor.M.dest (f state)) =
      P.map (Q.map f) (system.step state)) :
    f = system.behavior :=
  PFunctor.M.corec_unique _ f fun state ↦ congrArg (PFunctor.comp.mk P Q) (h state)

/-- A homomorphism of systems keeps the behavior of every state.

{name}`CategoryTheory.Endofunctor.Coalgebra.Hom` -/
theorem behavior_hom {first second : System P Q} (f : first ⟶ second) (state : first.V) :
    second.behavior (f.f state) = first.behavior state := by
  refine congrFun (eq_behavior first (fun current ↦ second.behavior (f.f current))
    fun current ↦ ?_) state
  rw [get_dest_behavior]
  exact congrArg (P.map (Q.map second.behavior))
    (ConcreteCategory.congr_hom f.h current).symm

/-- Every system has exactly one homomorphism into the final system, its behavior.

{name}`CategoryTheory.Limits.IsTerminal` -/
noncomputable def isTerminalFinal (P Q : PFunctor.{u, u}) : Limits.IsTerminal (final P Q) :=
  .ofUniqueHom
    (fun system ↦
      { f := TypeCat.ofHom system.behavior
        h := ConcreteCategory.hom_ext _ _ fun state ↦ (get_dest_behavior system state).symm })
    fun system f ↦ Endofunctor.Coalgebra.Hom.ext <| ConcreteCategory.hom_ext _ _ fun state ↦
      congrFun (eq_behavior system (fun current ↦ f.f current) fun current ↦
        (ConcreteCategory.congr_hom f.h current).symm) state

/-- Two states of two systems behave alike where a relation holds between them that every step
keeps: the two steps give the same shapes, and the relation holds between their next states.

{name}`PFunctor.M.bisim` -/
theorem behavior_eq_of_bisim {first second : System P Q} (R : first.V → second.V → Prop)
    (h : ∀ firstState secondState, R firstState secondState →
      ∃ (a : P.A) (b : P.B a → Q.A) (f : (p : P.B a) → Q.B (b p) → first.V)
        (f' : (p : P.B a) → Q.B (b p) → second.V),
        first.step firstState = .mk a (fun p ↦ .mk (b p) (f p)) ∧
        second.step secondState = .mk a (fun p ↦ .mk (b p) (f' p)) ∧ ∀ p q, R (f p q) (f' p q))
    {firstState : first.V} {secondState : second.V} (hR : R firstState secondState) :
    first.behavior firstState = second.behavior secondState := by
  refine PFunctor.M.bisim (fun x y ↦ ∃ s t, R s t ∧ x = first.behavior s ∧ y = second.behavior t)
    ?_ _ _ ⟨_, _, hR, rfl, rfl⟩
  rintro _ _ ⟨s, t, hst, rfl, rfl⟩
  obtain ⟨a, b, f, f', hs, ht, hnext⟩ := h s t hst
  refine ⟨⟨a, b⟩, fun i ↦ first.behavior (f i.1 i.2), fun i ↦ second.behavior (f' i.1 i.2), ?_, ?_,
    fun i ↦ ⟨_, _, hnext i.1 i.2, rfl, rfl⟩⟩
  · exact congrArg (PFunctor.comp.mk P Q) ((get_dest_behavior first s).trans (congrArg _ hs))
  · exact congrArg (PFunctor.comp.mk P Q) ((get_dest_behavior second t).trans (congrArg _ ht))

/-- The system of a map of the first functor is the image of the system under the functor of
coalgebras of the natural transformation that the map gives.

{name}`CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans` -/
theorem mapInterface_eq_functorOfNatTrans_obj (system : System P Q m) (shape : P.A → P'.A)
    (position : (a : P.A) → P'.B (shape a) → P.B a) :
    system.mapInterface shape position = (Endofunctor.Coalgebra.functorOfNatTrans
      (Functor.whiskerLeft (ofTypeFunctor Q.Obj ⋙ ofTypeFunctor m)
        { app := fun X ↦ TypeCat.ofHom fun (x : P X) ↦
            (.mk (shape x.fst) fun given ↦ x.snd (position x.fst given) : P' X)
          naturality := fun _ _ _ ↦ rfl })).obj system :=
  rfl

/-- The system of a map of the second functor is the image of the system under the functor of
coalgebras of the natural transformation that the map gives.

{name}`CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans` -/
theorem mapResult_eq_functorOfNatTrans_obj (system : System P Q m) (shape : Q.A → Q'.A)
    (position : (a : Q.A) → Q'.B (shape a) → Q.B a) :
    system.mapResult shape position = (Endofunctor.Coalgebra.functorOfNatTrans
      (Functor.whiskerRight (Functor.whiskerRight
        { app := fun X ↦ TypeCat.ofHom fun (x : Q X) ↦
            (.mk (shape x.fst) fun next ↦ x.snd (position x.fst next) : Q' X)
          naturality := fun _ _ _ ↦ rfl } (ofTypeFunctor m)) (ofTypeFunctor P.Obj))).obj system :=
  rfl

end System

end Falkara.Simulation
