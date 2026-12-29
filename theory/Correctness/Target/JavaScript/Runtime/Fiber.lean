/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Semantics
public import Falkara.Mathlib.Init.Control.Lawful.MonadExcept
public import Falkara.Mathlib.Mathlib.Control.Applicative

/-!
# Fiber

The module defines the model of the runtime of Effect that runs an effect in a fiber: the nodes of
an effect, a success, a failure, a node that goes on with a continuation where an effect succeeds,
a node that goes on with a handler where it fails, and a node that goes on with the effect of a
thunk, whose continuations, handlers, and thunks are values of JavaScript that the host calls, the
stack of the continuations of a fiber, and the run of a node on a stack to the outcome of the fiber
as a relation, a loop that evaluates the node and pops the stack. The module states the nodes that
the effects of a success, of a failure, of a map, of a value in place of another, of a bind, of a
binary map, of a thunk, and of the catch of every error build, and proves that a run on a stack is
a run without it followed by the run of its outcome on the stack, and that an effect whose node is
one of these runs to the outcome of the computation of the monad that reads an environment and may
fail that its operation gives at what its parts run to.

## Implementation Notes

The model mirrors the fiber of Effect 4.2.1, {lit}`FiberImpl.runLoop` and {lit}`FiberImpl.getCont`
of {lit}`internal/effect.ts`, with the nodes {lit}`exitSucceed`, {lit}`exitFail`, and
{lit}`exitFailCause` of {lit}`internal/core.ts`, {lit}`ContImpl` with {lit}`mapCont`,
{lit}`andThenCont`, and {lit}`returnPayload`, {lit}`OnFailureImpl`, and the primitive
{lit}`Suspend`, which calls its thunk without an argument: the loop evaluates the node at hand, a
node that waits for a continuation pushes itself onto the stack and goes on with its effect, as
{lit}`evaluateCont` does, a success pops the stack to the first node that waits for a success, and
a failure to the first node that waits for a failure, skipping the others, as {lit}`getCont` does,
and a fiber whose stack is empty ends with the outcome. The effects build their nodes as
{lit}`succeed`, {lit}`fail`, {lit}`map`, {lit}`as`, {lit}`flatMap`, {lit}`zipWith`,
{lit}`suspend`, and {lit}`catch_` of {lit}`internal/effect.ts` do: the success and the failure an
exit, the map and the bind a node of the continuation {lit}`mapCont` and {lit}`andThenCont` with the
function as its payload, the value in place of another a node of {lit}`returnPayload` whose payload
is the exit of the success of the value, which the model holds by the value itself, the binary
map the bind of the first effect with the arrow function that maps the second effect by the
function at both values, and the catch the node {lit}`OnFailure` whose handler takes the error,
as {lit}`findRecoverableError` gives the error of a cause of one failure.

A success that a continuation of a map passes on goes straight to the next continuation in Effect,
{lit}`succeedWith`, rather than through a node of a success, and every {lit}`maxInlineSteps` of
them goes through one, which the model does always, as the two pop the same stack.

The run is a relation rather than a function, so it relates a node only to the outcomes of the runs
that end, which settles the termination without a limit of steps, and a run calls the functions of
JavaScript through the calls of the model of JavaScript, whose host gives the node of every effect
by its value. The model leaves out what a fiber does beyond that: interruption, concurrency,
asynchrony, the defects and the causes of more than one failure, scopes, the yields of a fiber to
the scheduler, the annotation of a failure with the frames of its stack, tracing, and the context of
a fiber, which no node of the model reads, so a computation of the model reads its environment
nowhere.
-/

@[expose] public section

namespace Translator.Correctness.Target.JavaScript.Runtime.Fiber

open Translator.Target Translator.Target.JavaScript

