/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Lean.Meta.Basic
public import Palette.Primitive
public import Translator.Rule.Basic
public import Translator.TypeScript.Syntax

import Translator.Target.Effect.Rules
import Lean.DocString
import Lean.Meta.FunInfo
import Lean.Meta.Tactic.Delta
import Translator.TypeScript.Print

/-!
# Operation

The module defines what an operation of the palette of the editor is, a box of a diagram of signals
that takes its operands at its input ports and gives the value of the operation at its output port:
the type of its operands, the category that it belongs to, which the palette groups the operations
by, the operation of a box, an item of the catalog such as {lit}`Catalog.Arithmetic.add` or a
declaration of {lit}`Operation.Box`, which takes its name, its category,
its ports, the type of its value, its description, and its term from the declaration of the box,
and the primitive of the palette that every operation takes, with the function of TypeScript that
the target Effect writes for the operation. The module {lit}`Palette.Operations` lists the
operations.

## Implementation Notes

An operation is a term of Lean, the definition of its box at its operands with every box and every
notion unfolded, a function of its operands that applies a function of Mathlib or of the core of
Lean to them, its instance found as Lean finds it, so the palette declares no operation of its own,
and the division is that of the core of Lean, which is 0 where the divisor is 0. The binders of the term
take the names of the input ports of its box, so the checker reads the ports from the term that
its image holds.

The function of TypeScript of an operation is the template of the rule of the target Effect for the
primitive that the rules of the translator give the function that the term applies, a decided
proposition read as the proposition, as the translator reads it, applied to its operands, so the
editor computes an operation as every program of the theory does. A port of the choice is named
{lit}`otherwise` rather than {lit}`else`, as {lit}`else` names no parameter of TypeScript.
-/

public section

namespace Palette

open Translator

/-- The type of an operand or of the value of an operation. -/
inductive Operand where
  /-- A rational number. -/
  | rational
  /-- An integer. -/
  | integer
  /-- A boolean. -/
  | boolean
  /-- An ordering. -/
  | ordering
  deriving Repr, BEq

/-- Gives the type of Lean of an operand, given the types of the rational numbers and of the
booleans. -/
def Operand.typeOf (rational boolean : Lean.Expr) : Operand → Lean.Expr
  | .rational => rational
  | .integer => Lean.mkConst ``Int
  | .boolean => boolean
  | .ordering => Lean.mkConst ``Ordering

/-- Gives the type of the palette of an operand. -/
def Operand.termOf : Operand → TypeTerm
  | .rational => .rational
  | .integer => .integer
  | .boolean => .boolean
  | .ordering => .ordering

/-- Gives the type of TypeScript of an operand, as the target Effect holds it. -/
def Operand.typeScriptOf : Operand → TypeScript.TypeExpression
  | .rational => .reference (.symbol (.effect "Rational" "Rational")) []
  | .integer => .keyword .bigint
  | .boolean => .keyword .boolean
  | .ordering => .reference (.symbol (.effect "Ordering" "Ordering")) []

/-- The category that an operation belongs to, which the palette groups the operations by: the
namespace of its item in the catalog, or the structure of Mathlib that holds its box. -/
inductive Category where
  /-- The arithmetic of the rational numbers, {lit}`Catalog.Arithmetic`, the operations of their
  field. -/
  | field
  /-- The linear order of the rational numbers, {lit}`Catalog.Order`. -/
  | order
  /-- The decided relations of two rational numbers, {lit}`Catalog.Relation`. -/
  | relation
  /-- The Boolean algebra of the booleans, {lit}`BooleanAlgebra`. -/
  | booleanAlgebra
  /-- The choice of a value by a boolean, {name}`cond`. -/
  | conditional
  deriving Repr, BEq

/-- Gives the word that names a category in the palette of the editor. -/
def Category.word : Category → String
  | .field => "field"
  | .order => "order"
  | .relation => "relation"
  | .booleanAlgebra => "booleanAlgebra"
  | .conditional => "conditional"

