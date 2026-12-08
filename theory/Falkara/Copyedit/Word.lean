/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Init -- shake: keep

import Falkara.Linter

/-!
# Word

The module defines the words and the sentences of a text, which the rules of the copyediting rules
that speak of a word or of a sentence read the text by.

## Implementation Notes

A word is a maximal run of ASCII letters and apostrophes, as the rules speak of the words of
American English, and a letter outside ASCII ends a word. The apostrophe is either the typewriter
apostrophe or the right single quotation mark, as a text sets either.

A sentence ends at a period, a question mark, or an exclamation mark, so an abbreviation with a
period ends a sentence as well, which splits a statement into parts that each carry no more
negations than the statement.
-/

@[expose] public section

namespace Falkara.Copyedit

/-- Gives the runs of characters of a text between the characters that a condition holds of, every
run included, the empty ones as well. -/
@[nolint sourced] -- A splitting of a list, which the kernel of Lean reduces in every module.
def splitBy (isSeparator : Char → Bool) (text : List Char) : List (List Char) :=
  text.foldr (fun character runs ↦
    if isSeparator character then [] :: runs
    else match runs with
      | run :: rest => (character :: run) :: rest
      | [] => [[character]]) [[]]

/-- Tells whether a character is an apostrophe, the typewriter apostrophe or the right single
quotation mark. -/
@[nolint sourced] -- A reading of a text into words, which the module chooses.
def isApostrophe (character : Char) : Bool :=
  character == '\'' || character == '’'

/-- Tells whether a character belongs to a word, an ASCII letter or an apostrophe. -/
@[nolint sourced] -- A reading of a text into words, which the module chooses.
def isWordCharacter (character : Char) : Bool :=
  character.isAlpha || isApostrophe character

/-- Gives the words of a text in lowercase, every maximal run of word characters, with every
apostrophe written as the typewriter apostrophe. -/
@[nolint sourced] -- A reading of a text into words, which the module chooses.
def wordsOf (text : List Char) : List (List Char) :=
  ((splitBy (fun character ↦ !isWordCharacter character) text).filter
      fun word ↦ !word.isEmpty).map
    fun word ↦ word.map fun character ↦
      if isApostrophe character then '\'' else character.toLower

/-- Gives the sentences of a text, every run of characters up to a period, a question mark, or an
exclamation mark. -/
@[nolint sourced] -- A reading of a text into sentences, which the module chooses.
def sentencesOf (text : List Char) : List (List Char) :=
  splitBy (fun character ↦ character == '.' || character == '?' || character == '!') text

end Falkara.Copyedit
