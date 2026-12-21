module

meta import Design.Emit.Exports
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
import all Falkara.Simulation.Functor.EffectFunctor
import all Mathlib.CategoryTheory.Endofunctor.Algebra
import all Mathlib.CategoryTheory.Functor.Basic

/-!
# Module

The module defines the checks of a module in the runtime of plain objects: the Mealy machines of the
theory with the operations that apply no stream, whose file imports nothing, and the refusals of a
function of a stream and of an instance of a functor.

## Implementation Notes

The checks compare the printed file with the text that the translator writes by {lit}`#guard_msgs`
on {lit}`#eval`, as {lit}`#guard` emits no message on success, which the linter
{option}`linter.hashCommand` of Mathlib refuses.
-/

public section

open Translator Translator.Lean

/-- The module of the Mealy machines in the library of the checks. -/
meta def machines : Lean.Name := `Falkara.Simulation.Coalgebra.MealyMachine

/-- The module of the functors in the library of the checks. -/
private meta def functors : Lean.Name := `Falkara.Simulation.Functor

/-- Gives the file of a module in the runtime of plain objects, where the library chooses the
declarations that a Mealy machine needs and operations of the Mealy machines. -/
private meta def plainFileOf (module : Lean.Name) (operations : List Lean.Name) :
    Lean.MetaM String := do
  let environment ← Lean.getEnv
  let offered ← Export.offeredOf environment
  let placed : Lean.Name → List Lean.Name → List Export := fun home names ↦
    (offered.filter (names.contains ·.declaration)).map fun exported ↦
      { exported with module? := some home }
  let needs := [``CategoryTheory.Functor, ``CategoryTheory.Functor.id,
    ``CategoryTheory.Functor.comp, ``CategoryTheory.Endofunctor.Coalgebra,
    ``CategoryTheory.Limits.Types.binaryProductFunctor, ``CategoryTheory.coyoneda,
    ``Falkara.Simulation.EffectFunctor]
  let chosen := placed functors needs ++
    placed machines (``Falkara.Simulation.MealyMachine :: operations)
  Lean.withEnv (Design.withExports environment offered chosen)
    (fileOf `Falkara.Simulation `Falkara.Simulation module (writingOf := .plain))

/--
info: // Written by the translator from `Falkara.Simulation.Coalgebra.MealyMachine`, so every change by hand is lost when the translator runs.
/** A Mealy machine, which gives from every state upon every input an output and the next state in a monad. */
export const make = (fields) => of(fields);

/** A Mealy machine, which gives from every state upon every input an output and the next state in a monad. */
export const of = (fields) => fields;

/** A Mealy machine, which gives from every state upon every input an output and the next state in a monad. */
export const makeComputation = (fields) => of(fields);

/** The machine that maps every output of a Mealy machine by a function, upon the state space of the machine. */
export const mapOutput = (
machine,
f,
) => of({ structure: (state) => {
const step = machine.structure(state);
return (input) => {
const result = step(input);
return { output: f(result.output), next: result.next };
};
} });

/** The machine that maps every output of a Mealy machine by a function, upon the state space of the machine. */
export const mapOutputComputation = (
machine,
f,
) => of({ structure: (state) => {
const step = machine.structure(state);
return (input) => ((f, computation) => (environment) => ((result) => result._tag === 'Success' ? ({ _tag: 'Success', value: f(result.value) }) : result)(computation(environment)))((result) => ({ output: f(result.output), next: result.next }), step(input));
} });
-/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  IO.print (← plainFileOf machines [``Falkara.Simulation.MealyMachine.mapOutput])

/-- info: true -/
#guard_msgs in
#eval show Lean.MetaM Bool from do
  -- Every operation that applies no stream, in a file that imports nothing.
  let file ← plainFileOf machines
    [``Falkara.Simulation.MealyMachine.mapOutput, ``Falkara.Simulation.MealyMachine.mapInput,
      ``Falkara.Simulation.MealyMachine.series, ``Falkara.Simulation.MealyMachine.parallel,
      ``Falkara.Simulation.MealyMachine.ofFunction, ``Falkara.Simulation.MealyMachine.identity,
      ``Falkara.Simulation.MealyMachine.feedback]
  return (file.splitOn "\n").all (!·.startsWith "import")

/-- error: The runtime does not implement the primitive `streamMapAccum`, as a stream is a value of the module `Stream` of Effect. -/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  IO.print (← plainFileOf machines [``Falkara.Simulation.MealyMachine.behavior])

/-- error: `CategoryTheory.Limits.Types.binaryProductFunctor` has no declaration in the runtime of plain objects, which writes structures, types, and functions alone. -/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  IO.print (← plainFileOf functors [])
