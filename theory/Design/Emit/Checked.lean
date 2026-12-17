/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Design.Check.Image
public import Design.Emit.Core
public import Translator.Target.JavaScript.Effect.Parameter

import Design.Check.Image.Layout
import Design.Emit.Program
import Design.Wiring.Derived
import Translator.Core.Carrier
import Translator.Core.Json
import Translator.Target.JavaScript.Print

meta import Mathlib.Init -- shake: keep

/-!
# Checked

The module defines the program of Effect of a diagram of signals that the checker gives with the
kernel of Lean alone, {lit}`<Name>.wiring.ts`, and its test, {lit}`<Name>.wiring.test.ts`, the same
files that the program {lit}`elaborator` writes. The design of the core of the diagram binds the
term of every box of an operation, which the image holds as the program {lit}`palette` reads it from
the theory, and the machine, the state, the inputs, and the outputs of the diagram, which the
module builds from the compilation of the diagram, with the combinators by the declarations that
the image names, each in the module that the image gives it, and checks the inputs and the outputs
against the values that the kernel of Lean computes. The module lowers and prints the design as
{module}`Design.Emit.Program` does for the program {lit}`elaborator`.

## Implementation Notes

The module builds the terms of the core from the compilation of the diagram rather than reading
the terms of Lean, as the reading of the theory takes the elaborator of Lean, which the checker
does not link. The program {lit}`palette` reads every part that only a reading gives, the term of
every operation and the module of every combinator, into the image, so the module states only the
shapes of the plumbing, and a check of the checker in Node.js holds every file it gives equal to
the file of the program {lit}`elaborator`.

A diagram whose leaf is no operation gives no program, as the image holds the term of the core of
no other leaf, and neither does a rational number that is no integer, as the target Effect has no
expression of a fraction.
-/

public section

namespace Design.Emit.Checked

open Design Design.Check Translator Translator.Target

/-- Gives the string that a definition of the image holds, or none where it holds none. -/
def stringOf? (image : Image) (name : Lean.Name) : Option String :=
  match image.environment.find? name with
  | some (.defnInfo information) => match information.value with
    | .lit (.strVal text) => some text
    | _ => none
  | _ => none

/-- Reads the value that a definition of the image holds as its JSON, or refuses with the reason
where the image holds none or the JSON gives none. -/
def jsonOf {α : Type} [Lean.FromJson α] (image : Image) (name : Lean.Name) : Except String α := do
  let some text := stringOf? image name | throw s!"The image holds no `{name}`."
  Lean.fromJson? (← Lean.Json.parse text)

/-- Gives the term of the core of a value, a rational number as the literal of a natural number or
the fraction of two, in lowest terms, negated where it is negative, and an integer as the literal of
a natural number, negated where it is negative, as the reading of the theory
gives the term of Lean of the value, or refuses with the reason where a denominator is zero. -/
def valueTermOf : Value → Except String Core.Term
  | .rational numerator denominator =>
    let divisor := numerator.natAbs.gcd denominator
    if denominator == 0 then
      throw s!"The rational number `{numerator}/{denominator}` takes a positive denominator."
    else
      let magnitude := match denominator / divisor with
        | 1 => Core.Term.primitive .rationalLiteral [.natural (numerator.natAbs / divisor)]
        | reduced => .primitive .rationalFraction
          [.natural (numerator.natAbs / divisor), .natural reduced]
      pure (if numerator < 0 then .primitive .rationalNegate [magnitude] else magnitude)
  | .integer value =>
    let magnitude := Core.Term.primitive .integerLiteral [.natural value.natAbs]
    pure (if value < 0 then .primitive .integerNegate [magnitude] else magnitude)
  | .boolean value => pure (.primitive (if value then .booleanTrue else .booleanFalse) [])
  | .ordering .lt => pure (.primitive .orderingLess [])
  | .ordering .eq => pure (.primitive .orderingEqual [])
  | .ordering .gt => pure (.primitive .orderingGreater [])
  | .pair first second => return .pair none (← valueTermOf first) (← valueTermOf second)
  | .stream opening rest => do
    let rest ← valueTermOf rest
    let opening ← opening.attach.mapM fun ⟨value, _⟩ ↦ valueTermOf value
    return opening.foldr (fun value stream ↦ .primitive .streamCons [value, stream])
      (.primitive .streamConst [rest])

