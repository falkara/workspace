/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Runtime.Trust
public import Translator.Target.JavaScript.Template
public import Translator.Target.Language

/-!
# Realization

The module defines the realization of a primitive of the translator by a target in a runtime of
TypeScript, the rule of the target for the primitive: a template of the expression that an
application of the primitive takes, with a hole for every argument, and the trust that the rule
earns, or the reason why the target does not implement the primitive, the reason that a realization
gives where it gives one, and the rule of a language that a realization gives.

## Implementation Notes

The realization lies at the root of the targets rather than under the target of Effect, as its form
names no runtime, only the syntax of TypeScript that its template writes, so a second target in a
runtime of TypeScript takes the same form. A target in another language gives its rules by
{name}`Translator.Target.Language` alone.

The rule of a language leaves out the trust of the realization, as the trust speaks of the rule and
the lowering writes the expression alone.
-/

public section

namespace Translator.Target.JavaScript

/-- The realization of a primitive by a target, the rule by which the target implements it. -/
inductive Realization where
  /-- The template of the expression of an application and the trust that the rule earns. -/
  | implemented (template : JavaScript.Template) (trust : Trust)
  /-- The reason why the target does not implement the primitive. -/
  | unavailable (reason : String)
  deriving Repr, BEq

/-- Gives the reason why the target does not implement a primitive, where it does not. -/
def unavailableOf (rule : Core.Primitive → Realization) (primitive : Core.Primitive) :
    Option String :=
  match rule primitive with
  | .unavailable reason => some reason
  | .implemented .. => none

/-- Gives the rule of a language that a realization gives, which instantiates its template at the
expressions of the arguments. -/
def Realization.rule : Realization → Rule Expression Template.Failure
  | .implemented template _ => .implemented fun arguments ↦ template.instantiate arguments
  | .unavailable reason => .unavailable reason

end Translator.Target.JavaScript
