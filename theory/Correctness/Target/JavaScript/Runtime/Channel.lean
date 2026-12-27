/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Correctness.Target.JavaScript.Runtime.MonadicStream

/-!
# Channel

The module defines the model of the channels of Effect by which a resumption is written: the source
of a channel, which the channel of a stream, the flattening of arrays, and the flattening of takes
build, the pull of a source, which gives an element with the source after it, the value that the
channel ends with, or an error, and what a source represents: a resumption, or a resumption in the
monad that reads an environment and may fail. The module proves that the source of the pages of a
step represents what {name}`Falkara.Simulation.Resumption.corec` and
{name}`Falkara.Simulation.MonadicResumption.unfold` give.

## Implementation Notes

The model mirrors {lit}`Stream.toChannel`, {lit}`Channel.flattenArray`, and
{lit}`Channel.flattenTake` of Effect 4.2.1. The channel of a stream gives the chunks of the stream
as arrays, the flattening of arrays gives the elements of an array one by one, so its source holds
those that it did not give yet, and the flattening of takes reads a {lit}`Take`, which is a chunk
or an exit: a chunk is an element, an exit that succeeds ends the channel with its value, and an
exit that fails fails it.

A source represents a resumption as a source of a stream represents a stream, by a relation that
every pull keeps, and a resumption in a monad at every count by a run, as a source of a stream
represents a stream in a monad.
-/

@[expose] public section

namespace Translator.Correctness.Target.JavaScript.Runtime.Channel

open Falkara.Simulation Translator.Target Translator.Target.JavaScript
open Runtime.Stream (Observation Performs PerformsAs)

/-- The source of a channel, what a run of the channel pulls from. -/
inductive Source where
  /-- The source of the channel of a stream. -/
  | stream (inputs : Stream.Source)
  /-- The source of the elements of the arrays of a channel, with those of an array that it did not
  give yet. -/
  | flattenArray (pending : List Value) (inputs : Source)
  /-- The source of the chunks and of the end of the takes of a channel. -/
  | flattenTake (inputs : Source)

/-- What a pull of a channel gives. -/
inductive Pulled where
  /-- An element with the source after it. -/
  | element (value : Value) (after : Source)
  /-- The value that the channel ends with. -/
  | done (value : Value)
  /-- The error that the channel fails with. -/
  | fail (error : Value)

variable (host : Host) (observation : Observation)

/-- What a pull of a source gives. -/
inductive Pulls : Source → Pulled → Prop
  /-- The channel of a stream gives a chunk as an array. -/
  | stream {inputs after : Stream.Source} {chunk : List Value} :
    Stream.Pulls host observation inputs (.ok (some (chunk, after))) →
    Pulls (.stream inputs) (.element (.array chunk) (.stream after))
  /-- The channel of a stream that ends ends with {lit}`undefined`. -/
  | streamDone {inputs : Stream.Source} :
    Stream.Pulls host observation inputs (.ok none) → Pulls (.stream inputs) (.done .undefined)
  /-- The channel of a stream that fails fails with its error. -/
  | streamFail {inputs : Stream.Source} {error : Value} :
    Stream.Pulls host observation inputs (.error error) → Pulls (.stream inputs) (.fail error)
  /-- The elements of the arrays give the next element of an array. -/
  | flattenArray {element : Value} {pending : List Value} {inputs : Source} :
    Pulls (.flattenArray (element :: pending) inputs)
      (.element element (.flattenArray pending inputs))
  /-- The elements of the arrays pull the next array where none is left. -/
  | flattenArrayPull {inputs after : Source} {chunk : List Value} {result : Pulled} :
    Pulls inputs (.element (.array chunk) after) → Pulls (.flattenArray chunk after) result →
    Pulls (.flattenArray [] inputs) result
  /-- The elements of the arrays end as the channel of the arrays. -/
  | flattenArrayDone {inputs : Source} {value : Value} :
    Pulls inputs (.done value) → Pulls (.flattenArray [] inputs) (.done value)
  /-- The elements of the arrays fail as the channel of the arrays. -/
  | flattenArrayFail {inputs : Source} {error : Value} :
    Pulls inputs (.fail error) → Pulls (.flattenArray [] inputs) (.fail error)
  /-- The takes give a take that is a chunk. -/
  | flattenTake {inputs after : Source} {chunk : List Value} :
    Pulls inputs (.element (.array chunk) after) →
    Pulls (.flattenTake inputs) (.element (.array chunk) (.flattenTake after))
  /-- The takes end with the value of a take that is an exit that succeeds. -/
  | flattenTakeSuccess {inputs after : Source} {take value : Value} :
    Pulls inputs (.element take after) → observation.exit take (.ok value) →
    Pulls (.flattenTake inputs) (.done value)
  /-- The takes fail with the error of a take that is an exit that fails. -/
  | flattenTakeFailure {inputs after : Source} {take error : Value} :
    Pulls inputs (.element take after) → observation.exit take (.error error) →
    Pulls (.flattenTake inputs) (.fail error)
  /-- The takes fail as the channel of the takes. -/
  | flattenTakeFail {inputs : Source} {error : Value} :
    Pulls inputs (.fail error) → Pulls (.flattenTake inputs) (.fail error)

