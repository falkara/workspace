/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Lean.CoreM
import Lean.Util.CollectAxioms

/-!
# Axioms

The module defines the audit of the axioms of the modules under given prefixes: every declaration
of such a module, every theorem, definition, structure, and declaration that Lean derives from them,
rests on no axiom beyond the three of Lean that Mathlib takes, propositional extensionality
{name}`propext`, the axiom of choice {name}`Classical.choice`, and the soundness of quotients
{name}`Quot.sound`. A declaration that rests on another axiom, one that a module declares,
{name}`sorryAx`, which a proof left open gives, the axiom by which {tactic}`native_decide` trusts
the compiler of Lean, or {lit}`Lean.ofReduceBool`, by which a proof does, fails the audit, which
names it with the axioms that it rests on.

## Implementation Notes

The audit takes the axioms of every declaration from {name}`Lean.collectAxioms`, which reads them
from what Lean records of every module as it compiles it, the axioms of every public declaration
through every proof that it rests on, private declarations included, so the audit sees through what
the module system keeps from another module and walks no proof itself.

The audit selects the declarations by their modules rather than by their namespaces, as a module
of the theory declares under a namespace of Mathlib where it extends a notion of Mathlib, and a
library may declare under the namespace of another.
-/

public section

open Lean

namespace Audit

/-- Gives every declaration of a module under one of the prefixes that rests on an axiom beyond
{name}`propext`, {name}`Classical.choice`, and {name}`Quot.sound`, each as a sentence that names
the declaration with those axioms, in the order of the names. -/
def axiomViolationsOf (prefixes : List Name) : CoreM (List String) := do
  let environment ← getEnv
  -- The axioms of Lean that Mathlib takes.
  let allowed := [``propext, ``Classical.choice, ``Quot.sound]
  let declarations := environment.constants.map₁.fold (init := []) fun names name _ ↦
    match (environment.getModuleIdxFor? name).bind (environment.header.moduleNames[·.toNat]?) with
    | some module => if prefixes.any (·.isPrefixOf module) then name :: names else names
    | none => names
  let violations ← declarations.filterMapM fun name ↦ do
    let axioms := (← collectAxioms name).toList.filter (!allowed.contains ·)
    return if axioms.isEmpty then none else some s!"`{name}` rests on {axioms}"
  return (violations.toArray.qsort (· < ·)).toList

end Audit
