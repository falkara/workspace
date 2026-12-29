/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Falkara.Proportion.Tolerance

import Translator.Source.Lean.Rule.Command

/-!
# Tolerance

The module gives every function of {module}`Falkara.Proportion.Tolerance` that the library exports
its vectors: closed declarations that apply the function to values, whose value the kernel of Lean
computes, against which a target checks the function that it writes from the definition.

## Implementation Notes

A vector holds one application, as a target that writes numbers and booleans alone writes no list.

The vectors take a value at each bound and a value beyond each, so a target that excludes a bound
or leaves out a comparison fails one of them.
-/

@[expose] public section

namespace Translation.Vectors.Proportion.Tolerance

/-- Whether a value at the lower bound is within the bounds. -/
def isWithinAtLower : Bool :=
  Falkara.Proportion.isWithin (77 / 5) (77 / 5) (199 / 10)

/-- Whether a value at the upper bound is within the bounds. -/
def isWithinAtUpper : Bool :=
  Falkara.Proportion.isWithin (199 / 10) (77 / 5) (199 / 10)

/-- Whether a value below the lower bound is within the bounds. -/
def isWithinBelowLower : Bool :=
  Falkara.Proportion.isWithin 15 (77 / 5) (199 / 10)

/-- Whether a value above the upper bound is within the bounds. -/
def isWithinAboveUpper : Bool :=
  Falkara.Proportion.isWithin 20 (77 / 5) (199 / 10)

/-- Whether a value below a target by the tolerance is within the tolerance. -/
def isWithinToleranceAtLower : Bool :=
  Falkara.Proportion.isWithinTolerance (87 / 5) (35 / 2) (1 / 10)

/-- Whether a value above a target by the tolerance is within the tolerance. -/
def isWithinToleranceAtUpper : Bool :=
  Falkara.Proportion.isWithinTolerance (88 / 5) (35 / 2) (1 / 10)

/-- Whether a value below a target by more than the tolerance is within the tolerance. -/
def isWithinToleranceBelowLower : Bool :=
  Falkara.Proportion.isWithinTolerance (173 / 10) (35 / 2) (1 / 10)

/-- Whether a value above a target by more than the tolerance is within the tolerance. -/
def isWithinToleranceAboveUpper : Bool :=
  Falkara.Proportion.isWithinTolerance (177 / 10) (35 / 2) (1 / 10)

/-- Whether a target is within a negative tolerance of itself. -/
def isWithinNegativeTolerance : Bool :=
  Falkara.Proportion.isWithinTolerance (35 / 2) (35 / 2) (-1 / 10)

end Translation.Vectors.Proportion.Tolerance

translation_vector Falkara.Proportion.isWithin
  Translation.Vectors.Proportion.Tolerance.isWithinAtLower
translation_vector Falkara.Proportion.isWithin
  Translation.Vectors.Proportion.Tolerance.isWithinAtUpper
translation_vector Falkara.Proportion.isWithin
  Translation.Vectors.Proportion.Tolerance.isWithinBelowLower
translation_vector Falkara.Proportion.isWithin
  Translation.Vectors.Proportion.Tolerance.isWithinAboveUpper
translation_vector Falkara.Proportion.isWithinTolerance
  Translation.Vectors.Proportion.Tolerance.isWithinToleranceAtLower
translation_vector Falkara.Proportion.isWithinTolerance
  Translation.Vectors.Proportion.Tolerance.isWithinToleranceAtUpper
translation_vector Falkara.Proportion.isWithinTolerance
  Translation.Vectors.Proportion.Tolerance.isWithinToleranceBelowLower
translation_vector Falkara.Proportion.isWithinTolerance
  Translation.Vectors.Proportion.Tolerance.isWithinToleranceAboveUpper
translation_vector Falkara.Proportion.isWithinTolerance
  Translation.Vectors.Proportion.Tolerance.isWithinNegativeTolerance
