module

meta import Design.Emit.Exports
meta import Design.Emit.Exports.Written
meta import Design.Emit.Link
meta import Translator.Driver.Compile
meta import Translator.Core.Link
meta import Translator.Source.Lean.Export.Item
meta import Translator.Driver.Package
import Translation.Comments.Effect
import Translation.Descriptions
import Translation.Instances
import Translation.Names.Effect
import Translation.Rules
import all Catalog.Category.Functor
import all Catalog.System.Coalgebra
import all Falkara.Simulation.Coalgebra.MealyMachine
import all Falkara.Simulation.Coalgebra.StreamCoalgebra
import all Falkara.Simulation.Functor.EffectFunctor
import all Fixture.Clock
import all Mathlib.CategoryTheory.Endofunctor.Algebra
import all Mathlib.CategoryTheory.Functor.Basic

/-!
# Link

The module defines the checks that the core of a declaration is the same whatever a library chooses
beside it and whatever a sample theory beside the theory declares, that the link of a library
names every declaration that the library needs and leaves out, and that a compiled theory reads back
from its JSON the same and links the same files.

## Implementation Notes

The sample theory declares a label of its own of the coalgebra of Mathlib,
{name}`Geometry.Clockwork`, and of its functor, {name}`Geometry.Gear`, so a reading that took the
first label of any theory would read a system of the theory as one of the sample theory.

The checks compare their values with the expected ones by {lit}`#guard_msgs` on {lit}`#eval`, as
{lit}`#guard` emits no message on success, which the linter {option}`linter.hashCommand` of Mathlib
refuses.
-/

public section

open Translator Translator.Driver Translator.Source.Lean

/-- The declarations of the library of the checks. -/
meta def library : List Lean.Name :=
  [``CategoryTheory.Functor, ``CategoryTheory.Functor.id, ``CategoryTheory.Functor.comp,
    ``CategoryTheory.Endofunctor.Coalgebra, ``CategoryTheory.Limits.Types.binaryProductFunctor,
    ``Falkara.Simulation.EffectFunctor, ``Falkara.Simulation.StreamCoalgebra,
    ``Falkara.Simulation.StreamCoalgebra.behavior, ``Falkara.Simulation.StreamCoalgebra.behaviorM]

/-- The module that the library of the checks places its declarations in. -/
private meta def home : Lean.Name := `Falkara.Simulation.Home

/-- Runs a computation where a library chooses declarations among those that the theory offers, with
those of the sample theory or without them. -/
private meta def choosing {α : Type} (names : List Lean.Name) (beside : Bool)
    (computation : Lean.MetaM α) : Lean.MetaM α := do
  let environment ← Lean.getEnv
  let offered := (← Export.offeredOf environment).filter fun exported ↦
    beside || !(`Geometry).isPrefixOf exported.declaration
  let chosen := (offered.filter (names.contains ·.declaration)).map ({ · with module? := home })
  Lean.withEnv (Design.withExports environment offered chosen) computation

/-- Gives the core of a declaration that a library chooses, as text. -/
private meta def coreOf (name : Lean.Name) : Lean.MetaM String := do
  return toString (repr (← implementedOf name))

/-- Gives the module of the core that the library of the checks places its declarations in. -/
private meta def homeOf : Lean.MetaM (Core.Module Core.TypeTerm Core.Argument) := do
  return {
    module := home
    declarations := ← library.flatMapM implementedOf
    functorClass := some ``CategoryTheory.Functor }

/-- info: (true, true) -/
#guard_msgs in
#eval show Lean.MetaM (Bool × Bool) from do
  -- The core of every declaration in the whole library, alone, and beside the sample theory.
  let whole ← library.mapM fun name ↦ choosing library false (coreOf name)
  let alone ← library.mapM fun name ↦ choosing [name] false (coreOf name)
  let beside ← library.mapM fun name ↦ choosing library true (coreOf name)
  return (whole == alone && whole.all (· != "[]"), whole == beside)

/--
info: [(`Falkara.Simulation.StreamCoalgebra.behavior, `Falkara.Simulation.StreamCoalgebra),
  (`Falkara.Simulation.StreamCoalgebra.behavior, `CategoryTheory.Functor.id)]
