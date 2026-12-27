/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Batteries.Data.List.Basic
public import Correctness.Target.JavaScript.Runtime.Fiber
public import Falkara.Mathlib.Mathlib.Data.Stream.Defs
public import Mathlib.Data.Seq.Defs
public import Mathlib.Tactic.ToAdditive

import Mathlib.Data.List.Forall2
import Mathlib.Data.Seq.Basic

/-!
# Stream

The module defines the model of the streams of Effect: the source of a stream, which the functions
of the streams build from their arguments, the pull of a source, which gives a chunk of elements
with the source after it, the end, or an error, and what a source represents: the stream, or the
sequence, that its chunks give one after another. The module proves that the sources of the
unfolds, of the map, of the accumulating map, and of the scan represent what
{name}`Stream'.corec'`, {name}`Stream'.Seq.corec`, {name}`Stream'.map`, {name}`Stream'.Seq.map`,
{name}`Stream'.mapAccum`, and {name}`Stream'.scanl` give, and that the first elements that a run
reads of a source represent the first elements of what the source represents.

## Implementation Notes

The model mirrors {lit}`Stream.unfold`, {lit}`Stream.map`, {lit}`Stream.mapAccum`,
{lit}`Stream.scan`, {lit}`Stream.mapAccumEffect`, {lit}`Stream.scanEffect`, and
{lit}`Stream.paginate` of Effect 4.2.1. The pull of an unfold holds the state in a variable, runs
the effect of the step at the state, ends where the effect gives {lit}`undefined`, and otherwise
gives the chunk of the first component of the pair and holds the second as the next state. The pull
of a map calls its function upon every element of a chunk with the index of the element in the
stream. The pull of an accumulating map, as {lit}`Channel.mapAccum` states it, makes its state as a
run starts, pulls a chunk, calls the step upon every element of the chunk in order, gives the
outputs of all of them as one chunk, and pulls again where they are none. A scan gives its state as
a chunk of its own, and then pulls as the accumulating map whose outputs are the states. The
accumulating map and the scan whose steps are effects take the elements of a chunk one by one, as
{lit}`Channel.flattenArray` gives them, so they hold the elements of a chunk that they did not take
yet, and run the effect of the step for one element a pull. A page of {lit}`Stream.paginate` is a
chunk with the option of the next state, and the stream ends after the page without one.

A source is the pull together with what its variables hold, so a pull gives the source after it
rather than change a variable, and every run of a stream starts from its first source, as
{lit}`Stream.fromPull` makes the variables anew for every run. The pulls of a stream that the host
makes, such as one of the elements of an array, are a relation that the model is given.

A source represents a stream by a relation that every pull keeps: some pull gives a chunk that
represents a part that the stream opens with, and the source after it represents the rest. The
relation speaks of every element of a chunk, where the first elements that a run collects speak
only of those that the run takes, as an accumulating map calls its step upon a whole chunk, even
where a run needs less of it.

A run that collects the first elements of a source, {lit}`Stream.take` before
{lit}`Stream.runCollect`, reads whole chunks until enough elements are there and takes of them no
more than it needs. The model states this of the two functions and reads neither from the source of
Effect, as it does not model the channels, the scopes, and the semaphore by which Effect runs them.
-/

@[expose] public section

namespace Translator.Correctness.Target.JavaScript.Runtime.Stream

open Translator.Target Translator.Target.JavaScript

/-- The source of a stream, what a run of the stream pulls from. -/
inductive Source where
  /-- The source of a stream that the host makes, by its value. -/
  | host (stream : Value)
  /-- The source of an unfold, the state that it holds and the step that gives an effect. -/
  | unfold (state step : Value)
  /-- The source of a map, the source that it reads, its function, and the index of the next
  element. -/
  | map (inputs : Source) (function : Value) (index : ℕ)
  /-- The source of an accumulating map before its first pull, the source that it reads, the
  function that gives its state, and the step. -/
  | mapAccum (inputs : Source) (initial step : Value)
  /-- The source of an accumulating map that holds its state. -/
  | accumulating (inputs : Source) (state step : Value)
  /-- The source of a scan before its first pull, the source that it reads, the function that gives
  its state, and the step. -/
  | scan (inputs : Source) (initial step : Value)
  /-- The source of a scan that gave its state and holds it. -/
  | scanning (inputs : Source) (state step : Value)
  /-- The source of an accumulating map whose step gives an effect, before its first pull. -/
  | mapAccumEffect (inputs : Source) (initial step : Value)
  /-- The source of an accumulating map whose step gives an effect that holds its state and the
  elements of a chunk that it did not take yet. -/
  | accumulatingEffect (pending : List Value) (inputs : Source) (state step : Value)
  /-- The source of a scan whose step gives an effect, before its first pull. -/
  | scanEffect (inputs : Source) (initial step : Value)
  /-- The source of a scan whose step gives an effect that gave its state and holds it and the
  elements of a chunk that it did not take yet. -/
  | scanningEffect (pending : List Value) (inputs : Source) (state step : Value)
  /-- The source of the pages that a step gives, the next state where there is one, and the step. -/
  | paginate (state : Option Value) (step : Value)

