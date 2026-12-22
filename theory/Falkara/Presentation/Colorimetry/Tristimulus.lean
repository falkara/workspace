/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Falkara.Presentation.Colorimetry.Illuminant
public import Falkara.Presentation.Colorimetry.Observer

import Mathlib.Tactic.Attr.Core
import Mathlib.Tactic.ToAdditive

/-!
# Tristimulus

The module defines the tristimulus values of a color stimulus, those of a color stimulus function
by the observer, and the white, CIE standard illuminant D65 scaled so that its luminance factor
$`Y` is 1.

## Implementation Notes

The tristimulus values are of either sign, as a color equation writes a reference color stimulus
added to the side of the matched stimulus as a negative amount.

The sums rest on the abstract of ISO/CIE 11664-3, as the text of the standard is sold. They take no
factor of normalization.

The sums pair every wavelength with the row of the observer in the same place, which a check of the
observer proves to be the row at that wavelength, as the kernel of Lean walks two lists zipped in
step, while it reaches a row by its index by walking every row before it.

The white follows the sums of ISO/CIE 11664-3 rather than Table 9.1 of CIE 015, which gives D65 as
$`X = 95.04`, $`Y = 100.00`, and $`Z = 108.88` with the chromaticity coordinates $`x = 0.312\,71`
and $`y = 0.329\,03`, while the sums at 1 nm from 360 nm to 830 nm, rounded to the same places, give
$`X = 95.05`, $`Z = 108.88`, $`x = 0.312\,73`, and $`y = 0.329\,02`.

The theorem of the white in lowest terms first rewrites it to the sums over the rows of the
illuminant from 360 nm, as the kernel of Lean otherwise walks the rows anew for every wavelength,
which takes gigabytes of memory.
-/

@[expose] public section

namespace Falkara.Presentation

/-- A triple of the amounts $`X`, $`Y`, and $`Z` that match the color of a color stimulus by the
reference color stimuli $`[X]`, $`[Y]`, and $`[Z]` of the CIE 1931 standard colorimetric system.

