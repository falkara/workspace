/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Core.Declaration
public import Translator.Target.Python.Refusal

import Translator.Core.Rename
import Translator.Target.Python.Lowering

/-!
# Module

The module defines the names that Python gives the parameters and the bindings of a module of the
core, the names of the theory in snake case.

## Implementation Notes

The core takes the names of Python before the lowering, so the theorem of the lowering holds of the
module that the translator writes. Two names of a function that snake case writes alike would
become one, which would change the meaning of the function, so the renaming refuses them, by the
functions that the lowering gives under the names of the theory.
-/

public section

namespace Translator.Target.Python

/-- Gives a module of the core with every name in snake case, given the name of every declaration in
Python, or refuses where the target writes no function for a declaration or where snake case writes
two names of a function alike. -/
def inSnakeCase (nameOf : Lean.Name → String) (module : Core.Module Core.TypeTerm Core.Argument) :
    Except Refusal (Core.Module Core.TypeTerm Core.Argument) := do
  let definitions ← lowerDeclarations nameOf [] module.declarations
  definitions.reverse.forM fun (declaration, function) ↦
    unless (function.locals.eraseDups.map snakeCaseOf).Nodup do throw (.mergedNames declaration)
  return module.rename snakeCaseOf

end Translator.Target.Python