/-- Gives the value of the core of a value that the kernel of Lean computes for a signal, or
refuses with the reason where it is a stream. -/
def coreValueOf : Value → Except String Core.Value
  | .rational numerator denominator => pure (.rational numerator denominator)
  | .integer value => pure (.integer value)
  | .boolean value => pure (.boolean value)
  | .ordering value => pure (.ordering value)
  | .pair first second => return .pair (← coreValueOf first) (← coreValueOf second)
  | .stream .. => throw "A value of a signal is no stream."

/-- Gives the type of the core of the values of a type of the plumbing, a pair as the product of
its two components by the fields {lit}`fst` and {lit}`snd`. -/
def typeTermOf : Wiring.ValueType → Core.TypeTerm
  | .rational => .rational
  | .integer => .integer
  | .boolean => .boolean
  | .ordering => .ordering
  | .unit => .unit
  | .pair first second => .product (typeTermOf first) (typeTermOf second)

/-- Gives the term of the core of a selection of a value, given the term of the value and the term
of the value of every constant box by its id, or refuses with the reason where a constant box has
no term. -/
def selectionTermOf (constants : List (String × Core.Term)) (value : Core.Term) :
    Wiring.Selection → Except String Core.Term
  | .whole => pure value
  | .first of => return .element (← selectionTermOf constants value of) 0
  | .second of => return .element (← selectionTermOf constants value of) 1
  | .pair first second =>
    return .pair none (← selectionTermOf constants value first)
      (← selectionTermOf constants value second)
  | .constant id => match constants.lookup id with
    | some term => pure term
    | none => throw s!"The constant box `{id}` has no term."

/-- Gives the type of the values of the plumbing that a value of a constant takes, or none for a
stream, which no constant gives. -/
def valueTypeOf : Value → Option Wiring.ValueType
  | .rational .. => some .rational
  | .integer _ => some .integer
  | .boolean _ => some .boolean
  | .ordering _ => some .ordering
  | .pair first second => return .pair (← valueTypeOf first) (← valueTypeOf second)
  | .stream .. => none

/-- Gives the type of the values of a selection of a value of a type, given the type of the value
of every constant box by its id, or none where the selection takes a component of no pair or names
a constant box of no type. -/
def selectionTypeOf (constantTypes : List (String × Wiring.ValueType)) (type : Wiring.ValueType) :
    Wiring.Selection → Option Wiring.ValueType
  | .whole => some type
  | .first of => match selectionTypeOf constantTypes type of with
    | some (.pair first _) => some first
    | _ => none
  | .second of => match selectionTypeOf constantTypes type of with
    | some (.pair _ second) => some second
    | _ => none
  | .pair first second =>
    return .pair (← selectionTypeOf constantTypes type first)
      (← selectionTypeOf constantTypes type second)
  | .constant id => constantTypes.lookup id

/-- Gives the type of the core of a closed type that a combinator takes, a type of the values of a
signal or a carrier as {name}`Translator.Core.reducedCarrierOf` reduces it: the rational numbers,
the integers, the booleans, the orderings, the type of one value, which the carrier of a machine of
a function takes as {name}`PUnit`, and the product of two such types, or refuses with the reason. -/
def closedTypeTermOf (grammar : Wiring.Grammar) : Nat → Lean.Expr → Except String Core.TypeTerm
  | 0, type => throw s!"`{type}` takes no type of the core within the fuel."
  | fuel + 1, type =>
    if type == grammar.rational then pure .rational
    else if type == grammar.integer then pure .integer
    else if type == grammar.boolean then pure .boolean
    else if type == grammar.ordering then pure .ordering
    else if type == grammar.unit || type.isConstOf ``PUnit then pure .unit
    else match type.getAppArgs with
      | #[first, second] =>
        if (Lean.mkApp2 grammar.product first second).headBeta == type then
          return .product (← closedTypeTermOf grammar fuel first)
            (← closedTypeTermOf grammar fuel second)
        else throw s!"`{type}` takes no type of the core."
      | _ => throw s!"`{type}` takes no type of the core."