/-- Tells whether a resumption opens with outputs before another resumption. -/
inductive Opens {α β : Type} : Resumption α β → List α → Resumption α β → Prop
  /-- A resumption opens with no outputs before itself. -/
  | nil {x : Resumption α β} : Opens x [] x
  /-- A resumption opens with its first output and the outputs that the rest of it opens with. -/
  | cons {x next rest : Resumption α β} {a : α} {outputs : List α} :
    x.destruct = .inr (a, next) → Opens next outputs rest → Opens x (a :: outputs) rest

/-- Tells whether a source represents a resumption: a relation that holds of the two is kept by
some pull, which ends with a value that represents the result where the resumption is its result,
or gives a chunk that represents outputs that the resumption opens with, and a source that the
relation holds of with the rest. -/
def RepresentsResumption {α β : Type} (item : Value → α → Prop) (result : Value → β → Prop)
    (source : Source) (x : Resumption α β) : Prop :=
  ∃ relation : Source → Resumption α β → Prop, relation source x ∧
    ∀ source x, relation source x →
      (∃ value b, Pulls host observation source (.done value) ∧ x.destruct = .inl b ∧
        result value b) ∨
      ∃ chunk after outputs rest,
        Pulls host observation source (.element (.array chunk) after) ∧ chunk ≠ [] ∧
          List.Forall₂ item chunk outputs ∧ Opens x outputs rest ∧ relation after rest

/-- The outputs that a run reads of a source until it has a count of them, the chunks that it pulls
as they are, with the value that the source ends with or its error where it does before. -/
inductive Reads : Source → ℕ → List Value → Option (Except Value Value) → Prop
  /-- No outputs need no pull. -/
  | zero {source : Source} : Reads source 0 [] none
  /-- A source that ends gives its value. -/
  | done {source : Source} {count : ℕ} {value : Value} :
    Pulls host observation source (.done value) → Reads source (count + 1) [] (some (.ok value))
  /-- A source that fails gives its error. -/
  | fail {source : Source} {count : ℕ} {error : Value} :
    Pulls host observation source (.fail error) →
    Reads source (count + 1) [] (some (.error error))
  /-- A source that gives a chunk gives the chunk, and then what is missing from the source after
  it. -/
  | chunk {source after : Source} {count : ℕ} {chunk rest : List Value}
    {ending : Option (Except Value Value)} :
    Pulls host observation source (.element (.array chunk) after) →
    Reads after (count + 1 - chunk.length) rest ending →
    Reads source (count + 1) (chunk ++ rest) ending

/-- Tells whether what a run read of a source is the outcome of the prefix of a resumption in a
monad at a count: the first of the values that the outputs represent, with the result where the
source ended, or an error that the error represents. -/
def Collects {Error α β : Type} (error : Value → Error → Prop) (result : Value → β → Prop)
    (count : ℕ) (values : List α) :
    Option (Except Value Value) → Except Error (List α × Option β) → Prop
  | none, .ok given => given = (values.take count, none)
  | some (.ok held), .ok given => ∃ b, result held b ∧ given = (values.take count, some b)
  | some (.error held), .error e => error held e
  | _, _ => False

/-- Tells whether a source represents a resumption in the monad that reads an environment and may
fail: at every count and in every environment, some run reads outputs that represent values, and
ends as the prefix of the resumption. -/
def RepresentsMonadicResumption {Environment Error α β : Type} (error : Value → Error → Prop)
    (item : Value → α → Prop) (result : Value → β → Prop) (source : Source)
    (x : MonadicResumption (ReaderT Environment (Except Error)) α β) : Prop :=
  ∀ count r, ∃ elements ending values, Reads host observation source count elements ending ∧
    List.Forall₂ item elements values ∧ Collects error result count values ending (x count r)

/-- The source of the resumption that a step unfolds by pages from a state. -/
def resumptionOf (state step : Value) : Source :=
  .flattenTake (.flattenArray [] (.stream (.paginate (some state) step)))