/-- A continuation of a success, the continuation and the payload of a node that waits for a
success. -/
inductive Continuation where
  /-- The continuation of a map, which succeeds with the value of a function at the value. -/
  | map (f : Value)
  /-- The continuation of a bind, which goes on with the effect of a function at the value. -/
  | andThen (f : Value)
  /-- The continuation of a binary map, which maps a second effect by a function at the value and
  the value of the second effect. -/
  | zipWith (that f : Value)
  /-- The continuation of the second effect of a binary map, which succeeds with the value of a
  function at the value of the first effect and the value. -/
  | zipWithSecond (f first : Value)
  /-- The continuation that succeeds with its payload in place of the value. -/
  | returnPayload (payload : Value)

/-- A node of an effect. -/
inductive Node where
  /-- The exit of a success with a value. -/
  | success (value : Value)
  /-- The exit of a failure with an error. -/
  | failure (error : Value)
  /-- An effect that goes on with a continuation where it succeeds. -/
  | onSuccess (self : Value) (continuation : Continuation)
  /-- An effect that goes on with the effect of a handler at the error where it fails. -/
  | onFailure (self : Value) (handler : Value)
  /-- An effect that goes on with the effect that a thunk gives. -/
  | suspend (thunk : Value)

/-- A node that waits on the stack of a fiber for the outcome of the effect it goes on from. -/
inductive Frame where
  /-- A node that waits for a success. -/
  | onSuccess (continuation : Continuation)
  /-- A node that waits for a failure. -/
  | onFailure (handler : Value)

/-- Gives the exit of an outcome. -/
def Node.ofExcept : Except Value Value → Node
  | .ok value => .success value
  | .error error => .failure error

variable (host : Host) (node? : Value → Option Node)

/-- The outcome that a fiber gives where it runs a node on a stack, given the node of every
effect. -/
inductive Runs : Node → List Frame → Except Value Value → Prop
  /-- A success on the empty stack ends the fiber with its value. -/
  | success {value : Value} : Runs (.success value) [] (.ok value)
  /-- A failure on the empty stack ends the fiber with its error. -/
  | failure {error : Value} : Runs (.failure error) [] (.error error)
  /-- A success pops a node that waits for a failure. -/
  | successOnFailure {value handler : Value} {stack : List Frame} {outcome : Except Value Value} :
    Runs (.success value) stack outcome →
    Runs (.success value) (.onFailure handler :: stack) outcome
  /-- A failure pops a node that waits for a success. -/
  | failureOnSuccess {error : Value} {continuation : Continuation} {stack : List Frame}
    {outcome : Except Value Value} :
    Runs (.failure error) stack outcome →
    Runs (.failure error) (.onSuccess continuation :: stack) outcome
  /-- A success goes on with the value of the function of a map at its value. -/
  | map {value f mapped : Value} {stack : List Frame} {outcome : Except Value Value} :
    Calls host f .undefined [value] mapped → Runs (.success mapped) stack outcome →
    Runs (.success value) (.onSuccess (.map f) :: stack) outcome
  /-- A success goes on with the node of the effect of the function of a bind at its value. -/
  | andThen {value f effect : Value} {next : Node} {stack : List Frame}
    {outcome : Except Value Value} :
    Calls host f .undefined [value] effect → node? effect = some next → Runs next stack outcome →
    Runs (.success value) (.onSuccess (.andThen f) :: stack) outcome
  /-- A success goes on with the map of the second effect of a binary map. -/
  | zipWith {value that f : Value} {stack : List Frame} {outcome : Except Value Value} :
    Runs (.onSuccess that (.zipWithSecond f value)) stack outcome →
    Runs (.success value) (.onSuccess (.zipWith that f) :: stack) outcome
  /-- A success of the second effect of a binary map goes on with the value of its function at the
  two values. -/
  | zipWithSecond {value f first mapped : Value} {stack : List Frame}
    {outcome : Except Value Value} :
    Calls host f .undefined [first, value] mapped → Runs (.success mapped) stack outcome →
    Runs (.success value) (.onSuccess (.zipWithSecond f first) :: stack) outcome
  /-- A success goes on with the payload of its continuation in place of its value. -/
  | returnPayload {value payload : Value} {stack : List Frame} {outcome : Except Value Value} :
    Runs (.success payload) stack outcome →
    Runs (.success value) (.onSuccess (.returnPayload payload) :: stack) outcome
  /-- A failure goes on with the node of the effect of a handler at its error. -/
  | handle {error handler effect : Value} {next : Node} {stack : List Frame}
    {outcome : Except Value Value} :
    Calls host handler .undefined [error] effect → node? effect = some next →
    Runs next stack outcome → Runs (.failure error) (.onFailure handler :: stack) outcome
  /-- A node that waits for a success pushes itself and goes on with the node of its effect. -/
  | onSuccess {self : Value} {continuation : Continuation} {inner : Node} {stack : List Frame}
    {outcome : Except Value Value} :
    node? self = some inner → Runs inner (.onSuccess continuation :: stack) outcome →
    Runs (.onSuccess self continuation) stack outcome
  /-- A node that waits for a failure pushes itself and goes on with the node of its effect. -/
  | onFailure {self handler : Value} {inner : Node} {stack : List Frame}
    {outcome : Except Value Value} :
    node? self = some inner → Runs inner (.onFailure handler :: stack) outcome →
    Runs (.onFailure self handler) stack outcome
  /-- A node that suspends an effect goes on with the node of the effect that its thunk gives,
  called without an argument. -/
  | suspend {thunk effect : Value} {next : Node} {stack : List Frame}
    {outcome : Except Value Value} :
    Calls host thunk .undefined [] effect → node? effect = some next → Runs next stack outcome →
    Runs (.suspend thunk) stack outcome

