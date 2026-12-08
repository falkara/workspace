/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Falkara.Copyedit.Word

import Falkara.Linter

/-!
# Number

The module defines the numbers that rule L-ORT-4 of the copyediting rules allows a text to state as
the SI Brochure formats them: a decimal point as the decimal marker, the digits on either side of it
in groups of three separated by a thin space where that side holds five or more digits, and a space
between a number and the symbol of percent.

## Implementation Notes

The conditions read a text as a list of characters, as the kernel of Lean reduces a list and gets
stuck on the functions of a string that walk its bytes.

The digits group on each side of the decimal marker apart, as the SI Brochure counts the digits
before and after the decimal marker apart, whereas the rule speaks of a number of five or more
digits. A side of four digits stays whole, as the SI Brochure isolates no single digit.

A numeral of a text is a maximal run of digits, periods, commas, and thin spaces that starts with a
digit, without the periods and the commas that end it, as those end a sentence or an item of a
list. A numeral with two or more periods is no number, such as a version or an address, and the
checks leave it to the rules of its kind.

The rule writes a number before a unit with a space as well, which the module leaves out, as a
letter after a digit is no unit in a name such as a dimension, and the symbols of the units are data
of their own.
-/

@[expose] public section

namespace Falkara.Copyedit

/-- The thin space, the character U+2009, which separates the groups of digits of a number.

{cite "bipm2019international"}[5.4.4] -/
def thinSpace : Char := ' '

/-- Tells whether the digits before the decimal marker are grouped, a whole run of one to four
digits, or five or more digits in groups separated by thin spaces, of which the first holds one to
three digits and every other three.

{cite "bipm2019international"}[5.4.4] -/
def isGroupedIntegerPart (integerPart : List Char) : Bool :=
  match splitBy (· == thinSpace) integerPart with
  | [] => false
  | [whole] => 1 ≤ whole.length && whole.length ≤ 4 && whole.all Char.isDigit
  | first :: rest =>
    1 ≤ first.length && first.length ≤ 3 && 5 ≤ first.length + 3 * rest.length &&
      first.all Char.isDigit && rest.all fun group ↦ group.length == 3 && group.all Char.isDigit

/-- Tells whether the digits after the decimal marker are grouped, a whole run of one to four
digits, or five or more digits in groups separated by thin spaces, of which the last holds one to
three digits and every other three.

{cite "bipm2019international"}[5.4.4] -/
def isGroupedFractionalPart (fractionalPart : List Char) : Bool :=
  isGroupedIntegerPart fractionalPart.reverse

/-- Tells whether a numeral is a number as the SI Brochure formats it, an integer part and an
optional fractional part after a decimal point, each grouped.

{cite "bipm2019international"}[5.4.4] -/
def isFormattedNumeral (numeral : List Char) : Bool :=
  match splitBy (· == '.') numeral with
  | [integerPart] => isGroupedIntegerPart integerPart
  | [integerPart, fractionalPart] =>
    isGroupedIntegerPart integerPart && isGroupedFractionalPart fractionalPart
  | _ => true

/-- Tells whether a character can stand in a numeral, a digit, a period, a comma, or a thin space.
-/
@[nolint sourced] -- A reading of a text into numerals, which the module chooses.
def isNumeralCharacter (character : Char) : Bool :=
  character.isDigit || character == '.' || character == ',' || character == thinSpace

/-- Gives the numerals of a text, every maximal run of numeral characters that starts with a digit,
without the periods, the commas, and the thin spaces that end it. -/
@[nolint sourced] -- A reading of a text into numerals, which the module chooses.
def numeralsOf (text : List Char) : List (List Char) :=
  ((splitBy (fun character ↦ !isNumeralCharacter character) text).map fun run ↦
      ((run.dropWhile fun character ↦ !character.isDigit).reverse.dropWhile
        fun character ↦ !character.isDigit).reverse).filter
    fun numeral ↦ !numeral.isEmpty

/-- Tells whether a text writes a digit right before the symbol of percent, which takes a space
before it.

{cite "bipm2019international"}[5.4.7] -/
def hasUnspacedPercent : List Char → Bool
  | first :: second :: rest =>
    (first.isDigit && second == '%') || hasUnspacedPercent (second :: rest)
  | _ => false

/-- Tells whether a text writes every number as rule L-ORT-4 of the copyediting rules allows, every
numeral formatted and every symbol of percent after a space.

{cite "falcon2026copyedit"}[L-ORT-4] -/
def hasFormattedNumbers (text : String) : Bool :=
  (numeralsOf text.toList).all isFormattedNumeral && !hasUnspacedPercent text.toList

end Falkara.Copyedit
