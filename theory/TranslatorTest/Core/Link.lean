module

meta import Design.Emit.Exports
meta import Translator.Core.Link
meta import Translator.Lean.Export.Item
meta import Translator.Package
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
beside it and whatever a sample theory beside the theory declares, and that the link of a library
names every declaration that the library needs and leaves out.

## Implementation Notes

The sample theory declares a label of its own of the coalgebra of Mathlib,
{name}`Geometry.Clockwork`, and of its functor, {name}`Geometry.Gear`, so a reading that took the
first label of any theory would read a system of the theory as one of the sample theory.

The checks compare their values with the expected ones by {lit}`#guard_msgs` on {lit}`#eval`, as
{lit}`#guard` emits no message on success, which the linter {option}`linter.hashCommand` of Mathlib
refuses.
-/

public section

open Translator Translator.Lean

/-- The declarations of the library of the checks. -/
meta def library : List Lean.Name :=
  [``CategoryTheory.Functor, ``CategoryTheory.Functor.id, ``CategoryTheory.Endofunctor.Coalgebra,
    ``CategoryTheory.Limits.Types.binaryProductFunctor, ``Falkara.Simulation.EffectFunctor,
    ``Falkara.Simulation.StreamCoalgebra, ``Falkara.Simulation.StreamCoalgebra.behavior,
    ``Falkara.Simulation.StreamCoalgebra.behaviorM]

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
  let core ← implementedModuleOf home
  return toString (repr (core.declarations.filter (·.declaration == name)))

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
    let core ← implementedModuleOf home
    return core.missing (.ofList chosen) (some ``CategoryTheory.Functor)

/-- info: (1, 0) -/
#guard_msgs in
#eval show Lean.MetaM (Nat × Nat) from do
  -- A kind of system without the monad of Effect takes no constructor there.
  let constructors := fun (chosen : List Lean.Name) ↦ choosing library false do
    let core := (← implementedModuleOf home).linked (.ofList chosen)
    return (core.declarations.filter (· matches .computationConstructor ..)).length
  return (← constructors library,
    ← constructors (library.erase ``Falkara.Simulation.EffectFunctor))
