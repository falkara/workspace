/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

import Translator.Source.Lean.Export.Command

/-!
# Dial

The module defines functions of a dial over booleans, natural numbers, integers, and rational
numbers alone, which the checks of the translator write in a target that takes no other type: the
hour that a dial shows, with a theorem of it, which such a target leaves out, the turn of its hand,
which calls the function before it, the minutes that remain, and the reach of its hand.
-/

@[expose] public section

namespace Geometry

/-- Gives the hour that a dial shows after a number of minutes. -/
def hourOf (minutes : Int) : Int :=
  let hours := minutes.fdiv 60
  hours % 12

export_api hourOf
  r"Gives the hour that a dial shows after a number of minutes."

/-- The hour that a dial shows is less than 12. -/
theorem hourOf_lt (minutes : Int) : hourOf minutes < 12 :=
  Int.emod_lt_of_pos _ (by decide)

export_api hourOf_lt
  r"The hour that a dial shows is less than 12."

/-- Gives the part of a turn that the hand of a dial makes to an hour. -/
def turnOf (minutes : Int) : Rat :=
  (hourOf minutes : Rat) / 12

export_api turnOf
  r"Gives the part of a turn that the hand of a dial makes to an hour."

/-- Gives the minutes that remain of a number of minutes after those that passed. -/
def minutesLeft (total passed : Nat) : Nat :=
  total - passed

export_api minutesLeft
  r"Gives the minutes that remain of a number of minutes after those that passed."

/-- Gives the length of a hand scaled by a power, and at least 1. -/
def reachOf (length : Rat) (power : Int) : Rat :=
  max (length ^ power) 1

export_api reachOf
  r"Gives the length of a hand scaled by a power, and at least 1."

end Geometry
