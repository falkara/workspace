/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Runtime.Trust
public import Translator.Target.JavaScript.Template

/-!
# Realization

The module defines the realization of a primitive of the translator by a target in a runtime of
TypeScript, the rule of the target for the primitive: a template of the expression that an
application of the primitive takes, with a hole for every argument, and the trust that the rule
earns, or the reason why the target does not implement the primitive, and the reason that a
realization gives where it gives one.

## Implementation Notes

The realization lies at the root of the targets rather than under the target of Effect, as its form
names no runtime, only the syntax of TypeScript that its template writes, so a second target in a
runtime of TypeScript takes the same form. A target in a runtime of another language takes a
template of its own syntax, and the realization takes the type of the template as a parameter then.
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

end Translator.Target.JavaScript
