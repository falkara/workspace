/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Falkara.Proportion.Scaling

import Translator.Source.Lean.Rule.Command

/-!
# Scaling

The module gives every function of {module}`Falkara.Proportion.Scaling` that the library exports
its vectors: closed declarations that apply the function to values, whose value the kernel of Lean
computes, against which a target checks the function that it writes from the definition.

## Implementation Notes

A vector holds one application, as a target that writes numbers and booleans alone writes no list.

The vectors of the interpolation take the factors of the length and of the width of a finger at the
five points of a slider, 0, 1/3, 1/2, 2/3, and 1. Those of the length take a position within each
of the four segments and a position beyond each end as well. The vector of a point takes the segment
below the point, save that of the first point.
-/

@[expose] public section

namespace Translation.Vectors.Proportion.Scaling

/-- The transfer of a size of a study to an accepted size of 17.5. -/
def transfer : ℚ :=
  Falkara.Proportion.transfer (35 / 2) (6509 / 400) (12887 / 400)

/-- The transfer of the reference of a study, which gives the accepted size. -/
def transferOfReference : ℚ :=
  Falkara.Proportion.transfer (35 / 2) (6509 / 400) (6509 / 400)

/-- The transfer from a study whose reference is 0, which gives 0. -/
def transferFromZero : ℚ :=
  Falkara.Proportion.transfer (35 / 2) 0 (12887 / 400)

/-- The factor of the length at the first point of the slider, 0. -/
def lengthFactorAtFirst : ℚ :=
  Falkara.Proportion.interpolate 0 (8391 / 10000) (1 / 3) (954 / 1000) 0

/-- The factor of the length at the second point of the slider, 1/3. -/
def lengthFactorAtSecond : ℚ :=
  Falkara.Proportion.interpolate 0 (8391 / 10000) (1 / 3) (954 / 1000) (1 / 3)

/-- The factor of the length at the third point of the slider, 1/2. -/
def lengthFactorAtThird : ℚ :=
  Falkara.Proportion.interpolate (1 / 3) (954 / 1000) (1 / 2) 1 (1 / 2)

/-- The factor of the length at the fourth point of the slider, 2/3. -/
def lengthFactorAtFourth : ℚ :=
  Falkara.Proportion.interpolate (1 / 2) 1 (2 / 3) (1046 / 1000) (2 / 3)

/-- The factor of the length at the fifth point of the slider, 1. -/
def lengthFactorAtFifth : ℚ :=
  Falkara.Proportion.interpolate (2 / 3) (1046 / 1000) 1 (1162 / 1000) 1

/-- The factor of the width at the first point of the slider, 0. -/
def widthFactorAtFirst : ℚ :=
  Falkara.Proportion.interpolate 0 (8405 / 10000) (1 / 3) (942 / 1000) 0

/-- The factor of the width at the second point of the slider, 1/3. -/
def widthFactorAtSecond : ℚ :=
  Falkara.Proportion.interpolate 0 (8405 / 10000) (1 / 3) (942 / 1000) (1 / 3)

/-- The factor of the width at the third point of the slider, 1/2. -/
def widthFactorAtThird : ℚ :=
  Falkara.Proportion.interpolate (1 / 3) (942 / 1000) (1 / 2) 1 (1 / 2)

/-- The factor of the width at the fourth point of the slider, 2/3. -/
def widthFactorAtFourth : ℚ :=
  Falkara.Proportion.interpolate (1 / 2) 1 (2 / 3) (1058 / 1000) (2 / 3)

/-- The factor of the width at the fifth point of the slider, 1. -/
def widthFactorAtFifth : ℚ :=
  Falkara.Proportion.interpolate (2 / 3) (1058 / 1000) 1 (11722 / 10000) 1

/-- The factor of the length at 1/6, within the first segment of the slider. -/
def lengthFactorWithinFirst : ℚ :=
  Falkara.Proportion.interpolate 0 (8391 / 10000) (1 / 3) (954 / 1000) (1 / 6)

