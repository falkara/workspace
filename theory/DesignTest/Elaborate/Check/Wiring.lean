module

meta import Design.Check.Image
meta import Design.Emit.Checked
meta import Design.Elaborate.Check
import Design.Emit.Exports.Command
import Translation.Comments.Effect
import Translation.Descriptions
import Translation.Names.Effect
import Translation.Rules
import all Falkara.Simulation.Functor.EffectFunctor
import all Falkara.Simulation.Coalgebra.MealyMachine
-- The boxes, which the palette names and a program brings into its environment, whole, as this
-- check runs the design in its own environment and the operation of every box reads its comment.
import all Catalog.Affine.Homothety
import all Catalog.Affine.LineMap
import all Catalog.Affine.Midpoint
import all Catalog.Affine.PointReflection
import all Catalog.Arithmetic.Abs
import all Catalog.Arithmetic.Add
import all Catalog.Arithmetic.Divide
import all Catalog.Arithmetic.Logarithm
import all Catalog.Arithmetic.Modulo
import all Catalog.Arithmetic.Multiply
import all Catalog.Arithmetic.Power
import all Catalog.Arithmetic.Root
import all Catalog.Arithmetic.Subtract
import all Catalog.Category.Functor
import all Catalog.Conditional.Cases
import all Catalog.Conditional.If
import all Catalog.Logic.And
import all Catalog.Logic.Difference
import all Catalog.Logic.Equivalent
import all Catalog.Logic.ExclusiveOr
import all Catalog.Logic.Implies
import all Catalog.Logic.Not
import all Catalog.Logic.Or
import all Catalog.Order.Compare
import all Catalog.Order.Maximum
import all Catalog.Order.Minimum
import all Catalog.Relation.EqualTo
import all Catalog.Relation.GreaterThan
import all Catalog.Relation.GreaterThanOrEqualTo
import all Catalog.Relation.LessThan
import all Catalog.Relation.LessThanOrEqualTo
import all Catalog.Relation.NotEqualTo
import all Catalog.System.Coalgebra
-- The documentation of the fields of a coalgebra, which the export of its item takes.
import all Mathlib.CategoryTheory.Endofunctor.Algebra

/-!
# Wiring

The module defines the checks of the program {lit}`elaborator` on the diagrams of signals in
{lit}`applications/editor/designs`, which take values and no text of Lean. Lean accepts the running
sum by a feedback, {lit}`Accumulator`, gives the type and the term of its operation, the addition,
and of the machine, the state, the inputs, and the outputs of the diagram, and its run, and the
program {lit}`elaborator` writes the program of the diagram, which binds every term, and its test,
which checks the first five inputs and outputs against the values that the kernel of Lean computes,
the running sum {lit}`1, 3, 5, 7, 9`. The diagram {lit}`Twice` of the two running sums in a row
and the product of the second with a constant 2 gives the outputs of the box {lit}`box-5`
of the design {lit}`Twice`, {lit}`2, 8, 18, 32, 50`, and the diagram {lit}`Threshold` of a running
sum that falls back to 0 once it exceeds a constant 5, by a comparison and a choice, gives
{lit}`1, 3, 5, 0, 2`. The checker gives the run of the three diagrams that the program
{lit}`elaborator` gives, against the image of the checker, refuses a text of Lean, and refuses an
image whose last definition takes its type as its value, which the kernel refuses as it replays the
image. Lean refuses a delay without an initial value, a text of a leaf that does not elaborate, a
wire of a type that its leaf does not take, and a loop through no delay, each with its kind, its
box, its port or its parameter, and its message. A box whose id gives the name of a binding of the
diagram, {lit}`machine`, Lean refuses with the check of the diagram, and the checker with its
program alone, as the check of the checker binds no name.

## Implementation Notes

The checks read the accepted diagrams from the files of the editor, so that the fixtures that CI
translates and the checks are the same diagrams, and take the modules of the package from the design
of its library, as the program does.
-/

