/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.Python.Syntax

import Translator.Target.Python.Print

/-!
# Test

The module defines the syntax and the text of a file of tests of Python, which checks the functions
of a module by {lit}`unittest` of the standard library.

## Implementation Notes

A check compares the types of two values beside the values, as Python holds {lit}`1`, {lit}`True`,
and {lit}`fractions.Fraction(1)` to be equal.
-/

public section

namespace Translator.Target.Python

/-- A check of a test: an expression and the expression of the value that it takes. -/
structure Check where
  /-- The expression that the check evaluates. -/
  actual : Expression
  /-- The expression of the value that the first takes. -/
  expected : Expression
  deriving Repr, BEq

/-- A test, a method of a test case. -/
structure Test where
  /-- The name of the test after {lit}`test_`. -/
  name : String
  /-- The paragraph of the documentation string. -/
  documentation : String
  /-- The checks of the test in order. -/
  checks : List Check
  deriving Repr, BEq

/-- A file of tests of a module. -/
structure TestModule where
  /-- The text of the comment that opens the file. -/
  header : String
  /-- The name of the module whose functions the tests call, each after the name of the module. -/
  module : String
  /-- The tests in order. -/
  tests : List Test
  deriving Repr, BEq

/-- Gives the text of a test. -/
def Test.print (test : Test) : String :=
  String.join (s!"    def test_{test.name}(self) -> None:\n" ::
    s!"    {printDocumentation test.documentation []}" ::
    test.checks.map fun check ↦
      s!"        self.check({check.actual.print}, {check.expected.print})\n")

/-- Gives the text of a file of tests. -/
def TestModule.print (module : TestModule) : String :=
  let called := Expression.libraryFunctionsAll
    (module.tests.flatMap fun test ↦ test.checks.flatMap fun check ↦ [check.actual, check.expected])
  let imports := (if called.contains .fraction then ["fractions"] else []) ++
    (if called.contains .floor || called.contains .ceiling then ["math"] else []) ++ ["unittest"]
  String.join [s!"# {module.header.replace "\n" "\n# "}\n\n",
    String.join (imports.map (s!"import {·}\n")), s!"\nimport {module.module}\n\n\n",
    "class Tests(unittest.TestCase):\n",
    "    \"\"\"Checks every function at values that the kernel of Lean computes.\"\"\"\n\n",
    "    def check(self, actual: object, expected: object) -> None:\n",
    "        \"\"\"Checks that two values are equal and of one type.\"\"\"\n",
    "        self.assertIs(type(actual), type(expected))\n",
    "        self.assertEqual(actual, expected)\n\n",
    "\n".intercalate (module.tests.map (·.print)),
    "\n\nif __name__ == \"__main__\":\n    unittest.main()\n"]

end Translator.Target.Python
