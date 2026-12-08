/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Init -- shake: keep

/-!
# Comment

The module defines how the comment on a declaration opens by the kind of the declaration, as rules
C-GEN-3 and C-GEN-4 of the copyediting rules require, and the comment on a schema, which rule
C-GEN-5 derives from the comment on the type that the schema describes.

## Implementation Notes

The opening of the comment on a function is checked by conditions that every verb in the third
person meets and some other words meet as well: its first word ends with an s, as every verb of
English but a modal verb does in the third person singular, is no article, and is none of the name
of the function, its form with an s, and its form with es. The check thus refuses every opening
that the rule refuses by its form alone, and a noun in the plural passes it.
-/

@[expose] public section

namespace Falkara.Copyedit

/-- A kind of a declaration that a comment stands on, which decides how the comment opens.

{cite "falcon2026copyedit"}[C-GEN-3] -/
inductive Declaration where
  /-- A declared type, whose comment opens with an indefinite article. -/
  | type
  /-- A declared field, whose comment opens with the definite article. -/
  | field
  /-- A declared value, whose comment opens with the definite article. -/
  | value
  /-- A function, whose comment opens with a verb in the third person. -/
  | function (name : String)
  deriving DecidableEq

/-- Gives the first word of a text, as it is written.

{cite "falcon2026copyedit"}[C-GEN-3] -/
def firstWordOf (text : List Char) : List Char :=
  text.takeWhile fun character ↦ character != ' '

/-- Tells whether the first word of a comment opens the comment on a declaration of a kind: "A" or
"An" on a type, "The" on a field or a value, and a verb in the third person other than the name of
the function on a function.

{cite "falcon2026copyedit"}[C-GEN-3] -/
def hasOpening (declaration : Declaration) (comment : String) : Bool :=
  let word := firstWordOf comment.toList
  match declaration with
  | .type => word == "A".toList || word == "An".toList
  | .field | .value => word == "The".toList
  | .function name =>
    let lowercase := word.map Char.toLower
    let base := name.toList.map Char.toLower
    word.getLast? == some 's' && !["a", "an", "the"].any (·.toList == lowercase) &&
      ![base, base ++ ['s'], base ++ ['e', 's']].contains lowercase

/-- Gives the comment on a schema from the comment on the type that the schema describes: "A schema
of" followed by that comment with its first letter in lowercase.

{cite "falcon2026copyedit"}[C-GEN-5] -/
def schemaCommentOf (typeComment : String) : String :=
  match typeComment.toList with
  | [] => "A schema of"
  | first :: rest => String.ofList ("A schema of ".toList ++ first.toLower :: rest)

/-- Tells whether the comment on a schema reads as rule C-GEN-5 of the copyediting rules derives it
from the comment on the type that the schema describes.

{cite "falcon2026copyedit"}[C-GEN-5] -/
def isSchemaComment (schemaComment typeComment : String) : Bool :=
  schemaComment.toList == (schemaCommentOf typeComment).toList

end Falkara.Copyedit