-/
#guard_msgs in
#eval show Lean.MetaM (List (Lean.Name × Lean.Name)) from do
  let chosen := [``Falkara.Simulation.StreamCoalgebra.behavior]
  choosing chosen false do
    let core := { ← homeOf with declarations := ← chosen.flatMapM implementedOf }
    return core.missing (.ofList chosen) (some ``CategoryTheory.Functor)

/--
info: (true,
  ["`Falkara.Simulation.StreamCoalgebra.behavior` needs `Falkara.Simulation.StreamCoalgebra`, which the library does not export.",
    "`Falkara.Simulation.StreamCoalgebra.behavior` needs `CategoryTheory.Functor.id`, which the library does not export."])
-/
#guard_msgs in
#eval show Lean.MetaM (Bool × List String) from do
  let linking ← choosing library false (linkingOf `Falkara.Simulation `Falkara.Simulation [home])
  -- The compiled theory reads back from its JSON the same, and links the same files.
  let text := (Lean.toJson linking.compiled).compress
  let some (compiled : Compiled) := (Lean.Json.parse text >>= Lean.fromJson?).toOption
    | return (false, [])
  let stored : Linking := { theory := linking.theory, choices := linking.choices, compiled }
  let filesOf := fun (linking : Linking) ↦ (linking.filesOf [home] "src" [] none).toOption
  let same := (Lean.toJson compiled).compress == text && (filesOf linking).isSome &&
    filesOf linking == filesOf stored
  -- A library that leaves out what a declaration needs is refused with every need.
  let behavior : Choice := {
    declaration := ``Falkara.Simulation.StreamCoalgebra.behavior
    module := home }
  let alone : Linking := { theory := linking.theory, compiled, choices := [behavior] }
  return (same, ← (alone.refusalsOf [home]).mapM (·.render.toString))

/--
info: (true, [`CategoryTheory.Functor, `CategoryTheory.Functor.id, `CategoryTheory.Functor.comp,
    `CategoryTheory.Functor.const, `CategoryTheory.Endofunctor.Coalgebra])
-/
#guard_msgs (whitespace := lax) in
#eval show Lean.MetaM (Bool × List Lean.Name) from do
  -- A design takes the members of an item in the same order from the compiled theory as from the
  -- theory, and leaves out those without a counterpart, as those of the coalgebra are.
  let design := "{\"boxes\":[],\"wires\":[],\
    \"package\":{\"name\":\"library\",\"kind\":\"library\",\"version\":\"0.0.0\",\
    \"description\":\"\",\"license\":\"UNLICENSED\",\"author\":\"\",\"repository\":\"\",\
    \"directory\":\"\",\"readme\":\"# library\\n\",\"licenseText\":\"\",\"changelog\":\"\",\
    \"modules\":[{\"path\":\"Functor\",\
      \"declarations\":[{\"declaration\":\"CategoryTheory.Functor\"},\
        {\"declaration\":\"CategoryTheory.Endofunctor.Coalgebra\"}]}]}}"
  let environment ← Lean.getEnv
  let offered ← Export.offeredOf environment
  let compiled ← Lean.withEnv (Export.withOffered environment offered [])
    (compiledOf (fun name ↦ (`CategoryTheory).isPrefixOf name) offered)
  let .ok exports ← Design.writtenExportsOf environment offered "Library" design
    | return (false, [])
  let .ok linking := Design.linkingOf compiled "Library" design | return (false, [])
  let chosen := linking.choices.map (·.declaration)
  return (chosen == exports.map (·.declaration), chosen)

/-- info: (1, 0) -/
#guard_msgs in
#eval show Lean.MetaM (Nat × Nat) from do
  -- A kind of system without the monad of Effect takes no constructor there.
  let constructors := fun (chosen : List Lean.Name) ↦ choosing library false do
    let core := (← homeOf).linked (.ofList chosen)
    return (core.declarations.filter (· matches .computationConstructor ..)).length
  return (← constructors library,
    ← constructors (library.erase ``Falkara.Simulation.EffectFunctor))
