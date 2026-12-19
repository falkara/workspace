/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.CategoryTheory.Functor.Basic

/-!
# Functor

The module defines the item Functor of the catalog.
-/

public section

namespace Catalog.Category

/-- A functor, which maps objects and morphisms and preserves identity morphisms and composition.

{name}`CategoryTheory.Functor` -/
abbrev Functor := @CategoryTheory.Functor

end Catalog.Category
