module

meta import Translator.Target.JavaScript.Print
meta import Translator.Target.JavaScript.Runtime.Effect
meta import Translator.Target.JavaScript.Runtime.Plain

/-!
# Monad

The module defines the checks of the realization of the monad of the computations: the function that
the runtime Effect calls for every operation, and that the rule of every runtime for the primitive
of an operation is the implementation that the realization gives.

## Implementation Notes

The checks compare the operations with their expected values by {lit}`#guard_msgs` on {lit}`#eval`,
as {lit}`#guard` emits no message on success, which the linter {option}`linter.hashCommand` of
Mathlib refuses.
-/

open Translator Translator.Target.JavaScript

/-- Gives every operation of the realization of a monad with the primitive that the core states it
by. -/
private meta def operationsOf (monad : MonadRealization) :
    List (Core.Primitive × Implementation) :=
  [(.monadPure, monad.pure), (.monadMap, monad.map), (.monadBind, monad.bind),
    (.monadMap₂, monad.map₂), (.computationFail, monad.fail)]

/--
info: ["monadPure: Effect.succeed(a)", "monadMap: Effect.map(b, a)", "monadBind: Effect.flatMap(a, b)",
 "monadMap₂: Effect.zipWith(b, c, (current, input) => step)", "computationFail: Effect.fail(a)"]
-/
#guard_msgs in
#eval (operationsOf Runtime.effect.monad).map fun (primitive, implementation) ↦
  -- The function that the binary map takes gives a function, whose parameters the template merges.
  let function := if primitive == Core.Primitive.monadMap₂ then
      Expression.arrow [] [.mk (.identifier "current") none] .inline none
        (.expression (.arrow [] [.mk (.identifier "input") none] .inline none
          (.expression (.identifier "step"))))
    else .identifier "a"
  let expression := implementation.template.instantiate
    [function, .identifier "b", .identifier "c"]
  s!"{primitive.word}: {(expression.toOption.map Expression.print).getD "none"}"

/-- info: true -/
#guard_msgs in
#eval [Runtime.effect, Runtime.plain].all fun runtime ↦
  (operationsOf runtime.monad).all fun (primitive, implementation) ↦
    runtime.rule primitive == implementation.realization