/-- Gives the types of the core that an application of the combinator of a field of the grammar
takes, by the names that the declaration of the combinator gives them, where the image places them
in the application, the carrier of a machine reduced as {name}`Translator.Core.reducedCarrierOf`
reduces it, or refuses with the reason where the image places none or a type takes no type of the
core. -/
def instantiationOf (image : Image) (field : String) (application : Lean.Expr) :
    Except String (List (String × Core.TypeTerm)) := do
  let scheme : List (String × Core.InstantiationSource) ←
    jsonOf image (Image.instantiationName field)
  let arguments := application.getAppArgs.toList
  let fuel := application.approxDepth.toNat + 256
  scheme.mapM fun (name, source) ↦ do
    let some type := match source with
        | .argument index => arguments[index]?
        | .carrier index structureName field => arguments[index]?.map fun argument ↦
          Translator.Core.reducedCarrierOf image.environment fuel
            (.proj structureName field argument)
      | throw s!"The application of the combinator `{field}` takes no type at `{name}`."
    return (name, ← closedTypeTermOf image.grammar fuel type)

/-- What the term of the core of the machine of a diagram names: the declaration of the combinator
of every field of the grammar that names one, the types that the application of the combinator of
a term of the grammar takes, the type of the values of every type of the plumbing, the term and the
type of the value of every constant box, and the name of the binding of every leaf box, each by its
id. -/
structure Names where
  /-- The declaration of the combinator of every field of the grammar that names one. -/
  references : List (String × Lean.Name)
  /-- The types that the application of the combinator of a field of the grammar takes at a term
  of the grammar, by their names. -/
  instantiationOf : String → Wiring.Term → Except String (List (String × Core.TypeTerm))
  /-- The type of the values of every type of the plumbing. -/
  valueTypes : List (Lean.Expr × Wiring.ValueType)
  /-- The term of the value of every constant box by its id. -/
  constants : List (String × Core.Term)
  /-- The type of the value of every constant box by its id. -/
  constantTypes : List (String × Wiring.ValueType)
  /-- The name of the binding of every leaf box by its id. -/
  leaves : List (String × String)

/-- Gives the declaration of the combinator of a field of the grammar, or refuses with the reason
where the image holds none. -/
def Names.referenceOf (names : Names) (field : String) : Except String Lean.Name :=
  match names.references.lookup field with
  | some declaration => pure declaration
  | none => throw s!"The image holds no declaration of the combinator `{field}`."

/-- Gives the term of the core of the machine of a term of the grammar, the term that the reading
of the theory gives the term of Lean that {name}`Wiring.Term.toExpr` builds, every leaf box the
local of its binding, or refuses with the reason where a box or a type has none. -/
def machineTermOf (names : Names) : Wiring.Term → Except String Core.Term
  | .box id => match names.leaves.lookup id with
    | some name => pure (.bound name)
    | none => throw s!"The box `{id}` has no binding."
  | term@(.identity _) => do
    return .call (.global (← names.referenceOf "identity") (← names.instantiationOf "identity" term)
      []) []
  | term@(.ofFunction domain selection) => do
    let some type := names.valueTypes.lookup domain
      | throw "A function of the plumbing takes a type that carries no values of a signal."
    -- The type of the value of the function, as the reading of the theory gives the function of
    -- the term of Lean.
    return .global (← names.referenceOf "ofFunction") (← names.instantiationOf "ofFunction" term)
      [.lambda { pattern := .name "value", type := some (typeTermOf type) }
        (← selectionTermOf names.constants (.bound "value") selection)
        ((selectionTypeOf names.constantTypes type selection).map typeTermOf)]
  | term@(.series first second) => do
    return .global (← names.referenceOf "series") (← names.instantiationOf "series" term)
      [← machineTermOf names first, ← machineTermOf names second]
  | term@(.parallel first second) => do
    return .global (← names.referenceOf "parallel") (← names.instantiationOf "parallel" term)
      [← machineTermOf names first, ← machineTermOf names second]
  | term@(.feedback body) => do
    return .global (← names.referenceOf "feedback") (← names.instantiationOf "feedback" term)
      [← machineTermOf names body]

/-- Gives the term of the core of a state, given the term of the initial value of every delay box
by its id, every leaf box of an operation the one value of the type of one value, or refuses with
the reason where a delay box has no initial value. -/
def stateTermOf (initials : List (String × Core.Term)) : Wiring.State → Except String Core.Term
  | .unit | .box _ => pure .unit
  | .delay id => match initials.lookup id with
    | some term => pure term
    | none => throw s!"The delay box `{id}` has no initial value."
  | .pair first second =>
    return .pair none (← stateTermOf initials first) (← stateTermOf initials second)

