/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Source.Lean.Reify.Declaration.Basic
public import Translator.Source.Lean.Reify.Kind

/-!
# Refinement

The module defines the reading of a refinement of the theory into a declaration of the core: the
tree of the type that it refines and its condition, with the documentation of its schema.
-/

public section

namespace Translator.Source.Lean

/-- Gives the declarations of the core that a refinement takes, given the evidence of it. -/
def readRefinement (subject : Subject) (evidence : RefinementEvidence) :
    Lean.MetaM (List (Core.Declaration Tree Tree)) :=
  subject.withParameters fun _ _ _ _ ↦ do
    return [.refinement subject.name (← subject.comment)
      (← reify subject.context (fuelOf evidence.base) evidence.base) evidence.condition]

end Translator.Source.Lean
