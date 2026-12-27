/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Runtime.Realization
public import Translator.Target.JavaScript.Refusal

/-!
# Target

The module defines the audit of the rules of a target, which refuses every rule that assumes a
statement no vector checks, as the obligation of {module}`Translator.Target.JavaScript.Runtime.Trust` states, every
template that holds an expression naming a variable it does not bind, and every function of the
theory that a library exports and no vector checks, as a target writes every such function from
its definition by its rules, and a vector checks it at a value that the kernel of Lean computes.
-/

public section

namespace Translator.Target.JavaScript

/-- Gives a refusal for every rule of a target that assumes a statement of its primitive where no
vector checks the primitive, for every rule whose template holds an expression that names a
variable it does not bind, and for every function that a library exports where no vector checks
it, given the rule of the target, whether a primitive has a vector, the functions that the libraries
export, and whether a function has a vector. -/
def audit (rule : Core.Primitive → Realization) (verified : Core.Primitive → Bool)
    (functions : List Lean.Name) (vectored : Lean.Name → Bool) : List Refusal :=
  let unverified := unverifiedOf (fun primitive ↦
      match rule primitive with
      | .implemented _ trust => some trust
      | .unavailable _ => none)
    verified
  (unverified.map fun (primitive, statement) ↦ Refusal.unverifiedRule primitive.word statement) ++
    (Core.Primitive.all.flatMap fun primitive ↦
      match rule primitive with
      -- An expression of a template is closed within the depth of a small expression.
      | .implemented template _ => (template.closedOf.filter fun expression ↦
          !JavaScript.isClosed [] 64 expression).map fun _ ↦ Refusal.openTemplate primitive.word
      | .unavailable _ => []) ++
    (functions.filter (!vectored ·)).map Refusal.vectorlessFunction

end Translator.Target.JavaScript
