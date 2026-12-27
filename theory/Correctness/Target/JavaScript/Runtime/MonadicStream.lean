/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Correctness.Target.JavaScript.Runtime.Stream
-- The streams in a monad, as the layer of the correctness reads the theory by the semantics alone.
public import Translator.Core.Semantics.Primitive -- shake: keep

/-!
# Monadic Stream

The module defines when a source of the model of the streams of Effect represents a stream in the
monad that reads an environment and may fail: at every count, a run reads elements that represent
values, and either has the first of them that the prefix of the stream gives or fails with the error
that the prefix fails with. The module proves that the sources of the unfolds, of the accumulating
map, and of the scan whose steps are effects, and of the map represent what
{name}`Falkara.Simulation.MonadicStream.unfold`,
{name}`Falkara.Simulation.MonadicStream.unfoldOption`,
{name}`Falkara.Simulation.MonadicStream.mapAccum`, {name}`Falkara.Simulation.MonadicStream.scan`,
and {name}`Falkara.Simulation.MonadicStream.map` give.

## Implementation Notes

A stream in a monad is the family of the computations of its prefixes, so a source represents it at
every count by a run rather than by a relation that every pull keeps. The run speaks of every
element that it reads, those past the count and those before an error as well, as a map calls its
function upon all of them.
-/

@[expose] public section

namespace Translator.Correctness.Target.JavaScript.Runtime.Stream

open Falkara.Simulation Translator.Target Translator.Target.JavaScript

/-- Tells whether what a run read of a source is the outcome of the prefix of a stream in a monad at
a count: the first of the values that the elements represent, or an error that the error
represents. -/
def Collects {Error α : Type} (error : Value → Error → Prop) (count : ℕ) (values : List α) :
    Option Value → Except Error (List α) → Prop
  | none, .ok given => given = values.take count
  | some held, .error e => error held e
  | _, _ => False

/-- Tells whether a source represents a stream in the monad that reads an environment and may fail:
at every count and in every environment, some run reads elements that represent values, and ends as
the prefix of the stream. -/
def RepresentsMonadic {Environment Error α : Type} (host : Host) (observation : Observation)
    (error : Value → Error → Prop) (item : Value → α → Prop) (source : Source)
    (stream : MonadicStream (ReaderT Environment (Except Error)) α) : Prop :=
  ∀ count r, ∃ elements ending values, Reads host observation source count elements ending ∧
    List.Forall₂ item elements values ∧ Collects error count values ending (stream count r)

variable {host : Host} {observation : Observation} {Environment Error : Type}
  {error : Value → Error → Prop}

/-- A source that represents a stream in the monad represents every stream of the same prefixes. -/
theorem RepresentsMonadic.congr {α : Type} {item : Value → α → Prop} {source : Source}
    {x y : MonadicStream (ReaderT Environment (Except Error)) α}
    (represents : RepresentsMonadic host observation error item source x)
    (equal : ∀ count, y count = x count) :
    RepresentsMonadic host observation error item source y :=
  (funext equal : y = x) ▸ represents

/-- Tells whether a function of JavaScript gives at arguments an effect that runs, in an
environment, as a computation. -/
def PerformsAs {α : Type} (host : Host) (observation : Observation)
    (error : Value → Error → Prop) (value : Value → α → Prop) (function : Value)
    (arguments : List Value) (c : ReaderT Environment (Except Error) α) : Prop :=
  ∀ r, ∃ outcome, Performs host observation function arguments outcome ∧
    Fiber.Outcome error value outcome (c r)

/-- A function that gives an effect that runs as a computation performs the computation. -/
theorem performsAs_of_agrees {α : Type} {value : Value → α → Prop} {function effect : Value}
    {arguments : List Value} {c : ReaderT Environment (Except Error) α}
    (calls : Calls host function .undefined arguments effect)
    (agrees : Fiber.Agrees host observation.node? error value effect c) :
    PerformsAs host observation error value function arguments c := by
  obtain ⟨node, found, runs⟩ := agrees
  intro r
  obtain ⟨outcome, run, represents⟩ := runs r
  exact ⟨outcome, ⟨effect, node, calls, found, run⟩, represents⟩

