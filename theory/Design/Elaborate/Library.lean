/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Design.Elaborate
public import Design.Palette.Operation

import Design.Emit.Program
import Design.Wiring.Grammar
import Translator.Source.Lean.Body
import Translator.Driver.Translate

/-!
# Library

The module defines the elaboration of a library of the editor, {lit}`<Name>.library.json`, a
diagram of values: every box is a constant, {lit}`Wiring.constant`, whose value is a rational number
or a boolean, or an operation of the palette, such as {lit}`Operation.divide`, applied to the values
of the boxes wired into its ports, and every box names the export of its value from a module of the
library. The kernel of Lean checks the closed term of every box, and the design of the core binds
the term of every box to the name that its module exports it by.

## Implementation Notes

A library takes no machine, no input, and no delay, as a value of a library never changes, so the
elaboration takes the constants of the values and the operations of the palette alone, and no
theory. The term of an operation is its body, every box and notion unfolded, applied to the values
of the boxes wired into it, so the core reads the declarations of Mathlib alone, as it does for a
diagram of signals.

A wire joins two boxes of one module, as the program of a module names the value of a box of the
same module alone. Every box names its export, as the program of a library holds the values that
its modules export and no other.
-/

public section

namespace Design.Elaborate.Library

open Design Translator Translator.Driver Translator.Source.Lean

/-- The name of the primitive of a constant box, which a library shares with a diagram of
signals. -/
def constantPrimitive : String := "Wiring.constant"

/-- Gives the checked box of a constant box by the name of its binding, its value with its type, or
refuses with the reason where it takes no value or a value that is no rational number, no integer,
no boolean and no ordering. -/
def constantOf (literals : Wiring.Literals) (box : Design.Box) (name : String) :
    ExceptT DesignRefusal Lean.MetaM Checked := do
  let some value := box.values.lookup "value"
    | throwThe DesignRefusal (.missingParameter box.id "value")
  match literals.valueOf value with
  | .error reason =>
    throwThe DesignRefusal (.parameterType box.id "value"
      "a rational number, an integer, a boolean or an ordering" reason)
  | .ok (term, type) =>
    return {
      box := box.id, name, outputs := ["output"], function := term, arguments := [], type
      value := term }

/-- Gives the checked box of a box of an operation by the name of its binding, the term of the
operation applied to the values of the boxes wired into its ports, or none where a wire into it
leaves a box that Lean refuses, or refuses with the reason where a port is unknown, takes no wire,
or takes a value of another type. -/
def operationOf (literals : Wiring.Literals) (operation : Design.Operation) (design : Design.Diagram)
    (checked : List Checked) (box : Design.Box) (name : String) :
    ExceptT DesignRefusal Lean.MetaM (Option Checked) := do
  let wires := design.wires.filter (·.to.box == box.id)
  -- The box that every wire into the box leaves, which Lean checks before the box.
  let some sources := wires.mapM fun wire ↦ (checked.find? (·.box == wire.from.box)).map (wire, ·)
    | return none
  for (wire, source) in sources do
    unless source.outputs.contains wire.from.port do
      throwThe DesignRefusal (.unknownPort wire.from.box wire.from.port)
    unless operation.ports.any (·.1 == wire.to.port) do
      throwThe DesignRefusal (.unknownPort box.id wire.to.port)
  -- The box wired into every port, in the order of the ports, at the type of its operand.
  let arguments : List Checked ← operation.ports.mapM fun (port, operand) ↦ do
    let some (_, source) := sources.find? (·.1.to.port == port)
      | throwThe DesignRefusal (.missingInput box.id port)
    let expected := operand.typeOf literals.rational literals.boolean
    unless ← Lean.Meta.isDefEq source.type expected do
      throwThe DesignRefusal
        (.wireMismatch box.id port (← printedOf source.type) (← printedOf expected))
    return source
  let function ← operation.termOf literals.rational literals.boolean
  return some {
    box := box.id, name, outputs := ["output"], function
    arguments := arguments.map (.wire ·.box)
    type := operation.value.typeOf literals.rational literals.boolean
    value := (Lean.mkAppN function (arguments.map (·.value)).toArray).headBeta }

