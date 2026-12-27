/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Correctness.Target.JavaScript.Runtime.Effect

import all Translator.Target.JavaScript.Runtime.Effect
import all Translator.Target.JavaScript.Runtime
import all Translator.Target.JavaScript.Template

/-!
# Data

The module proves, under the hypothesis of the runtime Effect, the assumptions of the maps of an
option and of a sum and of the option of the right summand of a sum, and that the adapter of a step
of a resumption gives the page of the step.

## Implementation Notes

The hypothesis states what {lit}`Option.map`, {lit}`Result.map`, {lit}`Result.getSuccess`, and
{lit}`Result.match` give at the value that an option or a result holds, as the functions are the
cases of Effect on the two forms of the data, which no model takes apart further.
-/

@[expose] public section

namespace Translator.Correctness.Target.JavaScript.Runtime.Effect

open Core hiding Value
open Translator.Target Translator.Target.JavaScript

variable {interpretation : Interpretation} {host : Host}
  {representation : Representation interpretation}

/-- The rule of the map of an option writes {lit}`Option.map`, so its assumption holds under the
hypothesis. -/
theorem assumption_optionMap (hypothesis : Hypothesis host representation) :
    Assumption .effect host representation .optionMap := by
  intro domain codomain environment function option f o expression
    ⟨first, firstEvaluates, firstRepresents⟩ ⟨second, secondEvaluates, inner, holds, related⟩
    ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule, JavaScript.Runtime.effect,
    Translator.Target.JavaScript.Effect.rule, Realization.implemented.injEq] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  cases related with
  | none =>
    obtain ⟨result, calls, held⟩ := hypothesis.optionMap (f := first) holds .none
    exact ⟨result, .call (by simp) (by simp) .symbol
      (.cons secondEvaluates (.cons firstEvaluates .nil)) calls, none, held, .none⟩
  | some represented =>
    obtain ⟨given, gives, givenRepresents⟩ := firstRepresents .undefined _ _ [] represented
    obtain ⟨result, calls, held⟩ := hypothesis.optionMap (f := first) holds (.some gives)
    exact ⟨result, .call (by simp) (by simp) .symbol
      (.cons secondEvaluates (.cons firstEvaluates .nil)) calls, some given, held,
      .some givenRepresents⟩

/-- The rule of the map of a sum writes {lit}`Result.map`, so its assumption holds under the
hypothesis. -/
theorem assumption_sumMap (hypothesis : Hypothesis host representation) :
    Assumption .effect host representation .sumMap := by
  intro left domain codomain environment function sum f s expression
    ⟨first, firstEvaluates, firstRepresents⟩ ⟨second, secondEvaluates, inner, holds, related⟩
    ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule, JavaScript.Runtime.effect,
    Translator.Target.JavaScript.Effect.rule, Realization.implemented.injEq] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  cases related with
  | inl represented =>
    obtain ⟨result, calls, held⟩ := hypothesis.resultMap (f := first) holds (.inl rfl)
    exact ⟨result, .call (by simp) (by simp) .symbol
      (.cons secondEvaluates (.cons firstEvaluates .nil)) calls, _, held, .inl represented⟩
  | inr represented =>
    obtain ⟨given, gives, givenRepresents⟩ := firstRepresents .undefined _ _ [] represented
    obtain ⟨result, calls, held⟩ := hypothesis.resultMap (f := first) holds (.inr gives)
    exact ⟨result, .call (by simp) (by simp) .symbol
      (.cons secondEvaluates (.cons firstEvaluates .nil)) calls, _, held, .inr givenRepresents⟩

/-- The rule of the option of the right summand of a sum writes {lit}`Result.getSuccess`, so its
assumption holds under the hypothesis. -/
theorem assumption_sumGetRight (hypothesis : Hypothesis host representation) :
    Assumption .effect host representation .sumGetRight := by
  intro left right environment sum s expression ⟨value, evaluated, inner, holds, related⟩
    ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule, JavaScript.Runtime.effect,
    Translator.Target.JavaScript.Effect.rule, Realization.implemented.injEq] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  obtain ⟨option, calls, held⟩ := hypothesis.getSuccess holds
  refine ⟨option, .call (by simp) (by simp) .symbol (.cons evaluated .nil) calls, _, held, ?_⟩
  cases related with
  | inl _ => exact .none
  | inr represented => exact .some represented