/-- Gives the term of the core of the stream of the inputs of a diagram, the right-nested zip of
the streams of its input boxes, or none for none. -/
def inputsTermOf : List Core.Term → Option Core.Term
  | [] => none
  | [stream] => some stream
  | stream :: rest => (inputsTermOf rest).map fun rest ↦ .primitive .streamZip [stream, rest]

/-- The number of the first elements of a stream that a test of a design checks. -/
def checkedCount : Nat := 5

/-- Gives the design of the core of a diagram of signals that the kernel of Lean checks against the
image, or refuses with the reason where a leaf box is no operation or a term has no term of the
core. -/
def designOf (image : Image) (design : Design.Diagram) (diagram : Image.Diagram) :
    Except DesignRefusal Design.Core := do
  let boxOf := fun (id : String) ↦ design.boxes.find? (·.id == id)
  -- Every leaf box is an operation, whose term the image holds.
  let operations ← diagram.leaves.mapM fun id ↦ do
    let some operation := (boxOf id).bind (Wiring.operationOf? ·.primitive)
      | throw (.untranslatable id s!"`{id}` is a leaf of the palette, whose program only the \
          program `elaborator` gives.")
    let some name := Design.Emit.Program.bindingNameOf? id
      | throw (.untranslatable id s!"`{id}` gives no name of TypeScript.")
    let term ← (jsonOf image (Image.operationCoreName operation)).mapError
      (DesignRefusal.untranslatable id ·)
    return ({ box := id, name, term } : Design.Core.Binding)
  for binding in operations do
    if ["machine", "state", "inputs", "outputs"].contains binding.name then
      throw (.untranslatable binding.box
        s!"A box takes the name `{binding.name}` of a binding of the diagram.")
  let references ← Wiring.Grammar.combinators.mapM fun field ↦ do
    return (field, ← (jsonOf image (Image.referenceName field)).mapError
      (DesignRefusal.untranslatable "machine" ·))
  -- The term of the value of a parameter of a box.
  let parameterOf := fun (id parameter : String) ↦
    match (boxOf id).bind (·.values.lookup parameter) with
    | some value => (valueTermOf value).mapError (DesignRefusal.untranslatable id ·)
    | none => throw (DesignRefusal.missingParameter id parameter)
  let constants ← (design.boxes.filter (·.primitive == "Wiring.constant")).mapM fun box ↦ do
    return (box.id, ← parameterOf box.id "value")
  let constantTypes := (design.boxes.filter (·.primitive == "Wiring.constant")).filterMap fun box ↦
    (box.values.lookup "value" >>= valueTypeOf).map (box.id, ·)
  let initials ← diagram.compiled.delays.mapM fun (id, _) ↦ do
    return (id, ← parameterOf id "initial")
  let streams ← diagram.compiled.inputs.mapM (parameterOf · "inputs")
  -- The types that the application of a combinator takes, read from the term of Lean of the term
  -- of the grammar as {name}`Wiring.Term.toExpr` builds it.
  let instantiationOf := fun (field : String) (term : Wiring.Term) ↦ do
    let some (application, _, _) := Wiring.Term.toExpr image.grammar diagram.leafTypes
        (diagram.machines.lookup ·) term
      | throw s!"The combinator `{field}` has no term of Lean."
    Design.Emit.Checked.instantiationOf image field application
  let names : Names := {
    references, instantiationOf, valueTypes := diagram.run.valueTypes, constants, constantTypes
    leaves := operations.map fun binding ↦ (binding.box, binding.name) }
  let machine ← (machineTermOf names diagram.compiled.term).mapError
    (DesignRefusal.untranslatable "machine" ·)
  let state ← (stateTermOf initials diagram.compiled.state).mapError
    (DesignRefusal.untranslatable "state" ·)
  let some inputs := inputsTermOf streams
    | throw (.untranslatable "inputs" s!"`{design.name}` has no input box.")
  let behavior ← (names.referenceOf "behavior").mapError (DesignRefusal.untranslatable "outputs" ·)
  let behaviorInstantiation ←
      (Design.Emit.Checked.instantiationOf image "behavior" diagram.outputs).mapError
    (DesignRefusal.untranslatable "outputs" ·)
  -- The first values of the inputs and the outputs that the kernel of Lean computes.
  let inputValues ← (image.valuesOf Value.depth diagram.compiled.input
        ((List.range checkedCount).map fun index ↦ Lean.mkApp diagram.inputs (Lean.mkNatLit index))
      >>= (·.mapM coreValueOf)).mapError
    fun reason ↦ DesignRefusal.untranslatable "inputs"
      s!"The kernel of Lean computes no value of the inputs: {reason}."
  let outputValues ← (diagram.run.outputs.mapM coreValueOf).mapError
    (DesignRefusal.untranslatable "outputs" ·)
  return {
    name := design.name
    bindings := operations ++ [
      { box := "machine", name := "machine", term := machine },
      { box := "state", name := "state", term := state },
      { box := "inputs", name := "inputs", term := inputs },
      { box := "outputs", name := "outputs",
        term := .global behavior behaviorInstantiation
          [.bound "machine", .bound "state", .bound "inputs"] }]
    checks := [
      { box := "inputs", name := "inputs", values := inputValues },
      { box := "outputs", name := "outputs", values := outputValues }] }

