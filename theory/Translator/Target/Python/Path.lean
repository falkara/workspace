/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.Python.Refusal

import Translator.Target.Python.Name

/-!
# Path

The module defines the name that a module of the theory of a package takes in Python: the words of
the name of the module after the namespace of the theory, in snake case and joined by underscores,
such as {lit}`scaling` for {lit}`Falkara.Proportion.Scaling` in the theory
{lit}`Falkara.Proportion`.

## Implementation Notes

The modules of a package lie in one directory rather than in a directory for every namespace, so a
program of Python imports each by its name alone, and the discovery of {lit}`unittest` finds every
test.

A file takes the name of no module that the translator imports, as Python finds the modules beside a
program before those of the standard library.
-/

public section

namespace Translator.Target.Python

/-- Gives the name of a module of the theory of a package in Python, or refuses where a file of the
name would hide a module that the translator imports or where Python imports no module by it. -/
def moduleNameOf (theory module : Lean.Name) : Except Refusal String :=
  let words := (module.replacePrefix theory .anonymous).components.map (·.toString)
  let name := "_".intercalate (words.map snakeCaseOf)
  if isBindable name && name != "unittest" then .ok name else .error (.unwrittenModule module name)

end Translator.Target.Python
