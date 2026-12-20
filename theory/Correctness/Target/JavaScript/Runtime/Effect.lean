/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Correctness.Specification
public import Correctness.Target.JavaScript.Assumption
public import Correctness.Target.JavaScript.Runtime.Channel

import all Translator.Target.JavaScript.Runtime.Effect
import all Translator.Target.JavaScript.Runtime
import all Translator.Target.JavaScript.Template

/-!
# Effect

The module defines the hypothesis under which the runtime Effect implements the operations of a
monad, the unfolds of a stream and of a sequence, and the accumulating map and the scan of a
stream, and proves their assumptions under it. The host runs the model of the stream of Effect, as
the functions of the module {lit}`Stream` give a stream whose source is the source that the model
builds from their arguments, and the model of the channel, as those of the module {lit}`Channel` do,
and a value represents a stream, a sequence, or a resumption, in the monad or not, where its source
does. The host runs the model of the fiber of Effect, as the
functions {lit}`Effect.succeed`, {lit}`Effect.fail`, {lit}`Effect.map`, {lit}`Effect.flatMap`, and
{lit}`Effect.zipWith` give an effect whose node is the node that the model builds from their
arguments, and a value represents a computation where it is an effect that runs, in the model, as
the image of the computation by the specification of the runtime.

## Implementation Notes

The hypothesis names the node of an effect by its value, which the model of JavaScript holds as a
value of the host that it does not look into, so the host alone tells which node an effect is.

The binary map of the runtime Effect takes the function of both parameters that the template
merges from the function of the theory, a function that gives a function, so its assumption rests
on the call of the merged function, which gives what the call of the function at the first value
gives at the second.

The unfold of a stream takes the composite of the step with {lit}`Effect.succeed` by
{lit}`Function.flow`, and that of a sequence the composite with {lit}`Option.getOrUndefined`
between them, so the hypothesis states what {lit}`Function.flow` gives at two and at three
functions, called with one argument as the pull of an unfold calls its step, and what
{lit}`Option.getOrUndefined` gives at an option. An accumulating map calls its step, a composite of
two functions, with the state and an element, so the hypothesis states the composite of two
functions at two arguments as well.

A stream that a program gives to a function of the theory may be one that no function of the
hypothesis makes, such as one of the elements of an array, so the hypothesis takes the pulls of the
streams that the host makes as they are.

The functions of the modules {lit}`Option`, {lit}`Result`, {lit}`Exit`, {lit}`Array`, and
{lit}`Function` that a rule or its adapter calls are stated by what they give, as each is a line of
Effect that runs nothing. The proofs of the assumptions that the modules {lit}`Data` and
{lit}`Stream` beside this one hold rest on them.

The check {lit}`CorrectnessTest.Target.JavaScript.Runtime.Effect` gives a host and a representation
that satisfy the hypothesis, so the theorems that rest on it are not vacuous.
-/

@[expose] public section

namespace Translator.Correctness.Target.JavaScript.Runtime.Effect

open Core hiding Value
open Translator.Target Translator.Target.JavaScript

variable {interpretation : Interpretation} (host : Host)

