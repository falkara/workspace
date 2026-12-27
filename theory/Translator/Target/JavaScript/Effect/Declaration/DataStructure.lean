/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Refusal
public import Translator.Target.JavaScript.Lowering.Type

import Translator.Target.JavaScript.Effect.Declaration.Basic
import Translator.Target.JavaScript.Effect.Schema
import Translator.Target.JavaScript.Lowering.Declaration.Basic

/-!
# Data Structure

The module defines the declarations of TypeScript that a structure of data of the core takes in
Effect: a schema of Effect branded by its name, with a field for every field of the structure, as
{lit}`Schema.Struct({ X: Schema.Rational, … }).pipe(Schema.brand('Tristimulus'))`, a type of the
same name for what the schema decodes, a constructor that checks a value by the schema, a
constructor that brands a value by {lit}`Brand.nominal`, and a guard.

## Implementation Notes

A structure of data takes a schema in place of a type alone, so a value from outside the package
takes the brand of the structure only by decoding, which checks every field, and a brand of Effect,
as two structures with the same fields, such as a color and a change of a color, stay apart in
TypeScript only by their brands. It takes the two constructors that Effect gives a type of its own,
as {lit}`Rational.make` and {lit}`Rational.makeUnsafe`.
-/

public section

namespace Translator.Target.JavaScript.Effect

/-- Gives the declarations of TypeScript that a structure of data takes, given its naming, its name
in Lean, its documentation and that of its schema and its constructor, and its fields, or refuses
where a field holds a type that takes no schema. -/
def lowerDataStructure (context : Context) (naming : Naming) (name : Lean.Name)
    (documentation schema constructor : Core.Documentation)
    (fields : List (Core.Field Core.TypeTerm)) : Except Refusal (List JavaScript.Statement) := do
  let typeName := typeNameOf naming
  -- The reading gives a structure of data types of data alone, so the refusal tells a declaration
  -- that no reading gave.
  let members ← fields.mapM fun field ↦ do
    let some type := lowerSchema context field.type | throw (Refusal.noSchema name)
    return JavaScript.Property.mk (some (documentationOf field.documentation)) field.name type
  return [.constant (some (documentationOf schema)) true typeName none
      (.call
        (.member (.call (.symbol (.effect "Schema" "Struct")) [.object members]) "pipe")
        [.call (.symbol (.effect "Schema" "brand")) [.literal (.string typeName)]]),
    .typeAlias (some (documentationOf documentation)) true typeName []
      (.query (.qualified typeName "Type"))] ++
    schemaConstructorsOf naming typeName "fields" (documentationOf constructor) ++
    [schemaGuardOf typeName (documentationOf constructor)]

end Translator.Target.JavaScript.Effect
