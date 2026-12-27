/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Lean.Meta.Basic
public import Translator.Source.Lean.Rule

import Lean.Util.Recognizers

/-!
# Equation

The module defines the reading of an application by an equation: the right side of the theorem that
a rule gives the function of the application, at the arguments of the application.

## Implementation Notes

An equation holds of its function at every argument, so its left side is matched against the whole
application, which finds the arguments of a function that applies through a coercion, such as the
affine map of a line at a ratio, as well as those of a function that applies by itself. The match
unfolds instances alone, as the theorem and the application may find the instance of one structure
along two paths, and never unfolds the function.
-/

public section

namespace Translator.Source.Lean.Rule

/-- Gives the theorems that the rules give the functions of an application: the function that the
application applies by itself, and the function that it applies through a coercion. -/
def equationsOf (rules : List Translator.Source.Lean.Rule) (application : Lean.Expr) :
    List Lean.Name :=
  let applied := application :: match application.getAppFn, application.getAppArgs with
    | .const coercion _, #[_, _, _, _, function, _] =>
      if isStructural rules .coercion coercion then [function] else []
    | _, _ => []
  applied.flatMap fun function ↦ rules.filterMap fun rule ↦
    match rule.action with
    | .equation statement =>
      let holds := match rule.domain, function.getAppArgs[0]?.map (·.getAppFn) with
        | .every, _ => true
        | .constant domain, some (Lean.Expr.const head _) => head == domain
        | .parameter, some (Lean.Expr.fvar _) => true
        | _, _ => false
      if holds && function.isAppOfArity rule.constant rule.arity then some statement else none
    | _ => none

/-- Gives the right side of the theorem that a rule gives the function of an application, at the
arguments of the application, or none where no rule gives the function a theorem whose left side
is the application. -/
def statedOf? (rules : List Translator.Source.Lean.Rule) (application : Lean.Expr) :
    Lean.MetaM (Option Lean.Expr) :=
  (equationsOf rules application).findSomeM? fun statement ↦ do
    let theorem_ ← Lean.Meta.mkConstWithFreshMVarLevels statement
    let (_, _, conclusion) ← Lean.Meta.forallMetaTelescope (← Lean.Meta.inferType theorem_)
    let some (_, left, right) := conclusion.eq? | return none
    unless ← Lean.Meta.withReducibleAndInstances (Lean.Meta.isDefEq left application) do
      return none
    let right ← Lean.instantiateMVars right
    return if right.hasExprMVar then none else some right

end Translator.Source.Lean.Rule
