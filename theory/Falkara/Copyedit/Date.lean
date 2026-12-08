/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Init -- shake: keep
public import Std.Time.Date.Unit.Month
public import Std.Time.Date.Unit.Year

import Falkara.Linter

import all Std.Time.Date.Unit.Month
import all Std.Time.Date.Unit.Year

/-!
# Date

The module defines the dates and the times of day that rule L-ORT-6 of the copyediting rules allows
a text to state as the complete calendar dates and the times of day of ISO 8601 in its extended
format: a date of the Gregorian calendar, a time of day in UTC with the mark Z, either joined by the
time designator T, and a local time of day with its time shift from UTC, which the rule allows in a
step of a tutorial or a how-to guide alone.

## Implementation Notes

The conditions read a text as a list of characters, as the kernel of Lean reduces a list and gets
stuck on the functions of a string that walk its bytes.

A date takes a year of four digits, as a year of more digits takes an expanded representation,
which needs an agreement between the partners of an interchange that a text never states.

A time of day takes the hour and the minute, and the second where the text states it, as the rule
writes the time of day without seconds. The second reaches 60, as UTC inserts a leap second as the
sixtieth second of a minute. The beginning of the day takes the hour 00 alone and never 24.

The length of a month comes from the standard library of Lean, which gives February 29 days in a
leap year of the Gregorian calendar.
-/

@[expose] public section

namespace Falkara.Copyedit

/-- Gives the number that one or more decimal digits write, and nothing for any other text. -/
@[nolint sourced] -- A reading of a numeral, which the kernel of Lean reduces.
def numberOf (digits : List Char) : Option Nat :=
  if !digits.isEmpty && digits.all Char.isDigit then
    some (digits.foldl (fun number digit ↦ 10 * number + (digit.toNat - '0'.toNat)) 0)
  else
    none

/-- Tells whether a year, a month, and a day of the month name a day of the Gregorian calendar, a
month from 1 to 12 and a day from 1 to the length of the month in the year.

{cite "iso2019date"}[4.2.1] -/
def isCalendarDay (year month day : Nat) : Bool :=
  if bounds : 1 ≤ month ∧ month ≤ 12 then
    1 ≤ day &&
      day ≤ (Std.Time.Month.Ordinal.days (Std.Time.Year.Offset.isLeap (year : Int))
        (Std.Time.Month.Ordinal.ofNat month bounds)).val.toNat
  else
    false

/-- Tells whether a text is a complete calendar date in the extended format, a year of four digits,
a month of two digits, and a day of two digits joined by hyphens, which name a day of the Gregorian
calendar.

{cite "iso2019date"}[5.2.2.1] -/
def isCalendarDate : List Char → Bool
  | [y₁, y₂, y₃, y₄, '-', m₁, m₂, '-', d₁, d₂] =>
    match numberOf [y₁, y₂, y₃, y₄], numberOf [m₁, m₂], numberOf [d₁, d₂] with
    | some year, some month, some day => isCalendarDay year month day
    | _, _, _ => false
  | _ => false

/-- Tells whether a text is a time of day in the extended format, an hour from 00 to 23 and a
minute from 00 to 59, each of two digits joined by a colon, followed by an optional second from 00
to 60 after a colon.

{cite "iso2019date"}[5.3.1] -/
def isTimeOfDay : List Char → Bool
  | [h₁, h₂, ':', m₁, m₂] =>
    match numberOf [h₁, h₂], numberOf [m₁, m₂] with
    | some hour, some minute => hour ≤ 23 && minute ≤ 59
    | _, _ => false
  | [h₁, h₂, ':', m₁, m₂, ':', s₁, s₂] =>
    match numberOf [h₁, h₂], numberOf [m₁, m₂], numberOf [s₁, s₂] with
    | some hour, some minute, some second => hour ≤ 23 && minute ≤ 59 && second ≤ 60
    | _, _, _ => false
  | _ => false

/-- Tells whether a text is a time of day in UTC, a time of day followed by the UTC designator Z.

{cite "iso2019date"}[5.3.3] -/
def isUtcTimeOfDay (time : List Char) : Bool :=
  time.getLast? == some 'Z' && isTimeOfDay time.dropLast

/-- Tells whether a text is a time shift between the local time scale and UTC in the extended
format, a plus or a minus sign followed by an hour from 00 to 23 and a minute from 00 to 59 joined
by a colon.

{cite "iso2019date"}[5.3.4.1] -/
def isTimeShift : List Char → Bool
  | [sign, h₁, h₂, ':', m₁, m₂] =>
    (sign == '+' || sign == '-') &&
      match numberOf [h₁, h₂], numberOf [m₁, m₂] with
      | some hour, some minute => hour ≤ 23 && minute ≤ 59
      | _, _ => false
  | _ => false

/-- Tells whether a text is a local time of day with the time shift between the local time scale
and UTC, a time of day followed by a time shift.

{cite "iso2019date"}[5.3.4.2] -/
def isLocalTimeOfDay (time : List Char) : Bool :=
  isTimeOfDay (time.take (time.length - 6)) && isTimeShift (time.drop (time.length - 6))

/-- Tells whether a text is a complete date and time of day in UTC, a calendar date and a time of
day in UTC joined by the time designator T.

{cite "iso2019date"}[5.4.2] -/
def isUtcDateAndTime (text : List Char) : Bool :=
  text.getD 10 ' ' == 'T' && isCalendarDate (text.take 10) && isUtcTimeOfDay (text.drop 11)

/-- Tells whether a text states a date or a time of day as rule L-ORT-6 of the copyediting rules
allows outside a step of a tutorial or a how-to guide, a calendar date, a time of day in UTC, or a
date and time of day in UTC.

{cite "falcon2026copyedit"}[L-ORT-6] -/
def isDateOrTime (text : String) : Bool :=
  isCalendarDate text.toList || isUtcTimeOfDay text.toList || isUtcDateAndTime text.toList

/-- Tells whether a text states a date or a time of day as rule L-ORT-6 of the copyediting rules
allows in a step of a tutorial or a how-to guide, which allows a local time of day with its time
shift beside every form that it allows elsewhere.

{cite "falcon2026copyedit"}[L-ORT-6] -/
def isDateOrTimeInStep (text : String) : Bool :=
  isDateOrTime text || isLocalTimeOfDay text.toList

/-- February 29 is a day of a year exactly when the year is a leap year of the Gregorian calendar,
$`\mathrm{isCalendarDay}(y, 2, 29) \iff \mathrm{isLeap}(y)`. -/
theorem isCalendarDay_february (year : Nat) :
    isCalendarDay year 2 29 = Std.Time.Year.Offset.isLeap (year : Int) := by
  unfold isCalendarDay
  generalize Std.Time.Year.Offset.isLeap (year : Int) = leap
  cases leap <;> decide +kernel

end Falkara.Copyedit