/-- The adapter of a step of a resumption gives, at a value that represents what the step gives, the
page of the step. -/
theorem calls_pageOf (hypothesis : Hypothesis host representation) {environment : Environment}
    {state output result : SemanticType} {value : Value}
    {x : (SemanticType.sum result (.product none output state)).Denotation interpretation.types}
    (represents : Represents host representation (.sum result (.product none output state)) value
      x) : ∃ page, Calls host (.closure environment [.mk (.identifier "step") none]
        (.expression (.asConst (.array
          [.array [.call (.symbol (.effect "Result" "match"))
              [.identifier "step",
                .object [.mk none "onFailure" (.symbol (.effect "Exit" "succeed")),
                  .mk none "onSuccess" (.arrow [] [.mk (.identifier "pair") none] .inline none
                    (.expression (.call (.symbol (.effect "Array" "of"))
                      [.element (.identifier "pair") (.literal (.number 0))])))]]],
            .call (.symbol (.effect "Option" "map"))
              [.call (.symbol (.effect "Result" "getSuccess")) [.identifier "step"],
                .arrow [] [.mk (.identifier "pair") none] .inline none
                  (.expression (.element (.identifier "pair") (.literal (.number 1))))]]))))
        .undefined [value] page ∧
      Channel.Page hypothesis.observation (Represents host representation state)
        (Represents host representation output) (Represents host representation result) page x := by
  obtain ⟨inner, holds, related⟩ := represents
  obtain ⟨option, getsSuccess, optionHolds⟩ := hypothesis.getSuccess holds
  -- The adapter evaluates to the array of what the match and the map of the option give.
  suffices given : ∃ take next,
      Calls host (host.symbol (.effect "Result" "match")) .undefined
        [value, .object [("onSuccess", .closure (("step", value) :: environment)
            [.mk (.identifier "pair") none] (.expression (.call (.symbol (.effect "Array" "of"))
              [.element (.identifier "pair") (.literal (.number 0))]))),
          ("onFailure", host.symbol (.effect "Exit" "succeed"))]] take ∧
      Calls host (host.symbol (.effect "Option" "map")) .undefined
        [option, .closure (("step", value) :: environment) [.mk (.identifier "pair") none]
          (.expression (.element (.identifier "pair") (.literal (.number 1))))] next ∧
      Channel.Page hypothesis.observation (Represents host representation state)
        (Represents host representation output) (Represents host representation result)
        (.array [.array [take], next]) x by
    obtain ⟨take, next, chooses, maps, page⟩ := given
    exact ⟨_, .closure rfl (.expression (.asConst (.array (.cons (.array (.cons
      (.call (by simp) (by simp) .symbol (.cons (.identifier rfl)
        (.cons (.object (.cons .symbol (.cons .arrow .nil))) .nil)) chooses) .nil))
      (.cons (.call (by simp) (by simp) .symbol (.cons
        (.call (by simp) (by simp) .symbol (.cons (.identifier rfl) .nil) getsSuccess)
        (.cons .arrow .nil)) maps) .nil))))), page⟩
  cases related with
  | @inl held b represented =>
    obtain ⟨take, exits, isExit⟩ := hypothesis.exitSucceed held
    obtain ⟨next, maps, none⟩ := hypothesis.optionMap (mapped := none) optionHolds .none
    exact ⟨take, next, hypothesis.matchFailure holds exits, maps, take, next, held, rfl, isExit,
      none, represented⟩
  | @inr pair b represented =>
    obtain ⟨element, after, rfl, outputRepresents, stateRepresents⟩ := represented
    have second : Calls host (.closure (("step", value) :: environment)
        [.mk (.identifier "pair") none]
        (.expression (.element (.identifier "pair") (.literal (.number 1))))) .undefined
        [.array [element, after]] after :=
      .closure rfl (.expression (.element (values := [element, after]) (position := 1)
        (.identifier rfl) .literal))
    obtain ⟨next, maps, some⟩ :=
      hypothesis.optionMap (mapped := some after) optionHolds (.some second)
    exact ⟨.array [element], next, hypothesis.matchSuccess holds (.closure rfl (.expression
      (.call (by simp) (by simp) .symbol (.cons (.element (values := [element, after])
        (position := 0) (.identifier rfl) .literal) .nil) (hypothesis.arrayOf _)))), maps,
      element, next, after, rfl, some, outputRepresents, stateRepresents⟩

end Translator.Correctness.Target.JavaScript.Runtime.Effect
