module

meta import Translator.Target.Effect.Naming

/-!
# Naming

The module defines the checks of the naming of a declaration of the theory in Effect: a declaration
named after its module, which takes the words after the name of the module, a declaration that
takes the name of its module, in either case of its first letter, a declaration of another module,
which keeps every word, and a declaration outside the namespace of the package.

## Implementation Notes

The checks compare the printed namings with their text by {lit}`#guard_msgs` on {lit}`#eval`, as
{lit}`#guard` emits no message on success, which the linter {option}`linter.hashCommand` of Mathlib
refuses.
-/

open Translator Translator.Effect

/-- Gives the module of a declaration that the checks name, and no module for every other
declaration. -/
private meta def fixtureModuleOf : Lean.Name → Lean.Name
  | `Simulation.StreamCoalgebra.behavior => `Simulation.StreamCoalgebra
  | `Simulation.StreamCoalgebra => `Simulation.StreamCoalgebra
  | `Simulation.streamCoalgebra => `Simulation.StreamCoalgebra
  | `Simulation.Functor.id => `Simulation.Coalgebra
  | `Prod.map => `Init.Prelude
  | _ => .anonymous

/-- Gives the text of the naming of a declaration of the package {lit}`Simulation`: its module, its
words, and whether it takes the name of its module. -/
private meta def namingTextOf (declaration : Lean.Name) : String :=
  let naming := namingOf `Simulation fixtureModuleOf declaration
  s!"{naming.module} {naming.words} {naming.takesModuleName}"

/--
info: Simulation.StreamCoalgebra [behavior] false
Simulation.StreamCoalgebra [StreamCoalgebra] true
Simulation.StreamCoalgebra [streamCoalgebra] true
Simulation.Coalgebra [Functor, id] false
Init.Prelude [Prod, map] false
[anonymous] [Unplaced] false
-/
#guard_msgs in
#eval
  IO.print ("\n".intercalate
    ([`Simulation.StreamCoalgebra.behavior, `Simulation.StreamCoalgebra,
        `Simulation.streamCoalgebra, `Simulation.Functor.id, `Prod.map,
        `Simulation.Unplaced].map namingTextOf))
