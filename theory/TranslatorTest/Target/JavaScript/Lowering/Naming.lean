module

meta import Translator.Target.JavaScript.Lowering.Naming
meta import Translator.Target.JavaScript.Runtime.Effect
meta import Translator.Target.JavaScript.Runtime.Plain

/-!
# Naming

The module defines the checks of the naming of a declaration of the theory in JavaScript: a
declaration named after its module, which takes the words after the name of the module, a
declaration that takes the name of its module, in either case of its first letter, a declaration of
another module, which keeps every word, a declaration outside the namespace of the package, a
declaration of Mathlib, which takes the words from the word that names its module, a declaration
that its export names otherwise, and a function at the monad of the computations of each runtime.

## Implementation Notes

The checks compare the printed namings with their text by {lit}`#guard_msgs` on {lit}`#eval`, as
{lit}`#guard` emits no message on success, which the linter {option}`linter.hashCommand` of Mathlib
refuses.
-/

open Translator Translator.Target.JavaScript

/-- Gives the module of a declaration that the checks name, and no module for every other
declaration. -/
private meta def fixtureModuleOf : Lean.Name → Lean.Name
  | `Simulation.StreamCoalgebra.behavior => `Simulation.StreamCoalgebra
  | `Simulation.StreamCoalgebra => `Simulation.StreamCoalgebra
  | `Simulation.streamCoalgebra => `Simulation.StreamCoalgebra
  | `Simulation.Functor.id => `Simulation.Coalgebra
  | `Prod.map => `Init.Prelude
  | `CategoryTheory.Functor.comp => `Falkara.Simulation.Functor
  | `CategoryTheory.Endofunctor.Coalgebra => `Falkara.Simulation.Coalgebra
  | `CategoryTheory.coyoneda => `Falkara.Simulation.Functor.ExponentFunctor
  | _ => .anonymous

/-- Gives the name that the export of a declaration that the checks name gives in place of its own,
and none for every other declaration. -/
private meta def fixtureNameOf : Lean.Name → Option String
  | `CategoryTheory.coyoneda => some "exponentFunctor"
  | _ => none

/-- Gives the text of the naming of a declaration of the package {lit}`Simulation`: its module, its
words, and whether it takes the name of its module. -/
private meta def namingTextOf (declaration : Lean.Name) : String :=
  let naming := namingOf `Simulation fixtureModuleOf fixtureNameOf declaration
  s!"{naming.module} {naming.words} {naming.takesModuleName}"

/--
info: Simulation.StreamCoalgebra [behavior] false
Simulation.StreamCoalgebra [StreamCoalgebra] true
Simulation.StreamCoalgebra [streamCoalgebra] true
Simulation.Coalgebra [Functor, id] false
Init.Prelude [Prod, map] false
[anonymous] [Unplaced] false
Falkara.Simulation.Functor [comp] false
Falkara.Simulation.Coalgebra [Coalgebra] true
Falkara.Simulation.Functor.ExponentFunctor [exponentFunctor] true
-/
#guard_msgs in
#eval
  IO.print ("\n".intercalate
    ([`Simulation.StreamCoalgebra.behavior, `Simulation.StreamCoalgebra,
        `Simulation.streamCoalgebra, `Simulation.Functor.id, `Prod.map,
        `Simulation.Unplaced, `CategoryTheory.Functor.comp,
        `CategoryTheory.Endofunctor.Coalgebra, `CategoryTheory.coyoneda].map namingTextOf))

/--
info: behaviorEffect
behaviorComputation
behaviorM
-/
#guard_msgs in
#eval
  let naming : Naming :=
    { module := `Simulation.Machine, words := ["behaviorM"], takesModuleName := false }
  let computation := some (.computation "E" "R")
  IO.print ("\n".intercalate
    ([functionNamingOf .effect computation naming, functionNamingOf .plain computation naming,
        functionNamingOf .plain (some (.parameter "Monad")) naming].map valueNameOf))
