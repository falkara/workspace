/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Lowering.Type

/-!
# Schema

The module defines the schema of Effect that a type of the core takes where it is a type of data,
which decodes a value of the type: {lit}`Schema.Rational`, {lit}`Schema.String`, and
{lit}`Schema.Boolean` for the rational numbers, the strings, and the booleans,
{lit}`Schema.Option` and {lit}`Schema.Array` applied to the schema of the element for the options
and the arrays, and the name of a declaration without arguments for the schema that the
declaration defines. Every other type takes none.
-/

public section

namespace Translator.Target.JavaScript.Effect

/-- Gives the expression of TypeScript that writes the schema of Effect that a type of the core
takes in a file of a module of the theory, or none where the type is no type of data. -/
def lowerSchema (context : Context) : Core.TypeTerm → Option JavaScript.Expression
  | .rational => some (.symbol (.effect "Schema" "Rational"))
  | .string => some (.symbol (.effect "Schema" "String"))
  | .boolean => some (.symbol (.effect "Schema" "Boolean"))
  | .option element =>
    return .call (.symbol (.effect "Schema" "Option")) [← lowerSchema context element]
  | .array element =>
    return .call (.symbol (.effect "Schema" "Array")) [← lowerSchema context element]
  | .declared reference [] =>
    match nameOf context reference with
    | .identifier name => some (.identifier name)
    | .qualified qualifier name => some (.member (.identifier qualifier) name)
    | .symbol symbol => some (.symbol symbol)
  | _ => none

end Translator.Target.JavaScript.Effect
