/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Design.Wiring
public import Lean.Environment

meta import Mathlib.Init -- shake: keep

/-!
# Reduce

The module defines the values that the kernel of Lean reduces terms of a diagram of signals to, in
an environment and by a grammar of the wiring of machines: a rational number by its numerator and
its denominator, an integer by itself, a boolean and an ordering by the value that it reduces to,
and a pair by its components, the number of the first values of a stream that a check computes, and
the first values of the outputs of a diagram, which the checker and the program {lit}`elaborator`
read alike.

## Implementation Notes

The first values reduce by the kernel, {name}`Lean.Kernel.whnf`, a rational number by the
projections of its numerator and its denominator, and a pair by the projections of its components,
every structure by the name that the grammar gives it. Every value is read from natural numbers,
which one term takes one after another by the recursor of the natural numbers, so that the kernel
checks the term and reduces it once, and reduces once the steps of the machine that the values
share.

The functions take the environment and the grammar that they read rather than the image of the
checker, so that the program {lit}`elaborator` reads the values of its own environment as the
checker reads those of its image.
-/

public section

namespace Design.Check.Reduce

open Design

/-- The number of the first values of a stream that a check computes and a test checks. -/
def checkedCount : Nat := 5

/-- Gives the message of a refusal of the kernel of Lean, by its kind. -/
def describe : Lean.Kernel.Exception → String
  | .unknownConstant _ name => s!"the constant `{name}` is unknown"
  | .appTypeMismatch .. => "an argument has another type than its function takes"
  | .funExpected .. => "a term that is no function is applied"
  | .typeExpected .. => "a term that is no type stands for a type"
  | .exprTypeMismatch .. | .letTypeMismatch .. | .declTypeMismatch .. =>
    "a term has another type than it is given"
  | .invalidProj .. => "a projection names no field of its structure"
  | .other message => message
  | .deterministicTimeout => "the check runs out of its heartbeats"
  | .excessiveMemory => "the check runs out of memory"
  | .deepRecursion => "the check recurses too deeply"
  | .interrupted => "the check is interrupted"
  | _ => "the term is ill-typed"

/-- Gives the natural number that the kernel of Lean reduces an expression to in an environment, or
refuses where it reduces to none or the fuel runs out. -/
def naturalOf (environment : Lean.Environment) : Nat → Lean.Expr → Except String Nat
  | 0, _ => throw "the reduction of a natural number runs out of fuel"
  | _ + 1, .lit (.natVal value) => pure value
  | fuel + 1, expression =>
    match Lean.Kernel.whnf environment {} expression with
    | .ok (.lit (.natVal value)) => pure value
    | .ok (.const ``Nat.zero _) => pure 0
    | .ok (.app (.const ``Nat.succ _) predecessor) =>
      return (← naturalOf environment fuel predecessor) + 1
    | .ok _ => throw "an expression reduces to no natural number"
    | .error error => throw (describe error)