/-- Gives the module of the theory that every declaration that a design of the core names lies in,
as the image holds it, or refuses with the first declaration whose module the image does not hold,
as the checker reads no record of the theory. -/
def modulesOf (image : Image) (design : Design.Core) :
    Except DesignRefusal (List (Lean.Name × Lean.Name)) := do
  let modules : List (Lean.Name × Lean.Name) ← (jsonOf image Image.modulesName).mapError
    (DesignRefusal.untranslatable design.name ·)
  match design.references.find? fun declaration ↦ (modules.lookup declaration).isNone with
  | some declaration =>
    throw (.untranslatable design.name
      s!"The image holds no module of the declaration `{declaration}`.")
  | none => pure modules

/-- Gives what the target Effect knows of the type parameters of every declaration that a design
of the core names, as the image holds it, or refuses with the first declaration whose type
parameters the image does not hold, as the checker reads no declaration of the theory. -/
def parametersOf (image : Image) (design : Design.Core) :
    Except DesignRefusal (List (Lean.Name × List JavaScript.Effect.DeclaredParameter)) := do
  let parameters : List (Lean.Name × List JavaScript.Effect.DeclaredParameter) ←
    (jsonOf image Image.parametersName).mapError (DesignRefusal.untranslatable design.name ·)
  match design.references.find? fun declaration ↦ (parameters.lookup declaration).isNone with
  | some declaration =>
    throw (.untranslatable design.name
      s!"The image holds no type parameters of the declaration `{declaration}`.")
  | none => pure parameters

/-- Gives the program of a diagram of signals of a name whose file holds a text and the test of the
program, the texts that the program {lit}`elaborator` writes to {lit}`<Name>.wiring.ts` and
{lit}`<Name>.wiring.test.ts`, checked against the image, or refuses with the reasons. -/
def programOf (image : Image) (name text : String) :
    IO (Except (List DesignRefusal) (String × String)) := do
  let core := do
    let design ← ((Design.read name text).map Design.Diagram.unfold).mapError ([·])
    (designOf image design (← image.diagramOf design)).mapError ([·])
  match core with
  | .error refusals => return .error refusals
  | .ok core =>
    let theory := image.package
    let directory := match theory with
      | .str _ last => last
      | _ => ""
    let header := Design.Emit.Program.designHeaderOf name
    -- The image gives the module and the type parameters of every declaration that the design
    -- names, or the design has no program.
    match do return (← modulesOf image core, ← parametersOf image core) with
    | .error refusal => return .error [refusal]
    | .ok (modules, parameters) =>
      -- The image holds no declaration that takes another name in its package than its own, as
      -- the palette refuses one.
      let namingOf := JavaScript.Effect.namingOf theory
        (fun declaration ↦ (modules.lookup declaration).getD .anonymous) fun _ ↦ none
      let parametersOf := fun declaration ↦ (parameters.lookup declaration).getD []
      match Design.Emit.Program.designModuleOf theory namingOf parametersOf
          (Design.Emit.Program.packageNameOf directory)
          header core with
      | .error refusal =>
        return .error [.untranslatable name (← refusal.render.toString)]
      | .ok program =>
        return .ok (program.print,
          (Design.Emit.Program.designTestModuleOf namingOf header s!"./{name}.wiring" core).print)

end Design.Emit.Checked
