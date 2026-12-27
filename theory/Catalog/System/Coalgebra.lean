/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.CategoryTheory.Endofunctor.Algebra

/-!
# Coalgebra

The module defines the item Coalgebra of the catalog.
-/

public section

namespace Catalog.System

/-- A system that gives from every state its next step, in the shape that its endofunctor sets.

{name}`CategoryTheory.Endofunctor.Coalgebra` -/
abbrev Coalgebra := @CategoryTheory.Endofunctor.Coalgebra

end Catalog.System