/-- The node of a success. -/
def succeed (value : Value) : Node :=
  .success value

/-- The node of a failure. -/
def fail (error : Value) : Node :=
  .failure error

/-- The node of the map of an effect by a function. -/
def map (self f : Value) : Node :=
  .onSuccess self (.map f)

/-- The node of the bind of an effect and a function. -/
def flatMap (self f : Value) : Node :=
  .onSuccess self (.andThen f)

/-- The node of the binary map of two effects by a function of both values. -/
def zipWith (self that f : Value) : Node :=
  .onSuccess self (.zipWith that f)

/-- The node of the catch of every error of an effect by a handler. -/
def «catch» (self handler : Value) : Node :=
  .onFailure self handler

/-- The node of an effect that gives a value in place of the value of an effect. -/
def «as» (self value : Value) : Node :=
  .onSuccess self (.returnPayload value)

/-- The node of the effect that a thunk gives. -/
def suspend (thunk : Value) : Node :=
  .suspend thunk

/-- Tells whether an outcome of a fiber is the outcome of a computation: a value that represents
its value, or an error that represents its error. -/
def Outcome {Error α : Type} (error : Value → Error → Prop) (value : Value → α → Prop) :
    Except Value Value → Except Error α → Prop
  | .ok held, .ok a => value held a
  | .error held, .error e => error held e
  | _, _ => False

/-- Tells whether an effect runs as a computation that reads an environment and may fail: its node
runs, in every environment, to the outcome of the computation in the environment. -/
def Agrees {Environment Error α : Type} (error : Value → Error → Prop)
    (value : Value → α → Prop) (effect : Value) (c : ReaderT Environment (Except Error) α) :
    Prop :=
  ∃ node, node? effect = some node ∧
    ∀ r, ∃ outcome, Runs host node? node [] outcome ∧ Outcome error value outcome (c r)

