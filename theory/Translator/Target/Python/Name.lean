/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

meta import Mathlib.Init -- shake: keep

/-!
# Name

The module defines the names of Python: the names that a function, a parameter, or an assignment may
take, and the form of a name in snake case.

## Implementation Notes

A name holds letters of ASCII, digits, and underscores alone, although Python takes further letters
of Unicode, as Python reads two names whose normal forms are equal as one name.
-/

@[expose] public section

namespace Translator.Target.Python

/-- The names that no binding takes: the keywords of Python, the constant {lit}`__debug__`, which
Python refuses to assign, and the names of the standard library that the translator writes. -/
def reservedNames : List String :=
  ["False", "None", "True", "and", "as", "assert", "async", "await", "break", "class", "continue",
    "def", "del", "elif", "else", "except", "finally", "for", "from", "global", "if", "import",
    "in", "is", "lambda", "nonlocal", "not", "or", "pass", "raise", "return", "try", "while",
    "with", "yield", "__debug__", "abs", "bool", "fractions", "int", "math", "max", "min"]

/-- Tells whether a binding may take a name. -/
def isBindable (name : String) : Bool :=
  (match name.toList with
    | [] => false
    | first :: rest => (first.isAlpha || first == '_') &&
      rest.all fun character ↦ character.isAlphanum || character == '_') &&
    !reservedNames.contains name

/-- Gives a name in camel case or in Pascal case in snake case, such as {lit}`nth_root` for
{lit}`nthRoot`. -/
def snakeCaseOf (name : String) : String :=
  match name.toList with
  | [] => ""
  | first :: rest => String.ofList (first.toLower :: rest.flatMap fun character ↦
      if character.isUpper then ['_', character.toLower] else [character])

end Translator.Target.Python
