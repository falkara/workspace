module

public meta import Translator.Lean.Rule
meta import Lean.Meta.Basic
meta import Translator.Lean.ToCore.Declaration

/-!
# Declaration

The module defines the checks of the declarations of the core that the trees of a declaration
take: a type alias with a type parameter whose default value is a type constructor and another
whose default value is a type, a bundled structure whose extension has no translation, which it
leaves out, and a reason where a field has no type.

## Implementation Notes

The checks compare the declarations with their expected values by {lit}`#guard_msgs` on
{lit}`#eval`, as {lit}`#guard` emits no message on success, which the linter
{option}`linter.hashCommand` of Mathlib refuses.
-/

public section

open Translator Translator.Lean

/-- The rules of the formers that the checks read, as the list of the rules of the translator gives
them. -/
meta def formers : List Translator.Lean.Rule :=
  [(`Rat, 0, .rational), (`Option, 1, .option)].map fun (constant, arity, former) ↦
    { constant, arity, domain := .every, action := .type former }

/--
info: Except.ok (Translator.Core.Declaration.alias
  `Shelf
  { text := "A shelf.", addresses := [] }
  [{ name := "Box",
     kind := Translator.Core.ParameterKind.typeConstructor,
     default := some (Translator.Core.Argument.typeConstructor (Translator.Core.TypeConstructor.option)) },
   { name := "Item",
     kind := Translator.Core.ParameterKind.type,
     default := some (Translator.Core.Argument.type (Translator.Core.TypeTerm.rational)) }]
  (Translator.Core.TypeTerm.option (Translator.Core.TypeTerm.parameter "Item")))
-/
#guard_msgs in
#eval show Except String _ from
  (Declaration.toCore { rules := formers, identity := none }
    (.alias `Shelf { text := "A shelf.", addresses := [] }
      [{ name := "Box", kind := .typeConstructor
         default := some (.constant `Option [] (.const `Option [])) },
        { name := "Item", kind := .type, default := some (.constant `Rat [] (.const `Rat [])) }]
      (.constant `Option [.parameter "Item" (.const `Item [])] (.const `Option [])))).mapError
    (fun _ ↦ "refused")

/-- info: Except.ok none -/
#guard_msgs in
#eval
  (Declaration.toCore { rules := formers, identity := none }
    (.bundled `Shelf
      { text := "A shelf.", addresses := [] } { text := "Creates a shelf.", addresses := [] }
      (.own { text := "Creates a shelf from its fields.", addresses := [] }
        { text := "Tells whether a value is a shelf.", addresses := [] }) []
      (some (.constant `Nat [] (.const `Nat [])))
      [{ name := "item"
         documentation := { text := "The item.", addresses := [] }
         type := .constant `Rat [] (.const `Rat []) }])).map
    (fun
      | .bundled _ _ _ _ _ extended _ => extended
      | _ => none) |>.mapError (fun _ ↦ "refused")

/--
error: `Nat` has no declaration in TypeScript, as the theory never gives it a counterpart in TypeScript.
-/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  if let .error refusal := Declaration.toCore { rules := formers, identity := none }
      (.structure `Shelf
        { text := "A shelf.", addresses := [] } { text := "Creates a shelf.", addresses := [] } []
        [{ name := "count"
           documentation := { text := "The count.", addresses := [] }
           type := .constant `Nat [] (.const `Nat []) }]) then
    Lean.throwError refusal.render
