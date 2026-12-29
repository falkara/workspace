module

meta import Design.Wiring.Derived

/-!
# Derived

The module defines the checks of the unfolding of the derived boxes of a design: two accumulators
in series between an input and an output unfold into the boxes of their diagrams, each under the id
of its derived box, the input of the first wired from the input of the design, the input of the
second from the sum of the first, and the output of the design from the sum of the second, while a
design without a derived box unfolds into itself. A design whose boxes have the ids that the boxes
of a derived box would take unfolds as the design does under other ids, up to the ids alone, and a
box inside a derived box of a derived box takes the id of no box of the design either.

## Implementation Notes

The checks compare the unfolding with the text that it prints by {lit}`#guard_msgs` on
{lit}`#eval`, as {lit}`#guard` emits no message on success, which the linter
{option}`linter.hashCommand` of Mathlib refuses.
-/

open Design

/-- Two accumulators in series between an input and an output. -/
meta def twoAccumulators : Design.Diagram where
  name := "Twice accumulated"
  boxes := [
    { id := "values", primitive := "Wiring.input", parameters := [],
      values := [("inputs", .stream [.rational 1 1] (.rational 2 1))] },
    { id := "first", primitive := "Derived.accumulator", parameters := [] },
    { id := "second", primitive := "Derived.accumulator", parameters := [] },
    { id := "result", primitive := "Wiring.output", parameters := [] }]
  wires := [
    { «from» := { box := "values", port := "signal" }, to := { box := "first", port := "input" } },
    { «from» := { box := "first", port := "output" }, to := { box := "second", port := "input" } },
    { «from» := { box := "second", port := "output" },
      to := { box := "result", port := "signal" } }]

/-- Prints the boxes and the wires of a design. -/
meta def printOf (design : Design.Diagram) : IO Unit := do
  design.boxes.forM fun box ↦ IO.println s!"{box.id} {box.primitive}"
  design.wires.forM fun wire ↦ IO.println
    s!"{wire.from.box} {wire.from.port} → {wire.to.box} {wire.to.port}"

/--
info: values Wiring.input
first-previous Wiring.delay
first-sum Operation.add
second-previous Wiring.delay
second-sum Operation.add
result Wiring.output
second-sum output → result signal
values signal → first-sum first
first-previous output → first-sum second
first-sum output → first-previous input
first-sum output → second-sum first
second-previous output → second-sum second
second-sum output → second-previous input
-/
#guard_msgs in
#eval printOf twoAccumulators.unfold

/-- info: true -/
#guard_msgs in
#eval (Design.accumulator.design.unfold == Design.accumulator.design : Bool)

/-- Two sums apart from each other, one drawn out as a delay and an addition of the given ids and
one the accumulator {lit}`box-3`. -/
meta def twoSums (delay addition : String) : Design.Diagram where
  name := "Two sums"
  boxes := [
    { id := "box-1", primitive := "Wiring.input", parameters := [],
      values := [("inputs", .stream [] (.rational 1 1))] },
    { id := delay, primitive := "Wiring.delay", parameters := [],
      values := [("initial", .rational 0 1)] },
    { id := addition, primitive := "Operation.add", parameters := [] },
    { id := "box-3", primitive := "Derived.accumulator", parameters := [] },
    { id := "box-2", primitive := "Wiring.output", parameters := [] },
    { id := "box-7", primitive := "Wiring.input", parameters := [],
      values := [("inputs", .stream [] (.rational 10 1))] },
    { id := "box-8", primitive := "Wiring.output", parameters := [] }]
  wires := [
    { «from» := { box := "box-1", port := "signal" }, to := { box := addition, port := "first" } },
    { «from» := { box := delay, port := "output" }, to := { box := addition, port := "second" } },
    { «from» := { box := addition, port := "output" }, to := { box := delay, port := "input" } },
    { «from» := { box := "box-7", port := "signal" }, to := { box := "box-3", port := "input" } },
    { «from» := { box := addition, port := "output" }, to := { box := "box-2", port := "signal" } },
    { «from» := { box := "box-3", port := "output" }, to := { box := "box-8", port := "signal" } }]

/--
info: box-1 Wiring.input
box-3-previous Wiring.delay
box-3-sum Operation.add
box-3-derived1-previous Wiring.delay
box-3-derived1-sum Operation.add
box-2 Wiring.output
box-7 Wiring.input
box-8 Wiring.output
box-1 signal → box-3-sum first
box-3-previous output → box-3-sum second
box-3-sum output → box-3-previous input
box-3-sum output → box-2 signal
box-3-derived1-sum output → box-8 signal
box-7 signal → box-3-derived1-sum first
box-3-derived1-previous output → box-3-derived1-sum second
box-3-derived1-sum output → box-3-derived1-previous input
-/
#guard_msgs in
#eval printOf (twoSums "box-3-previous" "box-3-sum").unfold

/-- Gives a design with every id of a box replaced by a function. -/
meta def renamed (rename : String → String) (design : Design.Diagram) : Design.Diagram :=
  { design with
    boxes := design.boxes.map fun box ↦ { box with id := rename box.id }
    wires := design.wires.map fun wire ↦ {
      «from» := { wire.from with box := rename wire.from.box }
      to := { wire.to with box := rename wire.to.box } } }

/-- info: true -/
#guard_msgs in
#eval show Bool from
  let rename := fun
    | "box-4" => "box-3-previous"
    | "box-5" => "box-3-sum"
    | "box-3-previous" => "box-3-derived1-previous"
    | "box-3-sum" => "box-3-derived1-sum"
    | id => id
  (twoSums "box-3-previous" "box-3-sum").unfold == renamed rename (twoSums "box-4" "box-5").unfold

/-- A full adder beside boxes that have the ids of the boxes of its half adders, one of which is a
derived box as well. -/
meta def adderBesideItsIds : Design.Diagram where
  name := "Adder beside its ids"
  boxes := [
    { id := "adder", primitive := "Derived.fullAdder", parameters := [] },
    { id := "adder-bits-exclusiveOr", primitive := "Operation.exclusiveOr", parameters := [] },
    { id := "adder-bits-derived1", primitive := "Operation.not", parameters := [] },
    { id := "adder-withCarry-and", primitive := "Derived.accumulator", parameters := [] }]
  wires := []

/--
info: adder-bits-derived2-exclusiveOr
adder-bits-derived2-and
adder-withCarry-derived1-exclusiveOr
adder-withCarry-derived1-and
adder-or
adder-bits-exclusiveOr
adder-bits-derived1
adder-withCarry-and-previous
adder-withCarry-and-sum
-/
#guard_msgs in
#eval adderBesideItsIds.unfold.boxes.forM fun box ↦ IO.println box.id