/-- The hypothesis of the runtime Effect on a host and a representation: the specification of the
runtime, the node of every effect, that the functions of Effect give the effects of the nodes that
the model builds, what represents an error, and that a value represents a computation where it is an
effect that runs as the image of the computation. -/
structure Hypothesis (representation : Representation interpretation) extends
    Specification interpretation where
  /-- The node of an effect, by its value. -/
  node? : Value → Option Fiber.Node
  /-- The success of a value is an effect whose node is the success. -/
  succeed (held : Value) : ∃ effect,
    Calls host (host.symbol (.effect "Effect" "succeed")) .undefined [held] effect ∧
      node? effect = some (Fiber.succeed held)
  /-- The failure of an error is an effect whose node is the failure. -/
  fail (held : Value) : ∃ effect,
    Calls host (host.symbol (.effect "Effect" "fail")) .undefined [held] effect ∧
      node? effect = some (Fiber.fail held)
  /-- The map of an effect by a function is an effect whose node is the map. -/
  map (self f : Value) : ∃ effect,
    Calls host (host.symbol (.effect "Effect" "map")) .undefined [self, f] effect ∧
      node? effect = some (Fiber.map self f)
  /-- The bind of an effect and a function is an effect whose node is the bind. -/
  flatMap (self f : Value) : ∃ effect,
    Calls host (host.symbol (.effect "Effect" "flatMap")) .undefined [self, f] effect ∧
      node? effect = some (Fiber.flatMap self f)
  /-- The binary map of two effects by a function is an effect whose node is the binary map. -/
  zipWith (self that f : Value) : ∃ effect,
    Calls host (host.symbol (.effect "Effect" "zipWith")) .undefined [self, that, f] effect ∧
      node? effect = some (Fiber.zipWith self that f)
  /-- The source of a stream, by its value. -/
  source? : Value → Option Stream.Source
  /-- The unfold of a state by a step is a stream, a value of the host, whose source is the
  unfold. -/
  unfold (state step : Value) : ∃ identity held,
    Calls host (host.symbol (.effect "Stream" "unfold")) .undefined [state, step]
      (.host identity held) ∧ source? (.host identity held) = some (.unfold state step)
  /-- The accumulating map of a stream from the state that a function gives by a step is a stream,
  a value of the host, whose source is the accumulating map of the source of the stream. -/
  mapAccum {inputs : Value} {source : Stream.Source} (found : source? inputs = some source)
    (initial step : Value) : ∃ identity held,
    Calls host (host.symbol (.effect "Stream" "mapAccum")) .undefined [inputs, initial, step]
      (.host identity held) ∧
        source? (.host identity held) = some (.mapAccum source initial step)
  /-- The scan of a stream from the state that a function gives by a step is a stream, a value of
  the host, whose source is the scan of the source of the stream. -/
  scan {inputs : Value} {source : Stream.Source} (found : source? inputs = some source)
    (initial step : Value) : ∃ identity held,
    Calls host (host.symbol (.effect "Stream" "scan")) .undefined [inputs, initial, step]
      (.host identity held) ∧ source? (.host identity held) = some (.scan source initial step)
  /-- The map of a stream by a function is a stream, a value of the host, whose source is the map of
  the source of the stream. -/
  streamMap {inputs : Value} {source : Stream.Source} (found : source? inputs = some source)
    (f : Value) : ∃ identity held,
    Calls host (host.symbol (.effect "Stream" "map")) .undefined [inputs, f]
      (.host identity held) ∧ source? (.host identity held) = some (.map source f 0)
  /-- The accumulating map of a stream by a step that gives an effect is a stream whose source is
  the accumulating map of the source of the stream by the step. -/
  mapAccumEffect {inputs : Value} {source : Stream.Source} (found : source? inputs = some source)
    (initial step : Value) : ∃ stream,
    Calls host (host.symbol (.effect "Stream" "mapAccumEffect")) .undefined
      [inputs, initial, step] stream ∧
        source? stream = some (.mapAccumEffect source initial step)
  /-- The scan of a stream by a step that gives an effect is a stream whose source is the scan of
  the source of the stream by the step. -/
  scanEffect {inputs : Value} {source : Stream.Source} (found : source? inputs = some source)
    (initial step : Value) : ∃ stream,
    Calls host (host.symbol (.effect "Stream" "scanEffect")) .undefined [inputs, initial, step]
      stream ∧ source? stream = some (.scanEffect source initial step)
  /-- The pages of a step from a state are a stream whose source is the pages. -/
  paginate (state step : Value) : ∃ stream,
    Calls host (host.symbol (.effect "Stream" "paginate")) .undefined [state, step] stream ∧
      source? stream = some (.paginate (some state) step)
  /-- What a pull of a stream that the host makes gives. -/
  pulled : Value → Stream.Pulled → Prop
  /-- The value of an exit that succeeds, or the error of one that fails. -/
  exit : Value → Except Value Value → Prop
  /-- A value represents a stream where its source represents the stream. -/
  stream_iff {α : Type} (value : Value → α → Prop) (stream : Value) (xs : Stream' α) :
    representation.stream value stream xs ↔ ∃ source, source? stream = some source ∧
      Stream.RepresentsStream host ⟨node?, pulled, representation.option, exit⟩ value source xs
  /-- A value represents a sequence where its source represents the sequence. -/
  sequence_iff {α : Type} (value : Value → α → Prop) (stream : Value) (xs : Stream'.Seq α) :
    representation.sequence value stream xs ↔ ∃ source, source? stream = some source ∧
      Stream.RepresentsSequence host ⟨node?, pulled, representation.option, exit⟩ value source xs
  /-- The source of a channel, by its value. -/
  channel? : Value → Option Channel.Source
  /-- The channel of a stream is a channel whose source is the channel of the source. -/
  toChannel {stream : Value} {source : Stream.Source} (found : source? stream = some source) :
    ∃ channel, Calls host (host.symbol (.effect "Stream" "toChannel")) .undefined [stream]
      channel ∧ channel? channel = some (.stream source)
  /-- The elements of the arrays of a channel are a channel whose source is the elements of the
  arrays of the source. -/
  flattenArray {inputs : Value} {source : Channel.Source} (found : channel? inputs = some source) :
    ∃ channel, Calls host (host.symbol (.effect "Channel" "flattenArray")) .undefined [inputs]
      channel ∧ channel? channel = some (.flattenArray [] source)
  /-- The chunks of the takes of a channel are a channel whose source is the chunks of the takes of
  the source. -/
  flattenTake {inputs : Value} {source : Channel.Source} (found : channel? inputs = some source) :
    ∃ channel, Calls host (host.symbol (.effect "Channel" "flattenTake")) .undefined [inputs]
      channel ∧ channel? channel = some (.flattenTake source)
  /-- A value represents a resumption where its source represents the resumption. -/
  resumption_iff {α β : Type} (value : Value → α → Prop) (result : Value → β → Prop)
    (channel : Value) (x : Falkara.Simulation.Resumption α β) :
    representation.resumption value result channel x ↔ ∃ source, channel? channel = some source ∧
      Channel.RepresentsResumption host ⟨node?, pulled, representation.option, exit⟩ value result
        source x
  /-- The exit of the success of a value is an exit that succeeds with the value. -/
  exitSucceed (held : Value) : ∃ value,
    Calls host (host.symbol (.effect "Exit" "succeed")) .undefined [held] value ∧
      exit value (.ok held)
  /-- The array of a value holds the value alone. -/
  arrayOf (held : Value) :
    Calls host (host.symbol (.effect "Array" "of")) .undefined [held] (.array [held])
  /-- The map of an option by a function holds what the function gives at the value that the option
  holds, and none where the option holds none. -/
  optionMap {option f : Value} {held mapped : Option Value}
    (holds : representation.option option held)
    (gives : Option.Rel (fun held mapped ↦ Calls host f .undefined [held] mapped) held mapped) :
    ∃ result, Calls host (host.symbol (.effect "Option" "map")) .undefined [option, f] result ∧
      representation.option result mapped
  /-- The map of a result by a function holds what the function gives at the success of the result,
  and the failure of the result where it fails. -/
  resultMap {sum f : Value} {held mapped : Value ⊕ Value} (holds : representation.result sum held)
    (gives : Sum.LiftRel Eq (fun held mapped ↦ Calls host f .undefined [held] mapped) held
      mapped) :
    ∃ result, Calls host (host.symbol (.effect "Result" "map")) .undefined [sum, f] result ∧
      representation.result result mapped
  /-- The option of the success of a result holds its success, and none where it fails. -/
  getSuccess {sum : Value} {held : Value ⊕ Value} (holds : representation.result sum held) :
    ∃ option, Calls host (host.symbol (.effect "Result" "getSuccess")) .undefined [sum] option ∧
      representation.option option held.getRight?
  /-- The match of a result that fails gives what its function of a failure gives. -/
  matchFailure {sum held onFailure onSuccess result : Value}
    (holds : representation.result sum (.inl held))
    (gives : Calls host onFailure .undefined [held] result) :
    Calls host (host.symbol (.effect "Result" "match")) .undefined
      [sum, .object [("onSuccess", onSuccess), ("onFailure", onFailure)]] result
  /-- The match of a result that succeeds gives what its function of a success gives. -/
  matchSuccess {sum held onFailure onSuccess result : Value}
    (holds : representation.result sum (.inr held))
    (gives : Calls host onSuccess .undefined [held] result) :
    Calls host (host.symbol (.effect "Result" "match")) .undefined
      [sum, .object [("onSuccess", onSuccess), ("onFailure", onFailure)]] result
  /-- The function that gives a function called without its first argument gives the function. -/
  dual : Effect.Dual host
  /-- The map of effects by a function gives at an effect the effect whose node is the map. -/
  mapBy (f : Value) : ∃ function,
    Calls host (host.symbol (.effect "Effect" "map")) .undefined [f] function ∧
      ∀ self, ∃ effect, Calls host function .undefined [self] effect ∧
        node? effect = some (Fiber.map self f)
  /-- The function that gives a value gives the value without an argument. -/
  constant (held : Value) : ∃ function,
    Calls host (host.symbol (.effect "Function" "constant")) .undefined [held] function ∧
      Calls host function .undefined [] held
  /-- The composite of two functions gives what the second gives at what the first gives, at one
  argument and at two. -/
  flow (first second : Value) : ∃ composite,
    Calls host (host.symbol (.effect "Function" "flow")) .undefined [first, second] composite ∧
      (∀ held middle result, Calls host first .undefined [held] middle →
        Calls host second .undefined [middle] result →
        Calls host composite .undefined [held] result) ∧
      ∀ held other middle result, Calls host first .undefined [held, other] middle →
        Calls host second .undefined [middle] result →
        Calls host composite .undefined [held, other] result
  /-- The composite of three functions gives what the third gives at what the composite of the
  first two gives. -/
  flow₃ (first second third : Value) : ∃ composite,
    Calls host (host.symbol (.effect "Function" "flow")) .undefined [first, second, third]
      composite ∧
      ∀ held middle last result, Calls host first .undefined [held] middle →
        Calls host second .undefined [middle] last → Calls host third .undefined [last] result →
        Calls host composite .undefined [held] result
  /-- The value of an option is the value that it holds, or {lit}`undefined` where it holds none. -/
  getOrUndefined {option : Value} {held : Option Value}
    (holds : representation.option option held) :
    Calls host (host.symbol (.effect "Option" "getOrUndefined")) .undefined [option]
      (held.getD .undefined)
  /-- What represents an error. -/
  error : Value → Error → Prop
  /-- A value represents a computation where it is an effect that runs as its image. -/
  monadic_iff {α : Type} (value : Value → α → Prop) (effect : Value)
    (c : interpretation.types.monad α) :
    representation.monadic value effect c ↔ Fiber.Agrees host node? error value effect (run c)
  /-- A value represents a stream in the monad where its source represents the stream of the images
  of its prefixes. -/
  monadicStream_iff {α : Type} (value : Value → α → Prop) (stream : Value)
    (x : Falkara.Simulation.MonadicStream interpretation.types.monad α) :
    representation.monadicStream value stream x ↔ ∃ source, source? stream = some source ∧
      Stream.RepresentsMonadic host ⟨node?, pulled, representation.option, exit⟩ error value
        source (fun count ↦ run (x count))
  /-- A value represents a resumption in the monad where its source represents the resumption of the
  images of its prefixes. -/
  monadicResumption_iff {α β : Type} (value : Value → α → Prop) (result : Value → β → Prop)
    (channel : Value) (x : Falkara.Simulation.MonadicResumption interpretation.types.monad α β) :
    representation.monadicResumption value result channel x ↔
      ∃ source, channel? channel = some source ∧
        Channel.RepresentsMonadicResumption host ⟨node?, pulled, representation.option, exit⟩ error
          value result source (fun count ↦ run (x count))
  /-- The image of the failure with an error that a value represents, where the computations of
  the interpretation fail, is the failure with an error that the value represents. -/
  run_throw {α : Type} {errorType : SemanticType}
    {failing : MonadExceptOf (errorType.Denotation interpretation.types) interpretation.types.monad}
    (failure : interpretation.failure = some ⟨errorType, failing⟩) {held : Value}
    {e : errorType.Denotation interpretation.types} :
    Represents host representation errorType held e →
      ∃ raised, run (α := α) (letI := failing; throw e) = throwThe Error raised ∧ error held raised

variable {host} {representation : Representation interpretation}

/-- Gives what the host tells of its values under the hypothesis. -/
abbrev Hypothesis.observation (hypothesis : Hypothesis host representation) : Stream.Observation :=
  ⟨hypothesis.node?, hypothesis.pulled, representation.option, hypothesis.exit⟩

/-- The template of a function of both parameters takes, at an argument that it instantiates, an
arrow function that gives an arrow function, and gives the arrow function of both parameters. -/
theorem instantiate_uncurried {arguments : List JavaScript.Expression} {index : ℕ}
    {expression : JavaScript.Expression}
    (instantiated : JavaScript.Template.instantiate arguments (.uncurried index) = .ok expression) :
    ∃ first second outer inner body, arguments[index]? =
      some (.arrow [] [first] outer none (.expression (.arrow [] [second] inner none body))) ∧
      expression = .arrow [] [first, second] .inline none body := by
  simp only [JavaScript.Template.instantiate] at instantiated
  split at instantiated <;> cases instantiated
  exact ⟨_, _, _, _, _, ‹_›, rfl⟩

/-- A template of a call takes the call of the expressions that its callee and its arguments
take. -/
private theorem instantiate_call {arguments : List JavaScript.Expression}
    {callee : JavaScript.Template} {templates : List JavaScript.Template}
    {expression : JavaScript.Expression}
    (instantiated : JavaScript.Template.instantiate arguments (.call callee templates) =
      .ok expression) :
    ∃ function values, JavaScript.Template.instantiate arguments callee = .ok function ∧
      JavaScript.Template.instantiate.instantiateAll arguments templates = .ok values ∧
      expression = .call function values := by
  simp only [JavaScript.Template.instantiate] at instantiated
  cases calleeOf : JavaScript.Template.instantiate arguments callee <;>
    cases valuesOf : JavaScript.Template.instantiate.instantiateAll arguments templates <;>
    simp [calleeOf, valuesOf, bind, Except.bind, pure, Except.pure] at instantiated
  exact ⟨_, _, rfl, rfl, instantiated.symm⟩

/-- Templates in order take the expression of the first and the expressions of the rest. -/
private theorem instantiateAll_cons {arguments : List JavaScript.Expression}
    {template : JavaScript.Template} {templates : List JavaScript.Template}
    {expressions : List JavaScript.Expression}
    (instantiated : JavaScript.Template.instantiate.instantiateAll arguments
      (template :: templates) = .ok expressions) :
    ∃ expression rest, JavaScript.Template.instantiate arguments template = .ok expression ∧
      JavaScript.Template.instantiate.instantiateAll arguments templates = .ok rest ∧
      expressions = expression :: rest := by
  simp only [JavaScript.Template.instantiate.instantiateAll] at instantiated
  cases firstOf : JavaScript.Template.instantiate arguments template <;>
    cases restOf : JavaScript.Template.instantiate.instantiateAll arguments templates <;>
    simp [firstOf, restOf, bind, Except.bind, pure, Except.pure] at instantiated
  exact ⟨_, _, rfl, rfl, instantiated.symm⟩

/-- The call of the arrow function of both parameters of an arrow function that gives an arrow
function gives what the call of the arrow function that the first call gives gives. -/
theorem calls_uncurried {environment : Environment} {first second : JavaScript.Parameter}
    {inner : JavaScript.Layout} {body : JavaScript.Body} {held other middle result : Value}
    (firstCalls : Calls host
      (.closure environment [first] (.expression (.arrow [] [second] inner none body)))
      .undefined [held] middle)
    (secondCalls : Calls host middle .undefined [other] result) :
    Calls host (.closure environment [first, second] body) .undefined [held, other] result := by
  cases firstCalls with
  | host notClosure _ => exact absurd rfl (notClosure _ _ _)
  | closure firstBinds firstGives =>
    cases firstGives with
    | expression evaluated =>
      cases evaluated
      cases secondCalls with
      | host notClosure _ => exact absurd rfl (notClosure _ _ _)
      | closure secondBinds secondGives =>
        cases first
        cases second
        simp only [bindParameters?, Option.bind_eq_bind, Option.pure_def, Option.bind_some,
          List.nil_append, List.headD_cons] at firstBinds secondBinds
        obtain ⟨_, firstBound, ⟨⟩⟩ := Option.bind_eq_some_iff.mp firstBinds
        obtain ⟨_, secondBound, ⟨⟩⟩ := Option.bind_eq_some_iff.mp secondBinds
        rw [← List.append_assoc] at secondGives
        exact .closure (by simp [bindParameters?, firstBound, secondBound]) secondGives

/-- The rule of the value of a computation writes {lit}`Effect.succeed`, so its assumption holds
where the host runs the model of the fiber. -/
theorem assumption_monadPure (hypothesis : Hypothesis host representation) :
    Assumption .effect host representation .monadPure := by
  intro item environment value x expression ⟨held, evaluated, represents⟩
    ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule, Translator.Target.JavaScript.Effect.rule] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  obtain ⟨effect, calls, found⟩ := hypothesis.succeed held
  refine ⟨effect, .call (by simp) (by simp) .symbol (.cons evaluated .nil) calls, ?_⟩
  refine (hypothesis.monadic_iff (α := item.Denotation interpretation.types) _ _
    (letI := interpretation.monadInstance; pure x)).mpr ?_
  rw [hypothesis.run_pure]
  exact Fiber.agrees_succeed found represents

/-- The rule of the failure of a computation writes {lit}`Effect.fail`, so its assumption holds
where the host runs the model of the fiber. -/
theorem assumption_computationFail (hypothesis : Hypothesis host representation) :
    Assumption .effect host representation .computationFail := by
  intro errorType failing failure item environment error e expression
    ⟨held, evaluated, represents⟩ ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule, Translator.Target.JavaScript.Effect.rule] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  obtain ⟨effect, calls, found⟩ := hypothesis.fail held
  refine ⟨effect, .call (by simp) (by simp) .symbol (.cons evaluated .nil) calls, ?_⟩
  obtain ⟨raised, thrown, raisedRepresents⟩ :=
    hypothesis.run_throw (α := item.Denotation interpretation.types) failure represents
  refine (hypothesis.monadic_iff (α := item.Denotation interpretation.types) _ _
    (letI := failing; throw e)).mpr ?_
  rw [thrown]
  exact Fiber.agrees_fail found raisedRepresents

