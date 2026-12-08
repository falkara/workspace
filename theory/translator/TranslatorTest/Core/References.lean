module

meta import Translator.Core.References

/-!
# References

The module defines the checks of the declarations that a module of the core names: the schemas of
the fields of a structure of data, the types of a function and the structure that a value builds,
each declaration once, in the order in which the module first names it, while a declaration names
neither itself nor a type parameter.

## Implementation Notes

The checks compare the declarations with their expected values by {lit}`#guard_msgs` on
{lit}`#eval`, as {lit}`#guard` emits no message on success, which the linter
{option}`linter.hashCommand` of Mathlib refuses.
-/

open Translator.Core

/-- info: [`Geometry.Coordinate, `Geometry.Point] -/
#guard_msgs in
#eval
  let coordinate : Lean.Name := `Geometry.Coordinate
  let point : Lean.Name := `Geometry.Point
  let documentation : Documentation := { text := "A declaration.", addresses := [] }
  let module : Module TypeTerm Argument := {
    module := `Fixture.Point
    declarations :=
      [.data point documentation documentation documentation
          [{ name := "first", documentation, type := .declared coordinate [] }],
        .function `Geometry.pointAt documentation ["X"] [] none
          (.function []
            [.mk "coordinate" (.declared coordinate []), .mk "value" (.parameter "X")]
            (.option (.declared point [])))
          none,
        .value `Geometry.origin documentation (.declared point [])
          (.structure point [("first", .rational 0 1)])]
    functorClass := none }
  module.references
