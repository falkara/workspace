module

meta import Translator.Driver.Store

/-!
# Store

The module defines the checks of the store of the compiled theory: the key changes with the trace
of any module and of the program, and there is none where a trace is missing, so a theory without
one is compiled anew, and the store gives a compiled theory back under its own key alone.

## Implementation Notes

The checks compare their values with the expected ones by {lit}`#guard_msgs` on {lit}`#eval`, as
{lit}`#guard` emits no message on success, which the linter {option}`linter.hashCommand` of Mathlib
refuses.
-/

public section

open Translator Translator.Driver

/-- info: (true, true, true, true) -/
#guard_msgs in
#eval show IO (Bool × Bool × Bool × Bool) from IO.FS.withTempDir fun directory ↦ do
  let root := directory / "Theory"
  let program := directory / "program"
  IO.FS.createDirAll (root / "Deep")
  IO.FS.writeFile (directory / "Theory.trace") "root"
  IO.FS.writeFile (root / "Deep" / "Module.trace") "module"
  let missing ← storeKeyOf? [root] program
  IO.FS.writeFile (directory / "program.trace") "program"
  let first ← storeKeyOf? [root] program
  let again ← storeKeyOf? [root] program
  IO.FS.writeFile (root / "Deep" / "Module.trace") "module built anew"
  let theory ← storeKeyOf? [root] program
  IO.FS.writeFile (directory / "program.trace") "program built anew"
  let built ← storeKeyOf? [root] program
  return (missing.isNone, first.isSome && first == again, first != theory, theory != built)

/-- info: (none, some [("seq", "sequence")], none) -/
#guard_msgs in
#eval show IO (Option (List (String × String)) × Option (List (String × String)) ×
    Option (List (String × String))) from IO.FS.withTempDir fun directory ↦ do
  let file := directory / "theory.compiled"
  let before ← storedOf? file "1"
  let names := [("seq", "sequence")]
  store file "1" { declarations := [], modules := [], names, functorClass := none }
  return (before.map (·.names), (← storedOf? file "1").map (·.names),
    (← storedOf? file "12").map (·.names))