/-- What a pull gives: an error, a chunk with the source after it, or nothing where the source
ends. -/
abbrev Pulled := Except Value (Option (List Value × Source))

/-- What the host tells of its values. -/
structure Observation where
  /-- The node of an effect. -/
  node? : Value → Option Fiber.Node
  /-- What a pull of a stream that the host makes gives. -/
  pulled : Value → Pulled → Prop
  /-- The value that an option holds, or nothing. -/
  option : Value → Option Value → Prop
  /-- The value of an exit that succeeds, or the error of one that fails. -/
  exit : Value → Except Value Value → Prop

variable (host : Host) (observation : Observation)

/-- Tells whether a function of JavaScript gives at arguments an effect that runs to an outcome. -/
def Performs (function : Value) (arguments : List Value) (outcome : Except Value Value) : Prop :=
  ∃ effect node, Calls host function .undefined arguments effect ∧
    observation.node? effect = some node ∧
    Fiber.Runs host observation.node? node [] outcome

/-- The values that a function gives at the elements of a chunk and their indices from one on. -/
inductive Maps (function : Value) : ℕ → List Value → List Value → Prop
  /-- No elements give no values. -/
  | nil {index : ℕ} : Maps function index [] []
  /-- The value at an element before those at the rest. -/
  | cons {index : ℕ} {input output : Value} {rest outputs : List Value} :
    Calls host function .undefined [input, .number index] output →
    Maps function (index + 1) rest outputs →
    Maps function index (input :: rest) (output :: outputs)

/-- The outputs that the step of an accumulating map gives upon the elements of a chunk from a
state, with the state after them. -/
inductive Accumulates (step : Value) : Value → List Value → List Value → Value → Prop
  /-- No elements give no outputs and keep the state. -/
  | nil {state : Value} : Accumulates step state [] [] state
  /-- The step gives the next state and the outputs of an element before those of the rest. -/
  | cons {state input next after : Value} {rest outputs others : List Value} :
    Calls host step .undefined [state, input] (.array [next, .array outputs]) →
    Accumulates step next rest others after →
    Accumulates step state (input :: rest) (outputs ++ others) after

/-- The states that the step of a scan gives upon the elements of a chunk from a state, with the
last of them, the state itself where there are none. -/
inductive Scans (step : Value) : Value → List Value → List Value → Value → Prop
  /-- No elements give no states. -/
  | nil {state : Value} : Scans step state [] [] state
  /-- The step gives the state after an element before those after the rest. -/
  | cons {state input next after : Value} {rest states : List Value} :
    Calls host step .undefined [state, input] next → Scans step next rest states after →
    Scans step state (input :: rest) (next :: states) after