/-- An operation that the palette offers. -/
structure Operation where
  /-- The name of the operation, which its primitive takes after {lit}`Operation.`, such as
  {lit}`add`. -/
  name : String
  /-- The category that the operation belongs to. -/
  category : Category
  /-- The input ports of its box, each by its name and the type of its operand, in order. -/
  ports : List (String × Operand)
  /-- The type of its value. -/
  value : Operand
  /-- What the operation gives, in a sentence. -/
  description : String
  /-- Gives the body of its term at the operands, given the operands in the order of the ports. -/
  body : List Lean.Expr → Lean.MetaM Lean.Expr
  /-- The box that the operation is, which the palette names as its declaration. -/
  box : Lean.Name

/-- Gives the body of an operation that applies a declaration to its operands, its instances found
as Lean finds them. -/
def Operation.applied (function : Lean.Name) (operands : List Lean.Expr) : Lean.MetaM Lean.Expr :=
  Lean.Meta.mkAppM function operands.toArray

/-- Gives the type of an operand that a type of Lean is, the rational numbers, the integers, the
booleans or the orderings, or none for another type. -/
def Operand.of? (type : Lean.Expr) : Option Operand :=
  if type.isConstOf `Rat then some .rational
  else if type.isConstOf `Int then some .integer
  else if type.isConstOf `Bool then some .boolean
  else if type.isConstOf `Ordering then some .ordering
  else none

