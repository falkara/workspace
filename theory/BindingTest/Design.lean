module

import Binding

meta import Design.Read
meta import Lean.CoreM
meta import Translator.Export.Basic

/-!
# Design

The module defines the check of the design of the library {lit}`@falkara/simulation` against its
binding: the declarations that the modules of the design state are the exports of the binding of
the library, each in the module of the design whose path the module of the binding gives, in the
order of the binding, with the same name, documentation comment, clauses, documentation comments
of the derived functions, and clauses of the targets.

## Implementation Notes

The design writes every comment on one line, while the binding writes it as a raw string literal
over lines, so the check compares every comment with its runs of whitespace collapsed into one
space.

The check compares the result with its expected value by {lit}`#guard_msgs` on {lit}`#eval`, as
{lit}`#guard` emits no message on success, which the linter {option}`linter.hashCommand` of Mathlib
refuses.
-/

/-- info: [] -/
#guard_msgs in
#eval show Lean.CoreM (List String) from do
  let environment ← Lean.getEnv
  -- A comment with every run of whitespace collapsed into one space, as the design writes it.
  let flat := fun (text : String) ↦
    " ".intercalate ((text.splitToList Char.isWhitespace).filter (!·.isEmpty))
  -- Every export of the binding of the library, by the path of its module in the design, as the
  -- design states it.
  let expected : List (String × Design.Declaration) :=
    (Translator.Export.exportsOf environment).filterMap fun declared ↦ do
      let module ← Translator.Export.exportingModuleOf? environment declared.declaration
      if !(`Binding.Effect.Simulation).isPrefixOf module then none
      return ("/".intercalate ((module.components.drop 3).map (·.toString)), {
        declaration := declared.declaration.toString
        name := declared.exportedName
        documentation := some (flat declared.comment)
        clauses := declared.clauses.map fun clause ↦ {
          binder := clause.binder.toString
          name := if clause.name == clause.binder.toString then none else some clause.name
          documentation := clause.comment.map flat }
        derived := declared.derived.map fun entry ↦ (entry.1.word, flat entry.2)
        targets := declared.targetClauses.map fun clause ↦ {
          target := clause.target.word
          name := clause.name
          omitted := clause.omitted.map (·.word) } })
  -- Every difference from the declarations that a design states, each by the path of its module.
  let differencesFrom := fun (stated : List (String × Design.Declaration)) ↦
    let missing := (expected.filter (!stated.contains ·)).map fun entry ↦
      s!"the binding exports `{entry.2.declaration}` in `{entry.1}` otherwise than the design"
    let extra := (stated.filter (!expected.contains ·)).map fun entry ↦
      s!"the design states `{entry.2.declaration}` in `{entry.1}` otherwise than the binding"
    let reordered := if missing.isEmpty && extra.isEmpty && stated != expected then
        ["the design states the declarations in another order than the binding"]
      else []
    missing ++ extra ++ reordered
  -- The design is read by the reading of the editor and Lean, and a refusal is a difference too.
  return ((Design.read "Simulation"
      (include_str "../../libraries/simulation/Simulation.library.json")).map (fun design ↦
    differencesFrom (((design.package.map (·.modules)).getD []).flatMap fun module ↦
      module.declarations.map (module.path, ·)))
  |>.tryCatch fun refusal ↦ .ok [refusal.render]).toOption.getD []
