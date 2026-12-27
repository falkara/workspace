/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Correctness.Target.JavaScript.Runtime.Effect

import Correctness.Target.JavaScript.Runtime.Effect.Data
import all Correctness.Target.JavaScript.Runtime.Effect
import all Translator.Target.JavaScript.Runtime.Effect
import all Translator.Target.JavaScript.Runtime
import all Translator.Target.JavaScript.Template

/-!
# Stream

The module proves, under the hypothesis of the runtime Effect, the assumptions of the maps of a
stream, of a sequence, and of a stream in a monad, of the unfolds, the accumulating map, and the
scan of a stream in a monad, and of the unfolds of a resumption and of a resumption in a monad.

## Implementation Notes

The step of a rule in a monad gives an effect that runs as the image of the computation of the
theory, so every proof gives the prefix of the stream in the monad its image by the specification of
the runtime and the source of the stream the prefix of the images.
-/

@[expose] public section

namespace Translator.Correctness.Target.JavaScript.Runtime.Effect

open Core hiding Value
open Translator.Target Translator.Target.JavaScript

variable {interpretation : Interpretation} {host : Host}
  {representation : Representation interpretation}

/-- The map of an effect that runs as a computation by a function that gives, at a value that
represents a value, a value that represents it in another way runs as the computation. -/
private theorem agrees_mapBy {node? : Value → Option Fiber.Node} {Environment Error α : Type}
    {error : Value → Error → Prop} {value result : Value → α → Prop} {self effect f : Value}
    {c : ReaderT Environment (Except Error) α}
    (found : node? effect = some (Fiber.map self f))
    (agrees : Fiber.Agrees host node? error value self c)
    (maps : ∀ held a, value held a →
      ∃ mapped, Calls host f .undefined [held] mapped ∧ result mapped a) :
    Fiber.Agrees host node? error result effect c := by
  simpa using Fiber.agrees_map (g := id) found agrees maps

/-- The rule of the map of a stream writes {lit}`Stream.map`, so its assumption holds under the
hypothesis. -/
theorem assumption_streamMap (hypothesis : Hypothesis host representation) :
    Assumption .effect host representation .streamMap := by
  intro domain codomain environment function stream f s expression
    ⟨first, firstEvaluates, firstRepresents⟩ ⟨second, secondEvaluates, _, secondRepresents⟩
    ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule, JavaScript.Runtime.effect,
    Translator.Target.JavaScript.Effect.rule, Realization.implemented.injEq] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  obtain ⟨source, sourceOf, reads⟩ :=
    (hypothesis.stream_iff (α := domain.Denotation interpretation.types) _ _ _).mp secondRepresents
  obtain ⟨identity, held, maps, found⟩ := hypothesis.streamMap sourceOf first
  exact ⟨.host identity held, .call (by simp) (by simp) .symbol
    (.cons secondEvaluates (.cons firstEvaluates .nil)) maps, ⟨identity, held, rfl⟩,
    (hypothesis.stream_iff (α := codomain.Denotation interpretation.types) _ _ _).mpr
      ⟨_, found, Stream.representsStream_map
        (fun taken a index represents ↦ firstRepresents .undefined taken a _ represents) reads 0⟩⟩

/-- The rule of the map of a sequence writes {lit}`Stream.map`, so its assumption holds under the
hypothesis. -/
theorem assumption_sequenceMap (hypothesis : Hypothesis host representation) :
    Assumption .effect host representation .sequenceMap := by
  intro domain codomain environment function stream f s expression
    ⟨first, firstEvaluates, firstRepresents⟩ ⟨second, secondEvaluates, _, secondRepresents⟩
    ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule, JavaScript.Runtime.effect,
    Translator.Target.JavaScript.Effect.rule, Realization.implemented.injEq] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  obtain ⟨source, sourceOf, reads⟩ :=
    (hypothesis.sequence_iff (α := domain.Denotation interpretation.types) _ _ _).mp
      secondRepresents
  obtain ⟨identity, held, maps, found⟩ := hypothesis.streamMap sourceOf first
  exact ⟨.host identity held, .call (by simp) (by simp) .symbol
    (.cons secondEvaluates (.cons firstEvaluates .nil)) maps, ⟨identity, held, rfl⟩,
    (hypothesis.sequence_iff (α := codomain.Denotation interpretation.types) _ _ _).mpr
      ⟨_, found, Stream.representsSequence_map
        (fun taken a index represents ↦ firstRepresents .undefined taken a _ represents) reads 0⟩⟩