/-- The rule of the map of a computation by a function writes {lit}`Effect.map`, so its assumption
holds where the host runs the model of the fiber. -/
theorem assumption_monadMap (hypothesis : Hypothesis host representation) :
    Assumption .effect host representation .monadMap := by
  intro domain codomain environment function computation f c expression
    ⟨first, firstEvaluates, firstRepresents⟩ ⟨second, secondEvaluates, secondRepresents⟩
    ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule, Translator.Target.JavaScript.Effect.rule] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  obtain ⟨effect, calls, found⟩ := hypothesis.map second first
  refine ⟨effect, .call (by simp) (by simp) .symbol
    (.cons secondEvaluates (.cons firstEvaluates .nil)) calls, ?_⟩
  refine (hypothesis.monadic_iff (α := codomain.Denotation interpretation.types) _ _
    (letI := interpretation.monadInstance; f <$> c)).mpr ?_
  rw [hypothesis.run_map (α := domain.Denotation interpretation.types)
    (β := codomain.Denotation interpretation.types) f c]
  exact Fiber.agrees_map found
    ((hypothesis.monadic_iff (α := domain.Denotation interpretation.types) _ _ c).mp
      secondRepresents)
    fun held a represents ↦ firstRepresents .undefined held a [] represents

/-- The rule of the bind of a computation and a function writes {lit}`Effect.flatMap`, so its
assumption holds where the host runs the model of the fiber. -/
theorem assumption_monadBind (hypothesis : Hypothesis host representation) :
    Assumption .effect host representation .monadBind := by
  intro domain codomain environment computation function c f expression
    ⟨first, firstEvaluates, firstRepresents⟩ ⟨second, secondEvaluates, secondRepresents⟩
    ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule, Translator.Target.JavaScript.Effect.rule] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  obtain ⟨effect, calls, found⟩ := hypothesis.flatMap first second
  refine ⟨effect, .call (by simp) (by simp) .symbol
    (.cons firstEvaluates (.cons secondEvaluates .nil)) calls, ?_⟩
  refine (hypothesis.monadic_iff (α := codomain.Denotation interpretation.types) _ _
    (letI := interpretation.monadInstance; c >>= f)).mpr ?_
  rw [hypothesis.run_bind (α := domain.Denotation interpretation.types)
    (β := codomain.Denotation interpretation.types) c f]
  exact Fiber.agrees_flatMap found
    ((hypothesis.monadic_iff (α := domain.Denotation interpretation.types) _ _ c).mp
      firstRepresents)
    fun held a represents ↦ by
      obtain ⟨next, nextCalls, nextRepresents⟩ :=
        secondRepresents .undefined held a [] represents
      exact ⟨next, nextCalls, (hypothesis.monadic_iff
        (α := codomain.Denotation interpretation.types) _ _ (f a)).mp nextRepresents⟩

