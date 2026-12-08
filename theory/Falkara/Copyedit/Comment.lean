/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Init -- shake: keep

/-!
# Comment

The module defines which declarations carry a documentation comment, as rule C-GEN-1 of the
copyediting rules requires, how the comment on a declaration opens by the kind of the declaration,
as rules C-GEN-3 and C-GEN-4 require, the comment on a schema, which rule C-GEN-5 derives from the
comment on the type that the schema describes, and the comments that silence a tool, which rule
C-GEN-8 refuses.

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

/-- Tells whether a declaration carries a documentation comment as rule C-GEN-1 of the copyediting
rules requires, exactly when its module exports it.

{cite "falcon2026copyedit"}[C-GEN-1] -/
def isDocumentedAsRequired (exported documented : Bool) : Bool :=
  exported == documented

/-- The markers that open a comment or a line of code that silences a linter, a type checker, or a
formatter.

{cite "falcon2026copyedit"}[C-GEN-8] -/
def suppressionMarkers : List (List Char) :=
  ["eslint-disable", "oxlint-disable", "@ts-ignore", "@ts-expect-error", "@ts-nocheck",
    "prettier-ignore", "oxfmt-ignore", "biome-ignore", "@[nolint", "set_option linter."].map
    String.toList

/-- Tells whether a comment or a line of code silences a linter, a type checker, or a formatter,
which rule C-GEN-8 of the copyediting rules refuses, as its text after the spaces that open it opens
with a marker of a suppression.

{cite "falcon2026copyedit"}[C-GEN-8] -/
def isSuppression (text : String) : Bool :=
  let opening := text.toList.dropWhile fun character ↦ character == ' '
  suppressionMarkers.any fun marker ↦ marker.isPrefixOf opening

end Falkara.Copyedit
