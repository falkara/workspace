/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Core.Term
public import Lean.Data.Json.FromToJson.Basic

/-!
# Json

The module defines the JSON of the terms of the core, the form in which a term of the core leaves
one program of the package for another.

## Implementation Notes

The instances for the terms of the core are derived by Lean, as the JSON is read back only by a
program of the package, which is built from the same declarations, so no form of it is stated for a
reader of another language.
-/

public section

namespace Translator.Core

/-- Gives the JSON of a character, the string of the character alone. -/
instance characterToJson : Lean.ToJson Char where
  toJson character := .str character.toString

/-- Reads a character from the string of the character alone. -/
instance characterFromJson : Lean.FromJson Char where
  fromJson? json := do
    -- The string that the JSON holds.
    let text ← json.getStr?
    match text.toList with
    | [character] => pure character
    | _ => throw s!"expected one character, got `{text}`"

deriving instance Lean.ToJson, Lean.FromJson for Primitive
deriving instance Lean.ToJson, Lean.FromJson for TypeTerm, TypeConstructor, Argument, NamedType
deriving instance Lean.ToJson, Lean.FromJson for InstantiationSource
deriving instance Lean.ToJson, Lean.FromJson for Pattern, Binder, Term

end Translator.Core