/-- The rule of the map of a stream in a monad writes {lit}`Stream.map`, so its assumption holds
under the hypothesis. -/
theorem assumption_monadicStreamMap (hypothesis : Hypothesis host representation) :
    Assumption .effect host representation .monadicStreamMap := by
  intro domain codomain environment function stream f s expression
    ⟨first, firstEvaluates, firstRepresents⟩ ⟨second, secondEvaluates, secondRepresents⟩
    ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule, JavaScript.Runtime.effect,
    Translator.Target.JavaScript.Effect.rule, Realization.implemented.injEq] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  obtain ⟨source, sourceOf, reads⟩ :=
    (hypothesis.monadicStream_iff (α := domain.Denotation interpretation.types) _ _ _).mp
      secondRepresents
  obtain ⟨identity, held, maps, found⟩ := hypothesis.streamMap sourceOf first
  refine ⟨.host identity held, .call (by simp) (by simp) .symbol
    (.cons secondEvaluates (.cons firstEvaluates .nil)) maps,
    (hypothesis.monadicStream_iff (α := codomain.Denotation interpretation.types) _ _ _).mpr
      ⟨_, found, ?_⟩⟩
  have images := Stream.representsMonadic_map
    (output := Represents host representation codomain) (f := f)
    (fun taken a index represents ↦ firstRepresents .undefined taken a _ represents) reads
  exact images.congr fun count ↦ hypothesis.isMonadHom.map_map
    (α := List (domain.Denotation interpretation.types))
    (β := List (codomain.Denotation interpretation.types)) (List.map f) (s count)

/-- The rule of the unfold of a stream in a monad writes {lit}`Stream.unfold` at the step, so its
assumption holds under the hypothesis. -/
theorem assumption_monadicStreamUnfold (hypothesis : Hypothesis host representation) :
    Assumption .effect host representation .monadicStreamUnfold := by
  intro stateType output environment step state f s expression
    ⟨first, firstEvaluates, firstRepresents⟩ ⟨second, secondEvaluates, secondRepresents⟩
    ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule, JavaScript.Runtime.effect,
    Translator.Target.JavaScript.Effect.rule, Realization.implemented.injEq] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  obtain ⟨identity, held, unfolds, found⟩ := hypothesis.unfold second first
  refine ⟨.host identity held, .call (by simp) (by simp) .symbol
    (.cons secondEvaluates (.cons firstEvaluates .nil)) unfolds,
    (hypothesis.monadicStream_iff (α := output.Denotation interpretation.types) _ _ _).mpr
      ⟨_, found, ?_⟩⟩
  have images := Stream.representsMonadic_unfold (error := hypothesis.error)
    (observation := hypothesis.observation) (state := Represents host representation stateType)
    (item := Represents host representation output) (step := first)
    (f := fun s ↦ hypothesis.run (f s))
    (fun held a represents ↦ by
      obtain ⟨effect, calls, performs⟩ := firstRepresents .undefined held a [] represents
      exact Stream.performsAs_of_agrees calls ((hypothesis.monadic_iff
        (α := (SemanticType.product none output stateType).Denotation interpretation.types)
          _ _ (f a)).mp performs)) secondRepresents
  exact images.congr (hypothesis.run_unfold (σ := stateType.Denotation interpretation.types)
    (β := output.Denotation interpretation.types) f s)

