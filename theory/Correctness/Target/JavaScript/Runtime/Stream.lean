/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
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

The module defines the model of the streams of Effect: the source of a stream, which an unfold
gives from a state and a step, an accumulating map and a scan from the source that they read, and
the host from a stream of its own, the pull of a source, which gives a chunk of elements with the
source after it, or the end, and what a source represents: the stream, or the sequence, that its
chunks give one after another. The module proves that the sources of the unfolds, of the
accumulating map, and of the scan represent what {name}`Stream'.corec'`,
{name}`Stream'.Seq.corec`, {name}`Stream'.mapAccum`, and {name}`Stream'.scanl` give, and that the
first elements that a run collects of a source represent the first elements of what the source
represents.

## Implementation Notes

The model mirrors {lit}`Stream.unfold`, {lit}`Stream.mapAccum`, and {lit}`Stream.scan` of Effect
4.2.0. The pull of an unfold holds the state in a variable, runs the effect of the step at the
state, ends where the effect gives {lit}`undefined`, and otherwise gives the chunk of the first
component of the pair and holds the second as the next state. The pull of an accumulating map, as
{lit}`Channel.mapAccum` states it, makes its state as a run starts, pulls a chunk, calls the step
upon every element of the chunk in order, gives the outputs of all of them as one chunk, and pulls
again where they are none. A scan gives its state as a chunk of its own, and then pulls as the
accumulating map whose outputs are the states.

A source is the pull together with what its variables hold, so a pull gives the source after it
rather than change a variable, and every run of a stream starts from its first source, as
{lit}`Stream.fromPull` makes the variables anew for every run. The pulls of a stream that the host
makes, such as one of the elements of an array, are a relation that the model is given.

A source represents a stream by a relation that every pull keeps: some pull gives a chunk that
represents a part that the stream opens with, and the source after it represents the rest. The
relation speaks of every element of a chunk, where the first elements that a run collects speak
only of those that the run takes, as an accumulating map calls its step upon a whole chunk, even
where a run needs less of it.

The first elements of a source are those that {lit}`Stream.take` gives and {lit}`Stream.runCollect`
collects: they pull until enough elements are there, take no more of a chunk than they need, and
pull nothing for no elements. The model states this of the two functions and reads neither from the
source of Effect, as it does not model the channels, the scopes, and the semaphore by which Effect
runs them.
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

variable (host : Host) (node? : Value → Option Fiber.Node)
  (pulled : Value → Option (List Value × Source) → Prop)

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

/-- The chunk that a pull of a source gives with the source after it, or nothing where the source
ends. -/
inductive Pulls : Source → Option (List Value × Source) → Prop
  /-- A stream that the host makes gives what the host gives. -/
  | host {stream : Value} {result : Option (List Value × Source)} :
    pulled stream result → Pulls (.host stream) result
  /-- An unfold gives the first component of the pair that the effect of its step gives, and holds
  the second. -/
  | unfold {state step effect element after : Value} {node : Fiber.Node} :
    Calls host step .undefined [state] effect → node? effect = some node →
    Fiber.Runs host node? node [] (.ok (.array [element, after])) →
    Pulls (.unfold state step) (some ([element], .unfold after step))
  /-- An unfold ends where the effect of its step gives {lit}`undefined`. -/
  | unfoldDone {state step effect : Value} {node : Fiber.Node} :
    Calls host step .undefined [state] effect → node? effect = some node →
    Fiber.Runs host node? node [] (.ok .undefined) →
    Pulls (.unfold state step) none
  /-- An accumulating map makes its state before its first pull. -/
  | mapAccum {inputs : Source} {initial state step : Value}
    {result : Option (List Value × Source)} :
    Calls host initial .undefined [] state → Pulls (.accumulating inputs state step) result →
    Pulls (.mapAccum inputs initial step) result
  /-- An accumulating map gives the outputs of a chunk, where there are any. -/
  | accumulating {inputs after : Source} {state step next : Value} {chunk outputs : List Value} :
    Pulls inputs (some (chunk, after)) → Accumulates host step state chunk outputs next →
    outputs ≠ [] →
    Pulls (.accumulating inputs state step) (some (outputs, .accumulating after next step))
  /-- An accumulating map pulls again where a chunk gives no outputs. -/
  | accumulatingNext {inputs after : Source} {state step next : Value} {chunk : List Value}
    {result : Option (List Value × Source)} :
    Pulls inputs (some (chunk, after)) → Accumulates host step state chunk [] next →
    Pulls (.accumulating after next step) result →
    Pulls (.accumulating inputs state step) result
  /-- An accumulating map ends where the source that it reads ends. -/
  | accumulatingDone {inputs : Source} {state step : Value} :
    Pulls inputs none → Pulls (.accumulating inputs state step) none
  /-- A scan gives its state first. -/
  | scan {inputs : Source} {initial state step : Value} :
    Calls host initial .undefined [] state →
    Pulls (.scan inputs initial step) (some ([state], .scanning inputs state step))
  /-- A scan that gave its state gives the states after the elements of a chunk. -/
  | scanning {inputs after : Source} {state step next : Value} {chunk states : List Value} :
    Pulls inputs (some (chunk, after)) → Scans host step state chunk states next →
    Pulls (.scanning inputs state step) (some (states, .scanning after next step))
  /-- A scan ends where the source that it reads ends. -/
  | scanningDone {inputs : Source} {state step : Value} :
    Pulls inputs none → Pulls (.scanning inputs state step) none

