/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Falkara.Copyedit.Apostrophe

/-!
# Negation

The module defines the count of the negating words of a sentence, of which rule L-SEM-3 of the
copyediting rules allows one at most.

## Implementation Notes

A negating word is a word of the closed list of the negators of English, "without", or a
contraction with "not". A negating prefix, such as the prefix of "infrequently", is left out, as
telling it from the same letters at the start of a word, such as those of "into", takes a lexicon of
the words with the prefix, so the count gives a lower bound of the negations that the rule counts.
-/

@[expose] public section

namespace Falkara.Copyedit

/-- The negating words of English that the count takes: the negators and "without".

{cite "falcon2026copyedit"}[L-SEM-3] -/
def negatingWords : List (List Char) :=
  ["not", "no", "never", "none", "nobody", "nothing", "nowhere", "neither", "nor", "cannot",
    "without"].map String.toList

/-- Tells whether a word is a negating word or a contraction with "not".

{cite "falcon2026copyedit"}[L-SEM-3] -/
def isNegatingWord (word : List Char) : Bool :=
  negatingWords.contains word || "n't".toList.isSuffixOf word

/-- Gives the number of the negating words of a sentence.

{cite "falcon2026copyedit"}[L-SEM-3] -/
def negationCountOf (sentence : List Char) : Nat :=
  ((wordsOf sentence).filter isNegatingWord).length

/-- Tells whether every sentence of a text carries one negating word at most, as rule L-SEM-3 of
the copyediting rules requires.

{cite "falcon2026copyedit"}[L-SEM-3] -/
def hasSingleNegations (text : String) : Bool :=
  (sentencesOf text.toList).all fun sentence ↦ negationCountOf sentence ≤ 1

end Falkara.Copyedit
