/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Data.PFunctor.Univariate.Basic

/-!
# W-Type

The module defines the item W of the catalog with its members, every definition that Mathlib gives
of the finite trees of a polynomial functor.
-/

public section

namespace Catalog.Category

/-- A finite tree of a polynomial functor, a shape with a finite tree at every index of the shape.

{name}`PFunctor.W` -/
abbrev W := @PFunctor.W

/-- Gives the shape at the root of a finite tree.

{name}`PFunctor.W.head` -/
abbrev W.head := @PFunctor.W.head

/-- Gives the subtree of a finite tree at an index of the shape at its root.

{name}`PFunctor.W.children` -/
abbrev W.children := @PFunctor.W.children

/-- Gives the shape at the root of a finite tree together with its subtrees.

{name}`PFunctor.W.dest` -/
abbrev W.dest := @PFunctor.W.dest

/-- Builds a finite tree from the shape at its root and its subtrees.

{name}`PFunctor.W.mk` -/
abbrev W.mk := @PFunctor.W.mk

end Catalog.Category