/-- What a pull of a source gives. -/
inductive Pulls : Source → Pulled → Prop
  /-- A stream that the host makes gives what the host gives. -/
  | host {stream : Value} {result : Pulled} :
    observation.pulled stream result → Pulls (.host stream) result
  /-- An unfold gives the first component of the pair that the effect of its step gives, and holds
  the second. -/
  | unfold {state step element after : Value} :
    Performs host observation step [state] (.ok (.array [element, after])) →
    Pulls (.unfold state step) (.ok (some ([element], .unfold after step)))
  /-- An unfold ends where the effect of its step gives {lit}`undefined`. -/
  | unfoldDone {state step : Value} :
    Performs host observation step [state] (.ok .undefined) →
    Pulls (.unfold state step) (.ok none)
  /-- An unfold fails where the effect of its step fails. -/
  | unfoldFail {state step error : Value} :
    Performs host observation step [state] (.error error) →
    Pulls (.unfold state step) (.error error)
  /-- A map gives the values of its function at the elements of a chunk. -/
  | map {inputs after : Source} {function : Value} {index : ℕ} {chunk outputs : List Value} :
    Pulls inputs (.ok (some (chunk, after))) → Maps host function index chunk outputs →
    Pulls (.map inputs function index)
      (.ok (some (outputs, .map after function (index + chunk.length))))
  /-- A map ends where the source that it reads ends. -/
  | mapDone {inputs : Source} {function : Value} {index : ℕ} :
    Pulls inputs (.ok none) → Pulls (.map inputs function index) (.ok none)
  /-- A map fails where the source that it reads fails. -/
  | mapFail {inputs : Source} {function error : Value} {index : ℕ} :
    Pulls inputs (.error error) → Pulls (.map inputs function index) (.error error)
  /-- An accumulating map makes its state before its first pull. -/
  | mapAccum {inputs : Source} {initial state step : Value} {result : Pulled} :
    Calls host initial .undefined [] state → Pulls (.accumulating inputs state step) result →
    Pulls (.mapAccum inputs initial step) result
  /-- An accumulating map gives the outputs of a chunk, where there are any. -/
  | accumulating {inputs after : Source} {state step next : Value} {chunk outputs : List Value} :
    Pulls inputs (.ok (some (chunk, after))) → Accumulates host step state chunk outputs next →
    outputs ≠ [] →
    Pulls (.accumulating inputs state step) (.ok (some (outputs, .accumulating after next step)))
  /-- An accumulating map pulls again where a chunk gives no outputs. -/
  | accumulatingNext {inputs after : Source} {state step next : Value} {chunk : List Value}
    {result : Pulled} :
    Pulls inputs (.ok (some (chunk, after))) → Accumulates host step state chunk [] next →
    Pulls (.accumulating after next step) result →
    Pulls (.accumulating inputs state step) result
  /-- An accumulating map ends where the source that it reads ends. -/
  | accumulatingDone {inputs : Source} {state step : Value} :
    Pulls inputs (.ok none) → Pulls (.accumulating inputs state step) (.ok none)
  /-- An accumulating map fails where the source that it reads fails. -/
  | accumulatingFail {inputs : Source} {state step error : Value} :
    Pulls inputs (.error error) → Pulls (.accumulating inputs state step) (.error error)
  /-- A scan gives its state first. -/
  | scan {inputs : Source} {initial state step : Value} :
    Calls host initial .undefined [] state →
    Pulls (.scan inputs initial step) (.ok (some ([state], .scanning inputs state step)))
  /-- A scan that gave its state gives the states after the elements of a chunk. -/
  | scanning {inputs after : Source} {state step next : Value} {chunk states : List Value} :
    Pulls inputs (.ok (some (chunk, after))) → Scans host step state chunk states next →
    Pulls (.scanning inputs state step) (.ok (some (states, .scanning after next step)))
  /-- A scan ends where the source that it reads ends. -/
  | scanningDone {inputs : Source} {state step : Value} :
    Pulls inputs (.ok none) → Pulls (.scanning inputs state step) (.ok none)
  /-- A scan fails where the source that it reads fails. -/
  | scanningFail {inputs : Source} {state step error : Value} :
    Pulls inputs (.error error) → Pulls (.scanning inputs state step) (.error error)
  /-- An accumulating map whose step gives an effect makes its state before its first pull. -/
  | mapAccumEffect {inputs : Source} {initial state step : Value} {result : Pulled} :
    Calls host initial .undefined [] state →
    Pulls (.accumulatingEffect [] inputs state step) result →
    Pulls (.mapAccumEffect inputs initial step) result
  /-- An accumulating map whose step gives an effect gives the outputs of an element, where there
  are any. -/
  | accumulatingEffect {pending : List Value} {inputs : Source} {input state step next : Value}
    {outputs : List Value} :
    Performs host observation step [state, input] (.ok (.array [next, .array outputs])) →
    outputs ≠ [] →
    Pulls (.accumulatingEffect (input :: pending) inputs state step)
      (.ok (some (outputs, .accumulatingEffect pending inputs next step)))
  /-- An accumulating map whose step gives an effect goes on where an element gives no outputs. -/
  | accumulatingEffectNext {pending : List Value} {inputs : Source}
    {input state step next : Value} {result : Pulled} :
    Performs host observation step [state, input] (.ok (.array [next, .array []])) →
    Pulls (.accumulatingEffect pending inputs next step) result →
    Pulls (.accumulatingEffect (input :: pending) inputs state step) result
  /-- An accumulating map whose step gives an effect fails where the effect fails. -/
  | accumulatingEffectFail {pending : List Value} {inputs : Source}
    {input state step error : Value} :
    Performs host observation step [state, input] (.error error) →
    Pulls (.accumulatingEffect (input :: pending) inputs state step) (.error error)
  /-- An accumulating map whose step gives an effect that took a whole chunk pulls the next. -/
  | accumulatingEffectPull {inputs after : Source} {state step : Value} {chunk : List Value}
    {result : Pulled} :
    Pulls inputs (.ok (some (chunk, after))) →
    Pulls (.accumulatingEffect chunk after state step) result →
    Pulls (.accumulatingEffect [] inputs state step) result
  /-- An accumulating map whose step gives an effect ends where the source that it reads ends. -/
  | accumulatingEffectDone {inputs : Source} {state step : Value} :
    Pulls inputs (.ok none) → Pulls (.accumulatingEffect [] inputs state step) (.ok none)
  /-- An accumulating map whose step gives an effect fails where the source that it reads fails. -/
  | accumulatingEffectPullFail {inputs : Source} {state step error : Value} :
    Pulls inputs (.error error) →
    Pulls (.accumulatingEffect [] inputs state step) (.error error)
  /-- A scan whose step gives an effect gives its state first. -/
  | scanEffect {inputs : Source} {initial state step : Value} :
    Calls host initial .undefined [] state →
    Pulls (.scanEffect inputs initial step)
      (.ok (some ([state], .scanningEffect [] inputs state step)))
  /-- A scan whose step gives an effect gives the state that the effect gives upon an element. -/
  | scanningEffect {pending : List Value} {inputs : Source} {input state step next : Value} :
    Performs host observation step [state, input] (.ok next) →
    Pulls (.scanningEffect (input :: pending) inputs state step)
      (.ok (some ([next], .scanningEffect pending inputs next step)))
  /-- A scan whose step gives an effect fails where the effect fails. -/
  | scanningEffectFail {pending : List Value} {inputs : Source} {input state step error : Value} :
    Performs host observation step [state, input] (.error error) →
    Pulls (.scanningEffect (input :: pending) inputs state step) (.error error)
  /-- A scan whose step gives an effect that took a whole chunk pulls the next. -/
  | scanningEffectPull {inputs after : Source} {state step : Value} {chunk : List Value}
    {result : Pulled} :
    Pulls inputs (.ok (some (chunk, after))) →
    Pulls (.scanningEffect chunk after state step) result →
    Pulls (.scanningEffect [] inputs state step) result
  /-- A scan whose step gives an effect ends where the source that it reads ends. -/
  | scanningEffectDone {inputs : Source} {state step : Value} :
    Pulls inputs (.ok none) → Pulls (.scanningEffect [] inputs state step) (.ok none)
  /-- A scan whose step gives an effect fails where the source that it reads fails. -/
  | scanningEffectPullFail {inputs : Source} {state step error : Value} :
    Pulls inputs (.error error) → Pulls (.scanningEffect [] inputs state step) (.error error)
  /-- The pages end where there is no next state. -/
  | paginateDone {step : Value} : Pulls (.paginate none step) (.ok none)
  /-- The pages give the page that the effect of the step gives, where it holds any element. -/
  | paginate {state step next : Value} {page : List Value} {held : Option Value} :
    Performs host observation step [state] (.ok (.array [.array page, next])) →
    observation.option next held → page ≠ [] →
    Pulls (.paginate (some state) step) (.ok (some (page, .paginate held step)))
  /-- The pages go on where a page holds no element. -/
  | paginateNext {state step next : Value} {held : Option Value} {result : Pulled} :
    Performs host observation step [state] (.ok (.array [.array [], next])) →
    observation.option next held → Pulls (.paginate held step) result →
    Pulls (.paginate (some state) step) result
  /-- The pages fail where the effect of the step fails. -/
  | paginateFail {state step error : Value} :
    Performs host observation step [state] (.error error) →
    Pulls (.paginate (some state) step) (.error error)