/-- A chunk of one element before what a run reads is read before it. -/
private theorem reads_cons {source after : Source} {count : ℕ} {element : Value}
    {rest : List Value} {ending : Option Value}
    (pulls : Pulls host observation source (.ok (some ([element], after))))
    (reads : Reads host observation after count rest ending) :
    Reads host observation source (count + 1) (element :: rest) ending :=
  .chunk pulls (by simpa using reads)

/-- What a run collects after a value is what it collects with the value before. -/
private theorem collects_cons {α : Type} {count : ℕ} {a : α} {values : List α}
    {ending : Option Value} {outcome : Except Error (List α)}
    (collects : Collects error count values ending outcome) :
    Collects error (count + 1) (a :: values) ending (outcome.map (a :: ·)) := by
  cases ending <;> cases outcome <;> simp_all [Collects, Except.map]

/-- The source of an unfold whose step performs what a function gives represents the stream that the
function unfolds. -/
theorem representsMonadic_unfold {σ β : Type} {state : Value → σ → Prop}
    {item : Value → β → Prop} {step : Value}
    {f : σ → ReaderT Environment (Except Error) (β × σ)}
    (steps : ∀ held s, state held s → PerformsAs host observation error
      (fun value pair ↦ ∃ element after, value = .array [element, after] ∧
        item element pair.1 ∧ state after pair.2) step [held] (f s))
    {held : Value} {s : σ} (represents : state held s) :
    RepresentsMonadic host observation error item (.unfold held step)
      (MonadicStream.unfold f s) := by
  intro count r
  induction count generalizing held s with
  | zero => exact ⟨[], none, [], .zero, .nil, rfl⟩
  | succ count inductionHypothesis =>
    obtain ⟨outcome, performs, gives⟩ := steps held s represents r
    change ∃ elements ending values, _ ∧ _ ∧ Collects error (count + 1) values ending
      ((f s r).bind fun result ↦
        (MonadicStream.unfold f result.2 count r).map (result.1 :: ·))
    generalize f s r = stepped at gives
    cases outcome <;> cases stepped <;> simp only [Fiber.Outcome] at gives
    case error.error => exact ⟨[], _, [], .fail (.unfoldFail performs), .nil, gives⟩
    case ok.ok value pair =>
      obtain ⟨element, after, rfl, represented, next⟩ := gives
      obtain ⟨elements, ending, values, reads, related, collects⟩ := inductionHypothesis next
      exact ⟨_, ending, _, reads_cons (.unfold performs) reads, .cons represented related,
        collects_cons collects⟩

/-- The source of an unfold whose step performs what a function gives, and gives {lit}`undefined`
where the function gives none, represents the stream that the function unfolds. -/
theorem representsMonadic_unfoldOption {σ β : Type} {state : Value → σ → Prop}
    {item : Value → β → Prop} {step : Value}
    {f : σ → ReaderT Environment (Except Error) (Option (β × σ))}
    (steps : ∀ held s, state held s → PerformsAs host observation error
      (fun value (given : Option (β × σ)) ↦ match given with
        | none => value = .undefined
        | some pair => ∃ element after, value = .array [element, after] ∧
          item element pair.1 ∧ state after pair.2) step [held] (f s))
    {held : Value} {s : σ} (represents : state held s) :
    RepresentsMonadic host observation error item (.unfold held step)
      (MonadicStream.unfoldOption f s) := by
  intro count r
  induction count generalizing held s with
  | zero => exact ⟨[], none, [], .zero, .nil, rfl⟩
  | succ count inductionHypothesis =>
    obtain ⟨outcome, performs, gives⟩ := steps held s represents r
    have unfolded : MonadicStream.unfoldOption f s (count + 1) r =
        (f s r).bind fun
          | none => .ok []
          | some result => (MonadicStream.unfoldOption f result.2 count r).map (result.1 :: ·) := by
      change Except.bind (f s r) _ = _
      cases f s r with
      | error _ => rfl
      | ok given => cases given <;> rfl
    rw [unfolded]
    generalize f s r = stepped at gives
    cases outcome <;> cases stepped <;> simp only [Fiber.Outcome] at gives
    case error.error => exact ⟨[], _, [], .fail (.unfoldFail performs), .nil, gives⟩
    case ok.ok value given =>
      cases given with
      | none =>
        subst gives
        exact ⟨[], none, [], .done (.unfoldDone performs), .nil, rfl⟩
      | some pair =>
        obtain ⟨element, after, rfl, represented, next⟩ := gives
        obtain ⟨elements, ending, values, reads, related, collects⟩ := inductionHypothesis next
        exact ⟨_, ending, _, reads_cons (.unfold performs) reads, .cons represented related,
          collects_cons collects⟩