/-- Tells whether a value is the page of a step of a resumption: the exit of the result and no next
state, or the chunk of the output and the next state. -/
def Page {σ α β : Type} (observation : Observation) (state : Value → σ → Prop)
    (item : Value → α → Prop) (result : Value → β → Prop) (value : Value) : β ⊕ (α × σ) → Prop
  | .inl b => ∃ take next held, value = .array [.array [take], next] ∧
    observation.exit take (.ok held) ∧ observation.option next none ∧ result held b
  | .inr (a, s) => ∃ element next after, value = .array [.array [.array [element]], next] ∧
    observation.option next (some after) ∧ item element a ∧ state after s

variable {host observation}

/-- A source that represents a resumption in the monad represents every resumption of the same
prefixes. -/
theorem RepresentsMonadicResumption.congr {Environment Error α β : Type}
    {error : Value → Error → Prop} {item : Value → α → Prop} {result : Value → β → Prop}
    {source : Source} {x y : MonadicResumption (ReaderT Environment (Except Error)) α β}
    (represents : RepresentsMonadicResumption host observation error item result source x)
    (equal : ∀ count, y count = x count) :
    RepresentsMonadicResumption host observation error item result source y :=
  (funext equal : y = x) ▸ represents

/-- The source of a resumption gives the output of a page and goes on from its next state. -/
private theorem pulls_next {state step element next after : Value}
    (performs : Performs host observation step [state]
      (.ok (.array [.array [.array [element]], next])))
    (holds : observation.option next (some after)) :
    Pulls host observation (resumptionOf state step)
      (.element (.array [element]) (resumptionOf after step)) :=
  .flattenTake (.flattenArrayPull (.stream (.paginate performs holds (by simp))) .flattenArray)

/-- The source of a resumption ends with the value of the exit of a page. -/
private theorem pulls_done {state step take next value : Value}
    (performs : Performs host observation step [state] (.ok (.array [.array [take], next])))
    (holds : observation.option next none) (exits : observation.exit take (.ok value)) :
    Pulls host observation (resumptionOf state step) (.done value) :=
  .flattenTakeSuccess
    (.flattenArrayPull (.stream (.paginate performs holds (by simp))) .flattenArray) exits

/-- The source of a resumption fails where the effect of its step fails. -/
private theorem pulls_fail {state step error : Value}
    (performs : Performs host observation step [state] (.error error)) :
    Pulls host observation (resumptionOf state step) (.fail error) :=
  .flattenTakeFail (.flattenArrayFail (.streamFail (.paginateFail performs)))

/-- The prefix of a resumption that opens with outputs before another is the outputs before the
prefix of the other. -/
private theorem Opens.take {α β : Type} {x rest : Resumption α β} {outputs : List α}
    (opens : Opens x outputs rest) (count : ℕ) :
    x.take count = (outputs.take count ++ (rest.take (count - outputs.length)).1,
      (rest.take (count - outputs.length)).2) := by
  induction opens generalizing count with
  | nil => simp
  | cons destructed _ inductionHypothesis =>
    cases count with
    | zero => simp [Resumption.take]
    | succ count => simp [Resumption.take, destructed, inductionHypothesis]

/-- The outputs and the end that a run reads of a source that represents a resumption represent the
prefix of the resumption. -/
theorem RepresentsResumption.reads {α β : Type} {item : Value → α → Prop}
    {result : Value → β → Prop} {source : Source} {x : Resumption α β}
    (represents : RepresentsResumption host observation item result source x) (count : ℕ) :
    ∃ elements ending, Reads host observation source count elements (ending.map .ok) ∧
      List.Forall₂ item (elements.take count) (x.take count).1 ∧
        Option.Rel result ending (x.take count).2 := by
  obtain ⟨relation, holds, keeps⟩ := represents
  induction count using Nat.strong_induction_on generalizing source x with
  | _ count inductionHypothesis =>
    cases count with
    | zero => exact ⟨[], none, .zero, .nil, .none⟩
    | succ count =>
      obtain ⟨value, b, pulls, destructed, represented⟩ |
        ⟨chunk, after, outputs, rest, pulls, nonempty, related, opens, next⟩ := keeps source x holds
      · refine ⟨[], some value, .done pulls, ?_⟩
        simp only [Resumption.take, destructed]
        exact ⟨.nil, .some represented⟩
      · have positive := List.length_pos_iff.mpr nonempty
        obtain ⟨others, ending, reads, represented, ended⟩ :=
          inductionHypothesis (count + 1 - chunk.length) (by omega) next
        refine ⟨_, ending, .chunk pulls reads, ?_⟩
        rw [opens.take, ← related.length_eq, List.take_append]
        exact ⟨List.rel_append (List.forall₂_take _ related) represented, ended⟩