/-- A run on a stack whose bottom is a stack is a run on the top of the stack, followed by the run
of the exit of its outcome on the bottom. -/
theorem runs_append_iff {node : Node} {top bottom : List Frame} {outcome : Except Value Value} :
    Runs host node? node (top ++ bottom) outcome ↔
      ∃ inner, Runs host node? node top inner ∧
        Runs host node? (.ofExcept inner) bottom outcome := by
  constructor
  · intro runs
    generalize stacked : top ++ bottom = stack at runs
    induction runs generalizing top with
    | success =>
      obtain ⟨rfl, rfl⟩ := List.append_eq_nil_iff.mp stacked
      exact ⟨_, .success, .success⟩
    | failure =>
      obtain ⟨rfl, rfl⟩ := List.append_eq_nil_iff.mp stacked
      exact ⟨_, .failure, .failure⟩
    | successOnFailure runs ih =>
      cases top with
      | nil =>
        obtain rfl : bottom = _ := stacked
        exact ⟨_, .success, .successOnFailure runs⟩
      | cons frame top =>
        obtain ⟨rfl, rest⟩ := List.cons_eq_cons.mp stacked
        obtain ⟨inner, first, second⟩ := ih rest
        exact ⟨inner, .successOnFailure first, second⟩
    | failureOnSuccess runs ih =>
      cases top with
      | nil =>
        obtain rfl : bottom = _ := stacked
        exact ⟨_, .failure, .failureOnSuccess runs⟩
      | cons frame top =>
        obtain ⟨rfl, rest⟩ := List.cons_eq_cons.mp stacked
        obtain ⟨inner, first, second⟩ := ih rest
        exact ⟨inner, .failureOnSuccess first, second⟩
    | map calls runs ih =>
      cases top with
      | nil =>
        obtain rfl : bottom = _ := stacked
        exact ⟨_, .success, .map calls runs⟩
      | cons frame top =>
        obtain ⟨rfl, rest⟩ := List.cons_eq_cons.mp stacked
        obtain ⟨inner, first, second⟩ := ih rest
        exact ⟨inner, .map calls first, second⟩
    | andThen calls found runs ih =>
      cases top with
      | nil =>
        obtain rfl : bottom = _ := stacked
        exact ⟨_, .success, .andThen calls found runs⟩
      | cons frame top =>
        obtain ⟨rfl, rest⟩ := List.cons_eq_cons.mp stacked
        obtain ⟨inner, first, second⟩ := ih rest
        exact ⟨inner, .andThen calls found first, second⟩
    | zipWith runs ih =>
      cases top with
      | nil =>
        obtain rfl : bottom = _ := stacked
        exact ⟨_, .success, .zipWith runs⟩
      | cons frame top =>
        obtain ⟨rfl, rest⟩ := List.cons_eq_cons.mp stacked
        obtain ⟨inner, first, second⟩ := ih rest
        exact ⟨inner, .zipWith first, second⟩
    | zipWithSecond calls runs ih =>
      cases top with
      | nil =>
        obtain rfl : bottom = _ := stacked
        exact ⟨_, .success, .zipWithSecond calls runs⟩
      | cons frame top =>
        obtain ⟨rfl, rest⟩ := List.cons_eq_cons.mp stacked
        obtain ⟨inner, first, second⟩ := ih rest
        exact ⟨inner, .zipWithSecond calls first, second⟩
    | returnPayload runs ih =>
      cases top with
      | nil =>
        obtain rfl : bottom = _ := stacked
        exact ⟨_, .success, .returnPayload runs⟩
      | cons frame top =>
        obtain ⟨rfl, rest⟩ := List.cons_eq_cons.mp stacked
        obtain ⟨inner, first, second⟩ := ih rest
        exact ⟨inner, .returnPayload first, second⟩
    | handle calls found runs ih =>
      cases top with
      | nil =>
        obtain rfl : bottom = _ := stacked
        exact ⟨_, .failure, .handle calls found runs⟩
      | cons frame top =>
        obtain ⟨rfl, rest⟩ := List.cons_eq_cons.mp stacked
        obtain ⟨inner, first, second⟩ := ih rest
        exact ⟨inner, .handle calls found first, second⟩
    | @onSuccess self continuation inner stack outcome found runs ih =>
      obtain ⟨inner, first, second⟩ :=
        ih (top := .onSuccess continuation :: top) (by rw [List.cons_append, stacked])
      exact ⟨inner, .onSuccess found first, second⟩
    | @onFailure self handler inner stack outcome found runs ih =>
      obtain ⟨inner, first, second⟩ :=
        ih (top := .onFailure handler :: top) (by rw [List.cons_append, stacked])
      exact ⟨inner, .onFailure found first, second⟩
    | suspend calls found runs ih =>
      obtain ⟨inner, first, second⟩ := ih stacked
      exact ⟨inner, .suspend calls found first, second⟩
  · rintro ⟨inner, first, second⟩
    induction first with
    | success => exact second
    | failure => exact second
    | successOnFailure _ ih => exact .successOnFailure (ih second)
    | failureOnSuccess _ ih => exact .failureOnSuccess (ih second)
    | map calls _ ih => exact .map calls (ih second)
    | andThen calls found _ ih => exact .andThen calls found (ih second)
    | zipWith _ ih => exact .zipWith (ih second)
    | zipWithSecond calls _ ih => exact .zipWithSecond calls (ih second)
    | handle calls found _ ih => exact .handle calls found (ih second)
    | onSuccess found _ ih => exact .onSuccess found (ih second)
    | onFailure found _ ih => exact .onFailure found (ih second)
    | returnPayload _ ih => exact .returnPayload (ih second)
    | suspend calls found _ ih => exact .suspend calls found (ih second)

