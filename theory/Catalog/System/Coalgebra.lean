/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.CategoryTheory.Endofunctor.Algebra

/-!
# Coalgebra

The module defines the item Coalgebra of the catalog with its members, every definition that Mathlib
gives of the coalgebras of an endofunctor, their homomorphisms, and the functors between their
categories.
-/

public section

namespace Catalog.System

/-- A system that gives from every state its next step, in the shape that its endofunctor sets.

{name}`CategoryTheory.Endofunctor.Coalgebra` -/
abbrev Coalgebra := @CategoryTheory.Endofunctor.Coalgebra

/-- A homomorphism of two systems, which maps the states of the first system to states of the second
system and keeps every step.

{name}`CategoryTheory.Endofunctor.Coalgebra.Hom` -/
abbrev Coalgebra.Hom := @CategoryTheory.Endofunctor.Coalgebra.Hom

/-- The identity homomorphism of a system, which maps every state to itself.

{name}`CategoryTheory.Endofunctor.Coalgebra.Hom.id` -/
abbrev Coalgebra.Hom.id := @CategoryTheory.Endofunctor.Coalgebra.Hom.id

/-- A composite of two homomorphisms of systems, which applies the first homomorphism and then the
second homomorphism.

{name}`CategoryTheory.Endofunctor.Coalgebra.Hom.comp` -/
abbrev Coalgebra.Hom.comp := @CategoryTheory.Endofunctor.Coalgebra.Hom.comp

/-- Builds an isomorphism of two systems from an isomorphism of their states that keeps every step.

{name}`CategoryTheory.Endofunctor.Coalgebra.isoMk` -/
abbrev Coalgebra.isoMk := @CategoryTheory.Endofunctor.Coalgebra.isoMk

/-- The forgetful functor, which gives of every system its states alone.

{name}`CategoryTheory.Endofunctor.Coalgebra.forget` -/
abbrev Coalgebra.forget := @CategoryTheory.Endofunctor.Coalgebra.forget

/-- The functor from the systems of one endofunctor to the systems of another endofunctor that a
natural transformation gives, which transforms every step.

{name}`CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans` -/
abbrev Coalgebra.functorOfNatTrans :=
  @CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans

/-- The isomorphism of the functor that the identity transformation gives and the identity functor
of the systems.

{name}`CategoryTheory.Endofunctor.Coalgebra.functorOfNatTransId` -/
abbrev Coalgebra.functorOfNatTransId :=
  @CategoryTheory.Endofunctor.Coalgebra.functorOfNatTransId

/-- The isomorphism of the functor that a composite of two natural transformations gives and the
composite of the functors that the two give.

{name}`CategoryTheory.Endofunctor.Coalgebra.functorOfNatTransComp` -/
abbrev Coalgebra.functorOfNatTransComp :=
  @CategoryTheory.Endofunctor.Coalgebra.functorOfNatTransComp

/-- The isomorphism of the functors that two equal natural transformations give.

{name}`CategoryTheory.Endofunctor.Coalgebra.functorOfNatTransEq` -/
abbrev Coalgebra.functorOfNatTransEq :=
  @CategoryTheory.Endofunctor.Coalgebra.functorOfNatTransEq

/-- The equivalence of the systems of two endofunctors that a natural isomorphism of the
endofunctors gives.

{name}`CategoryTheory.Endofunctor.Coalgebra.equivOfNatIso` -/
abbrev Coalgebra.equivOfNatIso := @CategoryTheory.Endofunctor.Coalgebra.equivOfNatIso

/-- The inverse of the step of a terminal system, which gives from every step the state that takes
it.

{name}`CategoryTheory.Endofunctor.Coalgebra.Terminal.strInv` -/
abbrev Coalgebra.Terminal.strInv := @CategoryTheory.Endofunctor.Coalgebra.Terminal.strInv

end Catalog.System
