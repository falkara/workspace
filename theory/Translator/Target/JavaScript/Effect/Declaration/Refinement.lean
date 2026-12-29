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
# Refinement

The module defines the declarations of TypeScript that a refinement of the core takes in Effect: the
schema of its type with a filter that calls its condition, the function of the theory, and the
brand of its name, a type of the same name, and the two constructors of a type with a schema.

## Implementation Notes

A refinement takes the two constructors that Effect gives a type of its own, as
{lit}`Rational.make` and {lit}`Rational.makeUnsafe`, and no guard, as its condition is a predicate
that the theory exports under the name that the guard would take.
-/

public section

namespace Translator.Target.JavaScript.Effect

/-- Gives the declarations of TypeScript that a refinement takes, given its naming, its name in Lean,
its documentation and that of its schema, the type that it refines, and its condition, or refuses
where the type takes no schema. -/
def lowerRefinement (context : Context) (naming : Naming) (name : Lean.Name)
    (documentation schema : Core.Documentation) (base : Core.TypeTerm) (condition : Lean.Name) :
    Except Refusal (List JavaScript.Statement) := do
  let typeName := typeNameOf naming
  -- The reading gives a refinement a type of data alone, so the refusal tells a declaration that
  -- no reading gave.
  let some baseSchema := lowerSchema context base | throw (Refusal.noSchema name)
  return [.constant (some (documentationOf schema)) true typeName none
      (.call (.member baseSchema "pipe")
        [.call (.symbol (.effect "Schema" "check"))
            [.call (.symbol (.effect "Schema" "makeFilter"))
              [theoryMemberOf context.theory context.mainModule (context.namingOf condition)
                (valueNameOf (context.namingOf condition))]],
          .call (.symbol (.effect "Schema" "brand")) [.literal (.string typeName)]]),
    .typeAlias (some (documentationOf documentation)) true typeName []
      (.query (.qualified typeName "Type"))] ++
    schemaConstructorsOf naming typeName "value" (documentationOf documentation)

end Translator.Target.JavaScript.Effect
