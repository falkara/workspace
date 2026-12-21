module

import Audit
import Catalog
import Correctness
import Design
import Examples
import Falkara
import Fixture
import Translation
import Translator

meta import Audit.Layering
meta import Lake.Toml.Load
meta import Lean.CoreM

/-!
# Layering

The module defines the checks of the layers at the package: the environment of the root modules of
every library of the package holds no violation of the table of {lit}`Audit/Layering`, the
violations of a table that sets the module of the bell of the sample theory in a layer of
its own name the two imports between that layer and the rest of the sample theory, the clock that
the bell imports and the bell that the organ imports, and no other, the layers of the target
JavaScript form a pyramid, as what every runtime shares and the lowering reach neither Effect nor
plain objects, and neither runtime reaches the other, no layer of the source, the core, or the
target reaches the driver, which composes them, no layer of the target reaches the reading of
Lean or its refusals, no rule of the target Python reaches its lowering, no layer of the target
JavaScript reaches the target Python and none of the target Python the target JavaScript, and the
root modules of the table are the libraries that {lit}`lakefile.toml` declares without globs, the
one place that names the libraries of the package, as Lake reads it.

## Implementation Notes

The environment holds no program, as each program declares a {lit}`main`, which one environment
holds once, so a module of {lit}`AuditTest/Layering` for every program, such as
{lit}`AuditTest/Layering/Translator`, holds the table over the program beside the root module of
its library.

The checks compare the result with its expected value by {lit}`#guard_msgs` on {lit}`#eval`, as
{lit}`#guard` emits no message on success, which the linter {option}`linter.hashCommand` of Mathlib
refuses.
-/

/-- info: [] -/
#guard_msgs in
#eval show Lean.CoreM (List String) from return Audit.violationsOf (← Lean.getEnv)

/--
info: ["`Fixture.Bell` (Bell) imports `Fixture.Clock` (Fixture), which the layer Bell may not import",
  "`Fixture.Organ` (Fixture) imports `Fixture.Bell` (Bell), which the layer Fixture may not import"]
-/
#guard_msgs in
#eval show Lean.CoreM (List String) from do
  let table := Audit.layers ++ [⟨"Bell", [`Fixture.Bell], ["ExportCommand"]⟩]
  return Audit.violationsOf (← Lean.getEnv) table

/-- info: [false, false, false, false, false, false] -/
#guard_msgs in
#eval show Lean.CoreM (List Bool) from
  return [("Runtime", "Effect"), ("Runtime", "Plain"), ("Lowering", "Effect"),
    ("Lowering", "Plain"), ("Effect", "Plain"), ("Plain", "Effect")].map fun (layer, runtime) ↦
      (Audit.reachedOf layer).contains runtime

/-- info: [] -/
#guard_msgs in
#eval show Lean.CoreM (List (String × String)) from
  let driver :=
    ["Refusal", "Translate", "Write", "Compiled", "Link", "Package", "Store", "Conformance",
      "PythonPackage"]
  return (["Core", "Export", "Rule", "Known", "SourceRefusal", "Reading", "Print", "JavaScript",
    "Path", "Runtime", "Lowering", "Effect", "Plain", "Python", "PythonSemantics", "PythonRule",
    "PythonLowering"].flatMap fun layer ↦
      ((Audit.reachedOf layer).filter driver.contains).map (layer, ·))

/-- info: [] -/
#guard_msgs in
#eval show Lean.CoreM (List (String × String)) from
  return (["JavaScript", "Path", "Runtime", "Lowering", "Effect", "Plain", "Python",
    "PythonSemantics", "PythonRule", "PythonLowering"].flatMap fun layer ↦
      ((Audit.reachedOf layer).filter ["SourceRefusal", "Reading", "Print"].contains).map
        (layer, ·))

/-- info: false -/
#guard_msgs in
#eval show Lean.CoreM Bool from
  return (Audit.reachedOf "PythonRule").contains "PythonLowering"

/-- info: [] -/
#guard_msgs in
#eval show Lean.CoreM (List (String × String)) from
  let javaScript := ["JavaScript", "Path", "Runtime", "Lowering", "Effect", "Plain"]
  let python := ["Python", "PythonSemantics", "PythonRule", "PythonLowering"]
  let reached := fun (layers others : List String) ↦ layers.flatMap fun layer ↦
    ((Audit.reachedOf layer).filter others.contains).map (layer, ·)
  return reached javaScript python ++ reached python javaScript

/-- info: ([], []) -/
#guard_msgs in
#eval show IO (List Lean.Name × List Lean.Name) from do
  let input ← IO.FS.readFile "lakefile.toml"
  let table ← match ← (Lake.Toml.loadToml
      (Lean.Parser.mkInputContext input "lakefile.toml")).toBaseIO with
    | .ok table => pure table
    | .error _ => throw (IO.userError "`lakefile.toml` is no table of TOML")
  let libraries := match table.find? `lean_lib with
    | some (.array _ libraries) => libraries.toList.filterMap fun (library : Lake.Toml.Value) ↦
      match library with
      | .table _ library => if library.contains `globs then none else
        match library.find? `name with
        | some (.string _ name) => some name.toName
        | _ => none
      | _ => none
    | _ => []
  return (libraries.filter (!Audit.roots.contains ·), Audit.roots.filter (!libraries.contains ·))
