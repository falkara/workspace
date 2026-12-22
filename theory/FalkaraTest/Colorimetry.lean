module

import Falkara.Presentation.Colorimetry.Chromaticity

/-!
# Colorimetry

The tables of the CIE against the validation values that it publishes with them, and the white
against the values that others publish.
-/

open Falkara.Presentation

-- CIE standard illuminant D65, https://doi.org/10.25039/CIE.DS.hjfjmt59.
example : illuminant.map (·.wavelength) = (List.range 531).map (300 + ·) := by decide +kernel
example : (illuminant.map (·.wavelength)).sum = 300015 := by decide +kernel
example : (illuminant.map (·.relativeSpectralPower)).sum = 40852.20400 := by decide +kernel
example : relativeSpectralPowerAt ⟨419, by decide⟩ = 93.2372 := by decide +kernel
example : relativeSpectralPowerAt ⟨560, by decide⟩ = 100 := by decide +kernel

-- CIE 1931 standard colorimetric observer, https://doi.org/10.25039/CIE.DS.xvudnb9b.
example : observer.map (·.wavelength) = wavelengths.map (·.val) := by decide +kernel
example : (observer.map (·.wavelength)).sum = 280245 := by decide +kernel
example : observer[119]? = some ⟨479, 0.104297900000, 0.1334528000000, 0.856619300000⟩ := by
  decide +kernel
example : Tristimulus.ofColorStimulusFunction (fun _ ↦ 1) =
    ⟨106.865469489595, 106.8569171011719, 106.892251278636⟩ := by
  decide +kernel

/-- Gives a value times a power of ten, rounded to an integer. -/
public def rounded (value : ℚ) (places : ℕ) : Int :=
  (value * 10 ^ places + 1 / 2).floor

-- The sums at 1 nm, where Table 9.1 of CIE 015 gives 95.04, 108.88, 0.31271, and 0.32903.
example : (rounded Tristimulus.white.X 4, rounded Tristimulus.white.Z 4) = (9505, 10888) := by
  rw [Tristimulus.white_eq]
  decide +kernel
example : (rounded Chromaticity.white.x 5, rounded Chromaticity.white.y 5) = (31273, 32902) := by
  rw [Chromaticity.white_eq]
  decide +kernel

-- CSS Color 4, https://www.w3.org/TR/2026/CRD-css-color-4-20261103/#d65.
example : (rounded Chromaticity.white.x 4, rounded Chromaticity.white.y 4) = (3127, 3290) := by
  rw [Chromaticity.white_eq]
  decide +kernel

-- The other definition of `z`, https://cie.co.at/eilvterm/17-23-053.
example {tristimulus : Tristimulus} {chromaticity : Chromaticity}
    (eq_some : Chromaticity.ofTristimulus tristimulus = some chromaticity) :
    chromaticity.z = tristimulus.Z / (tristimulus.X + tristimulus.Y + tristimulus.Z) := by
  grind [Chromaticity.ofTristimulus_eq, Chromaticity.z]