/-- Gives the checked box that a box of a library takes, or none where a wire into it leaves a box
that Lean refuses, or refuses with the reason where no module exports its value, its export takes
no name of TypeScript, a wire into it leaves a box of another module, its primitive is neither a
constant nor an operation of the palette, the elaboration refuses, or the kernel of Lean refuses its
term. -/
def checkedOf (literals : Wiring.Literals) (operations : List Design.Operation) (design : Design.Diagram)
    (checked : List Checked) (box : Design.Box) :
    ExceptT DesignRefusal Lean.MetaM (Option Checked) := do
  let some exported := box.exported
    | throwThe DesignRefusal
        (.untranslatable box.id s!"No module of the library exports the value of `{box.id}`.")
  unless Emit.Program.isBindingName exported.name do
    throwThe DesignRefusal (.untranslatable box.id s!"`{exported.name}` is no name of TypeScript.")
  -- A wire joins two boxes of one module.
  for wire in design.wires.filter (·.to.box == box.id) do
    let module := (design.boxes.find? (·.id == wire.from.box)).bind (·.exported) |>.map (·.module)
    unless module == some exported.module do
      throwThe DesignRefusal (.untranslatable box.id s!"The wire into the port `{wire.to.port}` \
        of `{box.id}` leaves a box of another module.")
  let result ← if box.primitive == constantPrimitive then
      some <$> constantOf literals box exported.name
    else match Wiring.operationOf? box.primitive with
      | some name =>
        let some operation := operations.find? (·.name == name)
          | throwThe DesignRefusal (.unknownPrimitive box.id box.primitive)
        operationOf literals operation design checked box exported.name
      | none => throwThe DesignRefusal (.unknownPrimitive box.id box.primitive)
  let some result := result | return none
  match Lean.Kernel.check (← Lean.getEnv) {} result.value with
  | .ok _ => return some result
  | .error error =>
    throwThe DesignRefusal
      (.kernelRefusal box.id (← (error.toMessageData (← Lean.getOptions)).toString))

/-- Gives the refusals of the exports of a library where two boxes export a value from one module
by one name, one for every box after the first. -/
def duplicateExportsOf (design : Design.Diagram) : List DesignRefusal :=
  let exports := design.boxes.filterMap fun box ↦
    box.exported.map fun exported ↦ (box.id, exported.module, exported.name)
  exports.zipIdx.filterMap fun ((id, module, name), index) ↦
    if (exports.take index).any fun (_, other, otherName) ↦ other == module && otherName == name
    then some (.untranslatable id s!"Another box exports `{name}` from `{module}`.")
    else none

mutual

/-- Gives the term of an operand of a property of the box of an id and its type, where every value
that a module exports is the local of its box, by the locals of the checked boxes, each by the
module and the name of its export, or refuses with the reason where the operand names a value that
no checked box exports, an unknown operation, or an operand of another type than its port takes. -/
def operandTermOf (literals : Wiring.Literals) (operations : List Design.Operation)
    (locals : List ((String × String) × Lean.Expr)) (id : String) :
    Design.Operand → ExceptT DesignRefusal Lean.MetaM (Lean.Expr × Lean.Expr)
  | .value value => match literals.valueOf value with
    | .ok term => return term
    | .error reason => throwThe DesignRefusal (.untranslatable id
        s!"A property of `{id}` takes a value that is no rational number, no integer, no boolean \
          and no ordering: {reason}")
  | .exported module name => do
    let some bound := locals.lookup (module, name)
      | throwThe DesignRefusal (.untranslatable id
          s!"A property of `{id}` names `{name}` of `{module}`, which no checked box exports.")
    return (bound, ← Lean.Meta.inferType bound)
  | .operation primitive arguments => do
    let some operation := (Wiring.operationOf? primitive).bind fun name ↦
        operations.find? (·.name == name)
      | throwThe DesignRefusal (.unknownPrimitive id primitive)
    unless arguments.length == operation.ports.length do
      throwThe DesignRefusal (.untranslatable id s!"A property of `{id}` applies `{primitive}` to \
        {arguments.length} operands, and it takes {operation.ports.length}.")
    let operands ← operandTermsOf literals operations locals id arguments
    for ((port, operand), (_, type)) in operation.ports.zip operands do
      let expected := operand.typeOf literals.rational literals.boolean
      unless ← Lean.Meta.isDefEq type expected do
        throwThe DesignRefusal
          (.wireMismatch id port (← printedOf type) (← printedOf expected))
    let function ← operation.termOf literals.rational literals.boolean
    return ((Lean.mkAppN function (operands.map (·.1)).toArray).headBeta,
      operation.value.typeOf literals.rational literals.boolean)

