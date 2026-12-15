/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Lean.Reify.Declaration.Basic
public import Translator.Lean.Reify.Kind

import Translator.Lean.Reify.Kind.Type.Alias
import Translator.Lean.Reify.Kind.Type.Bundled
import Translator.Lean.Reify.Kind.Type.CurriedFunctor
import Translator.Lean.Reify.Kind.Type.DataStructure
import Translator.Lean.Reify.Kind.Type.Functor
import Translator.Lean.Reify.Kind.Type.FunctorClass
import Translator.Lean.Reify.Kind.Type.Refinement
import Translator.Lean.Reify.Kind.Type.Structure
import Translator.Lean.Reify.Kind.Type.TypeConstructor

/-!
# Type

The module defines the reading of a type of the theory into the declarations of the core: the
reading hands the type to the reading of its subkind, which a module of its own defines.
-/

public section

namespace Translator.Lean

/-- Gives the declarations of the core that a type takes, given its subkind and the evidence of the
subkind. -/
def readType (subject : Subject) :
    (subkind : TypeKind) → subkind.Evidence → Lean.MetaM (List (Core.Declaration Tree Tree))
  | .dataStructure, _ => readDataStructure subject
  | .structure, _ => readStructure subject
  | .refinement, evidence => readRefinement subject evidence
  | .bundled, evidence => readBundled subject evidence
  | .alias, _ => readAlias subject
  | .functor, _ => readFunctor subject
  | .curriedFunctor, _ => readCurriedFunctor subject
  | .functorClass, _ => readFunctorClass subject
  | .typeConstructor, _ => readTypeConstructor subject

end Translator.Lean
