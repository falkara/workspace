/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Runtime.Realization

/-!
# Operator

The module defines the rule by which the operators and the literals of JavaScript implement a
primitive of the translator, which every runtime takes, as they need no library: the two booleans
and their connectives, the order of the natural numbers, the equality and the inequality of two
characters, and the orderings with their cases.

## Implementation Notes

The rule names the primitives that an operator or a literal implements by a case of their own and
gives every other primitive no realization, so a runtime takes it for those primitives alone and
gives every other primitive a rule of its own, by the cases of its own rule.

An ordering is the number that Effect holds it as, {lit}`-1`, {lit}`0`, or {lit}`1`, which every
runtime takes, as the literal of the number needs no library.
-/

@[expose] public section

namespace Translator.Target.JavaScript.Operator

/-- Gives the rule by which an operator or a literal of JavaScript implements a primitive, or no
realization where none does. -/
def rule : Core.Primitive → Realization
  | .booleanTrue => .implemented (.literal (.boolean true)) .structural
  | .booleanFalse => .implemented (.literal (.boolean false)) .structural
  | .naturalLessEqual =>
    .implemented (.binary .lessEqual (.argument 0) (.argument 1))
      (.assumption "`a <= b` holds where `a` is at most `b`")
  | .booleanAnd =>
    .implemented (.binary .and (.argument 0) (.argument 1))
      (.assumption "`a && b` holds where both hold")
  | .booleanNot =>
    .implemented (.not (.argument 0)) (.assumption "`!a` holds where `a` does not")
  | .booleanImplies =>
    .implemented (.binary .or (.not (.argument 0)) (.argument 1))
      (.assumption "`!a || b` holds where `a` implies `b`")
  | .booleanExclusiveOr =>
    .implemented (.binary .strictNotEquals (.argument 0) (.argument 1))
      (.assumption "`a !== b` holds where exactly one of the booleans `a` and `b` holds")
  | .booleanEquivalent =>
    .implemented (.binary .strictEquals (.argument 0) (.argument 1))
      (.assumption "`a === b` holds where the booleans `a` and `b` both hold or neither does")
  | .booleanDifference =>
    .implemented (.binary .and (.argument 0) (.not (.argument 1)))
      (.assumption "`a && !b` holds where `a` holds and `b` does not")
  | .booleanOr =>
    .implemented (.binary .or (.argument 0) (.argument 1))
      (.assumption "`a || b` holds where either holds")
  | .booleanCond =>
    .implemented (.conditional (.argument 0) (.argument 1) (.argument 2))
      (.assumption "`c ? a : b` is `a` where `c` holds and `b` where it does not")
  | .characterEquals =>
    .implemented (.binary .strictEquals (.argument 0) (.argument 1))
      (.assumption "`a === b` holds where the characters `a` and `b` are one")
  | .characterNotEquals =>
    .implemented (.binary .strictNotEquals (.argument 0) (.argument 1))
      (.assumption "`a !== b` holds where the characters `a` and `b` differ")
  | .orderingLess => .implemented (.literal (.ofOrdering .lt)) .structural
  | .orderingEqual => .implemented (.literal (.ofOrdering .eq)) .structural
  | .orderingGreater => .implemented (.literal (.ofOrdering .gt)) .structural
  | .orderingCases =>
    .implemented
      (.conditional (.binary .strictEquals (.argument 0) (.literal (.ofOrdering .lt))) (.argument 1)
        (.conditional (.binary .strictEquals (.argument 0) (.literal (.ofOrdering .eq)))
          (.argument 2) (.argument 3)))
      (.assumption "`o === -1 ? a : o === 0 ? b : c` is `a` where the ordering `o` is less than, \
        `b` where it is equal to, and `c` where it is greater than")
  | _ => .unavailable "JavaScript has no operator or literal that implements the primitive"

end Translator.Target.JavaScript.Operator