/-- Tells whether a source represents a stream: a relation that holds of the two is kept by some
pull, which gives a chunk that represents a part that the stream opens with, and a source that the
relation holds of with the rest. -/
def RepresentsStream {α : Type} (item : Value → α → Prop) (source : Source) (xs : Stream' α) :
    Prop :=
  ∃ relation : Source → Stream' α → Prop, relation source xs ∧
    ∀ source xs, relation source xs → ∃ chunk after elements rest,
      Pulls host node? pulled source (some (chunk, after)) ∧ chunk ≠ [] ∧
        List.Forall₂ item chunk elements ∧ xs = elements ++ₛ rest ∧ relation after rest

/-- Tells whether a source represents a sequence, as it represents a stream, where the source may
end with the sequence. -/
def RepresentsSequence {α : Type} (item : Value → α → Prop) (source : Source)
    (xs : Stream'.Seq α) : Prop :=
  ∃ relation : Source → Stream'.Seq α → Prop, relation source xs ∧
    ∀ source xs, relation source xs →
      (Pulls host node? pulled source none ∧ xs = .nil) ∨
      ∃ chunk after elements rest, Pulls host node? pulled source (some (chunk, after)) ∧
        chunk ≠ [] ∧ List.Forall₂ item chunk elements ∧
          xs = (Stream'.Seq.ofList elements).append rest ∧ relation after rest

/-- The first elements that a run collects of a source, by their count, fewer where the source ends
before. -/
inductive Takes : Source → ℕ → List Value → Prop
  /-- No elements need no pull. -/
  | zero {source : Source} : Takes source 0 []
  /-- A source that ends gives no elements. -/
  | done {source : Source} {count : ℕ} :
    Pulls host node? pulled source none → Takes source (count + 1) []
  /-- A source that gives a chunk gives what is needed of it, and then the rest from the source
  after it. -/
  | chunk {source after : Source} {count : ℕ} {chunk rest : List Value} :
    Pulls host node? pulled source (some (chunk, after)) →
    Takes after (count + 1 - chunk.length) rest →
    Takes source (count + 1) (chunk.take (count + 1) ++ rest)

variable {host node? pulled}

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

/-- The first elements that a run collects of a source that represents a stream represent the first
elements of the stream. -/
theorem RepresentsStream.takes {α : Type} {item : Value → α → Prop} {source : Source}
    {xs : Stream' α} (represents : RepresentsStream host node? pulled item source xs)
    (count : ℕ) : ∃ elements, Takes host node? pulled source count elements ∧
      List.Forall₂ item elements (xs.take count) := by
  obtain ⟨relation, holds, keeps⟩ := represents
  induction count using Nat.strong_induction_on generalizing source xs with
  | _ count inductionHypothesis =>
    cases count with
    | zero => exact ⟨[], .zero, .nil⟩
    | succ count =>
      obtain ⟨chunk, after, elements, rest, pulls, nonempty, related, rfl, next⟩ :=
        keeps source xs holds
      have positive := List.length_pos_iff.mpr nonempty
      obtain ⟨others, takes, represented⟩ :=
        inductionHypothesis (count + 1 - chunk.length) (by omega) next
      refine ⟨_, .chunk pulls takes, ?_⟩
      rw [take_append, ← related.length_eq]
      exact List.rel_append (List.forall₂_take _ related) represented

/-- The first elements that a run collects of a source that represents a sequence represent the
first elements of the sequence. -/
theorem RepresentsSequence.takes {α : Type} {item : Value → α → Prop} {source : Source}
    {xs : Stream'.Seq α} (represents : RepresentsSequence host node? pulled item source xs)
    (count : ℕ) : ∃ elements, Takes host node? pulled source count elements ∧
      List.Forall₂ item elements (xs.take count) := by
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
        obtain ⟨others, takes, represented⟩ :=
          inductionHypothesis (count + 1 - chunk.length) (by omega) next
        refine ⟨_, .chunk pulls takes, ?_⟩
        rw [take_ofList_append, ← related.length_eq]
        exact List.rel_append (List.forall₂_take _ related) represented

/-- The source of an unfold whose step gives what a function gives represents the stream that the
function unfolds. -/
theorem representsStream_unfold {α β : Type} {state : Value → α → Prop} {item : Value → β → Prop}
    {step : Value} {f : α → β × α}
    (steps : ∀ held a, state held a → ∃ effect node element after,
      Calls host step .undefined [held] effect ∧ node? effect = some node ∧
        Fiber.Runs host node? node [] (.ok (.array [element, after])) ∧
        item element (f a).1 ∧ state after (f a).2) {held : Value} {a : α}
    (represents : state held a) :
    RepresentsStream host node? pulled item (.unfold held step) (Stream'.corec' f a) := by
  refine ⟨fun source xs ↦ ∃ held a, state held a ∧ source = .unfold held step ∧
    xs = Stream'.corec' f a, ⟨held, a, represents, rfl, rfl⟩, ?_⟩
  rintro _ _ ⟨held, a, represents, rfl, rfl⟩
  obtain ⟨effect, node, element, after, calls, found, runs, represented, next⟩ :=
    steps held a represents
  exact ⟨[element], _, [(f a).1], _, .unfold calls found runs, by simp, .cons represented .nil,
    Stream'.corec'_eq f a, after, (f a).2, next, rfl, rfl⟩

/-- The source of an unfold whose step gives what a function gives, and {lit}`undefined` where the
function gives none, represents the sequence that the function unfolds. -/
theorem representsSequence_unfold {α β : Type} {state : Value → α → Prop}
    {item : Value → β → Prop} {step : Value} {f : α → Option (β × α)}
    (steps : ∀ held a, state held a → ∃ effect node outcome,
      Calls host step .undefined [held] effect ∧ node? effect = some node ∧
        Fiber.Runs host node? node [] (.ok outcome) ∧
        match f a with
        | none => outcome = .undefined
        | some (b, next) => ∃ element after, outcome = .array [element, after] ∧
          item element b ∧ state after next) {held : Value} {a : α}
    (represents : state held a) :
    RepresentsSequence host node? pulled item (.unfold held step) (Stream'.Seq.corec f a) := by
  refine ⟨fun source xs ↦ ∃ held a, state held a ∧ source = .unfold held step ∧
    xs = Stream'.Seq.corec f a, ⟨held, a, represents, rfl, rfl⟩, ?_⟩
  rintro _ _ ⟨held, a, represents, rfl, rfl⟩
  obtain ⟨effect, node, outcome, calls, found, runs, gives⟩ := steps held a represents
  cases stepped : f a with
  | none =>
    simp only [stepped] at gives
    subst gives
    exact .inl ⟨.unfoldDone calls found runs, Stream'.Seq.corec_nil f a stepped⟩
  | some pair =>
    obtain ⟨b, next⟩ := pair
    simp only [stepped] at gives
    obtain ⟨element, after, rfl, represented, continues⟩ := gives
    exact .inr ⟨[element], _, [b], Stream'.Seq.corec f next, .unfold calls found runs, by simp,
      .cons represented .nil, by simp [Stream'.Seq.corec_cons stepped],
      after, next, continues, rfl, rfl⟩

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
    (reads : RepresentsStream host node? pulled input inputs xs) :
    RepresentsStream host node? pulled output (.mapAccum inputs initial step)
      (Stream'.mapAccum f s xs) := by
  obtain ⟨relation, holds, keeps⟩ := reads
  have pull : ∀ {inputs xs held s}, relation inputs xs → state held s →
      ∃ chunk after elements rest,
        Pulls host node? pulled (.accumulating inputs held step) (some (chunk, after)) ∧
          chunk ≠ [] ∧ List.Forall₂ output chunk elements ∧
          Stream'.mapAccum f s xs = elements ++ₛ rest ∧ ∃ inputs xs held s, relation inputs xs ∧
            state held s ∧ after = .accumulating inputs held step ∧
            rest = Stream'.mapAccum f s xs := by
    intro inputs xs held s holds represents
    obtain ⟨chunk, after, elements, rest, pulls, nonempty, related, rfl, next⟩ :=
      keeps inputs xs holds
    obtain ⟨outputs, last, given, ends, accumulated, length, outputsRelated, represented, equal⟩ :=
      accumulates steps related rest represents
    have outputsNonempty : outputs ≠ [] := by
      rw [← List.length_pos_iff, length]
      exact List.length_pos_iff.mpr nonempty
    exact ⟨outputs, _, given, _, .accumulating pulls accumulated outputsNonempty, outputsNonempty,
      outputsRelated, equal, after, rest, last, ends, next, represented, rfl, rfl⟩
  refine ⟨fun source ys ↦ ∃ inputs xs held s, relation inputs xs ∧ state held s ∧
    (source = .accumulating inputs held step ∨
      source = .mapAccum inputs initial step ∧ Calls host initial .undefined [] held) ∧
    ys = Stream'.mapAccum f s xs,
    ⟨inputs, xs, held, s, holds, represents, .inr ⟨rfl, starts⟩, rfl⟩, ?_⟩
  rintro _ _ ⟨inputs, xs, held, s, holds, represents, source, rfl⟩
  obtain ⟨chunk, after, elements, rest, pulls, nonempty, related, equal,
    next, ys, last, ends, continues, represented, rfl, rfl⟩ := pull holds represents
  refine ⟨chunk, _, elements, _, ?_, nonempty, related, equal,
    next, ys, last, ends, continues, represented, .inl rfl, rfl⟩
  obtain rfl | ⟨rfl, starts⟩ := source
  · exact pulls
  · exact .mapAccum starts pulls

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
    (reads : RepresentsStream host node? pulled input inputs xs) :
    RepresentsStream host node? pulled state (.scan inputs initial step)
      (Stream'.scanl f s xs) := by
  obtain ⟨relation, holds, keeps⟩ := reads
  refine ⟨fun source ys ↦ ∃ inputs xs held s, relation inputs xs ∧ state held s ∧
    ((source = .scanning inputs held step ∧ ys = (Stream'.scanl f s xs).tail) ∨
      (source = .scan inputs initial step ∧ Calls host initial .undefined [] held ∧
        ys = Stream'.scanl f s xs)),
    ⟨inputs, xs, held, s, holds, represents, .inr ⟨rfl, starts, rfl⟩⟩, ?_⟩
  rintro _ _ ⟨inputs, xs, held, s, holds, represents, ⟨rfl, rfl⟩ | ⟨rfl, starts, rfl⟩⟩
  · obtain ⟨chunk, after, elements, rest, pulls, nonempty, related, rfl, next⟩ :=
      keeps inputs xs holds
    obtain ⟨states, last, given, ends, scanned, length, statesRelated, represented, equal⟩ :=
      scans steps related rest represents
    have statesNonempty : states ≠ [] := by
      rw [← List.length_pos_iff, length]
      exact List.length_pos_iff.mpr nonempty
    exact ⟨states, _, given, _, .scanning pulls scanned, statesNonempty, statesRelated, equal,
      after, rest, last, ends, next, represented, .inl ⟨rfl, rfl⟩⟩
  · refine ⟨[held], _, [s], (Stream'.scanl f s xs).tail, .scan starts, by simp,
      .cons represents .nil, ?_, inputs, xs, held, s, holds, represents, .inl ⟨rfl, rfl⟩⟩
    rw [Stream'.scanl_eq]
    rfl

end Translator.Correctness.Target.JavaScript.Runtime.Stream
