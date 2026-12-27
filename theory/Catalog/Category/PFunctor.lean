/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Data.PFunctor.Univariate.Basic

/-!
# Polynomial Functor

The module defines the item PFunctor of the catalog with its members, every definition that Mathlib
gives of the polynomial functors, their objects, the locations in the objects, and their composites.
The trees of a polynomial functor are items of their own, the finite trees the item W and the trees
of any depth the item M.
-/

public section

namespace Catalog.Category

-- The shapes and the types over them lie in two universes of their own, as Mathlib states them.
set_option linter.checkUnivs false in
/-- A polynomial functor, which is given by a type of shapes and a family of types over the shapes.

{name}`PFunctor` -/
abbrev PFunctor := @_root_.PFunctor

/-- An object of a polynomial functor at a type, a shape with a value of the type at every index of
the shape.

{name}`PFunctor.Obj` -/
abbrev PFunctor.Obj := @_root_.PFunctor.Obj

/-- Builds an object of a polynomial functor from a shape and a value at every index of the shape.

{name}`PFunctor.Obj.mk` -/
abbrev PFunctor.Obj.mk := @_root_.PFunctor.Obj.mk

/-- Gives a result for every object of a polynomial functor from a result for every shape with its
values.

{name}`PFunctor.Obj.rec` -/
abbrev PFunctor.Obj.rec := @_root_.PFunctor.Obj.rec

/-- Gives the shape of an object of a polynomial functor.

{name}`PFunctor.Obj.fst` -/
abbrev PFunctor.Obj.fst := @_root_.PFunctor.Obj.fst

/-- Gives the value of an object of a polynomial functor at an index of its shape.

{name}`PFunctor.Obj.snd` -/
abbrev PFunctor.Obj.snd := @_root_.PFunctor.Obj.snd

/-- Gives the value of an object of a polynomial functor at a location, or a default value where the
location lies in another shape.

{name}`PFunctor.Obj.iget` -/
abbrev PFunctor.Obj.iget := @_root_.PFunctor.Obj.iget

/-- Applies a function to every value of an object of a polynomial functor and keeps the shape.

{name}`PFunctor.map` -/
abbrev PFunctor.map := @_root_.PFunctor.map

/-- A location in the objects of a polynomial functor, a shape with an index of the shape.

{name}`PFunctor.Idx` -/
abbrev PFunctor.Idx := @_root_.PFunctor.Idx

/-- A composite of two polynomial functors, which applies the second polynomial functor and then the
first polynomial functor.

{name}`PFunctor.comp` -/
abbrev PFunctor.comp := @_root_.PFunctor.comp

/-- Builds an object of a composite of two polynomial functors from an object of the first
polynomial functor whose values are objects of the second polynomial functor.

{name}`PFunctor.comp.mk` -/
abbrev PFunctor.comp.mk := @_root_.PFunctor.comp.mk

/-- Gives the object of the first polynomial functor, whose values are objects of the second
polynomial functor, that an object of their composite holds.

{name}`PFunctor.comp.get` -/
abbrev PFunctor.comp.get := @_root_.PFunctor.comp.get

end Catalog.Category
