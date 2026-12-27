/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Lean.Environment

/-!
# Carrier

The module defines the carrier that an application of a function of the theory takes at a bundled
parameter: the type that a field of a structure holds whose value is a type, such as the state
space of a machine, reduced from the projection of the field of the argument to the value that the
definitions of the theory give the field, with every projection of such a field within it reduced
the same way, such as {lit}`PUnit × PUnit` for the carrier of two machines of functions in series.

## Implementation Notes

The reduction unfolds a definition only where a projection of a field stands upon it, and the value
of the field is reduced no further, so that a type that the theory names, such as a board, keeps its
name. A projection of a field of a value that no definition builds, such as a parameter of a
function, stays as it is, as its carrier is the type parameter that the function gives it.

The reduction reads the definitions of the environment alone, so the reading of the theory and the
checker, which links no elaborator of Lean, reduce a carrier alike. A projection is either the
projection of the kernel of Lean or the application of the function of a projection, a definition
whose value takes the projection of its last binder, as the kernel holds both.
-/

public section

namespace Translator.Core

/-- Gives the structure, the index of the field, and the value of a projection of a field, the
projection of the kernel of Lean or the application of a definition whose value is the projection of
its last binder, or none for any other expression. -/
def projectionOf? (environment : Lean.Environment) (expression : Lean.Expr) :
    Option (Lean.Name × Nat × Lean.Expr) :=
  match expression with
  | .proj structureName field value => some (structureName, field, value)
  | _ => do
    let .const name _ := expression.getAppFn | none
    let some (.defnInfo information) := environment.find? name | none
    let rec bodyOf : Nat → Lean.Expr → Option (Nat × Lean.Expr)
      | count, .lam _ _ body _ => bodyOf (count + 1) body
      | count, body => some (count, body)
    let (count, .proj structureName field (.bvar 0)) ← bodyOf 0 information.value | none
    let arguments := expression.getAppArgs
    unless arguments.size == count do none
    return (structureName, field, arguments.back!)

/-- Gives the value of a field of a structure, by the index of the field, that a value holds, where
the value is the constructor of the structure applied to its fields or a definition whose value is,
unfolding a definition at a step of the fuel, or none where no definition builds the value. -/
def fieldValueOf? (environment : Lean.Environment) (structureName : Lean.Name) (field : Nat) :
    Nat → Lean.Expr → Option Lean.Expr
  | 0, _ => none
  | fuel + 1, value => do
    let value := value.headBeta
    if let some (inner, innerField, innerValue) := projectionOf? environment value then
      let reduced ← fieldValueOf? environment inner innerField fuel innerValue
      return ← fieldValueOf? environment structureName field fuel reduced
    let .const name levels := value.getAppFn | none
    match environment.find? name with
    | some (.ctorInfo constructor) =>
      if constructor.induct != structureName then none
      else value.getAppArgs[constructor.numParams + field]?
    | some (.defnInfo information) =>
      let unfolded := (information.value.instantiateLevelParams information.levelParams levels)
        |>.beta value.getAppArgs
      fieldValueOf? environment structureName field fuel unfolded
    | _ => none

/-- Gives a type with every projection of a field upon a value that the definitions build reduced
to the value of the field, and every projection within it as well, at a step of the fuel for every
level of the type, and every other projection as it stands. -/
def reducedCarrierOf (environment : Lean.Environment) : Nat → Lean.Expr → Lean.Expr
  | 0, type => type
  | fuel + 1, type =>
    match projectionOf? environment type with
    | some (structureName, field, value) =>
      match fieldValueOf? environment structureName field (fuel + 1) value with
      | some reduced => reducedCarrierOf environment fuel reduced
      | none => type
    | none =>
      match type with
      | .app function argument =>
        .app (reducedCarrierOf environment fuel function) (reducedCarrierOf environment fuel argument)
      | _ => type

end Translator.Core
