/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Cslib.Foundations.Data.PFunctor.Basic
public import Falkara.Mathlib.Mathlib.CategoryTheory.Types.Basic
public import Falkara.Simulation.Resumption
public import Mathlib.CategoryTheory.Limits.Types.Products
public import Mathlib.CategoryTheory.Yoneda

import Falkara.Linter

/-!
# Polynomial Functor

The module defines the polynomial functors that give the functors of the coalgebras of the library,
each by the equivalence of its values with those of the functor of the coalgebra and by the natural
isomorphism that the equivalence gives.
-/

@[expose] public section

namespace Falkara.Simulation.PolynomialFunctor

open CategoryTheory

universe u

/-- The values of a type are the values of the identity polynomial functor at the type.

{name}`PFunctor.y` -/
def identityEquiv (X : Type u) : X ≃ PFunctor.y.{u, u} X where
  toFun value := .mk PUnit.unit fun _ ↦ value
  invFun value := value.snd PUnit.unit
  left_inv _ := rfl
  right_inv _ := rfl

/-- The pairs of an output and a value are the values of the linear polynomial functor.

{name}`PFunctor.linear` -/
def linearEquiv (Output X : Type u) : Output × X ≃ PFunctor.linear.{u, u} Output X where
  toFun pair := .mk pair.1 fun _ ↦ pair.2
  invFun value := (value.fst, value.snd PUnit.unit)
  left_inv _ := rfl
  right_inv _ := rfl

/-- The pairs of an output and a value, or nothing, are the values of the sum of the constant
polynomial functor of one shape and the linear polynomial functor.

{name}`PFunctor.linear` -/
def optionEquiv (Output X : Type u) :
    Option (Output × X) ≃ (PFunctor.C.{u, u} PUnit + PFunctor.linear.{u, u} Output) X where
  toFun
    | none => .mk (.inl PUnit.unit) PEmpty.elim
    | some pair => .mk (.inr pair.1) fun _ ↦ pair.2
  invFun
    | ⟨.inl _, _⟩ => none
    | ⟨.inr output, value⟩ => some (output, value PUnit.unit)
  left_inv value := by rcases value with _ | _ <;> rfl
  right_inv value := by
    rcases value with ⟨_ | _, value⟩
    · exact congrArg (Sigma.mk _) (funext fun position ↦ position.elim)
    · rfl

/-- The results and the pairs of an output and a value are the values of the polynomial functor of
a resumption.

{name}`PFunctor.Obj` -/
def resumptionEquiv (Output Done X : Type u) :
    Done ⊕ (Output × X) ≃ resumptionFunctor Output Done X where
  toFun
    | .inl result => .mk (.inl result) PEmpty.elim
    | .inr pair => .mk (.inr pair.1) fun _ ↦ pair.2
  invFun
    | ⟨.inl result, _⟩ => .inl result
    | ⟨.inr output, value⟩ => .inr (output, value PUnit.unit)
  left_inv value := by rcases value with _ | _ <;> rfl
  right_inv value := by
    rcases value with ⟨_ | _, value⟩
    · exact congrArg (Sigma.mk _) (funext fun position ↦ position.elim)
    · rfl

/-- The functions from a type of inputs are the values of the polynomial functor that the type
represents.

{name}`PFunctor.purePower` -/
def purePowerEquiv (Input X : Type u) : (Input ⟶ X) ≃ PFunctor.purePower.{u, u} Input X where
  toFun f := .mk PUnit.unit fun input ↦ f input
  invFun value := TypeCat.ofHom value.snd
  left_inv _ := rfl
  right_inv _ := rfl

/-- The pairs of an output and a function from a type of inputs are the values of the monomial of
the two types.

{name}`PFunctor.monomial` -/
def monomialEquiv (Output Input X : Type u) :
    Output × (Input ⟶ X) ≃ PFunctor.monomial.{u, u} Output Input X where
  toFun pair := .mk pair.1 fun input ↦ pair.2 input
  invFun value := (value.fst, TypeCat.ofHom value.snd)
  left_inv _ := rfl
  right_inv _ := rfl

/-- The identity functor is the functor of the identity polynomial functor.

{name}`PFunctor.y` -/
noncomputable def identityIso : 𝟭 (Type u) ≅ ofTypeFunctor PFunctor.y.{u, u}.Obj :=
  NatIso.ofComponents (fun X ↦ (identityEquiv X).toIso) fun _ ↦ rfl

/-- The functor of the products with a type of outputs is the functor of the linear polynomial
functor.