[{cite "cie2020ilv"}[17-23-045]](https://cie.co.at/eilvterm/17-23-045) -/
structure Tristimulus where
  /-- The amount of the reference color stimulus $`[X]`.

  [{cite "cie2020ilv"}[17-23-038]](https://cie.co.at/eilvterm/17-23-038) -/
  X : ℚ
  /-- The amount of the reference color stimulus $`[Y]`.

  [{cite "cie2020ilv"}[17-23-038]](https://cie.co.at/eilvterm/17-23-038) -/
  Y : ℚ
  /-- The amount of the reference color stimulus $`[Z]`.

  [{cite "cie2020ilv"}[17-23-038]](https://cie.co.at/eilvterm/17-23-038) -/
  Z : ℚ
  deriving DecidableEq

/-- Gives the tristimulus values of the additive mixture of two color stimuli as the sums of their
amounts, $`X_1 + X_2`, $`Y_1 + Y_2`, and $`Z_1 + Z_2`.

[{cite "cie2020ilv"}[17-23-040]](https://cie.co.at/eilvterm/17-23-040) -/
def Tristimulus.add (first second : Tristimulus) : Tristimulus :=
  ⟨first.X + second.X, first.Y + second.Y, first.Z + second.Z⟩

/-- Gives the tristimulus values of a factor $`c` of units of a color stimulus as the products of
the factor and its amounts, $`cX`, $`cY`, and $`cZ`.

[{cite "cie2020ilv"}[17-23-040]](https://cie.co.at/eilvterm/17-23-040) -/
def Tristimulus.scale (tristimulus : Tristimulus) (factor : ℚ) : Tristimulus :=
  ⟨factor * tristimulus.X, factor * tristimulus.Y, factor * tristimulus.Z⟩

/-- Gives the tristimulus values of a color stimulus function $`\varphi_\lambda(\lambda)` as the
sums over the wavelengths $`\lambda` from 360 nm to 830 nm,
$`X = \sum_{\lambda} \varphi_\lambda(\lambda)\,\bar{x}(\lambda)\,\Delta\lambda`,
$`Y = \sum_{\lambda} \varphi_\lambda(\lambda)\,\bar{y}(\lambda)\,\Delta\lambda`, and
$`Z = \sum_{\lambda} \varphi_\lambda(\lambda)\,\bar{z}(\lambda)\,\Delta\lambda` with
$`\Delta\lambda = 1\,\mathrm{nm}`.

{cite "cie2019tristimulus"}[Abstract] -/
def Tristimulus.ofColorStimulusFunction (colorStimulusFunction : (wavelength : Wavelength) → ℚ) :
    Tristimulus :=
  let pairs := wavelengths.zip observer
  ⟨(pairs.map fun pair ↦ colorStimulusFunction pair.1 * pair.2.xBar).sum,
    (pairs.map fun pair ↦ colorStimulusFunction pair.1 * pair.2.yBar).sum,
    (pairs.map fun pair ↦ colorStimulusFunction pair.1 * pair.2.zBar).sum⟩

/-- The tristimulus values of the white, those of CIE standard illuminant D65 scaled so that their
luminance factor $`Y` is 1,
$`X = \sum_{\lambda} S(\lambda)\,\bar{x}(\lambda) / \sum_{\lambda} S(\lambda)\,\bar{y}(\lambda)`,
$`Y = 1`, and
$`Z = \sum_{\lambda} S(\lambda)\,\bar{z}(\lambda) / \sum_{\lambda} S(\lambda)\,\bar{y}(\lambda)`.

[{cite "cie2020ilv"}[17-23-081]](https://cie.co.at/eilvterm/17-23-081) -/
def Tristimulus.white : Tristimulus :=
  (Tristimulus.ofColorStimulusFunction relativeSpectralPowerAt).scale
    (Tristimulus.ofColorStimulusFunction relativeSpectralPowerAt).Y⁻¹

namespace Tristimulus

/-- The tristimulus values of a color stimulus function are the sums over its values at the
wavelengths, each paired with the row of the observer in the same place.

{cite "cie2019tristimulus"}[Abstract] -/
theorem ofColorStimulusFunction_eq (colorStimulusFunction : (wavelength : Wavelength) → ℚ) :
    Tristimulus.ofColorStimulusFunction colorStimulusFunction =
      ⟨(((wavelengths.map colorStimulusFunction).zip observer).map fun pair ↦
          pair.1 * pair.2.xBar).sum,
        (((wavelengths.map colorStimulusFunction).zip observer).map fun pair ↦
          pair.1 * pair.2.yBar).sum,
        (((wavelengths.map colorStimulusFunction).zip observer).map fun pair ↦
          pair.1 * pair.2.zBar).sum⟩ := by
  simp only [Tristimulus.ofColorStimulusFunction, List.zip_map_left, List.map_map,
    Function.comp_def, Prod.map_fst, Prod.map_snd, id_eq]

/-- The tristimulus values of the white in lowest terms.

[{cite "cie2020ilv"}[17-23-081]](https://cie.co.at/eilvterm/17-23-081) -/
theorem white_eq : Tristimulus.white =
    ⟨71740714395483087745 / 75479154764200873016, 1,
      10272984088266781770 / 9434894345525109127⟩ := by
  rw [Tristimulus.white, ofColorStimulusFunction_eq, map_relativeSpectralPowerAt_wavelengths]
  decide +kernel

/-- The additive mixture of two color stimuli is the same in either order,
$`X_1 + X_2 = X_2 + X_1` and likewise for $`Y` and $`Z`.

[{cite "cie2020ilv"}[17-23-040]](https://cie.co.at/eilvterm/17-23-040) -/
theorem add_comm (first second : Tristimulus) : first.add second = second.add first := by
  grind [Tristimulus.add]

/-- The additive mixture of three color stimuli is the same in either grouping,
$`(X_1 + X_2) + X_3 = X_1 + (X_2 + X_3)` and likewise for $`Y` and $`Z`.

[{cite "cie2020ilv"}[17-23-040]](https://cie.co.at/eilvterm/17-23-040) -/
theorem add_assoc (first second third : Tristimulus) :
    (first.add second).add third = first.add (second.add third) := by
  grind [Tristimulus.add]

/-- A factor of units of the additive mixture of two color stimuli is the mixture of that factor of
units of each, $`c\,(X_1 + X_2) = c\,X_1 + c\,X_2` and likewise for $`Y` and $`Z`.

[{cite "cie2020ilv"}[17-23-040]](https://cie.co.at/eilvterm/17-23-040) -/
theorem scale_add (first second : Tristimulus) (factor : ℚ) :
    (first.add second).scale factor = (first.scale factor).add (second.scale factor) := by
  grind [Tristimulus.add, Tristimulus.scale]

/-- The additive mixture of a color stimulus and $`-1` units of it has the tristimulus values of
black, $`X + (-1)\,X = 0` and likewise for $`Y` and $`Z`.

[{cite "cie2020ilv"}[17-23-040]](https://cie.co.at/eilvterm/17-23-040) -/
theorem add_scale_neg_one (tristimulus : Tristimulus) :
    tristimulus.add (tristimulus.scale (-1)) = ⟨0, 0, 0⟩ := by
  grind [Tristimulus.add, Tristimulus.scale]

end Tristimulus

end Falkara.Presentation