/-- The rule of the binary map of two computations by a function writes {lit}`Effect.zipWith` with
the function of both parameters, so its assumption holds where the host runs the model of the
fiber. -/
theorem assumption_monadMap₂ (hypothesis : Hypothesis host representation) :
    Assumption .effect host representation .monadMap₂ := by
  intro firstType secondType codomain environment function left right f x y expression
    ⟨first, firstEvaluates, firstRepresents⟩ ⟨second, secondEvaluates, secondRepresents⟩
    ⟨third, thirdEvaluates, thirdRepresents⟩ ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule, Translator.Target.JavaScript.Effect.rule] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  obtain ⟨callee, all, calleeOf, allOf, rfl⟩ := instantiate_call instantiated
  cases calleeOf
  obtain ⟨leftExpression, rest, leftOf, restOf, rfl⟩ := instantiateAll_cons allOf
  obtain ⟨rightExpression, last, rightOf, lastOf, rfl⟩ := instantiateAll_cons restOf
  obtain ⟨mergedExpression, empty, merged, emptyOf, rfl⟩ := instantiateAll_cons lastOf
  cases leftOf
  cases rightOf
  cases emptyOf
  obtain ⟨firstParameter, secondParameter, outer, inner, body, found, rfl⟩ :=
    instantiate_uncurried merged
  cases found
  cases firstEvaluates
  obtain ⟨effect, calls, effectFound⟩ := hypothesis.zipWith second third
    (.closure environment [firstParameter, secondParameter] body)
  refine ⟨effect, .call (by simp) (by simp) .symbol
    (.cons secondEvaluates (.cons thirdEvaluates (.cons .arrow .nil))) calls, ?_⟩
  refine (hypothesis.monadic_iff (α := codomain.Denotation interpretation.types) _ _
    (letI := interpretation.monadInstance; Applicative.map₂ f x y)).mpr ?_
  rw [hypothesis.run_map₂ (α := firstType.Denotation interpretation.types)
    (β := secondType.Denotation interpretation.types)
    (γ := codomain.Denotation interpretation.types) f x y]
  exact Fiber.agrees_zipWith effectFound
    ((hypothesis.monadic_iff (α := firstType.Denotation interpretation.types) _ _ x).mp
      secondRepresents)
    ((hypothesis.monadic_iff (α := secondType.Denotation interpretation.types) _ _ y).mp
      thirdRepresents)
    fun held a other b heldRepresents otherRepresents ↦ by
      obtain ⟨middle, middleCalls, middleRepresents⟩ :=
        firstRepresents .undefined held a [] heldRepresents
      obtain ⟨mapped, mappedCalls, mappedRepresents⟩ :=
        middleRepresents .undefined other b [] otherRepresents
      exact ⟨mapped, calls_uncurried middleCalls mappedCalls, mappedRepresents⟩