{name}`PFunctor.linear` -/
noncomputable def linearIso (Output : Type u) :
    Limits.Types.binaryProductFunctor.obj Output ≅
      ofTypeFunctor (PFunctor.linear.{u, u} Output).Obj :=
  NatIso.ofComponents (fun X ↦ (linearEquiv Output X).toIso) fun _ ↦ rfl

/-- The functor of the optional products with a type of outputs is the functor of the sum of the
constant polynomial functor of one shape and the linear polynomial functor.

{name}`PFunctor.linear` -/
noncomputable def optionIso (Output : Type u) :
    Limits.Types.binaryProductFunctor.obj Output ⋙ ofTypeFunctor Option ≅
      ofTypeFunctor (PFunctor.C.{u, u} PUnit + PFunctor.linear.{u, u} Output).Obj :=
  NatIso.ofComponents (fun X ↦ (optionEquiv Output X).toIso) fun _ ↦
    ConcreteCategory.hom_ext _ _ fun (value : Option (Output × _)) ↦ by
      rcases value with _ | _
      · exact congrArg (Sigma.mk _) (funext fun position ↦ position.elim)
      · rfl

/-- The functor of the coproducts of a type of results and the products with a type of outputs is
the functor of the polynomial functor of a resumption.

{name}`PFunctor.Obj` -/
noncomputable def resumptionIso (Output Done : Type u) :
    Limits.Types.binaryProductFunctor.obj Output ⋙ binaryCoproductFunctor Done ≅
      ofTypeFunctor (resumptionFunctor Output Done).Obj :=
  NatIso.ofComponents (fun X ↦ (resumptionEquiv Output Done X).toIso) fun _ ↦
    ConcreteCategory.hom_ext _ _ fun (value : Done ⊕ (Output × _)) ↦ by
      rcases value with _ | _
      · exact congrArg (Sigma.mk _) (funext fun position ↦ position.elim)
      · rfl

/-- The functor of the functions from a type of inputs is the functor of the polynomial functor that
the type represents.

{name}`PFunctor.purePower` -/
noncomputable def purePowerIso (Input : Type u) :
    coyoneda.obj (Opposite.op Input) ≅ ofTypeFunctor (PFunctor.purePower.{u, u} Input).Obj :=
  NatIso.ofComponents (fun X ↦ (purePowerEquiv Input X).toIso) fun _ ↦ rfl

/-- The functor of the products of a type of outputs and the functions from a type of inputs is the
functor of the monomial of the two types.

{name}`PFunctor.monomial` -/
noncomputable def monomialIso (Output Input : Type u) :
    coyoneda.obj (Opposite.op Input) ⋙ Limits.Types.binaryProductFunctor.obj Output ≅
      ofTypeFunctor (PFunctor.monomial.{u, u} Output Input).Obj :=
  NatIso.ofComponents (fun X ↦ (monomialEquiv Output Input X).toIso) fun _ ↦ rfl

/-- Mapping the value of an optional pair as a value of the polynomial functor maps the value of the
pair. -/
theorem optionEquiv_symm_map {Output X Y : Type u} (f : X → Y) (value : Option (Output × X)) :
    (optionEquiv Output Y).symm (PFunctor.map _ f (optionEquiv Output X value)) =
      value.map fun pair ↦ (pair.1, f pair.2) := by
  rcases value with _ | _ <;> rfl

/-- Mapping the value of a result or a pair as a value of the polynomial functor maps the value of
the pair. -/
theorem resumptionEquiv_symm_map {Output Done X Y : Type u} (f : X → Y)
    (value : Done ⊕ (Output × X)) :
    (resumptionEquiv Output Done Y).symm (PFunctor.map _ f (resumptionEquiv Output Done X value)) =
      value.map id fun pair ↦ (pair.1, f pair.2) := by
  rcases value with _ | _ <;> rfl

/-- The resumption that a step unfolds opens, as a value of the polynomial functor, with the step at
the seed, with the resumption unfolded from the next state.

{name}`PFunctor.M.dest_corec` -/
theorem dest_corec {Output Done State : Type u} (step : State → Done ⊕ (Output × State))
    (state : State) :
    PFunctor.M.dest (Resumption.corec step state) =
      PFunctor.map _ (Resumption.corec step) (resumptionEquiv Output Done State (step state)) := by
  unfold Resumption.corec
  rw [PFunctor.M.dest_corec]
  rcases step state with _ | _ <;> rfl

end Falkara.Simulation.PolynomialFunctor