/-- A node that waits on a stack of one frame runs, where its effect runs alone, as its exit does
on the frame. -/
theorem runs_frame {node : Node} {frame : Frame} {inner outcome : Except Value Value}
    (first : Runs host node? node [] inner)
    (second : Runs host node? (.ofExcept inner) [frame] outcome) :
    Runs host node? node [frame] outcome :=
  (runs_append_iff host node? (top := [])).mpr ⟨inner, first, second⟩

variable {host node?} {Environment Error Error' α β γ : Type} {error : Value → Error → Prop}
  {error' : Value → Error' → Prop} {value : Value → α → Prop} {result : Value → β → Prop}
  {effect self : Value}

/-- The effect of a success with a value runs as the computation of the value that the value
represents. -/
theorem agrees_succeed {held : Value} {a : α} (found : node? effect = some (succeed held))
    (represents : value held a) :
    Agrees host node? error value effect (pure a : ReaderT Environment (Except Error) α) :=
  ⟨_, found, fun _ ↦ ⟨_, .success, represents⟩⟩

/-- The effect of a failure with an error runs as the failure with the error that the error
represents. -/
theorem agrees_fail {held : Value} {e : Error} (found : node? effect = some (fail held))
    (represents : error held e) :
    Agrees host node? error value effect
      (throwThe Error e : ReaderT Environment (Except Error) α) :=
  ⟨_, found, fun _ ↦ ⟨_, .failure, represents⟩⟩

/-- The effect of the map of an effect by a function runs as the map of the computation that the
effect runs as by the function that the function of JavaScript gives at the values. -/
theorem agrees_map {f : Value} {c : ReaderT Environment (Except Error) α} {g : α → β}
    (found : node? effect = some (map self f)) (agrees : Agrees host node? error value self c)
    (maps : ∀ held a, value held a →
      ∃ mapped, Calls host f .undefined [held] mapped ∧ result mapped (g a)) :
    Agrees host node? error result effect (g <$> c) := by
  obtain ⟨inner, innerFound, runs⟩ := agrees
  refine ⟨_, found, fun r ↦ ?_⟩
  obtain ⟨outcome, innerRuns, outcomeOf⟩ := runs r
  change ∃ outcome, _ ∧ Outcome error result outcome (Except.map g (c r))
  generalize c r = x at outcomeOf ⊢
  cases outcome <;> cases x <;> simp only [Outcome] at outcomeOf
  case error.error held e =>
    exact ⟨_, .onSuccess innerFound (runs_frame host node? innerRuns (.failureOnSuccess .failure)),
      outcomeOf⟩
  case ok.ok held a =>
    obtain ⟨mapped, calls, represents⟩ := maps held a outcomeOf
    exact ⟨_, .onSuccess innerFound (runs_frame host node? innerRuns (.map calls .success)),
      represents⟩

/-- The effect of the bind of an effect and a function runs as the bind of the computation that the
effect runs as and the function that gives at a value the computation that the effect of the
function of JavaScript runs as. -/
theorem agrees_flatMap {f : Value} {c : ReaderT Environment (Except Error) α}
    {g : α → ReaderT Environment (Except Error) β}
    (found : node? effect = some (flatMap self f)) (agrees : Agrees host node? error value self c)
    (binds : ∀ held a, value held a →
      ∃ next, Calls host f .undefined [held] next ∧ Agrees host node? error result next (g a)) :
    Agrees host node? error result effect (c >>= g) := by
  obtain ⟨inner, innerFound, runs⟩ := agrees
  refine ⟨_, found, fun r ↦ ?_⟩
  obtain ⟨outcome, innerRuns, outcomeOf⟩ := runs r
  change ∃ outcome, _ ∧ Outcome error result outcome ((c r).bind fun a ↦ g a r)
  generalize c r = x at outcomeOf ⊢
  cases outcome <;> cases x <;> simp only [Outcome] at outcomeOf
  case error.error held e =>
    exact ⟨_, .onSuccess innerFound (runs_frame host node? innerRuns (.failureOnSuccess .failure)),
      outcomeOf⟩
  case ok.ok held a =>
    obtain ⟨next, calls, nextNode, nextFound, nextRuns⟩ := binds held a outcomeOf
    obtain ⟨final, finalRuns, finalOf⟩ := nextRuns r
    exact ⟨final, .onSuccess innerFound
      (runs_frame host node? innerRuns (.andThen calls nextFound finalRuns)), finalOf⟩

/-- The effect of the binary map of two effects by a function runs as the binary map of the
computations that the effects run as by the function that the function of JavaScript gives at the
values. -/
theorem agrees_zipWith {that f : Value} {value' : Value → β → Prop} {result : Value → γ → Prop}
    {c : ReaderT Environment (Except Error) α} {d : ReaderT Environment (Except Error) β}
    {g : α → β → γ} (found : node? effect = some (zipWith self that f))
    (first : Agrees host node? error value self c) (second : Agrees host node? error value' that d)
    (maps : ∀ held a other b, value held a → value' other b →
      ∃ mapped, Calls host f .undefined [held, other] mapped ∧ result mapped (g a b)) :
    Agrees host node? error result effect (Applicative.map₂ g c d) := by
  obtain ⟨firstNode, firstFound, firstRuns⟩ := first
  obtain ⟨secondNode, secondFound, secondRuns⟩ := second
  refine ⟨_, found, fun r ↦ ?_⟩
  obtain ⟨firstOutcome, firstRun, firstOf⟩ := firstRuns r
  obtain ⟨secondOutcome, secondRun, secondOf⟩ := secondRuns r
  change ∃ outcome, _ ∧ Outcome error result outcome
    ((Except.map g (c r)).bind fun h ↦ Except.map h (d r))
  generalize c r = x at firstOf ⊢
  cases firstOutcome <;> cases x <;> simp only [Outcome] at firstOf
  case error.error held e =>
    exact ⟨_, .onSuccess firstFound (runs_frame host node? firstRun (.failureOnSuccess .failure)),
      firstOf⟩
  case ok.ok held a =>
    generalize d r = y at secondOf ⊢
    cases secondOutcome <;> cases y <;> simp only [Outcome] at secondOf
    case error.error other e =>
      exact ⟨_, .onSuccess firstFound (runs_frame host node? firstRun (.zipWith
        (.onSuccess secondFound (runs_frame host node? secondRun (.failureOnSuccess .failure))))),
        secondOf⟩
    case ok.ok other b =>
      obtain ⟨mapped, calls, represents⟩ := maps held a other b firstOf secondOf
      exact ⟨_, .onSuccess firstFound (runs_frame host node? firstRun (.zipWith
        (.onSuccess secondFound (runs_frame host node? secondRun
          (.zipWithSecond calls .success))))), represents⟩

/-- The effect that gives a value in place of the value of an effect runs as the map of the
computation that the effect runs as to the constant value that the value represents. -/
theorem agrees_as {payload : Value} {c : ReaderT Environment (Except Error) α} {b : β}
    (found : node? effect = some («as» self payload))
    (agrees : Agrees host node? error value self c) (represents : result payload b) :
    Agrees host node? error result effect (Functor.mapConst b c) := by
  obtain ⟨inner, innerFound, runs⟩ := agrees
  refine ⟨_, found, fun r ↦ ?_⟩
  obtain ⟨outcome, innerRuns, outcomeOf⟩ := runs r
  change ∃ outcome, _ ∧ Outcome error result outcome (Except.map (fun _ ↦ b) (c r))
  generalize c r = x at outcomeOf ⊢
  cases outcome <;> cases x <;> simp only [Outcome] at outcomeOf
  case error.error held e =>
    exact ⟨_, .onSuccess innerFound (runs_frame host node? innerRuns (.failureOnSuccess .failure)),
      outcomeOf⟩
  case ok.ok held a =>
    exact ⟨_, .onSuccess innerFound (runs_frame host node? innerRuns (.returnPayload .success)),
      represents⟩

/-- The effect that a thunk suspends runs as the computation that the effect of the thunk runs
as. -/
theorem agrees_suspend {thunk next : Value} {c : ReaderT Environment (Except Error) α}
    (found : node? effect = some (suspend thunk)) (calls : Calls host thunk .undefined [] next)
    (agrees : Agrees host node? error value next c) :
    Agrees host node? error value effect c := by
  obtain ⟨inner, innerFound, runs⟩ := agrees
  refine ⟨_, found, fun r ↦ ?_⟩
  obtain ⟨outcome, innerRuns, outcomeOf⟩ := runs r
  exact ⟨outcome, .suspend calls innerFound innerRuns, outcomeOf⟩

/-- The effect of the catch of every error of an effect by a handler runs as the catch of every
error of the computation that the effect runs as by the handler that gives at an error the
computation that the effect of the handler of JavaScript runs as, which may fail with errors of
another type. -/
theorem agrees_catch {handler : Value} {c : ReaderT Environment (Except Error) α}
    {k : Error → ReaderT Environment (Except Error') α}
    (found : node? effect = some («catch» self handler))
    (agrees : Agrees host node? error value self c)
    (handles : ∀ held e, error held e →
      ∃ next, Calls host handler .undefined [held] next ∧
        Agrees host node? error' value next (k e)) :
    Agrees host node? error' value effect
      (catchAll (m := fun ε ↦ ReaderT Environment (Except ε)) c k) := by
  obtain ⟨inner, innerFound, runs⟩ := agrees
  refine ⟨_, found, fun r ↦ ?_⟩
  obtain ⟨outcome, innerRuns, outcomeOf⟩ := runs r
  change ∃ outcome, _ ∧ Outcome error' value outcome
    (match c r with
      | .ok a => .ok a
      | .error e => k e r)
  generalize c r = x at outcomeOf ⊢
  cases outcome <;> cases x <;> simp only [Outcome] at outcomeOf
  case ok.ok held a =>
    exact ⟨_, .onFailure innerFound (runs_frame host node? innerRuns (.successOnFailure .success)),
      outcomeOf⟩
  case error.error held e =>
    obtain ⟨next, calls, nextNode, nextFound, nextRuns⟩ := handles held e outcomeOf
    obtain ⟨final, finalRuns, finalOf⟩ := nextRuns r
    exact ⟨final, .onFailure innerFound
      (runs_frame host node? innerRuns (.handle calls nextFound finalRuns)), finalOf⟩

end Translator.Correctness.Target.JavaScript.Runtime.Fiber
