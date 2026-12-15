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

/-- A functor, with its action on objects as its type parameter and its action on morphisms.

{name}`CategoryTheory.Functor` -/
abbrev Functor := @CategoryTheory.Functor

end Catalog.Category