/-- The rule of the unfold of a stream writes {lit}`Stream.unfold` at the composite of the step with
{lit}`Effect.succeed`, so its assumption holds where the host runs the models of the fiber and of
the stream. -/
theorem assumption_streamUnfold (hypothesis : Hypothesis host representation) :
    Assumption .effect host representation .streamUnfold := by
  intro stateType output environment step state f s expression
    ⟨first, firstEvaluates, firstRepresents⟩ ⟨second, secondEvaluates, secondRepresents⟩
    ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule, Translator.Target.JavaScript.Effect.rule,
    Realization.implemented.injEq] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  obtain ⟨composite, composes, composed, _⟩ :=
    hypothesis.flow first (host.symbol (.effect "Effect" "succeed"))
  obtain ⟨identity, held, unfolds, found⟩ := hypothesis.unfold second composite
  refine ⟨.host identity held, .call (by simp) (by simp) .symbol (.cons secondEvaluates (.cons
    (.call (by simp) (by simp) .symbol (.cons firstEvaluates (.cons .symbol .nil)) composes)
    .nil)) unfolds, ⟨identity, held, rfl⟩,
    (hypothesis.stream_iff (α := output.Denotation interpretation.types) _ _ _).mpr
      ⟨_, found, ?_⟩⟩
  exact Stream.representsStream_unfold (state := Represents host representation stateType)
    (item := Represents host representation output) (step := composite) (f := f)
    (fun held a represents ↦ by
      obtain ⟨pair, calls, element, after, rfl, represented, next⟩ :=
        firstRepresents .undefined held a [] represents
      obtain ⟨effect, succeeds, nodeOf⟩ := hypothesis.succeed (.array [element, after])
      exact ⟨element, after, ⟨effect, _, composed _ _ _ calls succeeds, nodeOf, .success⟩,
        represented, next⟩) secondRepresents