/-- The rule of the unfold of a stream in a monad until the step gives none writes
{lit}`Stream.unfold` at the composite of the step with the map of effects by
{lit}`Option.getOrUndefined`, so its assumption holds under the hypothesis. -/
theorem assumption_monadicStreamUnfoldOption (hypothesis : Hypothesis host representation) :
    Assumption .effect host representation .monadicStreamUnfoldOption := by
  intro stateType output environment step state f s expression
    ⟨first, firstEvaluates, firstRepresents⟩ ⟨second, secondEvaluates, secondRepresents⟩
    ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule, JavaScript.Runtime.effect,
    Translator.Target.JavaScript.Effect.rule, Realization.implemented.injEq] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  obtain ⟨function, makes, maps⟩ :=
    hypothesis.mapBy (host.symbol (.effect "Option" "getOrUndefined"))
  obtain ⟨composite, composes, composed, _⟩ := hypothesis.flow first function
  obtain ⟨identity, held, unfolds, found⟩ := hypothesis.unfold second composite
  refine ⟨.host identity held, .call (by simp) (by simp) .symbol (.cons secondEvaluates (.cons
    (.call (by simp) (by simp) .symbol (.cons firstEvaluates (.cons
      (.call (by simp) (by simp) .symbol (.cons .symbol .nil) makes) .nil)) composes) .nil))
    unfolds, (hypothesis.monadicStream_iff (α := output.Denotation interpretation.types) _ _
      _).mpr ⟨_, found, ?_⟩⟩
  have images := Stream.representsMonadic_unfoldOption (error := hypothesis.error)
    (observation := hypothesis.observation) (state := Represents host representation stateType)
    (item := Represents host representation output) (step := composite)
    (f := fun s ↦ hypothesis.run (f s))
    (fun held a represents ↦ by
      obtain ⟨self, calls, performs⟩ := firstRepresents .undefined held a [] represents
      obtain ⟨effect, mapCalls, mapped⟩ := maps self
      refine Stream.performsAs_of_agrees (composed _ _ _ calls mapCalls) (agrees_mapBy mapped
        ((hypothesis.monadic_iff (α := (SemanticType.option (.product none output
          stateType)).Denotation interpretation.types) _ _ (f a)).mp performs) ?_)
      rintro option x ⟨inner, holds, related⟩
      refine ⟨_, hypothesis.getOrUndefined holds, ?_⟩
      cases related with
      | none => rfl
      | some pairs => exact pairs) secondRepresents
  exact images.congr (hypothesis.run_unfoldOption
    (σ := stateType.Denotation interpretation.types)
    (β := output.Denotation interpretation.types) f s)

/-- The rule of the accumulating map of a stream in a monad writes {lit}`Stream.mapAccumEffect` at
the function that gives the state and the composite of the step of both parameters with the map of
effects by the adapter that gives the next state before the list of the output, so its assumption
holds under the hypothesis. -/
theorem assumption_monadicStreamMapAccum (hypothesis : Hypothesis host representation) :
    Assumption .effect host representation .monadicStreamMapAccum := by
  intro stateType input output environment step state inputs f s xs expression
    ⟨first, firstEvaluates, firstRepresents⟩ ⟨second, secondEvaluates, secondRepresents⟩
    ⟨third, thirdEvaluates, _, thirdRepresents⟩ ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule, JavaScript.Runtime.effect,
    Translator.Target.JavaScript.Effect.rule, Realization.implemented.injEq] at ruled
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
  obtain ⟨function, makesMap, maps⟩ := hypothesis.mapBy
    (.closure environment [.mk (.array [.identifier "output", .identifier "next"]) none]
      (.expression (.asConst (.array [.identifier "next", .array [.identifier "output"]]))))
  obtain ⟨composite, composes, _, composed⟩ := hypothesis.flow
    (.closure environment [firstParameter, secondParameter] body) function
  obtain ⟨source, sourceOf, reads⟩ :=
    (hypothesis.stream_iff (α := input.Denotation interpretation.types) _ _ _).mp thirdRepresents
  obtain ⟨stream, streams, mapped⟩ := hypothesis.mapAccumEffect sourceOf initial composite
  refine ⟨stream, .call (by simp) (by simp) .symbol (.cons thirdEvaluates (.cons
    (.call (by simp) (by simp) .symbol (.cons secondEvaluates .nil) makes) (.cons
      (.call (by simp) (by simp) .symbol (.cons .arrow (.cons
        (.call (by simp) (by simp) .symbol (.cons .arrow .nil) makesMap) .nil)) composes) .nil)))
    streams, (hypothesis.monadicStream_iff (α := output.Denotation interpretation.types) _ _
      _).mpr ⟨_, mapped, ?_⟩⟩
  have images := Stream.representsMonadic_mapAccum (error := hypothesis.error)
    (state := Represents host representation stateType)
    (input := Represents host representation input)
    (output := Represents host representation output)
    (f := fun s a ↦ hypothesis.run (f s a))
    (fun held a taken b represents represented ↦ by
      obtain ⟨middle, middleCalls, middleRepresents⟩ :=
        firstRepresents .undefined held a [] represents
      obtain ⟨self, calls, performs⟩ := middleRepresents .undefined taken b [] represented
      obtain ⟨effect, mapCalls, mapped⟩ := maps self
      refine Stream.performsAs_of_agrees
        (composed _ _ _ _ (calls_uncurried middleCalls calls) mapCalls) (agrees_mapBy mapped
          ((hypothesis.monadic_iff (α := (SemanticType.product none output stateType).Denotation
            interpretation.types) _ _ (f a b)).mp performs) ?_)
      rintro pair x ⟨element, next, rfl, gives, continues⟩
      exact ⟨_, .closure rfl (.expression (.asConst (.array (.cons (.identifier rfl)
        (.cons (.array (.cons (.identifier rfl) .nil)) .nil))))), next, element, rfl, gives,
        continues⟩)
    starts secondRepresents reads
  exact images.congr (hypothesis.run_mapAccum (σ := stateType.Denotation interpretation.types)
    (α := input.Denotation interpretation.types)
    (β := output.Denotation interpretation.types) f s xs)

