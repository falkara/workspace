/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Falkara.Copyedit.Word

/-!
# Apostrophe

The module defines the two uses of an apostrophe that the copyediting rules refuse: a contraction,
which rule L-ORT-2 writes out in full, and a possessive, which rule L-SYN-1 says with a preposition
outside a name that a field gives.

## Implementation Notes

A contraction is a word that ends with one of the endings of a contraction in English, or a word
of the closed list of the pronouns and the adverbs that contract with "is", "has", or "us" to a
word that ends with an apostrophe and an s, as a noun followed by an apostrophe and an s is a
possessive.

A possessive is a word that ends with an apostrophe and an s and is no contraction, or a word that
ends with an s and an apostrophe and starts with no apostrophe, as a word that starts with an
apostrophe is quoted. A name that a field gives, such as Newton's method, is data that the text
cites, so the check takes the words of such names as a list.
-/

@[expose] public section

namespace Falkara.Copyedit

/-- The endings of a contraction in English that no possessive takes: those of "not", "are",
"have", "will", "am", and "would" or "had".

{cite "falcon2026copyedit"}[L-ORT-2] -/
def contractionEndings : List (List Char) :=
  ["n't".toList, "'re".toList, "'ve".toList, "'ll".toList, "'m".toList, "'d".toList]

/-- The contractions of a pronoun or an adverb with "is", "has", or "us" that end with an
apostrophe and an s.

{cite "falcon2026copyedit"}[L-ORT-2] -/
def contractionsWithS : List (List Char) :=
  ["it's", "that's", "there's", "here's", "what's", "who's", "where's", "how's", "he's", "she's",
    "let's"].map String.toList

/-- Tells whether a word is a contraction.

{cite "falcon2026copyedit"}[L-ORT-2] -/
def isContraction (word : List Char) : Bool :=
  contractionEndings.any (fun ending ↦ ending.isSuffixOf word) || contractionsWithS.contains word

/-- Tells whether a word is a possessive, a word that ends with an apostrophe and an s and is no
contraction, or a word that ends with an s and an apostrophe and starts with no apostrophe.

{cite "falcon2026copyedit"}[L-SYN-1] -/
def isPossessive (word : List Char) : Bool :=
  ("'s".toList.isSuffixOf word && !isContraction word) ||
    ("s'".toList.isSuffixOf word && word.head? != some '\'')

/-- Tells whether a text writes out every contraction in full as rule L-ORT-2 of the copyediting
rules requires.

{cite "falcon2026copyedit"}[L-ORT-2] -/
def hasNoContraction (text : String) : Bool :=
  !(wordsOf text.toList).any isContraction

/-- Tells whether a text says every possessive with a preposition as rule L-SYN-1 of the
copyediting rules requires, but the words of the names that a field gives.

{cite "falcon2026copyedit"}[L-SYN-1] -/
def hasNoPossessive (names : List String) (text : String) : Bool :=
  let allowed := (names.flatMap fun name ↦ wordsOf name.toList)
  !(wordsOf text.toList).any fun word ↦ isPossessive word && !allowed.contains word

end Falkara.Copyedit