/-- Gives the natural numbers that a value of a type is read from, as expressions: of a rational
number whether its numerator is negative, the natural number that its numerator holds, and its
denominator, of an integer the first two, of a boolean or an ordering which value it is, and of a
pair those of its components, or refuses where the type is none of these or the fuel runs out. -/
def naturalsOf (environment : Lean.Environment) (grammar : Wiring.Grammar) :
    Nat → Lean.Expr → Lean.Expr → Except String (List Lean.Expr)
  | 0, _, _ => throw "the reduction of a value runs out of fuel"
  | fuel + 1, type, expression =>
    let natural := Lean.mkConst ``Nat
    let zero := Lean.mkConst ``Nat.zero
    let one := Lean.mkApp (Lean.mkConst ``Nat.succ) zero
    match grammar.componentsOf type, grammar.rational.constName?, grammar.product.constName? with
    | some (firstType, secondType), _, some product =>
      return (← naturalsOf environment grammar fuel firstType (.proj product 0 expression)) ++
        (← naturalsOf environment grammar fuel secondType (.proj product 1 expression))
    | none, some rational, _ =>
      let constants :=
        if type == grammar.boolean then
          [grammar.booleanFalse, grammar.booleanTrue]
        else if type == grammar.ordering then
          [grammar.orderingLess, grammar.orderingEqual, grammar.orderingGreater]
        else []
      if !constants.isEmpty then
        -- The recursor of the booleans or of the orderings gives a natural number for every value,
        -- its place among the values that the grammar names.
        match type.constName?.bind environment.find? with
        | some (.inductInfo information) => do
          unless information.levelParams.isEmpty &&
              information.numParams + information.numIndices == 0 do
            throw "the type has no value"
          let values := information.ctors.map fun constructor ↦
            (constants.idxOf (Lean.mkConst constructor)).repeat
              (Lean.mkApp (Lean.mkConst ``Nat.succ)) zero
          pure [Lean.mkAppN (Lean.mkConst (Lean.mkRecName information.name) [Lean.Level.one])
            (#[Lean.mkLambda `_ .default type natural] ++ values ++ #[expression])]
        | _ => throw "the type has no value"
      else
        -- The recursor of the integers gives a natural number for every integer: whether it is
        -- negative, and the natural number that it holds.
        let ofInteger := fun (integer nonNegative negative : Lean.Expr) ↦
          Lean.mkApp4 (Lean.mkConst ``Int.rec [Lean.Level.one])
            (Lean.mkLambda `_ .default (Lean.mkConst ``Int) natural)
            (Lean.mkLambda `value .default natural nonNegative)
            (Lean.mkLambda `value .default natural negative) integer
        let naturalsOfInteger := fun (integer : Lean.Expr) ↦
          [ofInteger integer zero one, ofInteger integer (.bvar 0) (.bvar 0)]
        if type == grammar.integer then pure (naturalsOfInteger expression)
        else if type == grammar.rational then
          pure (naturalsOfInteger (.proj rational 0 expression) ++ [.proj rational 1 expression])
        else throw "the type has no value"
    | _, _, _ => throw "the type has no value"

/-- Gives the natural numbers that the kernel of Lean reduces expressions to in an environment, by
one reduction of one term, so that the kernel reduces once what the expressions share, or refuses
where an expression reduces to none or the fuel runs out. The term takes the natural numbers one
after another by the recursor of the natural numbers, which reduces each, and gives the function
that applies its argument to all of them. -/
def forcedOf (environment : Lean.Environment) (fuel : Nat) (expressions : List Lean.Expr) :
    Except String (List Nat) := do
  let natural := Lean.mkConst ``Nat
  let count := expressions.length
  let taker := (List.replicate count natural).foldr (Lean.mkForall `_ .default) natural
  let result := Lean.mkForall `take .default taker natural
  let rest := Lean.mkForall `value .default natural result
  let step := Lean.mkForall `rest .default rest result
  let zero := Lean.mkLambda `rest .default rest (Lean.mkApp (.bvar 0) (Lean.mkConst ``Nat.zero))
  let successor := Lean.mkLambda `predecessor .default natural (Lean.mkLambda `_ .default step
    (Lean.mkLambda `rest .default rest
      (Lean.mkApp (.bvar 0) (Lean.mkApp (Lean.mkConst ``Nat.succ) (.bvar 2)))))
  let all := Lean.mkLambda `take .default taker
    (Lean.mkAppN (.bvar 0) ((List.range count).reverse.map (.bvar <| · + 1)).toArray)
  let term := expressions.foldr (fun expression rest ↦
    Lean.mkApp5 (Lean.mkConst ``Nat.rec [Lean.Level.one]) (Lean.mkLambda `_ .default natural step)
      zero successor expression (Lean.mkLambda `value .default natural rest)) all
  -- The kernel of Lean checks the term before it reduces it, as the reduction checks no type.
  if let .error error := Lean.Kernel.check environment {} term then
    throw (describe error)
  match Lean.Kernel.whnf environment {} term with
  | .ok (.lam _ _ body _) =>
    unless body.getAppFn == .bvar 0 && body.getAppNumArgs == count do
      throw "an expression reduces to no natural number"
    body.getAppArgs.toList.mapM (naturalOf environment fuel)
  | .ok _ => throw "an expression reduces to no natural number"
  | .error error => throw (describe error)

/-- Gives the value of a type that natural numbers hold, as {name}`naturalsOf` gives them, with the
natural numbers after it, or refuses where they hold none or the fuel runs out. -/
def readOf (grammar : Wiring.Grammar) :
    Nat → Lean.Expr → List Nat → Except String (Value × List Nat)
  | 0, _, _ => throw "the reduction of a value runs out of fuel"
  | fuel + 1, type, naturals =>
    match grammar.componentsOf type with
    | some (firstType, secondType) => do
      let (first, naturals) ← readOf grammar fuel firstType naturals
      let (second, naturals) ← readOf grammar fuel secondType naturals
      return (.pair first second, naturals)
    | none =>
      if type == grammar.boolean then
        match naturals with
        | 0 :: naturals => pure (.boolean false, naturals)
        | 1 :: naturals => pure (.boolean true, naturals)
        | _ => throw "the boolean reduces to neither value"
      else if type == grammar.ordering then
        match naturals with
        | 0 :: naturals => pure (.ordering .lt, naturals)
        | 1 :: naturals => pure (.ordering .eq, naturals)
        | 2 :: naturals => pure (.ordering .gt, naturals)
        | _ => throw "the ordering reduces to none of its values"
      else if type == grammar.integer then
        match naturals with
        | 0 :: magnitude :: naturals => pure (.integer magnitude, naturals)
        | _ :: magnitude :: naturals => pure (.integer (-(magnitude : Int) - 1), naturals)
        | _ => throw "the integer reduces to no integer"
      else match naturals with
        | 0 :: numerator :: denominator :: naturals =>
          pure (.rational numerator denominator, naturals)
        | _ :: numerator :: denominator :: naturals =>
          pure (.rational (-(numerator : Int) - 1) denominator, naturals)
        | _ => throw "the numerator reduces to no integer"

/-- Gives the values that the kernel of Lean reduces expressions of one type to in an environment,
a rational number by its numerator and its denominator, an integer by itself, a boolean and an
ordering by the value that it reduces to, and a pair by its components, all by one reduction, or
refuses where the type is none of these or the fuel runs out. -/
def valuesOf (environment : Lean.Environment) (grammar : Wiring.Grammar) (fuel : Nat)
    (type : Lean.Expr) (expressions : List Lean.Expr) : Except String (List Value) := do
  let naturals ← forcedOf environment fuel
    (← expressions.mapM (naturalsOf environment grammar fuel type)).flatten
  let (values, _) ← expressions.foldlM (init := (#[], naturals)) fun (values, naturals) _ ↦ do
    let (value, naturals) ← readOf grammar fuel type naturals
    return (values.push value, naturals)
  return values.toList

/-- Gives the first values of the outputs of a diagram of signals, the stream of a type of values,
that the kernel of Lean computes in an environment, as many as a check computes, or refuses with the
reason. -/
def outputValuesOf (environment : Lean.Environment) (grammar : Wiring.Grammar)
    (type outputs : Lean.Expr) : Except DesignRefusal (List Value) :=
  (valuesOf environment grammar Value.depth type
      ((List.range checkedCount).map fun index ↦ Lean.mkApp outputs (Lean.mkNatLit index))).mapError
    fun reason ↦ .untranslatable "outputs" s!"The kernel of Lean computes no value of the outputs: \
      {reason}."

end Design.Check.Reduce