/-- Tells whether a source represents a stream: a relation that holds of the two is kept by some
pull, which gives a chunk that represents a part that the stream opens with, and a source that the
relation holds of with the rest. -/
def RepresentsStream {α : Type} (item : Value → α → Prop) (source : Source) (xs : Stream' α) :
    Prop :=
  ∃ relation : Source → Stream' α → Prop, relation source xs ∧
    ∀ source xs, relation source xs → ∃ chunk after elements rest,
      Pulls host observation source (.ok (some (chunk, after))) ∧ chunk ≠ [] ∧
        List.Forall₂ item chunk elements ∧ xs = elements ++ₛ rest ∧ relation after rest

/-- Tells whether a source represents a sequence, as it represents a stream, where the source may
end with the sequence. -/
def RepresentsSequence {α : Type} (item : Value → α → Prop) (source : Source)
    (xs : Stream'.Seq α) : Prop :=
  ∃ relation : Source → Stream'.Seq α → Prop, relation source xs ∧
    ∀ source xs, relation source xs →
      (Pulls host observation source (.ok none) ∧ xs = .nil) ∨
      ∃ chunk after elements rest, Pulls host observation source (.ok (some (chunk, after))) ∧
        chunk ≠ [] ∧ List.Forall₂ item chunk elements ∧
          xs = (Stream'.Seq.ofList elements).append rest ∧ relation after rest

/-- The elements that a run reads of a source until it has a count of them, the chunks that it pulls
as they are, with the error where the source fails before. -/
inductive Reads : Source → ℕ → List Value → Option Value → Prop
  /-- No elements need no pull. -/
  | zero {source : Source} : Reads source 0 [] none
  /-- A source that ends gives no elements. -/
  | done {source : Source} {count : ℕ} :
    Pulls host observation source (.ok none) → Reads source (count + 1) [] none
  /-- A source that fails gives its error. -/
  | fail {source : Source} {count : ℕ} {error : Value} :
    Pulls host observation source (.error error) → Reads source (count + 1) [] (some error)
  /-- A source that gives a chunk gives the chunk, and then what is missing from the source after
  it. -/
  | chunk {source after : Source} {count : ℕ} {chunk rest : List Value} {error : Option Value} :
    Pulls host observation source (.ok (some (chunk, after))) →
    Reads after (count + 1 - chunk.length) rest error →
    Reads source (count + 1) (chunk ++ rest) error

variable {host observation}

/-- A source that represents a stream gives a chunk that represents a part that the stream opens
with, and the source after it represents the rest. -/
theorem RepresentsStream.pull {α : Type} {item : Value → α → Prop} {source : Source}
    {xs : Stream' α} (represents : RepresentsStream host observation item source xs) :
    ∃ chunk after elements rest, Pulls host observation source (.ok (some (chunk, after))) ∧
      chunk ≠ [] ∧ List.Forall₂ item chunk elements ∧ xs = elements ++ₛ rest ∧
        RepresentsStream host observation item after rest := by
  obtain ⟨relation, holds, keeps⟩ := represents
  obtain ⟨chunk, after, elements, rest, pulls, nonempty, related, equal, next⟩ :=
    keeps source xs holds
  exact ⟨chunk, after, elements, rest, pulls, nonempty, related, equal, relation, next, keeps⟩

/-- The first elements of a list before a stream are those of the list before those of the
stream. -/
private theorem take_append {α : Type} (elements : List α) (rest : Stream' α) (count : ℕ) :
    (elements ++ₛ rest).take count =
      elements.take count ++ rest.take (count - elements.length) := by
  induction elements generalizing count with
  | nil => simp
  | cons element elements inductionHypothesis =>
    cases count with
    | zero => simp
    | succ count =>
      simp [Stream'.cons_append_stream, Stream'.take_succ_cons, inductionHypothesis]

/-- The first elements of a list before a sequence are those of the list before those of the
sequence. -/
private theorem take_ofList_append {α : Type} (elements : List α) (rest : Stream'.Seq α)
    (count : ℕ) : ((Stream'.Seq.ofList elements).append rest).take count =
      elements.take count ++ rest.take (count - elements.length) := by
  induction elements generalizing count with
  | nil => simp
  | cons element elements inductionHypothesis =>
    cases count with
    | zero => simp
    | succ count => simp [inductionHypothesis]

/-- The first elements that a run reads of a source that represents a stream represent the first
elements of the stream. -/
theorem RepresentsStream.reads {α : Type} {item : Value → α → Prop} {source : Source}
    {xs : Stream' α} (represents : RepresentsStream host observation item source xs)
    (count : ℕ) : ∃ elements, Reads host observation source count elements none ∧
      List.Forall₂ item (elements.take count) (xs.take count) := by
  induction count using Nat.strong_induction_on generalizing source xs with
  | _ count inductionHypothesis =>
    cases count with
    | zero => exact ⟨[], .zero, .nil⟩
    | succ count =>
      obtain ⟨chunk, after, elements, rest, pulls, nonempty, related, rfl, next⟩ :=
        represents.pull
      have positive := List.length_pos_iff.mpr nonempty
      obtain ⟨others, reads, represented⟩ :=
        inductionHypothesis (count + 1 - chunk.length) (by omega) next
      refine ⟨_, .chunk pulls reads, ?_⟩
      rw [take_append, ← related.length_eq, List.take_append]
      exact List.rel_append (List.forall₂_take _ related) represented

/-- The first elements that a run reads of a source that represents a sequence represent the first
elements of the sequence. -/
theorem RepresentsSequence.reads {α : Type} {item : Value → α → Prop} {source : Source}
    {xs : Stream'.Seq α} (represents : RepresentsSequence host observation item source xs)
    (count : ℕ) : ∃ elements, Reads host observation source count elements none ∧
      List.Forall₂ item (elements.take count) (xs.take count) := by
  obtain ⟨relation, holds, keeps⟩ := represents
  induction count using Nat.strong_induction_on generalizing source xs with
  | _ count inductionHypothesis =>
    cases count with
    | zero => exact ⟨[], .zero, .nil⟩
    | succ count =>
      obtain ⟨pulls, rfl⟩ | ⟨chunk, after, elements, rest, pulls, nonempty, related, rfl, next⟩ :=
        keeps source xs holds
      · exact ⟨[], .done pulls, by simp⟩
      · have positive := List.length_pos_iff.mpr nonempty
        obtain ⟨others, reads, represented⟩ :=
          inductionHypothesis (count + 1 - chunk.length) (by omega) next
        refine ⟨_, .chunk pulls reads, ?_⟩
        rw [take_ofList_append, ← related.length_eq, List.take_append]
        exact List.rel_append (List.forall₂_take _ related) represented

/-- The source of an unfold whose step gives what a function gives represents the stream that the
function unfolds. -/
theorem representsStream_unfold {α β : Type} {state : Value → α → Prop} {item : Value → β → Prop}
    {step : Value} {f : α → β × α}
    (steps : ∀ held a, state held a → ∃ element after,
      Performs host observation step [held] (.ok (.array [element, after])) ∧
        item element (f a).1 ∧ state after (f a).2) {held : Value} {a : α}
    (represents : state held a) :
    RepresentsStream host observation item (.unfold held step) (Stream'.corec' f a) := by
  refine ⟨fun source xs ↦ ∃ held a, state held a ∧ source = .unfold held step ∧
    xs = Stream'.corec' f a, ⟨held, a, represents, rfl, rfl⟩, ?_⟩
  rintro _ _ ⟨held, a, represents, rfl, rfl⟩
  obtain ⟨element, after, performs, represented, next⟩ := steps held a represents
  exact ⟨[element], _, [(f a).1], _, .unfold performs, by simp, .cons represented .nil,
    Stream'.corec'_eq f a, after, (f a).2, next, rfl, rfl⟩

/-- The source of an unfold whose step gives what a function gives, and {lit}`undefined` where the
function gives none, represents the sequence that the function unfolds. -/
theorem representsSequence_unfold {α β : Type} {state : Value → α → Prop}
    {item : Value → β → Prop} {step : Value} {f : α → Option (β × α)}
    (steps : ∀ held a, state held a → ∃ outcome,
      Performs host observation step [held] (.ok outcome) ∧ match f a with
      | none => outcome = .undefined
      | some (b, next) => ∃ element after, outcome = .array [element, after] ∧
        item element b ∧ state after next) {held : Value} {a : α}
    (represents : state held a) :
    RepresentsSequence host observation item (.unfold held step) (Stream'.Seq.corec f a) := by
  refine ⟨fun source xs ↦ ∃ held a, state held a ∧ source = .unfold held step ∧
    xs = Stream'.Seq.corec f a, ⟨held, a, represents, rfl, rfl⟩, ?_⟩
  rintro _ _ ⟨held, a, represents, rfl, rfl⟩
  obtain ⟨outcome, performs, gives⟩ := steps held a represents
  cases stepped : f a with
  | none =>
    simp only [stepped] at gives
    subst gives
    exact .inl ⟨.unfoldDone performs, Stream'.Seq.corec_nil f a stepped⟩
  | some pair =>
    obtain ⟨b, next⟩ := pair
    simp only [stepped] at gives
    obtain ⟨element, after, rfl, represented, continues⟩ := gives
    exact .inr ⟨[element], _, [b], Stream'.Seq.corec f next, .unfold performs, by simp,
      .cons represented .nil, by simp [Stream'.Seq.corec_cons stepped],
      after, next, continues, rfl, rfl⟩

/-- A function that gives what a function of Lean gives gives, upon a chunk, the values of the
function of Lean at the elements that the chunk represents. -/
theorem maps {α β : Type} {input : Value → α → Prop} {output : Value → β → Prop}
    {function : Value} {f : α → β}
    (gives : ∀ taken a index, input taken a → ∃ given,
      Calls host function .undefined [taken, .number index] given ∧ output given (f a))
    {chunk : List Value} {elements : List α} (related : List.Forall₂ input chunk elements)
    (index : ℕ) : ∃ outputs, Maps host function index chunk outputs ∧
      List.Forall₂ output outputs (elements.map f) := by
  induction related generalizing index with
  | nil => exact ⟨[], .nil, .nil⟩
  | cons represented _ inductionHypothesis =>
    obtain ⟨given, calls, gave⟩ := gives _ _ index represented
    obtain ⟨outputs, mapped, outputsRelated⟩ := inductionHypothesis (index + 1)
    exact ⟨given :: outputs, .cons calls mapped, .cons gave outputsRelated⟩

/-- The source of a map whose function gives what a function of Lean gives represents the map of
the stream that the source that it reads represents. -/
theorem representsStream_map {α β : Type} {input : Value → α → Prop} {output : Value → β → Prop}
    {function : Value} {f : α → β}
    (gives : ∀ taken a index, input taken a → ∃ given,
      Calls host function .undefined [taken, .number index] given ∧ output given (f a))
    {inputs : Source} {xs : Stream' α}
    (reads : RepresentsStream host observation input inputs xs) (index : ℕ) :
    RepresentsStream host observation output (.map inputs function index) (Stream'.map f xs) := by
  refine ⟨fun source ys ↦ ∃ inputs xs index, RepresentsStream host observation input inputs xs ∧
    source = .map inputs function index ∧ ys = Stream'.map f xs,
    ⟨inputs, xs, index, reads, rfl, rfl⟩, ?_⟩
  rintro _ _ ⟨inputs, xs, index, reads, rfl, rfl⟩
  obtain ⟨chunk, after, elements, rest, pulls, nonempty, related, rfl, next⟩ := reads.pull
  obtain ⟨outputs, mapped, outputsRelated⟩ := maps gives related index
  refine ⟨outputs, _, elements.map f, Stream'.map f rest, .map pulls mapped, ?_, outputsRelated,
    Stream'.map_append_stream f elements rest, after, rest, _, next, rfl, rfl⟩
  rw [← List.length_pos_iff, outputsRelated.length_eq, List.length_map, ← related.length_eq]
  exact List.length_pos_iff.mpr nonempty

/-- The map of the sequence of a list is the sequence of the map of the list. -/
private theorem map_ofList {α β : Type} (f : α → β) (elements : List α) :
    Stream'.Seq.map f (Stream'.Seq.ofList elements) = Stream'.Seq.ofList (elements.map f) := by
  induction elements with
  | nil => simp
  | cons element elements inductionHypothesis =>
    rw [Stream'.Seq.ofList_cons, Stream'.Seq.map_cons, inductionHypothesis, List.map_cons,
      Stream'.Seq.ofList_cons]

/-- The source of a map whose function gives what a function of Lean gives represents the map of
the sequence that the source that it reads represents. -/
theorem representsSequence_map {α β : Type} {input : Value → α → Prop}
    {output : Value → β → Prop} {function : Value} {f : α → β}
    (gives : ∀ taken a index, input taken a → ∃ given,
      Calls host function .undefined [taken, .number index] given ∧ output given (f a))
    {inputs : Source} {xs : Stream'.Seq α}
    (reads : RepresentsSequence host observation input inputs xs) (index : ℕ) :
    RepresentsSequence host observation output (.map inputs function index)
      (Stream'.Seq.map f xs) := by
  obtain ⟨relation, holds, keeps⟩ := reads
  refine ⟨fun source ys ↦ ∃ inputs xs index, relation inputs xs ∧
    source = .map inputs function index ∧ ys = Stream'.Seq.map f xs,
    ⟨inputs, xs, index, holds, rfl, rfl⟩, ?_⟩
  rintro _ _ ⟨inputs, xs, index, holds, rfl, rfl⟩
  obtain ⟨pulls, rfl⟩ | ⟨chunk, after, elements, rest, pulls, nonempty, related, rfl, next⟩ :=
    keeps inputs xs holds
  · exact .inl ⟨.mapDone pulls, Stream'.Seq.map_nil f⟩
  · obtain ⟨outputs, mapped, outputsRelated⟩ := maps gives related index
    refine .inr ⟨outputs, _, elements.map f, Stream'.Seq.map f rest, .map pulls mapped, ?_,
      outputsRelated, ?_, after, rest, _, next, rfl, rfl⟩
    · rw [← List.length_pos_iff, outputsRelated.length_eq, List.length_map, ← related.length_eq]
      exact List.length_pos_iff.mpr nonempty
    · rw [Stream'.Seq.map_append, map_ofList]

/-- A step that gives the next state and the one output of a function gives, upon a chunk, the
outputs and the state that the function gives upon the elements that the chunk represents. -/
private theorem accumulates {σ α β : Type} {state : Value → σ → Prop} {input : Value → α → Prop}
    {output : Value → β → Prop} {step : Value} {f : σ → α → β × σ}
    (steps : ∀ held s taken a, state held s → input taken a → ∃ next given,
      Calls host step .undefined [held, taken] (.array [next, .array [given]]) ∧
        output given (f s a).1 ∧ state next (f s a).2)
    {chunk : List Value} {elements : List α} (related : List.Forall₂ input chunk elements)
    (rest : Stream' α) : ∀ {held : Value} {s : σ}, state held s →
      ∃ outputs next given after, Accumulates host step held chunk outputs next ∧
        outputs.length = chunk.length ∧ List.Forall₂ output outputs given ∧ state next after ∧
          Stream'.mapAccum f s (elements ++ₛ rest) = given ++ₛ Stream'.mapAccum f after rest := by
  induction related with
  | nil => exact fun {held s} represents ↦ ⟨[], held, [], s, .nil, rfl, .nil, represents, rfl⟩
  | @cons taken a chunk elements represented _ inductionHypothesis =>
    intro held s represents
    obtain ⟨next, given, calls, gives, continues⟩ := steps held s taken a represents represented
    obtain ⟨outputs, last, others, after, accumulated, length, outputsRelated, ends, equal⟩ :=
      inductionHypothesis continues
    refine ⟨given :: outputs, last, (f s a).1 :: others, after, .cons calls accumulated,
      by simp [length], .cons gives outputsRelated, ends, ?_⟩
    rw [Stream'.mapAccum_eq]
    exact congrArg (Stream'.cons _) equal

/-- The source of an accumulating map whose step gives the next state and the one output of a
function represents the accumulating map of the stream that the source that it reads
represents. -/
theorem representsStream_mapAccum {σ α β : Type} {state : Value → σ → Prop}
    {input : Value → α → Prop} {output : Value → β → Prop} {initial step : Value}
    {f : σ → α → β × σ}
    (steps : ∀ held s taken a, state held s → input taken a → ∃ next given,
      Calls host step .undefined [held, taken] (.array [next, .array [given]]) ∧
        output given (f s a).1 ∧ state next (f s a).2)
    {inputs : Source} {xs : Stream' α} {held : Value} {s : σ}
    (starts : Calls host initial .undefined [] held) (represents : state held s)
    (reads : RepresentsStream host observation input inputs xs) :
    RepresentsStream host observation output (.mapAccum inputs initial step)
      (Stream'.mapAccum f s xs) := by
  refine ⟨fun source ys ↦ ∃ inputs xs held s,
    RepresentsStream host observation input inputs xs ∧ state held s ∧
    (source = .accumulating inputs held step ∨
      source = .mapAccum inputs initial step ∧ Calls host initial .undefined [] held) ∧
    ys = Stream'.mapAccum f s xs,
    ⟨inputs, xs, held, s, reads, represents, .inr ⟨rfl, starts⟩, rfl⟩, ?_⟩
  rintro _ _ ⟨inputs, xs, held, s, reads, represents, source, rfl⟩
  obtain ⟨chunk, after, elements, rest, pulls, nonempty, related, rfl, next⟩ := reads.pull
  obtain ⟨outputs, last, given, ends, accumulated, length, outputsRelated, represented, equal⟩ :=
    accumulates steps related rest represents
  have outputsNonempty : outputs ≠ [] := by
    rw [← List.length_pos_iff, length]
    exact List.length_pos_iff.mpr nonempty
  have pulled := Pulls.accumulating pulls accumulated outputsNonempty
  refine ⟨outputs, _, given, _, ?_, outputsNonempty, outputsRelated, equal,
    after, rest, last, ends, next, represented, .inl rfl, rfl⟩
  obtain rfl | ⟨rfl, starts⟩ := source
  · exact pulled
  · exact .mapAccum starts pulled

/-- A step that gives what a function gives gives, upon a chunk, the states that the function gives
upon the elements that the chunk represents. -/
private theorem scans {σ α : Type} {state : Value → σ → Prop} {input : Value → α → Prop}
    {step : Value} {f : σ → α → σ}
    (steps : ∀ held s taken a, state held s → input taken a → ∃ next,
      Calls host step .undefined [held, taken] next ∧ state next (f s a))
    {chunk : List Value} {elements : List α} (related : List.Forall₂ input chunk elements)
    (rest : Stream' α) : ∀ {held : Value} {s : σ}, state held s →
      ∃ states next given after, Scans host step held chunk states next ∧
        states.length = chunk.length ∧ List.Forall₂ state states given ∧ state next after ∧
          (Stream'.scanl f s (elements ++ₛ rest)).tail =
            given ++ₛ (Stream'.scanl f after rest).tail := by
  induction related with
  | nil => exact fun {held s} represents ↦ ⟨[], held, [], s, .nil, rfl, .nil, represents, rfl⟩
  | @cons taken a chunk elements represented _ inductionHypothesis =>
    intro held s represents
    obtain ⟨next, calls, continues⟩ := steps held s taken a represents represented
    obtain ⟨states, last, others, after, scanned, length, statesRelated, ends, equal⟩ :=
      inductionHypothesis continues
    refine ⟨next :: states, last, f s a :: others, after, .cons calls scanned,
      by simp [length], .cons continues statesRelated, ends, ?_⟩
    rw [Stream'.scanl_eq, Stream'.tail_cons]
    change Stream'.scanl f (f s a) (elements ++ₛ rest) = _
    rw [Stream'.cons_append_stream, ← equal, Stream'.scanl_eq, Stream'.tail_cons]

/-- The source of a scan whose step gives what a function gives represents the scan of the stream
that the source that it reads represents. -/
theorem representsStream_scan {σ α : Type} {state : Value → σ → Prop} {input : Value → α → Prop}
    {initial step : Value} {f : σ → α → σ}
    (steps : ∀ held s taken a, state held s → input taken a → ∃ next,
      Calls host step .undefined [held, taken] next ∧ state next (f s a))
    {inputs : Source} {xs : Stream' α} {held : Value} {s : σ}
    (starts : Calls host initial .undefined [] held) (represents : state held s)
    (reads : RepresentsStream host observation input inputs xs) :
    RepresentsStream host observation state (.scan inputs initial step)
      (Stream'.scanl f s xs) := by
  refine ⟨fun source ys ↦ ∃ inputs xs held s,
    RepresentsStream host observation input inputs xs ∧ state held s ∧
    ((source = .scanning inputs held step ∧ ys = (Stream'.scanl f s xs).tail) ∨
      (source = .scan inputs initial step ∧ Calls host initial .undefined [] held ∧
        ys = Stream'.scanl f s xs)),
    ⟨inputs, xs, held, s, reads, represents, .inr ⟨rfl, starts, rfl⟩⟩, ?_⟩
  rintro _ _ ⟨inputs, xs, held, s, reads, represents, ⟨rfl, rfl⟩ | ⟨rfl, starts, rfl⟩⟩
  · obtain ⟨chunk, after, elements, rest, pulls, nonempty, related, rfl, next⟩ := reads.pull
    obtain ⟨states, last, given, ends, scanned, length, statesRelated, represented, equal⟩ :=
      scans steps related rest represents
    have statesNonempty : states ≠ [] := by
      rw [← List.length_pos_iff, length]
      exact List.length_pos_iff.mpr nonempty
    exact ⟨states, _, given, _, .scanning pulls scanned, statesNonempty, statesRelated, equal,
      after, rest, last, ends, next, represented, .inl ⟨rfl, rfl⟩⟩
  · refine ⟨[held], _, [s], (Stream'.scanl f s xs).tail, .scan starts, by simp,
      .cons represents .nil, ?_, inputs, xs, held, s, reads, represents, .inl ⟨rfl, rfl⟩⟩
    rw [Stream'.scanl_eq]
    rfl

end Translator.Correctness.Target.JavaScript.Runtime.Stream
