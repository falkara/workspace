/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Core.Vocabulary

/-!
# Language

The module defines what a language that the translator writes is to every lowering: its expressions
and the rule by which it writes every primitive of the core, or the reason why it writes none.

## Implementation Notes

A rule gives an expression at the expressions of the arguments rather than a template of its own,
as a rule may read an argument, such as a divisor that is the literal of a positive number. A
language whose rules are templates instantiates them at the arguments.

A language gives a rule or a reason for every primitive, so a new primitive compiles only with an
entry in every language.

A dialect is a language with the rule of another language for every primitive save those that it
writes in its own way.
-/

@[expose] public section

namespace Translator.Target

/-- The rule by which a language writes a primitive, given the type of its expressions and the type
of the failures of its rules. -/
inductive Rule (Expression Failure : Type) where
  /-- The function that gives the expression of an application at the expressions of its arguments,
  or fails where the arguments do not fit the rule. -/
  | implemented (write : List Expression → Except Failure Expression)
  /-- The reason why the language does not implement the primitive. -/
  | unavailable (reason : String)

/-- Gives the expression that a rule writes at the expressions of arguments, or none where it writes
none. -/
def Rule.write? {Expression Failure : Type} :
    Rule Expression Failure → List Expression → Option Expression
  | .implemented write, arguments =>
    match write arguments with
    | .ok expression => some expression
    | .error _ => none
  | .unavailable _, _ => none

/-- A language that the translator writes: its expressions and its rule for every primitive. -/
structure Language where
  /-- The type of the expressions. -/
  Expression : Type
  /-- The type of the failures of a rule at arguments that do not fit it. -/
  Failure : Type
  /-- The rule by which the language writes a primitive. -/
  rule : Core.Primitive → Rule Expression Failure

end Translator.Target
