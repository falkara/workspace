/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Lean.CoreM
public import Translator.Source.Lean.Export

import Translator.Source.Lean.Rule

/-!
# Known

The module defines the declarations that the reading of the theory knows: those that the core names
by a reference where a type or a term applies them, as the theory describes them, rather than
unfolds.

## Implementation Notes

A declaration that a rule of the translator reads as a type, as a primitive of the core, or by an
equation is no reference, as the rule reads it wherever it stands, so the known declarations leave
it out even where a library chooses it. The known declarations follow from the theory and the rules
alone, never from what a library chooses, so the core of a declaration is the same in every library.

A program records the known declarations before it reads the theory, as the rules lie in the entries
of every imported module, and a check that records none computes them.
-/

public section

namespace Translator.Source.Lean.Known

/-- Gives the declarations that the reading of the theory knows, in the order of the theory, from
the exports that the theory describes and the rules of the translator. -/
def computedOf (environment : Lean.Environment) : List Export :=
  let read := (Rule.rulesOf environment).foldl (init := ({} : Lean.NameSet)) fun read rule ↦
    match rule.action with
    | .type _ | .primitive _ | .erase _ | .equation _ => read.insert rule.constant
    | .structural _ | .combinator _ => read
  (Export.describedOf environment).filter fun exported ↦ !read.contains exported.declaration

/-- The known declarations that a program records, with their names. -/
initialize knownExtension : Lean.EnvExtension (Option (List Export × Lean.NameSet)) ←
  Lean.registerEnvExtension (pure none)

/-- Records the known declarations of the environment, which a program does before it reads the
theory. -/
def record : Lean.CoreM Unit := do
  let known := computedOf (← Lean.getEnv)
  let names := known.foldl (·.insert ·.declaration) ({} : Lean.NameSet)
  Lean.modifyEnv (knownExtension.setState · (some (known, names)))

/-- Gives the declarations that the reading of the theory knows, in the order of the theory. -/
def knownOf (environment : Lean.Environment) : List Export :=
  match knownExtension.getState environment with
  | some (known, _) => known
  | none => computedOf environment

/-- Tells whether the reading of the theory knows a declaration. -/
def isKnown (environment : Lean.Environment) (declaration : Lean.Name) : Bool :=
  match knownExtension.getState environment with
  | some (_, names) => names.contains declaration
  | none => (computedOf environment).any (·.declaration == declaration)

end Translator.Source.Lean.Known