export_library "../../../../libraries/simulation/Simulation.library.json"

/--
info: {
  "design": "Accumulator",
  "accepted": true,
  "refusals": [],
  "types": {
    "box-3": "MealyMachine (Rat × Rat) Rat Id",
    "machine": "MealyMachine Rat Rat Id",
    "state": "((PUnit.{1} × PUnit.{1}) × PUnit.{1}) × Rat",
    "inputs": "Stream' Rat",
    "outputs": "Stream' Rat"
  },
  "terms": {
    "box-3": {
      "lean": "MealyMachine.ofFunction fun operands ↦ operands.1 + operands.2",
      "effect": "MealyMachine.ofFunction((operands: readonly [Rational.Rational, Rational.Rational]) => Rational.sum(operands[0], operands[1]))",
      "binding": "box3"
    },
    "machine": {
      "lean": "MealyMachine.feedback\n  (MealyMachine.series (MealyMachine.series (MealyMachine.ofFunction fun value ↦ (value.1, value.2)) box3)\n    (MealyMachine.ofFunction fun value ↦ (value, value)))",
      "effect": "MealyMachine.feedback(MealyMachine.series(MealyMachine.series(MealyMachine.ofFunction((value: readonly [Rational.Rational, Rational.Rational]) => [value[0], value[1]] as const), box3), MealyMachine.ofFunction((value: Rational.Rational) => [value, value] as const)))",
      "binding": "machine"
    },
    "state": {
      "lean": "(((PUnit.unit, PUnit.unit), PUnit.unit), 0)",
      "effect": "[[[undefined, undefined] as const, undefined] as const, Rational.fromBigInt(0n)] as const",
      "binding": "state"
    },
    "inputs": {
      "lean": "Stream'.cons 1 (Stream'.const 2)",
      "effect": "Stream.prepend(Stream.forever(Stream.succeed(Rational.fromBigInt(2n))), [Rational.fromBigInt(1n)])",
      "binding": "inputs"
    },
    "outputs": {
      "lean": "MealyMachine.behavior machine state inputs",
      "effect": "MealyMachine.behavior(machine, state, inputs)",
      "binding": "outputs"
    }
  },
  "run": {"inputs":["box-1"],"outputs":[{"denominator":"1","numerator":"1"},{"denominator":"1","numerator":"3"},{"denominator":"1","numerator":"5"},{"denominator":"1","numerator":"7"},{"denominator":"1","numerator":"9"}],"state":{"_tag":"Pair","first":{"_tag":"Pair","first":{"_tag":"Pair","first":{"_tag":"Unit"},"second":{"_tag":"Box","id":"box-3"}},"second":{"_tag":"Unit"}},"second":{"_tag":"Delay","id":"box-2"}},"term":{"_tag":"Feedback","body":{"_tag":"Series","first":{"_tag":"Series","first":{"_tag":"OfFunction","domain":{"_tag":"Pair","first":{"_tag":"Rational"},"second":{"_tag":"Rational"}},"selection":{"_tag":"Pair","first":{"_tag":"First","of":{"_tag":"Whole"}},"second":{"_tag":"Second","of":{"_tag":"Whole"}}}},"second":{"_tag":"Box","id":"box-3"}},"second":{"_tag":"OfFunction","domain":{"_tag":"Rational"},"selection":{"_tag":"Pair","first":{"_tag":"Whole"},"second":{"_tag":"Whole"}}}}}}
}
// Written by the elaborator from the design `Accumulator`, so every change by hand is lost when the elaborator runs.
import { MealyMachine } from '@falkara/simulation';
import { Rational, Stream } from 'effect';

/** The term of the box `box-3` of the design, which the kernel of Lean checks. */
export const box3 = MealyMachine.ofFunction((operands: readonly [Rational.Rational, Rational.Rational]) => Rational.sum(operands[0], operands[1]));