/-- The source of the pages of a step that gives the pages of a function represents the resumption
that the function unfolds. -/
theorem representsResumption_unfold {σ α β : Type} {state : Value → σ → Prop}
    {item : Value → α → Prop} {result : Value → β → Prop} {step : Value} {f : σ → β ⊕ (α × σ)}
    (steps : ∀ held s, state held s → ∃ value,
      Performs host observation step [held] (.ok value) ∧
        Page observation state item result value (f s))
    {held : Value} {s : σ} (represents : state held s) :
    RepresentsResumption host observation item result (resumptionOf held step)
      (Resumption.corec f s) := by
  refine ⟨fun source x ↦ ∃ held s, state held s ∧ source = resumptionOf held step ∧
    x = Resumption.corec f s, ⟨held, s, represents, rfl, rfl⟩, ?_⟩
  rintro _ _ ⟨held, s, represents, rfl, rfl⟩
  obtain ⟨value, performs, page⟩ := steps held s represents
  have destructed := Resumption.destruct_corec f s
  cases stepped : f s with
  | inl b =>
    rw [stepped] at page destructed
    obtain ⟨take, next, held, rfl, exits, holds, represented⟩ := page
    exact .inl ⟨held, b, pulls_done performs holds exits, destructed, represented⟩
  | inr pair =>
    obtain ⟨a, next⟩ := pair
    rw [stepped] at page destructed
    obtain ⟨element, option, after, rfl, holds, represented, continues⟩ := page
    exact .inr ⟨[element], _, [a], _, pulls_next performs holds, by simp, .cons represented .nil,
      .cons destructed .nil, after, next, continues, rfl, rfl⟩

/-- The source of the pages of a step that performs the pages of a function represents the
resumption in the monad that the function unfolds. -/
theorem representsMonadicResumption_unfold {Environment Error σ α β : Type}
    {error : Value → Error → Prop} {state : Value → σ → Prop} {item : Value → α → Prop}
    {result : Value → β → Prop} {step : Value}
    {f : σ → ReaderT Environment (Except Error) (β ⊕ (α × σ))}
    (steps : ∀ held s, state held s → PerformsAs host observation error
      (Page observation state item result) step [held] (f s))
    {held : Value} {s : σ} (represents : state held s) :
    RepresentsMonadicResumption host observation error item result (resumptionOf held step)
      (MonadicResumption.unfold f s) := by
  intro count r
  induction count generalizing held s with
  | zero => exact ⟨[], none, [], .zero, .nil, rfl⟩
  | succ count inductionHypothesis =>
    obtain ⟨outcome, performs, gives⟩ := steps held s represents r
    have unfolded : MonadicResumption.unfold f s (count + 1) r =
        (f s r).bind fun
          | .inl result => .ok ([], some result)
          | .inr next => (MonadicResumption.unfold f next.2 count r).map
              fun rest ↦ (next.1 :: rest.1, rest.2) := by
      change Except.bind (f s r) _ = _
      cases f s r with
      | error _ => rfl
      | ok given => cases given <;> rfl
    rw [unfolded]
    generalize f s r = stepped at gives
    cases outcome <;> cases stepped <;> simp only [Fiber.Outcome] at gives
    case error.error => exact ⟨[], _, [], .fail (pulls_fail performs), .nil, gives⟩
    case ok.ok value given =>
      cases given with
      | inl b =>
        obtain ⟨take, next, held, rfl, exits, holds, represented⟩ := gives
        exact ⟨[], _, [], .done (pulls_done performs holds exits), .nil, b, represented, rfl⟩
      | inr pair =>
        obtain ⟨a, next⟩ := pair
        obtain ⟨element, option, after, rfl, holds, represented, continues⟩ := gives
        obtain ⟨elements, ending, values, reads, related, collects⟩ :=
          inductionHypothesis continues
        refine ⟨element :: elements, ending, a :: values,
          .chunk (chunk := [element]) (pulls_next performs holds) (by simpa using reads),
          .cons represented related, ?_⟩
        change Collects error result (count + 1) (a :: values) ending
          (Except.map _ (MonadicResumption.unfold f next count r))
        generalize MonadicResumption.unfold f next count r = rest at collects
        rcases ending with _ | _ | _ <;> cases rest <;> simp only [Collects] at collects
        · subst collects
          rfl
        · exact collects
        · obtain ⟨b, ended, rfl⟩ := collects
          exact ⟨b, ended, rfl⟩

end Translator.Correctness.Target.JavaScript.Runtime.Channel
