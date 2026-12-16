module

meta import Translator.Target.JavaScript.Erasure
meta import Translator.Target.JavaScript.Print

/-!
# Erasure

The module defines the check of the erasure of the types of a module: a module of an import of
types alone, an import of names among which a type, an alias of a type, an interface, an exported
function with an overload, type parameters, annotated parameters, an optional parameter, and an
annotated result, and a constant whose type is annotated and whose value is a generic call of an
arrow function of an annotated parameter that gives an array as a tuple, prints as JavaScript
without them.

## Implementation Notes

The check compares the printed text with its expected value by {lit}`#guard_msgs` on {lit}`#eval`,
as {lit}`#guard` emits no message on success, which the linter {option}`linter.hashCommand` of
Mathlib refuses.
-/

open Translator.Target.JavaScript

/--
info: // A module.
import { Schema } from 'effect';

export function twice(
value,
) {
return [value, value];
}
export const pair = Schema.make((value) => [value, value]);
-/
#guard_msgs in
#eval IO.print (Module.erase {
  header := "A module."
  imports := [[.named true [⟨false, "Option"⟩] "effect"],
    [.named false [⟨true, "Brand"⟩, ⟨false, "Schema"⟩] "effect"]]
  statements := [
    .typeAlias none true "Pair" [.mk .inferred "A" none none]
      (.tuple [.reference (.identifier "A") [], .reference (.identifier "A") []]),
    .interface none true "Pairing" [] none
      [.property none "first" (.keyword .number)],
    .function none true "twice" [.call [] [.mk (.identifier "value") (some (.keyword .number))]
        (.keyword .number)] [.mk .inferred "A" none none]
      [.mk (.identifier "value") (some (.reference (.identifier "A") []))] true
      (some (.tuple [.reference (.identifier "A") [], .reference (.identifier "A") []]))
      [.return (.asConst (.array [.identifier "value", .identifier "value"]))],
    .constant none true "pair" (some (.keyword .unknown))
      (.call (.instantiation (.symbol (.effect "Schema" "make")) [.keyword .number])
        [.arrow [] [.mk (.identifier "value") (some (.keyword .number))] .inline
          (some (.keyword .unknown))
          (.expression (.asConst (.array [.identifier "value", .identifier "value"])))])]
  }).print
