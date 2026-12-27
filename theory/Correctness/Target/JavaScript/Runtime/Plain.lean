/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Correctness.Specification
public import Correctness.Target.JavaScript.Assumption
public import Translator.Target.JavaScript.Runtime.Plain.Computation

import all Translator.Target.JavaScript.Runtime.Plain
import all Translator.Target.JavaScript.Runtime
import all Translator.Target.JavaScript.Template

/-!
# Plain

The module defines the hypothesis under which the runtime of plain objects implements the
operations of a monad, and the facts of the model of JavaScript that their proofs share: the
computations of the interpretation run in the monad that reads an environment and may fail by a
morphism of monads, and a value represents a computation where, called with a value that represents
an environment, it gives the object of the outcome of the run of the computation in the
environment. Every operation of the monad proves its assumption in a module of its name beside this
one, such as {lit}`Correctness/Target/JavaScript/Runtime/Plain/Map`.

## Implementation Notes

The hypothesis speaks of the representation, and of the host only that a function that gives a
computation at {lit}`undefined` gives it without an argument, as the runtime calls a thunk, since a
computation of the runtime is an arrow function and its outcome a literal object, both of which the
model of JavaScript evaluates itself.

An outcome is an object whose property {lit}`_tag` tells a success from a failure, and which may
hold further properties, as a computation that a program of the runtime writes by hand may give
one.
-/

@[expose] public section

namespace Translator.Correctness.Target.JavaScript.Runtime.Plain

open Core hiding Value
open Translator.Target Translator.Target.JavaScript

variable {interpretation : Interpretation} (host : Host)

/-- Tells whether a value of JavaScript is the object of an outcome of a computation: the object of
the success of a value that a value of JavaScript represents, or of the failure of an error that a
value of JavaScript represents. -/
def Outcome {Error α : Type} (error : Value → Error → Prop) (value : Value → α → Prop)
    (outcome : Value) : Except Error α → Prop
  | .ok a => ∃ properties, outcome = .object properties ∧
    properties.lookup "_tag" = some (.string "Success") ∧
    ∃ held, properties.lookup "value" = some held ∧ value held a
  | .error e => ∃ properties, outcome = .object properties ∧
    properties.lookup "_tag" = some (.string "Failure") ∧
    ∃ held, properties.lookup "error" = some held ∧ error held e

/-- Tells whether a value of JavaScript runs a computation that reads an environment and may fail:
called with any value of {lit}`this`, a value that represents an environment, and any further
arguments, it gives the object of the outcome of the computation in the environment. -/
def Runs {Environment Error α : Type} (environment : Value → Environment → Prop)
    (error : Value → Error → Prop) (value : Value → α → Prop) (computation : Value)
    (c : ReaderT Environment (Except Error) α) : Prop :=
  ∀ this argument r rest, environment argument r →
    ∃ outcome, Calls host computation this (argument :: rest) outcome ∧
      Outcome error value outcome (c r)

/-- The hypothesis of the runtime of plain objects on a representation: the specification of the
runtime, what represents an environment and an error, and that a value represents a computation
where it runs the image of the computation. -/
structure Hypothesis (representation : Representation interpretation) extends
    Specification interpretation where
  /-- What represents an environment. -/
  environment : Value → Environment → Prop
  /-- What represents an error. -/
  error : Value → Error → Prop
  /-- A value represents a computation where it runs its image. -/
  monadic_iff {α : Type} (value : Value → α → Prop) (computation : Value)
    (c : interpretation.types.monad α) :
    representation.monadic value computation c ↔
      Runs host environment error value computation (run c)
  /-- The image of the failure with an error that a value represents, where the computations of
  the interpretation fail, is the failure with an error that the value represents. -/
  run_throw {α : Type} {errorType : SemanticType}
    {failing : MonadExceptOf (errorType.Denotation interpretation.types) interpretation.types.monad}
    (failure : interpretation.failure = some ⟨errorType, failing⟩) {held : Value}
    {e : errorType.Denotation interpretation.types} :
    Represents host representation errorType held e →
      ∃ raised, run (α := α) (letI := failing; throw e) = throwThe Error raised ∧ error held raised
  /-- The image of the handling of a failure, where the computations of the interpretation fail, is
  the handling of the failure of the image by a handler that gives, at the error that a value
  represents, the image of what the handler gives at an error that the value represents. -/
  run_tryCatch {α : Type} {errorType : SemanticType}
    {failing : MonadExceptOf (errorType.Denotation interpretation.types) interpretation.types.monad}
    (failure : interpretation.failure = some ⟨errorType, failing⟩)
    (c : interpretation.types.monad α)
    (h : errorType.Denotation interpretation.types → interpretation.types.monad α) :
    ∃ k, run (letI := failing; tryCatch c h) = tryCatchThe Error (run c) k ∧
      ∀ held raised, error held raised →
        ∃ e, Represents host representation errorType held e ∧ k raised = run (h e)
  /-- A function of the host that gives a computation at {lit}`undefined` gives it without an
  argument. -/
  omits : OmitsUndefined host representation

