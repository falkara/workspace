module

meta import Translator.Target.JavaScript.Effect.Schema
meta import Translator.Target.JavaScript.Print
meta import Translator.Target.JavaScript.Runtime.Effect

/-!
# Schema

The module defines the checks of the schemas of Effect that the types of the core take: the
schemas of the primitive types, an option of an array of a declaration of the module being
written, a declaration of another module after the namespace of its module, and none for a type
that is no type of data.

## Implementation Notes

The checks compare the printed schemas with the text that the translator writes by
{lit}`#guard_msgs` on {lit}`#eval`, as {lit}`#guard` emits no message on success, which the linter
{option}`linter.hashCommand` of Mathlib refuses.
-/

open Translator Translator.Target Translator.Target.JavaScript Translator.Target.JavaScript.Effect

/-- Gives the naming of a declaration that the checks name: its module and its words, and for every
other declaration its name as its one word in no module. -/
private meta def fixtureNamingOf : Lean.Name → Naming
  | `MarkedStructure => { module := `Point, words := ["MarkedStructure"] }
  | `Coordinate => { module := `Fixture.Coordinate, words := ["Coordinate"] }
  | declaration => { module := .anonymous, words := [declaration.toString] }

/--
info: Schema.Rational
Schema.String
Schema.Boolean
Schema.Option(Schema.Array(MarkedStructure))
Coordinate.Coordinate
none
-/
#guard_msgs in
#eval
  let context : JavaScript.Context :=
    { theory := `Fixture, mainModule := `Point, namingOf := fixtureNamingOf
      parametersOf := fun _ ↦ [], channels := false, runtime := .effect }
  IO.print ("\n".intercalate
    ([lowerSchema context .rational, lowerSchema context .string, lowerSchema context .boolean,
        lowerSchema context
          (.option (.array (.declared `MarkedStructure []))),
        lowerSchema context (.declared `Coordinate []),
        lowerSchema context (.stream .rational)].map
      fun schema ↦ (schema.map (·.print)).getD "none"))