/-- The rule of the scan of a stream in a monad writes {lit}`Stream.scanEffect` at the function that
gives the state and the step of both parameters, so its assumption holds under the hypothesis. -/
theorem assumption_monadicStreamScan (hypothesis : Hypothesis host representation) :
    Assumption .effect host representation .monadicStreamScan := by
  intro stateType input environment step state inputs f s xs expression
    ⟨first, firstEvaluates, firstRepresents⟩ ⟨second, secondEvaluates, secondRepresents⟩
    ⟨third, thirdEvaluates, _, thirdRepresents⟩ ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule, JavaScript.Runtime.effect,
    Translator.Target.JavaScript.Effect.rule, Realization.implemented.injEq] at ruled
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
  obtain ⟨stream, streams, scanned⟩ := hypothesis.scanEffect sourceOf initial
    (.closure environment [firstParameter, secondParameter] body)
  refine ⟨stream, .call (by simp) (by simp) .symbol (.cons thirdEvaluates (.cons
    (.call (by simp) (by simp) .symbol (.cons secondEvaluates .nil) makes) (.cons .arrow .nil)))
    streams, (hypothesis.monadicStream_iff (α := stateType.Denotation interpretation.types) _ _
      _).mpr ⟨_, scanned, ?_⟩⟩
  have images := Stream.representsMonadic_scan (error := hypothesis.error)
    (state := Represents host representation stateType)
    (input := Represents host representation input) (f := fun s a ↦ hypothesis.run (f s a))
    (fun held a taken b represents represented ↦ by
      obtain ⟨middle, middleCalls, middleRepresents⟩ :=
        firstRepresents .undefined held a [] represents
      obtain ⟨effect, calls, performs⟩ := middleRepresents .undefined taken b [] represented
      exact Stream.performsAs_of_agrees (calls_uncurried middleCalls calls)
        ((hypothesis.monadic_iff (α := stateType.Denotation interpretation.types) _ _
          (f a b)).mp performs))
    starts secondRepresents reads
  exact images.congr (hypothesis.run_scan (σ := stateType.Denotation interpretation.types)
    (α := input.Denotation interpretation.types) f s xs)

/-- The channel of the takes of the pages of a step from a state is a channel whose source is that
of the resumption that the step unfolds by pages. -/
private theorem evaluates_resumptionOf (hypothesis : Hypothesis host representation)
    {environment : Environment} {state step : JavaScript.Expression} {held function : Value}
    (stateEvaluates : Evaluates host environment state held)
    (stepEvaluates : Evaluates host environment step function) :
    ∃ channel, Evaluates host environment (.call (.symbol (.effect "Channel" "flattenTake"))
        [.call (.symbol (.effect "Channel" "flattenArray"))
          [.call (.symbol (.effect "Stream" "toChannel"))
            [.call (.symbol (.effect "Stream" "paginate")) [state, step]]]]) channel ∧
      hypothesis.channel? channel = some (Channel.resumptionOf held function) := by
  obtain ⟨stream, paginates, streamOf⟩ := hypothesis.paginate held function
  obtain ⟨channel, makes, channelOf⟩ := hypothesis.toChannel streamOf
  obtain ⟨takes, flattens, takesOf⟩ := hypothesis.flattenArray channelOf
  obtain ⟨result, ends, resultOf⟩ := hypothesis.flattenTake takesOf
  exact ⟨result, .call (by simp) (by simp) .symbol (.cons (.call (by simp) (by simp) .symbol
    (.cons (.call (by simp) (by simp) .symbol (.cons (.call (by simp) (by simp) .symbol
      (.cons stateEvaluates (.cons stepEvaluates .nil)) paginates) .nil) makes) .nil) flattens)
    .nil) ends, resultOf⟩