/** The term of the box `machine` of the design, which the kernel of Lean checks. */
export const machine = MealyMachine.feedback(MealyMachine.series(MealyMachine.series(MealyMachine.ofFunction((value: readonly [Rational.Rational, Rational.Rational]) => [value[0], value[1]] as const), box3), MealyMachine.ofFunction((value: Rational.Rational) => [value, value] as const)));

/** The term of the box `state` of the design, which the kernel of Lean checks. */
export const state = [[[undefined, undefined] as const, undefined] as const, Rational.fromBigInt(0n)] as const;

/** The term of the box `inputs` of the design, which the kernel of Lean checks. */
export const inputs = Stream.prepend(Stream.forever(Stream.succeed(Rational.fromBigInt(2n))), [Rational.fromBigInt(1n)]);

/** The term of the box `outputs` of the design, which the kernel of Lean checks. */
export const outputs = MealyMachine.behavior(machine, state, inputs);
// Written by the elaborator from the design `Accumulator`, so every change by hand is lost when the elaborator runs.
import { describe, expect, it } from '@effect/vitest';
import { Effect, Rational, Stream } from 'effect';

import * as Design from './Accumulator.wiring';

describe('Accumulator', () => {
/** Checks that the box `inputs` gives the first elements that the kernel of Lean computes for its term, which checks the chain from the design to the program and not the correctness of the program, as a prefix of a stream is no proof of the stream. */
it('inputs', () => {
const actual = Effect.runSync(Stream.runCollect(Stream.take(Design.inputs, 5)));
const expected = [Rational.fromBigInt(1n), Rational.fromBigInt(2n), Rational.fromBigInt(2n), Rational.fromBigInt(2n), Rational.fromBigInt(2n)];
expect(actual).toEqual(expected);
});

/** Checks that the box `outputs` gives the first elements that the kernel of Lean computes for its term, which checks the chain from the design to the program and not the correctness of the program, as a prefix of a stream is no proof of the stream. */
it('outputs', () => {
const actual = Effect.runSync(Stream.runCollect(Stream.take(Design.outputs, 5)));
const expected = [Rational.fromBigInt(1n), Rational.fromBigInt(3n), Rational.fromBigInt(5n), Rational.fromBigInt(7n), Rational.fromBigInt(9n)];
expect(actual).toEqual(expected);
});
});
-/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  let (diagnostics, program) ← Design.Elaborate.wiringOf `Falkara.Simulation "@falkara/simulation"
    [(`Falkara.Simulation.Coalgebra.MealyMachine,
      include_str "../../../Falkara/Simulation/Coalgebra/MealyMachine.lean")]
    "Accumulator" (include_str "../../../../applications/editor/designs/Accumulator.wiring.json")
  IO.print diagnostics
  if let some (program, test) := program then
    IO.print program
    IO.print (test.getD "")

