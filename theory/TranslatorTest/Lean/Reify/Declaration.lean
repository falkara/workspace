module

meta import Translator.Lean.Reify.Declaration
meta import Translator.Target.JavaScript.Effect.Naming
import Translation.Rules
import all Fixture.Clock
import all Fixture.Coordinate

/-!
# Declaration

The module defines the checks of the trees that the reading gives the declarations of a module of
the theory: a structure of data, a value that builds it, and a function, and the declarations of a
module of functors, bundled structures with their type parameters, a functor, a curried functor
with the type parameter of the type it maps, and a class of functors with the functor it binds and
its laws, every functor followed by its instance of the class of functors, each in the order of
their lines. The checks compare as well the value that a value of a structure of data takes, as
the module {lit}`Evaluate` gives it, whose checks compare every other value.

## Implementation Notes

The checks compare the shapes of the trees with their expected values rather than the trees
themselves, as a tree carries the expressions of Lean it was read from, by {lit}`#guard_msgs` on
{lit}`#eval`, as {lit}`#guard` emits no message on success, which the linter
{option}`linter.hashCommand` of Mathlib refuses.
-/

open Translator Translator.Lean Translator.Target

/--
info: [("Coordinate", "data"), ("unit", "value"), ("shift", "function")]
-/
#guard_msgs in
#eval show Lean.MetaM (List (String × String)) from do
  let module ← reifyModule `Fixture.Coordinate
  let namingOf := JavaScript.Effect.namingOf `Geometry (Source.declaringModuleOf (← Lean.getEnv))
    (Export.exportedNameOf? (← Lean.getEnv) .effect)
  return module.declarations.map fun declaration ↦
    let (name, kind) : Lean.Name × String := match declaration with
      | .data name .. => (name, "data")
      | .refinement name .. => (name, "refinement")
      | .structure name .. => (name, "structure")
      | .bundled name .. => (name, "bundled")
      | .lambda name .. => (name, "lambda")
      | .curried name .. => (name, "curried")
      | .functorClass name .. => (name, "functorClass")
      | .alias name .. => (name, "alias")
      | .function name .. => (name, "function")
      | .value name .. => (name, "value")
      | .instance name .. => (name, "instance")
      | .computationConstructor name .. => (name, "computationConstructor")
    ("".intercalate (namingOf name).words, kind)

/--
info: [("Clock", "bundled", ["V"]), ("ChimingClock", "bundled", ["B", "V"]), ("Clockwork", "bundled", ["F", "V"]),
  ("ChimeFunctor", "lambda", ["B"]), ("ChimeFunctor", "instance", ["B"]), ("chimesFunctor", "curried", ["X"]),
  ("chimesFunctor", "instance", ["X"]), ("dialsFunctor", "curried", ["Setting"]),
  ("dialsFunctor", "instance", ["Setting"]), ("Gear", "functorClass", ["Motion", "map_id", "map_comp"]),
  ("GearTrain", "lambda", ["Driver", "Follower"]), ("GearTrain", "instance", ["Driver", "Follower"])]
-/
#guard_msgs in
#eval show Lean.MetaM (List (String × String × List String)) from do
  let module ← reifyModule `Fixture.Clock
  let namingOf := JavaScript.Effect.namingOf `Geometry (Source.declaringModuleOf (← Lean.getEnv))
    (Export.exportedNameOf? (← Lean.getEnv) .effect)
  return module.declarations.map fun declaration ↦
    let names := fun (parameters : List (Core.TypeParameter Tree)) ↦ parameters.map (·.name)
    let (name, kind, parameters) : Lean.Name × String × List String :=
      match declaration with
      | .structure name _ _ typeParameters _ => (name, "structure", names typeParameters)
      | .bundled name _ _ _ typeParameters .. => (name, "bundled", names typeParameters)
      | .lambda name _ typeParameters _ => (name, "lambda", names typeParameters)
      | .curried name _ typeParameters parameter .. =>
        (name, "curried", names typeParameters ++ [parameter])
      | .functorClass name _ _ _ functor _ laws =>
        (name, "functorClass", functor :: laws.map (·.name))
      | .instance name _ typeParameters _ => (name, "instance", names typeParameters)
      | .data name .. | .refinement name .. | .alias name .. | .function name ..
      | .value name .. | .computationConstructor name .. => (name, "other", [])
    ("".intercalate (namingOf name).words, kind, parameters)

/--
info: [Translator.Core.Value.structure `Geometry.Coordinate [("value", Translator.Core.Value.rational 1 1)]]
-/
#guard_msgs in
#eval show Lean.MetaM (List Core.Value) from do
  return (← reifyDeclaration ``Geometry.unit).filterMap fun
    | .value _ _ _ value => some value
    | _ => none