/-- The rule of the unfold of a resumption writes the channel of the takes of the pages of the
composite of the step with its adapter and {lit}`Effect.succeed`, so its assumption holds under the
hypothesis. -/
theorem assumption_resumptionUnfold (hypothesis : Hypothesis host representation) :
    Assumption .effect host representation .resumptionUnfold := by
  intro stateType output result environment step state f s expression
    ⟨first, firstEvaluates, firstRepresents⟩ ⟨second, secondEvaluates, secondRepresents⟩
    ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule, JavaScript.Runtime.effect,
    Translator.Target.JavaScript.Effect.rule, Realization.implemented.injEq] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  obtain ⟨composite, composes, composed⟩ := hypothesis.flow₃ first _
    (host.symbol (.effect "Effect" "succeed"))
  obtain ⟨channel, evaluates, found⟩ := evaluates_resumptionOf hypothesis secondEvaluates
    (.call (by simp) (by simp) .symbol
      (.cons firstEvaluates (.cons .arrow (.cons .symbol .nil))) composes)
  refine ⟨channel, evaluates, (hypothesis.resumption_iff
    (α := output.Denotation interpretation.types) (β := result.Denotation interpretation.types)
      _ _ _ _).mpr ⟨_, found, ?_⟩⟩
  exact Channel.representsResumption_unfold (state := Represents host representation stateType)
    (f := f) (fun held a represents ↦ by
      obtain ⟨value, calls, represented⟩ := firstRepresents .undefined held a [] represents
      obtain ⟨page, adapts, pages⟩ := calls_pageOf hypothesis represented
      obtain ⟨effect, succeeds, nodeOf⟩ := hypothesis.succeed page
      exact ⟨page, ⟨effect, _, composed _ _ _ _ calls adapts succeeds, nodeOf, .success⟩, pages⟩)
    secondRepresents

/-- The rule of the unfold of a resumption in a monad writes the channel of the takes of the pages
of the composite of the step with the map of effects by its adapter, so its assumption holds under
the hypothesis. -/
theorem assumption_monadicResumptionUnfold (hypothesis : Hypothesis host representation) :
    Assumption .effect host representation .monadicResumptionUnfold := by
  intro stateType output result environment step state f s expression
    ⟨first, firstEvaluates, firstRepresents⟩ ⟨second, secondEvaluates, secondRepresents⟩
    ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule, JavaScript.Runtime.effect,
    Translator.Target.JavaScript.Effect.rule, Realization.implemented.injEq] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  obtain ⟨function, makes, maps⟩ := hypothesis.mapBy _
  obtain ⟨composite, composes, composed, _⟩ := hypothesis.flow first function
  obtain ⟨channel, evaluates, found⟩ := evaluates_resumptionOf hypothesis secondEvaluates
    (.call (by simp) (by simp) .symbol (.cons firstEvaluates (.cons
      (.call (by simp) (by simp) .symbol (.cons .arrow .nil) makes) .nil)) composes)
  refine ⟨channel, evaluates, (hypothesis.monadicResumption_iff
    (α := output.Denotation interpretation.types) (β := result.Denotation interpretation.types)
      _ _ _ _).mpr ⟨_, found, ?_⟩⟩
  have images := Channel.representsMonadicResumption_unfold (error := hypothesis.error)
    (observation := hypothesis.observation) (state := Represents host representation stateType)
    (item := Represents host representation output)
    (result := Represents host representation result) (step := composite)
    (f := fun s ↦ hypothesis.run (f s))
    (fun held a represents ↦ by
      obtain ⟨self, calls, performs⟩ := firstRepresents .undefined held a [] represents
      obtain ⟨effect, mapCalls, mapped⟩ := maps self
      exact Stream.performsAs_of_agrees (composed _ _ _ calls mapCalls) (agrees_mapBy mapped
        ((hypothesis.monadic_iff (α := (SemanticType.sum result (.product none output
          stateType)).Denotation interpretation.types) _ _ (f a)).mp performs)
        fun value x represented ↦ calls_pageOf hypothesis represented)) secondRepresents
  exact images.congr (hypothesis.run_unfoldResumption
    (σ := stateType.Denotation interpretation.types)
    (α := output.Denotation interpretation.types)
    (β := result.Denotation interpretation.types) f s)

end Translator.Correctness.Target.JavaScript.Runtime.Effect