/-- Tells whether the elements of a chunk that a source did not take yet, before the source that it
reads, represent a stream. -/
private def Buffers {α : Type} (host : Host) (observation : Observation)
    (input : Value → α → Prop) (pending : List Value) (inputs : Source) (xs : Stream' α) : Prop :=
  ∃ elements rest, List.Forall₂ input pending elements ∧ xs = elements ++ₛ rest ∧
    RepresentsStream host observation input inputs rest

/-- Elements before a source that represent a stream give the first of them, pulling a chunk where
none is left. -/
private theorem Buffers.take {α : Type} {input : Value → α → Prop} {pending : List Value}
    {inputs : Source} {xs : Stream' α}
    (buffers : Buffers host observation input pending inputs xs) :
    ∃ taken rest after, input taken xs.head ∧
      Buffers host observation input rest after xs.tail ∧
      ((pending = taken :: rest ∧ after = inputs) ∨
        (pending = [] ∧ Pulls host observation inputs (.ok (some (taken :: rest, after))))) := by
  obtain ⟨elements, rest, related, rfl, reads⟩ := buffers
  cases related with
  | cons represented related =>
    exact ⟨_, _, inputs, represented, ⟨_, rest, related, rfl, reads⟩, .inl ⟨rfl, rfl⟩⟩
  | nil =>
    obtain ⟨chunk, after, elements, rest, pulls, nonempty, related, rfl, next⟩ := reads.pull
    cases related with
    | nil => exact absurd rfl nonempty
    | cons represented related =>
      exact ⟨_, _, after, represented, ⟨_, rest, related, rfl, next⟩, .inr ⟨rfl, pulls⟩⟩

/-- The source of an accumulating map whose step performs what a function gives, with the next state
before the one output, represents the accumulating map of the stream that the source that it reads
represents. -/
theorem representsMonadic_mapAccum {σ α β : Type} {state : Value → σ → Prop}
    {input : Value → α → Prop} {output : Value → β → Prop} {initial step : Value}
    {f : σ → α → ReaderT Environment (Except Error) (β × σ)}
    (steps : ∀ held s taken a, state held s → input taken a → PerformsAs host observation error
      (fun value pair ↦ ∃ next given, value = .array [next, .array [given]] ∧
        output given pair.1 ∧ state next pair.2) step [held, taken] (f s a))
    {inputs : Source} {xs : Stream' α} {held : Value} {s : σ}
    (starts : Calls host initial .undefined [] held) (represents : state held s)
    (reads : RepresentsStream host observation input inputs xs) :
    RepresentsMonadic host observation error output (.mapAccumEffect inputs initial step)
      (MonadicStream.mapAccum f s xs) := by
  have runs : ∀ count r {pending inputs xs held s},
      Buffers host observation input pending inputs xs → state held s →
      ∃ elements ending values,
        Reads host observation (.accumulatingEffect pending inputs held step) count elements
          ending ∧ List.Forall₂ output elements values ∧
        Collects error count values ending (MonadicStream.mapAccum f s xs count r) := by
    intro count r
    induction count with
    | zero => exact fun _ _ ↦ ⟨[], none, [], .zero, .nil, rfl⟩
    | succ count inductionHypothesis =>
      intro pending inputs xs held s buffers represents
      obtain ⟨taken, rest, after, represented, buffers, source⟩ := buffers.take
      have lift : ∀ {result}, Pulls host observation
          (.accumulatingEffect (taken :: rest) after held step) result →
          Pulls host observation (.accumulatingEffect pending inputs held step) result := by
        intro result pulls
        obtain ⟨rfl, rfl⟩ | ⟨rfl, chunk⟩ := source
        · exact pulls
        · exact .accumulatingEffectPull chunk pulls
      obtain ⟨outcome, performs, gives⟩ := steps held s taken xs.head represents represented r
      have unfolded : MonadicStream.mapAccum f s xs (count + 1) r =
          (f s xs.head r).bind fun result ↦
            (MonadicStream.mapAccum f result.2 xs.tail count r).map (result.1 :: ·) := by
        change Except.bind (Except.map _ (f s xs.head r)) _ = _
        cases f s xs.head r <;> rfl
      rw [unfolded]
      generalize f s xs.head r = stepped at gives
      cases outcome <;> cases stepped <;> simp only [Fiber.Outcome] at gives
      case error.error =>
        exact ⟨[], _, [], .fail (lift (.accumulatingEffectFail performs)), .nil, gives⟩
      case ok.ok value pair =>
        obtain ⟨next, given, rfl, gave, continues⟩ := gives
        obtain ⟨elements, ending, values, reads, related, collects⟩ :=
          inductionHypothesis buffers continues
        exact ⟨_, ending, _, reads_cons (lift (.accumulatingEffect performs (by simp))) reads,
          .cons gave related, collects_cons collects⟩
  intro count r
  obtain ⟨elements, ending, values, run, related, collects⟩ :=
    runs count r ⟨[], xs, .nil, rfl, reads⟩ represents
  refine ⟨elements, ending, values, ?_, related, collects⟩
  cases run with
  | zero => exact .zero
  | done pulls => exact .done (.mapAccumEffect starts pulls)
  | fail pulls => exact .fail (.mapAccumEffect starts pulls)
  | chunk pulls rest => exact .chunk (.mapAccumEffect starts pulls) rest

/-- The source of a scan whose step performs what a function gives represents the scan of the stream
that the source that it reads represents. -/
theorem representsMonadic_scan {σ α : Type} {state : Value → σ → Prop}
    {input : Value → α → Prop} {initial step : Value}
    {f : σ → α → ReaderT Environment (Except Error) σ}
    (steps : ∀ held s taken a, state held s → input taken a →
      PerformsAs host observation error state step [held, taken] (f s a))
    {inputs : Source} {xs : Stream' α} {held : Value} {s : σ}
    (starts : Calls host initial .undefined [] held) (represents : state held s)
    (reads : RepresentsStream host observation input inputs xs) :
    RepresentsMonadic host observation error state (.scanEffect inputs initial step)
      (MonadicStream.scan f s xs) := by
  have runs : ∀ count r {pending inputs xs held s},
      Buffers host observation input pending inputs xs → state held s →
      ∃ elements ending values, Reads host observation
          (.scanningEffect pending inputs held step) count elements ending ∧
        List.Forall₂ state elements values ∧
        Collects error (count + 1) (s :: values) ending
          (MonadicStream.scan f s xs (count + 1) r) := by
    intro count r
    induction count with
    | zero => exact fun _ _ ↦ ⟨[], none, [], .zero, .nil, rfl⟩
    | succ count inductionHypothesis =>
      intro pending inputs xs held s buffers represents
      obtain ⟨taken, rest, after, represented, buffers, source⟩ := buffers.take
      have lift : ∀ {result}, Pulls host observation
          (.scanningEffect (taken :: rest) after held step) result →
          Pulls host observation (.scanningEffect pending inputs held step) result := by
        intro result pulls
        obtain ⟨rfl, rfl⟩ | ⟨rfl, chunk⟩ := source
        · exact pulls
        · exact .scanningEffectPull chunk pulls
      obtain ⟨outcome, performs, gives⟩ := steps held s taken xs.head represents represented r
      change ∃ elements ending values, _ ∧ _ ∧ Collects error (count + 1 + 1) (s :: values) ending
        ((f s xs.head r).bind fun next ↦
          (MonadicStream.scan f next xs.tail (count + 1) r).map (s :: ·))
      generalize f s xs.head r = stepped at gives
      cases outcome <;> cases stepped <;> simp only [Fiber.Outcome] at gives
      case error.error =>
        exact ⟨[], _, [], .fail (lift (.scanningEffectFail performs)), .nil, gives⟩
      case ok.ok value next =>
        obtain ⟨elements, ending, values, reads, related, collects⟩ :=
          inductionHypothesis buffers gives
        exact ⟨_, ending, _, reads_cons (lift (.scanningEffect performs)) reads,
          .cons gives related, collects_cons collects⟩
  intro count r
  cases count with
  | zero => exact ⟨[], none, [], .zero, .nil, rfl⟩
  | succ count =>
    obtain ⟨elements, ending, values, run, related, collects⟩ :=
      runs count r ⟨[], xs, .nil, rfl, reads⟩ represents
    exact ⟨_, ending, _, reads_cons (.scanEffect starts) run, .cons represents related, collects⟩

/-- A run of a map reads the values of its function at the elements that a run of the source that it
reads reads. -/
private theorem reads_map {α β : Type} {input : Value → α → Prop} {output : Value → β → Prop}
    {function : Value} {f : α → β}
    (gives : ∀ taken a index, input taken a → ∃ given,
      Calls host function .undefined [taken, .number index] given ∧ output given (f a))
    {source : Source} {count : ℕ} {elements : List Value} {ending : Option Value}
    (reads : Reads host observation source count elements ending) :
    ∀ {values : List α} (index : ℕ), List.Forall₂ input elements values →
      ∃ outputs, Reads host observation (.map source function index) count outputs ending ∧
        List.Forall₂ output outputs (values.map f) := by
  induction reads with
  | zero => rintro _ _ ⟨⟩; exact ⟨[], .zero, .nil⟩
  | done pulls => rintro _ _ ⟨⟩; exact ⟨[], .done (.mapDone pulls), .nil⟩
  | fail pulls => rintro _ _ ⟨⟩; exact ⟨[], .fail (.mapFail pulls), .nil⟩
  | @chunk source after count chunk rest ending pulls _ inductionHypothesis =>
    intro values index related
    obtain ⟨first, second, firstRelated, secondRelated, rfl⟩ :
        ∃ first second, List.Forall₂ input chunk first ∧ List.Forall₂ input rest second ∧
          values = first ++ second :=
      ⟨values.take chunk.length, values.drop chunk.length,
        by simpa using List.forall₂_take chunk.length related,
        by simpa using List.forall₂_drop chunk.length related, (List.take_append_drop _ _).symm⟩
    obtain ⟨outputs, mapped, outputsRelated⟩ := maps gives firstRelated index
    obtain ⟨others, reads, othersRelated⟩ :=
      inductionHypothesis (index + chunk.length) secondRelated
    have length : outputs.length = chunk.length := by
      rw [outputsRelated.length_eq, List.length_map, firstRelated.length_eq]
    refine ⟨outputs ++ others, .chunk (.map pulls mapped) (length ▸ reads), ?_⟩
    rw [List.map_append]
    exact List.rel_append outputsRelated othersRelated

/-- The source of a map whose function gives what a function of Lean gives represents the map of
the stream in the monad that the source that it reads represents. -/
theorem representsMonadic_map {α β : Type} {input : Value → α → Prop} {output : Value → β → Prop}
    {function : Value} {f : α → β}
    (gives : ∀ taken a index, input taken a → ∃ given,
      Calls host function .undefined [taken, .number index] given ∧ output given (f a))
    {inputs : Source} {stream : MonadicStream (ReaderT Environment (Except Error)) α}
    (represents : RepresentsMonadic host observation error input inputs stream) :
    RepresentsMonadic host observation error output (.map inputs function 0)
      (MonadicStream.map f stream) := by
  intro count r
  obtain ⟨elements, ending, values, reads, related, collects⟩ := represents count r
  obtain ⟨outputs, mapped, outputsRelated⟩ := reads_map gives reads 0 related
  refine ⟨outputs, ending, _, mapped, outputsRelated, ?_⟩
  change Collects error count _ ending (Except.map (List.map f) (stream count r))
  generalize stream count r = outcome at collects
  cases ending <;> cases outcome <;> simp_all [Collects, Except.map, List.map_take]

end Translator.Correctness.Target.JavaScript.Runtime.Stream