/-- The rule of the unfold of a sequence writes {lit}`Stream.unfold` at the composite of the step
with {lit}`Option.getOrUndefined` and {lit}`Effect.succeed`, so its assumption holds where the host
runs the models of the fiber and of the stream. -/
theorem assumption_sequenceUnfold (hypothesis : Hypothesis host representation) :
    Assumption .effect host representation .sequenceUnfold := by
  intro stateType output environment step state f s expression
    ⟨first, firstEvaluates, firstRepresents⟩ ⟨second, secondEvaluates, secondRepresents⟩
    ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule, Translator.Target.JavaScript.Effect.rule,
    Realization.implemented.injEq] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  obtain ⟨composite, composes, composed⟩ :=
    hypothesis.flow₃ first (host.symbol (.effect "Option" "getOrUndefined"))
      (host.symbol (.effect "Effect" "succeed"))
  obtain ⟨identity, held, unfolds, found⟩ := hypothesis.unfold second composite
  refine ⟨.host identity held, .call (by simp) (by simp) .symbol (.cons secondEvaluates (.cons
    (.call (by simp) (by simp) .symbol
      (.cons firstEvaluates (.cons .symbol (.cons .symbol .nil))) composes)
    .nil)) unfolds, ⟨identity, held, rfl⟩,
    (hypothesis.sequence_iff (α := output.Denotation interpretation.types) _ _ _).mpr
      ⟨_, found, ?_⟩⟩
  exact Stream.representsSequence_unfold (state := Represents host representation stateType)
    (item := Represents host representation output) (step := composite) (f := f)
    (fun held a represents ↦ by
      obtain ⟨option, calls, inner, holds, related⟩ :=
        firstRepresents .undefined held a [] represents
      obtain ⟨effect, succeeds, nodeOf⟩ := hypothesis.succeed (inner.getD .undefined)
      refine ⟨inner.getD .undefined, ⟨effect, _,
        composed _ _ _ _ calls (hypothesis.getOrUndefined holds) succeeds, nodeOf, .success⟩, ?_⟩
      generalize f a = given at related
      cases related with
      | none => rfl
      | some pairs => exact pairs) secondRepresents

