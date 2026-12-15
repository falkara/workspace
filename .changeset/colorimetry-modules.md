---
'@falkara/presentation': minor
---

`Tristimulus` and `Chromaticity` are modules of their own, `@falkara/presentation/Colorimetry/Tristimulus` and `@falkara/presentation/Colorimetry/Chromaticity`, each imported as a namespace as Effect imports its modules, and `Colorimetry` no longer re-exports them. Each names its declarations after the module: `Tristimulus.makeUnsafe` and `Chromaticity.makeUnsafe` brand values written by hand without checking them, beside `Tristimulus.make` and `Chromaticity.make`, which check them by the schema and give an `Option`, as Effect names the two constructors of a type of its own, and `Tristimulus.isTristimulus` and `Chromaticity.isChromaticity` tell whether a value is one, in place of `tristimulus` and `chromaticity`, and `Colorimetry.whiteTristimulus`, `Colorimetry.chromaticityOf`, and `Colorimetry.whiteChromaticity` are now `Tristimulus.white`, `Chromaticity.ofTristimulus`, and `Chromaticity.white`.