variable {host} {representation : Representation interpretation}

/-- The call of an arrow function between parentheses at expressions gives what its body gives in
the environment of its parameters bound to the values of the expressions. -/
theorem evaluates_callArrow {environment : Environment} {parameters : List JavaScript.Parameter}
    {body : JavaScript.Body} {arguments : List JavaScript.Expression} {values : List Value}
    {bound : Environment} {result : Value}
    (evaluated : EvaluatesAll host environment arguments values)
    (binds : bindParameters? parameters values = some bound)
    (gives : EvaluatesBody host (bound ++ environment) body result) :
    Evaluates host environment
      (.call (.parenthesized (.arrow [] parameters .inline none body)) arguments) result :=
  .callParenthesized (.call (by simp) (by simp) .arrow evaluated (.closure binds gives))

/-- The object of a success with a value evaluates to a literal object that is the outcome of the
value. -/
theorem outcome_successOf {Error α : Type} {error : Value → Error → Prop}
    {value : Value → α → Prop} {environment : Environment} {expression : JavaScript.Expression}
    {held : Value} {a : α} (evaluated : Evaluates host environment expression held)
    (represents : value held a) :
    ∃ outcome, Evaluates host environment (Plain.successOf expression) outcome ∧
      Outcome error value outcome (.ok a) :=
  ⟨_, .parenthesized (.object (.cons .literal (.cons evaluated .nil))),
    _, rfl, rfl, held, rfl, represents⟩

/-- The expression that binds a name to the computation that a thunk gives evaluates to what its
body evaluates to, where the call of the thunk without an argument gives the computation. -/
theorem evaluates_forcedOf {environment : Environment} {thunk name : String}
    {body : JavaScript.Expression} {function computation result : Value}
    (looked : environment.lookup thunk = some function)
    (calls : Calls host function .undefined [] computation)
    (evaluated : Evaluates host ((name, computation) :: environment) body result) :
    Evaluates host environment (Plain.forcedOf thunk name body) result :=
  evaluates_callArrow (.cons (.call (by simp) (by simp) (.identifier looked) .nil calls) .nil) rfl
    (.expression evaluated)

/-- The expression that runs a computation in the environment and goes on with a body at the
object of its success evaluates to the outcome of the bind of the outcome of the computation and
what the body gives, where the body gives an outcome at every value of the computation, which the
property {lit}`value` of the object gives. -/
theorem evaluates_onSuccessOf {Error α β : Type} {error : Value → Error → Prop}
    {value : Value → α → Prop} {result : Value → β → Prop} {environment : Environment}
    {computation name : String} {body : JavaScript.Expression} {function argument first : Value}
    {o : Except Error α} {k : α → Except Error β}
    (looked : environment.lookup computation = some function)
    (argumentLooked : environment.lookup "environment" = some argument)
    (calls : Calls host function .undefined [argument] first)
    (gives : Outcome error value first o)
    (continues : ∀ a held, o = .ok a →
      host.Property first "value" held →
      value held a →
      ∃ outcome, Evaluates host ((name, first) :: environment) body outcome ∧
        Outcome error result outcome (k a)) :
    ∃ outcome, Evaluates host environment (Plain.onSuccessOf computation name body) outcome ∧
      Outcome error result outcome (o.bind k) := by
  have named : List.lookup name ((name, first) :: environment) = some first := by simp
  have evaluated : EvaluatesAll host environment
      [.call (.identifier computation) [.identifier "environment"]] [first] :=
    .cons (.call (by simp) (by simp) (.identifier looked) (.cons (.identifier argumentLooked) .nil)
      calls) .nil
  cases o with
  | ok a =>
    obtain ⟨properties, rfl, tagged, held, valued, represents⟩ := gives
    obtain ⟨outcome, bodyEvaluates, isOutcome⟩ :=
      continues a held rfl valued represents
    exact ⟨outcome, evaluates_callArrow evaluated rfl (.expression (.conditionalTrue
      (.compare (.member (.identifier named) tagged) .literal rfl) bodyEvaluates)), isOutcome⟩
  | error e =>
    obtain ⟨properties, rfl, tagged, failure⟩ := gives
    exact ⟨_, evaluates_callArrow evaluated rfl (.expression (.conditionalFalse
      (.compare (.member (.identifier named) tagged) .literal rfl) (.identifier named))),
      properties, rfl, tagged, failure⟩

end Translator.Correctness.Target.JavaScript.Runtime.Plain