/-- The rule of the accumulating map of a stream writes {lit}`Stream.mapAccum` at the function that
gives the state and the composite of the step of both parameters with the adapter that gives the
next state before the list of the output, so its assumption holds where the host runs the model of
the stream. -/
theorem assumption_streamMapAccum (hypothesis : Hypothesis host representation) :
    Assumption .effect host representation .streamMapAccum := by
  intro stateType input output environment step state inputs f s xs expression
    ⟨first, firstEvaluates, firstRepresents⟩ ⟨second, secondEvaluates, secondRepresents⟩
    ⟨third, thirdEvaluates, _, thirdRepresents⟩ ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule, Translator.Target.JavaScript.Effect.rule,
    Realization.implemented.injEq] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  obtain ⟨callee, all, calleeOf, allOf, rfl⟩ := instantiate_call instantiated
  cases calleeOf
  obtain ⟨_, _, inputsOf, othersOf, rfl⟩ := instantiateAll_cons allOf
  obtain ⟨_, _, initialOf, restOf, rfl⟩ := instantiateAll_cons othersOf
  obtain ⟨_, _, stepOf, lastOf, rfl⟩ := instantiateAll_cons restOf
  cases inputsOf
  cases initialOf
  cases lastOf
  obtain ⟨callee, all, calleeOf, partsOf, rfl⟩ := instantiate_call stepOf
  cases calleeOf
  obtain ⟨_, _, merged, adapterOf, rfl⟩ := instantiateAll_cons partsOf
  cases adapterOf
  obtain ⟨firstParameter, secondParameter, outer, inner, body, found, rfl⟩ :=
    instantiate_uncurried merged
  cases found
  cases firstEvaluates
  obtain ⟨initial, makes, starts⟩ := hypothesis.constant second
  obtain ⟨composite, composes, _, composed⟩ := hypothesis.flow
    (.closure environment [firstParameter, secondParameter] body)
    (.closure environment [.mk (.array [.identifier "output", .identifier "next"]) none]
      (.expression (.asConst (.array [.identifier "next", .array [.identifier "output"]]))))
  obtain ⟨source, sourceOf, reads⟩ :=
    (hypothesis.stream_iff (α := input.Denotation interpretation.types) _ _ _).mp thirdRepresents
  obtain ⟨identity, held, maps, mapped⟩ := hypothesis.mapAccum sourceOf initial composite
  refine ⟨.host identity held, .call (by simp) (by simp) .symbol (.cons thirdEvaluates (.cons
    (.call (by simp) (by simp) .symbol (.cons secondEvaluates .nil) makes) (.cons
      (.call (by simp) (by simp) .symbol (.cons .arrow (.cons .arrow .nil)) composes) .nil)))
    maps, ⟨identity, held, rfl⟩,
    (hypothesis.stream_iff (α := output.Denotation interpretation.types) _ _ _).mpr
      ⟨_, mapped, ?_⟩⟩
  exact Stream.representsStream_mapAccum (state := Represents host representation stateType)
    (input := Represents host representation input)
    (output := Represents host representation output) (f := f)
    (fun held a taken b represents represented ↦ by
      obtain ⟨middle, middleCalls, middleRepresents⟩ :=
        firstRepresents .undefined held a [] represents
      obtain ⟨pair, pairCalls, given, next, rfl, gives, continues⟩ :=
        middleRepresents .undefined taken b [] represented
      refine ⟨next, given, composed _ _ _ _ (calls_uncurried middleCalls pairCalls)
        (.closure rfl (.expression (.asConst (.array (.cons (.identifier rfl)
          (.cons (.array (.cons (.identifier rfl) .nil)) .nil)))))), gives, continues⟩)
    starts secondRepresents reads