/-- Gives the terms of the operands of a property and their types, in order. -/
def operandTermsOf (literals : Wiring.Literals) (operations : List Design.Operation)
    (locals : List ((String × String) × Lean.Expr)) (id : String) :
    List Design.Operand → ExceptT DesignRefusal Lean.MetaM (List (Lean.Expr × Lean.Expr))
  | [] => return []
  | operand :: rest => return (← operandTermOf literals operations locals id operand) ::
      (← operandTermsOf literals operations locals id rest)

end

/-- Gives the values that an operand names, each by the path of the module that exports it and the
name of its export, in the order that the operand names them. -/
def exportsOf : Design.Operand → List (String × String)
  | .value _ => []
  | .exported module name => [(module, name)]
  | .operation _ arguments => argumentsExportsOf arguments
where
  /-- Gives the values that the operands name, in order. -/
  argumentsExportsOf : List Design.Operand → List (String × String)
    | [] => []
    | operand :: rest => exportsOf operand ++ argumentsExportsOf rest

/-- Gives the property of the core that a property of the value of a checked box takes, where the
kernel of Lean computes its operand to be true, by the locals of the checked boxes and their closed
terms, or refuses with the reason where its operand has no boolean term, the kernel computes it to
be false or to no boolean, or the term has no term of the core. -/
def propertyOf (context : ToCore.Context)
    (unavailable : Core.Primitive → Option String) (literals : Wiring.Literals)
    (operations : List Design.Operation) (locals : List ((String × String) × Lean.Expr))
    (closed : List Lean.Expr) (checked : Checked) (property : Design.Property) :
    ExceptT DesignRefusal Lean.MetaM Design.Core.Property := do
  let (term, type) ← operandTermOf literals operations locals checked.box property.holds
  unless ← Lean.Meta.isDefEq type literals.boolean do
    throwThe DesignRefusal (.untranslatable checked.box s!"The property of `{checked.box}` that \
      it {property.statement} holds of no boolean.")
  -- The term with the closed term of every box in place of its local, which the kernel computes.
  let value := term.replaceFVars (locals.map (·.2)).toArray closed.toArray
  let computes : Lean.Name → ExceptT DesignRefusal Lean.MetaM Bool := fun expected ↦ do
    match Lean.Kernel.isDefEq (← Lean.getEnv) {} value (.const expected []) with
    | .ok holds => return holds
    | .error error =>
      let message ← (error.toMessageData (← Lean.getOptions)).toString
      throwThe DesignRefusal (.kernelRefusal checked.box message)
  unless ← computes ``Bool.true do
    if ← computes ``Bool.false then
      throwThe DesignRefusal (.falseProperty checked.box property.statement)
    throwThe DesignRefusal (.kernelRefusal checked.box s!"The kernel of Lean computes the property \
      of `{checked.box}` that it {property.statement} to no boolean.")
  -- The test names every value by the name of its export alone, which one module gives.
  let exports := (exportsOf property.holds).eraseDups
  if let some (module, name) := exports.find? fun (module, name) ↦
      exports.any fun (other, otherName) ↦ other != module && otherName == name then
    throwThe DesignRefusal (.untranslatable checked.box s!"The property of `{checked.box}` that \
      it {property.statement} names `{name}` of `{module}` beside a value of another module by \
      the same name.")
  match ← termOf context unavailable type term with
  | (_, .ok holds) =>
    return { box := checked.box, name := checked.name, statement := property.statement,
             holds := ← targetTermOf holds, exports }
  | (_, .error refusal) => throwThe DesignRefusal (.untranslatable checked.box
      (← (← Lean.addMessageContext refusal.render).toString))