/--
info: const expected = [Rational.fromBigInt(2n), Rational.fromBigInt(8n), Rational.fromBigInt(18n), Rational.fromBigInt(32n), Rational.fromBigInt(50n)];
the same values as the box `box-5` of the design: true
-/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  let sources := [(`Falkara.Simulation.Coalgebra.MealyMachine,
    include_str "../../../Falkara/Simulation/Coalgebra/MealyMachine.lean")]
  let (_, wiring) ← Design.Elaborate.wiringOf `Falkara.Simulation "@falkara/simulation" sources
    "Twice" (include_str "../../../../applications/editor/designs/Twice.wiring.json")
  let (_, design) ← Design.Elaborate.designOf `Falkara.Simulation "@falkara/simulation" sources
    "Twice" (include_str "../../../../applications/editor/designs/Twice.design.json")
  -- The values that the last test of a program checks, the outputs of the diagram and the stream
  -- of the box `box-5` of the design.
  let valuesOf := fun (program : Option (String × Option String)) ↦
    ((((program.bind (·.2)).getD "").splitOn "\n").filter (·.startsWith "const expected")).getLast?
  IO.println ((valuesOf wiring).getD "")
  IO.println s!"the same values as the box `box-5` of the design: \
    {(valuesOf wiring).isSome && valuesOf wiring == valuesOf design}"

/--
info: {
  "design": "Refused",
  "accepted": false,
  "refusals": [
    {
      "kind": "missingParameter",
      "box": "box-2",
      "parameter": "initial",
      "message": "The parameter `initial` of `box-2` has no text."
    }
  ],
  "types": {},
  "terms": {}
}
{
  "design": "Refused",
  "accepted": false,
  "refusals": [
    {
      "kind": "parameterType",
      "box": "box-2",
      "parameter": "f",
      "message": "The text of `f` of `box-2` does not elaborate at `?Input → ?Output`: Invalid projection: Type of\n  pair\nis not known; cannot resolve projection `3`"
    }
  ],
  "types": {},
  "terms": {}
}
{
  "design": "Refused",
  "accepted": false,
  "refusals": [
    {
      "kind": "wireMismatch",
      "box": "box-2",
      "port": "input",
      "message": "The wire into `input` of `box-2` carries `Rat`, and the port takes `Rat × Rat`."
    }
  ],
  "types": {},
  "terms": {}
}
{
  "design": "Refused",
  "accepted": false,
  "refusals": [
    {
      "kind": "loopWithoutDelay",
      "message": "The wires lead around a loop without a delay among `box-2`, `box-4`, `box-3`, so none of them has a value at a step before the others."
    }
  ],
  "types": {},
  "terms": {}
}
-/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  -- A diagram of boxes, each by its id, its primitive, and its parameters, and of wires, each from
  -- a port of a box to a port of a box, as the editor writes a design.
  let diagramOf := fun (boxes : List (String × String × List (String × String)))
      (wires : List (String × String × String × String)) ↦
    let boxes := boxes.map fun (id, primitive, parameters) ↦
      s!"\{\"id\":\"{id}\",\"primitive\":\"{primitive}\",\"position\":\{\"x\":0,\"y\":0},\
        \"parameters\":\{{",".intercalate (parameters.map fun (name, text) ↦
          s!"\"{name}\":{Lean.Json.compress (.str text)}")}}}"
    let wires := wires.map fun (source, sourcePort, box, port) ↦
      s!"\{\"from\":\{\"box\":\"{source}\",\"port\":\"{sourcePort}\"},\
        \"to\":\{\"box\":\"{box}\",\"port\":\"{port}\"}}"
    s!"\{\"boxes\":[{",".intercalate boxes}],\"wires\":[{",".intercalate wires}]}"
  let input := ("box-1", "Wiring.input", [("inputs", "Stream'.const (1 : Rat)")])
  let sum :=
    ("box-2", "MealyMachine.ofFunction", [("f", "fun (pair : Rat × Rat) => pair.1 + pair.2")])
  let output := ("box-3", "Wiring.output", [])
  let diagrams := [
    diagramOf [input, ("box-2", "Wiring.delay", []), output]
      [("box-1", "signal", "box-2", "input"), ("box-2", "output", "box-3", "signal")],
    diagramOf [input, ("box-2", "MealyMachine.ofFunction", [("f", "fun pair => pair.3")]), output]
      [("box-1", "signal", "box-2", "input"), ("box-2", "output", "box-3", "signal")],
    diagramOf [input, sum, output]
      [("box-1", "signal", "box-2", "input"), ("box-2", "output", "box-3", "signal")],
    diagramOf [input, sum, ("box-4", "Wiring.pair", []), output]
      [("box-1", "signal", "box-4", "first"), ("box-2", "output", "box-4", "second"),
        ("box-4", "pair", "box-2", "input"), ("box-2", "output", "box-3", "signal")]]
  diagrams.forM fun text ↦ do
    let (diagnostics, program) ← Design.Elaborate.wiringOf `Falkara.Simulation "@falkara/simulation"
      [(`Falkara.Simulation.Coalgebra.MealyMachine,
        include_str "../../../Falkara/Simulation/Coalgebra/MealyMachine.lean")]
      "Refused" text
    IO.print diagnostics
    if program.isSome then IO.println "a program"

/--
info: power: export const box2 = MealyMachine.ofFunction((operands: readonly [Rational.Rational, bigint]) => Option.getOrElse(Rational.pow(operands[0], globalThis.Number(operands[1])), Function.constant(Rational.fromBigInt(0n))));
power: the same program of both: true
power to a rational number: wireMismatch, wireMismatch
power without an exponent: missingInput, missingInput
root: export const box2 = MealyMachine.ofFunction((operands: readonly [Rational.Rational, readonly [bigint, bigint]]) => ((degree: bigint, places: bigint, value: Rational.Rational) => degree <= 0n || Rational.isNegative(value) ? Rational.fromBigInt(0n) : Rational.multiply(Rational.fromBigInt(BigInt.nthRootUnsafe(((scaled: Rational.Rational) => scaled.numerator / scaled.denominator)(Rational.multiply(value, Rational.powUnsafe(Rational.fromBigInt(10n), globalThis.Number(degree * places)))), globalThis.Number(degree))), Rational.powUnsafe(Rational.fromBigInt(10n), globalThis.Number(0n - places))))(operands[1][0], operands[1][1], operands[0]));
root: the same program of both: true
logarithm: export const box2 = MealyMachine.ofFunction((operands: readonly [bigint, Rational.Rational]) => ((base: number, value: Rational.Rational) => base <= 1 ? 0n : globalThis.BigInt(Option.getOrElse(Array.findLast(Array.range(0 - value.denominator.toString(2).length, value.numerator.toString(2).length), (exponent) => Rational.isLessThanOrEqualTo(Rational.powUnsafe(Rational.fromBigInt(globalThis.BigInt(base)), exponent), value)), Function.constant(0))))(globalThis.Number(operands[0] < 0n ? 0n : operands[0]), operands[1]));
logarithm: the same program of both: true
modulo: export const box2 = MealyMachine.ofFunction((operands: readonly [bigint, bigint]) => operands[1] === 0n ? operands[0] : (operands[0] % operands[1] < 0n ? operands[0] % operands[1] + (operands[1] < 0n ? 0n - operands[1] : operands[1]) : operands[0] % operands[1]));
modulo: the same program of both: true
cases: export const box2 = MealyMachine.ofFunction((operands: readonly [Ordering.Ordering, readonly [Rational.Rational, readonly [Rational.Rational, Rational.Rational]]]) => operands[0] === -1 ? operands[1][0] : (operands[0] === 0 ? operands[1][1][0] : operands[1][1][1]));
cases: the same program of both: true
abs: export const box2 = MealyMachine.ofFunction((operands: Rational.Rational) => Rational.max(operands, Rational.negate(operands)));
abs: the same program of both: true
lineMap: export const box2 = MealyMachine.ofFunction((operands: readonly [Rational.Rational, readonly [Rational.Rational, Rational.Rational]]) => Rational.sum(Rational.multiply(operands[1][1], Rational.subtract(operands[1][0], operands[0])), operands[0]));
lineMap: the same program of both: true
midpoint: export const box2 = MealyMachine.ofFunction((operands: readonly [Rational.Rational, Rational.Rational]) => Option.getOrElse(Rational.divide(Rational.sum(operands[0], operands[1]), Rational.fromBigInt(2n)), Function.constant(Rational.fromBigInt(0n))));
midpoint: the same program of both: true
pointReflection: export const box2 = MealyMachine.ofFunction((operands: readonly [Rational.Rational, Rational.Rational]) => Rational.sum(Rational.subtract(operands[0], operands[1]), operands[0]));
pointReflection: the same program of both: true
homothety: export const box2 = MealyMachine.ofFunction((operands: readonly [Rational.Rational, readonly [Rational.Rational, Rational.Rational]]) => Rational.sum(Rational.multiply(operands[1][0], Rational.subtract(operands[1][1], operands[0])), operands[0]));
homothety: the same program of both: true
equalTo: export const box2 = MealyMachine.ofFunction((operands: readonly [Rational.Rational, Rational.Rational]) => Rational.equals(operands[0], operands[1]));
equalTo: the same program of both: true
notEqualTo: export const box2 = MealyMachine.ofFunction((operands: readonly [Rational.Rational, Rational.Rational]) => !Rational.equals(operands[0], operands[1]));
notEqualTo: the same program of both: true
lessThan: export const box2 = MealyMachine.ofFunction((operands: readonly [Rational.Rational, Rational.Rational]) => Rational.isLessThan(operands[0], operands[1]));
lessThan: the same program of both: true
lessThanOrEqualTo: export const box2 = MealyMachine.ofFunction((operands: readonly [Rational.Rational, Rational.Rational]) => Rational.isLessThanOrEqualTo(operands[0], operands[1]));
lessThanOrEqualTo: the same program of both: true
greaterThan: export const box2 = MealyMachine.ofFunction((operands: readonly [Rational.Rational, Rational.Rational]) => Rational.isLessThan(operands[1], operands[0]));
greaterThan: the same program of both: true
greaterThanOrEqualTo: export const box2 = MealyMachine.ofFunction((operands: readonly [Rational.Rational, Rational.Rational]) => Rational.isLessThanOrEqualTo(operands[1], operands[0]));
greaterThanOrEqualTo: the same program of both: true
compare: export const box2 = MealyMachine.ofFunction((operands: readonly [Rational.Rational, Rational.Rational]) => Rational.Order(operands[0], operands[1]));
compare: the same program of both: true
-/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  let bytes ← IO.FS.readBinFile "../applications/checker/assets/Simulation.export"
  let .ok image ← Design.Check.Image.load bytes | IO.println "the image is refused"
  let rational := fun (numerator denominator : String) ↦
    s!"\{\"numerator\":\"{numerator}\",\"denominator\":\"{denominator}\"}"
  let integer := fun (value : String) ↦ s!"\{\"integer\":\"{value}\"}"
  -- An operation of two inputs, each a stream that opens with one value and goes on with another.
  let diagramOf := fun (operation : String) (inputs : List (String × String × String)) ↦
    let boxOf := fun (id primitive values : String) ↦
      s!"\{\"id\":\"{id}\",\"primitive\":\"{primitive}\",\"position\":\{\"x\":0,\"y\":0},\
        \"parameters\":\{},\"values\":\{{values}}}"
    let wireOf := fun (source sourcePort box port : String) ↦
      s!"\{\"from\":\{\"box\":\"{source}\",\"port\":\"{sourcePort}\"},\
        \"to\":\{\"box\":\"{box}\",\"port\":\"{port}\"}}"
    let boxes := inputs.map fun input ↦ boxOf s!"box-{input.1}" "Wiring.input"
      s!"\"inputs\":\{\"opening\":[{input.2.1}],\"rest\":{input.2.2}}"
    let wires := inputs.map fun input ↦ wireOf s!"box-{input.1}" "signal" "box-2" input.1
    s!"\{\"boxes\":[{",".intercalate (boxes ++
      [boxOf "box-2" operation "", boxOf "box-3" "Wiring.output" ""])}],\"wires\":[\
      {",".intercalate (wires ++ [wireOf "box-2" "output" "box-3" "signal"])}]}"
  let base := ("base", rational "-2" "3", rational "2" "1")
  let kindOf := fun (text : String) ↦ (((Lean.Json.parse text).toOption.bind fun json ↦
    ((((json.getObjValD "refusals").getArrVal? 0).toOption.map
      (·.getObjValD "kind")).bind (·.getStr?.toOption))).getD "accepted")
  for (label, text) in [
      ("power", diagramOf "Operation.power" [base, ("exponent", integer "-3", integer "101")]),
      ("power to a rational number", diagramOf "Operation.power"
        [base, ("exponent", rational "3" "1", rational "3" "1")]),
      ("power without an exponent", diagramOf "Operation.power" [base]),
      ("root", diagramOf "Operation.root" [("value", rational "2" "1", rational "27" "8"),
        ("degree", integer "2", integer "3"), ("places", integer "3", integer "-1")]),
      ("logarithm", diagramOf "Operation.logarithm"
        [("base", integer "10", integer "2"), ("value", rational "1" "100", rational "10" "1")]),
      ("modulo", diagramOf "Operation.modulo"
        [("first", integer "-7", integer "7"), ("second", integer "3", integer "0")]),
      ("cases", diagramOf "Operation.cases"
        [("ordering", "-1", "1"), ("less", rational "1" "1", rational "1" "1"),
          ("equal", rational "2" "1", rational "2" "1"),
          ("greater", rational "3" "1", rational "3" "1")]),
      ("abs", diagramOf "Operation.abs" [("value", rational "-1" "2", rational "2" "1")]),
      ("lineMap", diagramOf "Operation.lineMap" [("first", rational "1" "1", rational "2" "1"),
        ("second", rational "3" "1", rational "4" "1"),
        ("ratio", rational "1" "4", rational "1" "2")]),
      ("midpoint", diagramOf "Operation.midpoint"
        [("first", rational "1" "1", rational "2" "1"),
          ("second", rational "4" "1", rational "4" "1")]),
      ("pointReflection", diagramOf "Operation.pointReflection"
        [("center", rational "1" "1", rational "0" "1"),
          ("point", rational "3" "1", rational "5" "1")]),
      ("homothety", diagramOf "Operation.homothety" [("center", rational "1" "1", rational "0" "1"),
        ("ratio", rational "3" "1", rational "1" "2"),
        ("point", rational "2" "1", rational "5" "1")])] ++
      ["equalTo", "notEqualTo", "lessThan", "lessThanOrEqualTo", "greaterThan",
        "greaterThanOrEqualTo", "compare"].map fun (relation : String) ↦
          (relation, diagramOf s!"Operation.{relation}"
            [("first", rational "1" "2", rational "2" "1"),
              ("second", rational "1" "2", rational "1" "1")]) do
    let (diagnostics, program) ← Design.Elaborate.wiringOf `Falkara.Simulation "@falkara/simulation"
      [(`Falkara.Simulation.Coalgebra.MealyMachine,
        include_str "../../../Falkara/Simulation/Coalgebra/MealyMachine.lean")] "Power" text
    if let some (program, test) := program then
      IO.println s!"{label}: {((program.splitOn "\n").find?
        (·.startsWith "export const box2")).getD "no term of the box"}"
      let same ← match ← Design.Emit.Checked.programOf image "Power" text with
        | .ok (checked, checkedTest) => pure (checked == program && some checkedTest == test)
        | .error _ => pure false
      IO.println s!"{label}: the same program of both: {same}"
    else
      IO.println s!"{label}: {kindOf diagnostics}, {kindOf (image.check "Power" text).render}"

/--
info: Accumulator: accepted by both, the same run: true
Twice: accepted by both, the same run: true
Threshold: accepted by both, the same run: true
Text: elaborationUnavailable
Corrupted: refused
-/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  let bytes ← IO.FS.readBinFile "../applications/checker/assets/Simulation.export"
  let .ok image ← Design.Check.Image.load bytes | IO.println "the image is refused"
  let sources := [(`Falkara.Simulation.Coalgebra.MealyMachine,
    include_str "../../../Falkara/Simulation/Coalgebra/MealyMachine.lean")]
  -- The run in the diagnostics of the translator and in those of the checker.
  let runOf := fun (text : String) ↦ (Lean.Json.parse text).toOption.bind
    fun json ↦ (json.getObjVal? "run").toOption
  [("Accumulator", include_str "../../../../applications/editor/designs/Accumulator.wiring.json"),
    ("Twice", include_str "../../../../applications/editor/designs/Twice.wiring.json"),
    ("Threshold", include_str "../../../../applications/editor/designs/Threshold.wiring.json")].forM
    fun (name, text) ↦ do
      let (local_, _) ← Design.Elaborate.wiringOf `Falkara.Simulation "@falkara/simulation" sources
        name text
      let checked := (image.check name text).render
      IO.println s!"{name}: accepted by both, the same run: \
        {(runOf local_).isSome && runOf local_ == runOf checked}"
  -- A leaf with a text of Lean, which the checker does not elaborate.
  let text :=
    (include_str "../../../../applications/editor/designs/Accumulator.wiring.json").replace
    "\"primitive\": \"Operation.add\",\n      \"name\": \"Sum\",\n      \"position\": {\n        \
      \"x\": 320,\n        \"y\": 128\n      },\n      \"parameters\": {}"
    "\"primitive\": \"Operation.add\",\n      \"name\": \"Sum\",\n      \"position\": {\n        \
      \"x\": 320,\n        \"y\": 128\n      },\n      \"parameters\": {\"f\": \
      \"fun pair => pair.1\"}"
  IO.println s!"Text: {((image.check "Text" text).refusals.map (·.kind)).headD "accepted"}"
  -- An image whose last definition takes its type as its value, which the kernel refuses.
  let text := String.fromUTF8! bytes
  let some last := ((text.splitOn "\n").filter (·.startsWith "{\"def\":")).getLast?
    | IO.println "the image holds no definition"
  let field := fun (name : String) ↦ ((Lean.Json.parse last).toOption.bind fun json ↦
    ((json.getObjValD "def").getObjValD name).getNum?.toOption).map toString
  let (some type, some value) := (field "type", field "value") | IO.println "no definition"
  let corrupted := text.replace last (last.replace s!"\"value\":{value}" s!"\"value\":{type}")
  match ← Design.Check.Image.load corrupted.toUTF8 with
  | .ok _ => IO.println "Corrupted: accepted"
  | .error _ => IO.println "Corrupted: refused"

/--
info: Lean: {
  "design": "Named",
  "accepted": false,
  "refusals": [
    {
      "kind": "untranslatable",
      "box": "machine",
      "message": "The term of `machine` has no program: A box takes the name `machine` of a binding of the diagram."
    }
  ],
  "types": {},
  "terms": {}
}

The check of the checker: []
The program of the checker: [untranslatable The term of `machine` has no program: A box takes the name `machine` of a binding of the diagram.]
-/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  let bytes ← IO.FS.readBinFile "../applications/checker/assets/Simulation.export"
  let .ok image ← Design.Check.Image.load bytes | IO.println "the image is refused"
  -- The sum of the accumulator in a box whose id gives the name of the binding `machine`.
  let text :=
    (include_str "../../../../applications/editor/designs/Accumulator.wiring.json").replace
      "\"box-3\"" "\"machine\""
  let refusalsOf := fun (refusals : List Design.DesignRefusal) ↦
    refusals.map fun refusal ↦ s!"{refusal.kind} {refusal.render}"
  let (diagnostics, _) ← Design.Elaborate.wiringOf `Falkara.Simulation "@falkara/simulation"
    [(`Falkara.Simulation.Coalgebra.MealyMachine,
      include_str "../../../Falkara/Simulation/Coalgebra/MealyMachine.lean")] "Named" text
  IO.println s!"Lean: {diagnostics}"
  IO.println s!"The check of the checker: {refusalsOf (image.check "Named" text).refusals}"
  match ← Design.Emit.Checked.programOf image "Named" text with
  | .ok _ => IO.println "The program of the checker: accepted"
  | .error refusals => IO.println s!"The program of the checker: {refusalsOf refusals}"