/-- Gives the category of a box by the namespace that holds it, such as {lit}`Catalog.Arithmetic` or
{lit}`Operation.Box.BooleanAlgebra`, or none for another namespace. -/
def Category.ofNamespace? : Lean.Name → Option Category
  | `Catalog.Arithmetic => some .field
  | `Catalog.Order => some .order
  | `Catalog.Relation => some .relation
  | `Operation.Box.BooleanAlgebra => some .booleanAlgebra
  -- The choice of a value by a boolean, which no structure of Mathlib holds.
  | `Operation.Box.Bool => some .conditional
  | _ => none

/-- Gives the operation of a box, a declaration in a module of its own, such as
{lit}`Catalog.Arithmetic.add` or {lit}`Operation.Box.BooleanAlgebra.not`, read from the declaration
alone: its name by the last word of the declaration, its category by the namespace that holds it,
its ports by the names and the types of its parameters, the type of its value by the type that it
gives, its description by the first paragraph of the comment of the declaration, and its body by
the definition of the declaration at its operands, every box and notion unfolded. Fails where the
declaration lies under no namespace of a category, is missing, has no comment in the environment,
or takes or gives a type that is no operand. -/
def Operation.ofBox (box : Lean.Name) : Lean.MetaM Operation := do
  let .str holder name := box
    | Lean.throwError m!"`{box}` is no box, a declaration under the namespace of a category."
  let some category := Category.ofNamespace? holder
    | Lean.throwError m!"`{box}` lies under no namespace of a category of the palette."
  let (ports, value) ← Lean.Meta.forallTelescope (← Lean.getConstInfo box).type
    fun binders result ↦ do
      let ports ← binders.toList.mapM fun binder ↦ do
        let some operand := Operand.of? (← Lean.Meta.inferType binder)
          | Lean.throwError m!"A parameter of the box `{box}` takes no operand."
        return ((← binder.fvarId!.getUserName).toString (escape := false), operand)
      let some value := Operand.of? result
        | Lean.throwError m!"The box `{box}` gives no operand."
      return (ports, value)
  -- A module reads the comment of a declaration that it imports whole alone.
  let some comment ← Lean.findDocString? (← Lean.getEnv) box
    | Lean.throwError m!"The box `{box}` has no comment in this environment."
  return { name, category, ports, value, box
           -- The first paragraph, its lines joined, as a comment wraps them.
           description := " ".intercalate
             ((((comment.splitOn "\n\n").headD "").splitOn "\n").map (·.trimAscii.toString))
               |>.trimAscii.toString
           -- The definition of the box with every box and notion unfolded, the declarations of
           -- Mathlib and of the core of Lean, which the reading of the core reads.
           body := fun operands ↦ do
             Lean.Meta.deltaExpand (← Operation.applied box operands) fun name ↦
               (`Operation).isPrefixOf name || (`Catalog).isPrefixOf name }

/-- Gives the locals of the operands of an operation, each by the name of its port at the type of
its operand, given the types of the rational numbers and of the booleans. -/
def Operation.localsOf (operation : Operation) (rational boolean : Lean.Expr) :
    Array (Lean.Name × Lean.Expr) :=
  (operation.ports.map fun (name, operand) ↦
    (Lean.Name.mkSimple name, operand.typeOf rational boolean)).toArray

/-- Gives the term of an operation, the function of its operands whose binders take the names of
its ports, given the types of the rational numbers and of the booleans. -/
def Operation.termOf (operation : Operation) (rational boolean : Lean.Expr) :
    Lean.MetaM Lean.Expr :=
  Lean.Meta.withLocalDeclsDND (operation.localsOf rational boolean) fun locals ↦ do
    Lean.Meta.mkLambdaFVars locals
      (← Lean.instantiateMVars (← operation.body locals.toList))

/-- Gives the expression that the target Effect writes for a term of the body of an operation, given
the rules of the translator and the operands: an operand by the name of its port, and any other term
by the rule of the function that it applies at the expressions of its explicit arguments, a decided
proposition as the proposition, as the translator reads it. Fails where the rules give a function no
primitive of the target, or the terms lie deeper than the fuel allows. -/
def Operation.expressionOf (operation : Operation) (rules : List Translator.Rule)
    (locals : List Lean.Expr) : Nat → Lean.Expr → Lean.MetaM TypeScript.Expression
  | 0, _ => Lean.throwError m!"The terms of `{operation.name}` lie too deep."
  | fuel + 1, term => do
    if let some index := locals.findIdx? (· == term) then
      return .identifier ((operation.ports[index]?.map (·.1)).getD "")
    if term.isAppOfArity ``Decidable.decide 2 then
      return ← operation.expressionOf rules locals fuel (term.getArg! 0)
    let some function := term.getAppFn.constName?
      | Lean.throwError m!"`{operation.name}` applies no constant."
    let arguments := term.getAppArgs
    let domain := match arguments[0]?.bind (·.getAppFn.constName?) with
      | some name => Rule.Domain.constant name
      | none => .every
    let some (Rule.Action.primitive primitive) :=
        (Rule.ruleOf? rules function arguments.size domain).map (·.action)
      | Lean.throwError m!"No rule of the translator gives `{function}` at {arguments.size} \
          arguments a primitive."
    let .implemented template _ := Effect.rule primitive
      | Lean.throwError m!"The target Effect implements no primitive of `{function}`."
    let information ← Lean.Meta.getFunInfoNArgs term.getAppFn arguments.size
    let explicit := (arguments.toList.zip information.paramInfo.toList).filterMap fun
      | (argument, parameter) => if parameter.isExplicit then some argument else none
    let expressions ← explicit.mapM (operation.expressionOf rules locals fuel)
    let .ok expression := template.instantiate expressions
      | Lean.throwError m!"The rule of `{function}` takes other arguments."
    return expression

/-- Gives the primitive of an operation, given the rules of the translator and the types of the
rational numbers and of the booleans, with the function of TypeScript that the target Effect writes
for the operation, or fails where the rules give the function that it applies no primitive of the
target. -/
def Operation.primitiveOf (operation : Operation) (rules : List Translator.Rule)
    (rational boolean : Lean.Expr) : Lean.MetaM (Primitive × TypeScript.Expression) := do
  -- The result is an option, which `withLocalDeclsDND` takes as it takes an inhabited type.
  let some (lean, body, declaration) ← (Lean.Meta.withLocalDeclsDND
      (operation.localsOf rational boolean) fun locals ↦ do
    let locals := locals.toList
    let body ← Lean.instantiateMVars (← operation.body locals)
    let expression ← operation.expressionOf rules locals 8 body
    return some (toString (← Lean.Meta.ppExpr body), expression, operation.box) :
      Lean.MetaM (Option (String × TypeScript.Expression × Lean.Name)))
    | Lean.throwError m!"`{operation.name}` has no term."
  let port := fun ((name, operand) : String × Operand) ↦
    ({ name, type := operand.termOf } : Port)
  return ({
      name := s!"Operation.{operation.name}"
      declaration
      title := titleOf operation.name
      description := operation.description
      typeParameters := []
      inputs := operation.ports.map port
      outputs := [port ("output", operation.value)]
      parameters := []
      source := { lean, effect := body.print } },
    .arrow [] (operation.ports.map fun (name, operand) ↦
        .mk (.identifier name) (some operand.typeScriptOf)) .inline
      (some operation.value.typeScriptOf) (.expression body))

end Palette