/-- The factor of the length at 2/5, within the second segment of the slider. -/
def lengthFactorWithinSecond : ℚ :=
  Falkara.Proportion.interpolate (1 / 3) (954 / 1000) (1 / 2) 1 (2 / 5)

/-- The factor of the length at 3/5, within the third segment of the slider. -/
def lengthFactorWithinThird : ℚ :=
  Falkara.Proportion.interpolate (1 / 2) 1 (2 / 3) (1046 / 1000) (3 / 5)

/-- The factor of the length at 3/4, within the fourth segment of the slider. -/
def lengthFactorWithinFourth : ℚ :=
  Falkara.Proportion.interpolate (2 / 3) (1046 / 1000) 1 (1162 / 1000) (3 / 4)

/-- The factor of the length below the slider, which stays that of the first point. -/
def lengthFactorBelowSlider : ℚ :=
  Falkara.Proportion.interpolate 0 (8391 / 10000) (1 / 3) (954 / 1000) (-1)

/-- The factor of the length above the slider, which stays that of the fifth point. -/
def lengthFactorAboveSlider : ℚ :=
  Falkara.Proportion.interpolate (2 / 3) (1046 / 1000) 1 (1162 / 1000) 2

/-- The value between two points at one position, which is the lower value. -/
def interpolateAtOnePosition : ℚ :=
  Falkara.Proportion.interpolate (1 / 2) (954 / 1000) (1 / 2) 1 (2 / 3)

end Translation.Vectors.Proportion.Scaling

translation_vector Falkara.Proportion.transfer Translation.Vectors.Proportion.Scaling.transfer
translation_vector Falkara.Proportion.transfer
  Translation.Vectors.Proportion.Scaling.transferOfReference
translation_vector Falkara.Proportion.transfer
  Translation.Vectors.Proportion.Scaling.transferFromZero
translation_vector Falkara.Proportion.interpolate
  Translation.Vectors.Proportion.Scaling.lengthFactorAtFirst
translation_vector Falkara.Proportion.interpolate
  Translation.Vectors.Proportion.Scaling.lengthFactorAtSecond
translation_vector Falkara.Proportion.interpolate
  Translation.Vectors.Proportion.Scaling.lengthFactorAtThird
translation_vector Falkara.Proportion.interpolate
  Translation.Vectors.Proportion.Scaling.lengthFactorAtFourth
translation_vector Falkara.Proportion.interpolate
  Translation.Vectors.Proportion.Scaling.lengthFactorAtFifth
translation_vector Falkara.Proportion.interpolate
  Translation.Vectors.Proportion.Scaling.widthFactorAtFirst
translation_vector Falkara.Proportion.interpolate
  Translation.Vectors.Proportion.Scaling.widthFactorAtSecond
translation_vector Falkara.Proportion.interpolate
  Translation.Vectors.Proportion.Scaling.widthFactorAtThird
translation_vector Falkara.Proportion.interpolate
  Translation.Vectors.Proportion.Scaling.widthFactorAtFourth
translation_vector Falkara.Proportion.interpolate
  Translation.Vectors.Proportion.Scaling.widthFactorAtFifth
translation_vector Falkara.Proportion.interpolate
  Translation.Vectors.Proportion.Scaling.lengthFactorWithinFirst
translation_vector Falkara.Proportion.interpolate
  Translation.Vectors.Proportion.Scaling.lengthFactorWithinSecond
translation_vector Falkara.Proportion.interpolate
  Translation.Vectors.Proportion.Scaling.lengthFactorWithinThird
translation_vector Falkara.Proportion.interpolate
  Translation.Vectors.Proportion.Scaling.lengthFactorWithinFourth
translation_vector Falkara.Proportion.interpolate
  Translation.Vectors.Proportion.Scaling.lengthFactorBelowSlider
translation_vector Falkara.Proportion.interpolate
  Translation.Vectors.Proportion.Scaling.lengthFactorAboveSlider
translation_vector Falkara.Proportion.interpolate
  Translation.Vectors.Proportion.Scaling.interpolateAtOnePosition
