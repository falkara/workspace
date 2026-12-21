module

meta import Lean.Meta.Basic
meta import Translator.Target.Python.Path

/-!
# Path

The module defines the checks of the names that the modules of the theory of a package take in
Python: the words after the namespace of the theory, in snake case and joined by underscores, and a
refusal for a name that a module of the standard library or a keyword of Python takes.

## Implementation Notes

The checks compare the result with its expected value by {lit}`#guard_msgs` on {lit}`#eval`, as
{lit}`#guard` emits no message on success, which the linter {option}`linter.hashCommand` of Mathlib
refuses.
-/

open Translator.Target.Python

/--
info: ["scaling", "colorimetry_tristimulus", "bone_length",
  "`Falkara.Proportion.Fractions` has no file in Python, as no module that the translator writes takes the name `fractions`.",
  "`Falkara.Proportion.Unittest` has no file in Python, as no module that the translator writes takes the name `unittest`.",
  "`Falkara.Proportion.Lambda` has no file in Python, as no module that the translator writes takes the name `lambda`.",
  "`Falkara.Proportion` has no file in Python, as no module that the translator writes takes the name ``."]
-/
#guard_msgs in
#eval show Lean.MetaM (List String) from
  [`Falkara.Proportion.Scaling, `Falkara.Proportion.Colorimetry.Tristimulus,
    `Falkara.Proportion.BoneLength, `Falkara.Proportion.Fractions, `Falkara.Proportion.Unittest,
    `Falkara.Proportion.Lambda, `Falkara.Proportion].mapM fun module ↦
      match moduleNameOf `Falkara.Proportion module with
      | .ok name => return name
      | .error refusal => refusal.render.toString
