module

import Catalog
import Falkara
import Translator

meta import Lean.CoreM

/-!
# Layers

What each part of the package may import beside itself, Lean, and Mathlib. The linter of Mathlib for
forbidden directories cannot hold it, as it runs only in a module that imports Mathlib, which most
of the translator does not.
-/

open Lean

/-- info: [] -/
#guard_msgs in
#eval show CoreM (List (Name × Name)) from do
  let outside := [`Init, `Std, `Lean, `Batteries, `Mathlib]
  -- A module lies in the first part whose name starts its own.
  let parts := [
    (`Falkara.Mathlib, [`Falkara]),
    (`Falkara, [`Falkara.Mathlib]),
    (`Catalog, [`Falkara.Mathlib]),
    -- The meaning of the core, for the proofs alone.
    (`Translator.Core.Semantics, [`Translator.Core, `Falkara, `Falkara.Mathlib]),
    (`Translator.Core, []),
    (`Translator.Source, [`Translator.Core]),
    (`Translator.Target.JavaScript, [`Translator.Core, `Translator.Source]),
    (`Translator.Target.Python, [`Translator.Core, `Translator.Source]),
    (`Translator, [`Translator.Core, `Translator.Source, `Translator.Target.JavaScript,
      `Translator.Target.Python])]
  let partOf (module : Name) := parts.find? (·.1.isPrefixOf module)
  let header := (← getEnv).header
  let mut violations := []
  for module in header.moduleNames, data in header.moduleData do
    -- The root module of a library imports the whole of it.
    let some (part, imports) := if module.isAtomic then none else partOf module | continue
    for imported in data.imports.map (·.module) do
      unless outside.contains imported.getRoot ||
          (partOf imported).any ((part :: imports).contains ·.1) do
        violations := (module, imported) :: violations
  return violations