/-- Gives the properties of the core of the values of the checked boxes of a library, in the order
of the boxes, and the refusals of the properties that the kernel of Lean computes to be false or
that have no term of the core, where every checked box is a local by the name of its export. -/
def propertiesOf (context : ToCore.Context)
    (unavailable : Core.Primitive → Option String) (literals : Wiring.Literals)
    (operations : List Design.Operation) (design : Design.Diagram) (checked : List Checked) :
    Lean.MetaM (List DesignRefusal × List Design.Core.Property) :=
  bind checked [] []
where
  /-- Binds every checked box to a local by the name of its export, after the locals of the boxes
  before it and beside their closed terms, and gives the properties once every box is bound. -/
  bind : List Checked → List ((String × String) × Lean.Expr) → List Lean.Expr →
      Lean.MetaM (List DesignRefusal × List Design.Core.Property)
    | box :: rest, locals, closed => do
      let some exported := (design.boxes.find? (·.id == box.box)).bind (·.exported)
        | bind rest locals closed
      Lean.Meta.withLetDecl (.mkSimple box.name) box.type box.value fun bound ↦
        bind rest (locals ++ [((exported.module, exported.name), bound)]) (closed ++ [box.value])
    | [], locals, closed => checked.foldlM (init := ([], [])) fun (refusals, properties) box ↦ do
      let some exported := (design.boxes.find? (·.id == box.box)).bind (·.exported)
        | return (refusals, properties)
      exported.properties.foldlM (init := (refusals, properties)) fun (refusals, properties)
          property ↦ do
        match ← (propertyOf context unavailable literals operations locals closed box
            property).run with
        | .ok property => return (refusals, properties ++ [property])
        | .error refusal => return (refusals ++ [refusal], properties)

/-- Gives what Lean makes of a library, given the context of a translation into the core and the
reason why the target does not implement a primitive, where it does not. -/
def elaborate (context : ToCore.Context)
    (unavailable : Core.Primitive → Option String) (design : Design.Diagram) : Lean.MetaM Outcome := do
  let some literals ← Design.Wiring.literalsOf context.rules
    | return {
        refusals := [.untranslatable design.name "The rules of the translator give no constants \
          of the values of a library."]
        types := [], terms := [], design := { name := design.name, bindings := [], checks := [] } }
  let operations ← Design.operations
  let (ordered, cyclic) := design.orderOf
  let (refusals, checked) ← ordered.foldlM (init := ([], [])) fun (refusals, checked) box ↦ do
    match ← (checkedOf literals operations design checked box).run with
    | .ok (some box) => return (refusals, checked ++ [box])
    | .ok none => return (refusals, checked)
    | .error refusal => return (refusals ++ [refusal], checked)
  let cycle := if cyclic.isEmpty then [] else [DesignRefusal.cyclicDesign (cyclic.map (·.id))]
  let outcome ← outcomeOf context unavailable design.name [] checked
  let (falseProperties, properties) ←
    propertiesOf context unavailable literals operations design checked
  return { outcome with
    refusals := duplicateExportsOf design ++ refusals ++ cycle ++ outcome.refusals ++
      falseProperties
    design := { outcome.design with properties } }

end Design.Elaborate.Library
