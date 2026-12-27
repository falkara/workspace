/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Core.Specification
public import Lean.Data.Json.FromToJson.Basic

/-!
# Json

The module defines the JSON of the terms, the declarations, and the specifications of the core, the
form in which the core leaves one program of the package for another.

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
deriving instance Lean.ToJson, Lean.FromJson for Documentation, ParameterKind, TypeParameter, Field

/-- Gives the JSON of an ordering, the word of its constructor. -/
instance orderingToJson : Lean.ToJson Ordering where
  toJson
    | .lt => "lt"
    | .eq => "eq"
    | .gt => "gt"

/-- Reads an ordering from the word of its constructor. -/
instance orderingFromJson : Lean.FromJson Ordering where
  fromJson?
    | .str "lt" => .ok .lt
    | .str "eq" => .ok .eq
    | .str "gt" => .ok .gt
    | json => .error s!"no ordering: {json.compress}"

deriving instance Lean.ToJson, Lean.FromJson for Value
deriving instance Lean.ToJson, Lean.FromJson for FunctionMonad, Body, Morphism, Law, Record, Root
deriving instance Lean.ToJson, Lean.FromJson for Declaration
deriving instance Lean.ToJson, Lean.FromJson for Draw
deriving instance Lean.ToJson, Lean.FromJson for InstanceArgument
deriving instance Lean.ToJson, Lean.FromJson for LawInstance
deriving instance Lean.ToJson, Lean.FromJson for InstanceLaw, Variable, Hypothesis, Comparison
deriving instance Lean.ToJson, Lean.FromJson for Specification

/-- Gives the JSON of a value of a sum, an object with its summand under {lit}`left` or
{lit}`right`. -/
instance sumToJson {α β : Type} [Lean.ToJson α] [Lean.ToJson β] : Lean.ToJson (α ⊕ β) where
  toJson
    | .inl left => .mkObj [("left", Lean.toJson left)]
    | .inr right => .mkObj [("right", Lean.toJson right)]

/-- Reads a value of a sum from the object with its summand. -/
instance sumFromJson {α β : Type} [Lean.FromJson α] [Lean.FromJson β] :
    Lean.FromJson (α ⊕ β) where
  fromJson? json :=
    match json.getObjVal? "left" with
    | .ok left => .inl <$> Lean.fromJson? left
    | .error _ => do return .inr (← Lean.fromJson? (← json.getObjVal? "right"))

deriving instance Lean.ToJson, Lean.FromJson for Expected, FunctionVector

end Translator.Core