/-- The rule of the scan of a stream writes {lit}`Stream.scan` at the function that gives the state
and the step of both parameters, so its assumption holds where the host runs the model of the
stream. -/
theorem assumption_streamScan (hypothesis : Hypothesis host representation) :
    Assumption .effect host representation .streamScan := by
  intro stateType input environment step state inputs f s xs expression
    ⟨first, firstEvaluates, firstRepresents⟩ ⟨second, secondEvaluates, secondRepresents⟩
    ⟨third, thirdEvaluates, _, thirdRepresents⟩ ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule, Translator.Target.JavaScript.Effect.rule,
    Realization.implemented.injEq] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  obtain ⟨callee, all, calleeOf, allOf, rfl⟩ := instantiate_call instantiated
  cases calleeOf
  obtain ⟨_, _, inputsOf, othersOf, rfl⟩ := instantiateAll_cons allOf
  obtain ⟨_, _, initialOf, restOf, rfl⟩ := instantiateAll_cons othersOf
  obtain ⟨_, _, merged, lastOf, rfl⟩ := instantiateAll_cons restOf
  cases inputsOf
  cases initialOf
  cases lastOf
  obtain ⟨firstParameter, secondParameter, outer, inner, body, found, rfl⟩ :=
    instantiate_uncurried merged
  cases found
  cases firstEvaluates
  obtain ⟨initial, makes, starts⟩ := hypothesis.constant second
  obtain ⟨source, sourceOf, reads⟩ :=
    (hypothesis.stream_iff (α := input.Denotation interpretation.types) _ _ _).mp thirdRepresents
  obtain ⟨identity, held, scans, scanned⟩ := hypothesis.scan sourceOf initial
    (.closure environment [firstParameter, secondParameter] body)
  refine ⟨.host identity held, .call (by simp) (by simp) .symbol (.cons thirdEvaluates (.cons
    (.call (by simp) (by simp) .symbol (.cons secondEvaluates .nil) makes) (.cons .arrow .nil)))
    scans, ⟨identity, held, rfl⟩,
    (hypothesis.stream_iff (α := stateType.Denotation interpretation.types) _ _ _).mpr
      ⟨_, scanned, ?_⟩⟩
  exact Stream.representsStream_scan (state := Represents host representation stateType)
    (input := Represents host representation input) (f := f)
    (fun held a taken b represents represented ↦ by
      obtain ⟨middle, middleCalls, middleRepresents⟩ :=
        firstRepresents .undefined held a [] represents
      obtain ⟨next, nextCalls, continues⟩ :=
        middleRepresents .undefined taken b [] represented
      exact ⟨next, calls_uncurried middleCalls nextCalls, continues⟩)
    starts secondRepresents reads

end Translator.Correctness.Target.JavaScript.Runtime.Effect
