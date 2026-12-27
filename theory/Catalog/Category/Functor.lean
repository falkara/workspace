/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.CategoryTheory.Functor.Const

/-!
# Functor

The module defines the item Functor of the catalog with its members, the identity functor, the
composite of two functors, and the constant functors.
-/

public section

namespace Catalog.Category

/-- A functor, which maps objects and morphisms and preserves identity morphisms and composition.

{name}`CategoryTheory.Functor` -/
abbrev Functor := @CategoryTheory.Functor

/-- An identity functor, which maps every type to itself.

{name}`CategoryTheory.Functor.id` -/
abbrev Functor.id := @CategoryTheory.Functor.id

/-- A composite of two endofunctors, which applies the first endofunctor and then the second
endofunctor.

{name}`CategoryTheory.Functor.comp` -/
abbrev Functor.comp := @CategoryTheory.Functor.comp

/-- A constant functor, which maps every type to the constant.

{name}`CategoryTheory.Functor.const` -/
abbrev Functor.const := @CategoryTheory.Functor.const

end Catalog.Category
