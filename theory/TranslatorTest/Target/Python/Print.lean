module

meta import Translator.Target.Python.Name
meta import Translator.Target.Python.Print

/-!
# Print

The module defines the checks of the text of the syntax of Python and of its names. An operand takes
parentheses where it binds looser than its place: an operand of a comparison that is a comparison,
the base of a power that opens with a sign, the second operand of a difference that is a sum, and a
conditional inside any other expression. A module imports the modules of the standard library that
its functions name, a header of two lines gives two lines of a comment, and a documentation string
escapes its quotation marks and its backslashes. A name takes snake case, and no binding takes a
keyword of Python, a name of the standard library that the translator writes, or a character beyond
the letters, the digits, and the underscore of ASCII.

## Implementation Notes

The checks compare the result with its expected value by {lit}`#guard_msgs` on {lit}`#eval`, as
{lit}`#guard` emits no message on success, which the linter {option}`linter.hashCommand` of Mathlib
refuses.
-/

open Translator.Target.Python

/-- The names that the expressions of the checks read. -/
meta def a : Expression := .identifier "a"

/-- The second name that the expressions of the checks read. -/
meta def b : Expression := .identifier "b"

/--
info: (a == b) == a
(-a) ** -b
a - (a + b)
a - a - b
not (a and b) or a
(a if b else a) + b
not a == b
(a << b) + a
a ** b ** a
-/
#guard_msgs in
#eval show IO Unit from do
  for expression in [
      .compare .equal (.compare .equal a b) a,
      .binary .power (.negative a) (.negative b),
      .binary .subtract a (.binary .add a b),
      .binary .subtract (.binary .subtract a a) b,
      .or (.not (.and a b)) a,
      .binary .add (.conditional b a a) b,
      .not (.compare .equal a b),
      .binary .add (.binary .shiftLeft a b) a,
      .binary .power a (.binary .power b a)] do
    IO.println (Expression.print expression)

/--
info: # Written by a check.
# It has two lines.

import fractions
import math


def least(a: fractions.Fraction, b: bool) -> int:
    """Gives the \"least\" of a \\ b.

    See https://falkara.com
    """
    c = math.floor(a)
    return c if b else 0
-/
#guard_msgs in
#eval IO.print (Module.print {
  header := "Written by a check.\nIt has two lines."
  functions := [{
    documentation := "Gives the \"least\" of a \\ b."
    addresses := ["https://falkara.com"]
    name := "least"
    parameters := [("a", .fraction), ("b", .boolean)]
    result := .integer
    assignments := [("c", .library .floor [a])]
    value := .conditional b (.identifier "c") (.integer 0) }] })

/-- info: ["nth_root", "hour", "successor_state"] -/
#guard_msgs in
#eval ["nthRoot", "Hour", "successorState"].map snakeCaseOf

/-- info: [true, true, false, false, false, false, false, false] -/
#guard_msgs in
#eval ["hours", "_x1", "lambda", "max", "fractions", "1x", "", "é"].map isBindable
