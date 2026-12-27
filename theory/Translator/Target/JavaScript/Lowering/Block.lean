/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Core.Term
public import Translator.Target.JavaScript.Refusal
public import Translator.Target.JavaScript.Syntax

/-!
# Block

The module defines how JavaScript binds and gives values, whatever runtime a program calls: the
pattern that a parameter takes apart, with the names that it binds, the expression and the
statements that the body of an arrow function gives, and the types whose values TypeScript types
as the literals that they are written as.

## Implementation Notes

A function whose body binds a value takes the block of the constants and the return of the body as
its body, and a binding anywhere else is the call of a function of no parameters with that block,
as an expression of TypeScript binds no constant. A function that gives an object takes it between
parentheses, which TypeScript would read as a block otherwise.

The one value of the type of one value is no parameter of a function, and a pattern refuses it as
a component of a pair, which no reading of the theory gives.
-/

public section

namespace Translator.Target.JavaScript

/-- Gives the pattern of TypeScript that a pattern of the core binds a parameter to, or refuses
where the one value of the type of one value is a component of a pair. -/
def bindingOf : Core.Pattern → Except Refusal JavaScript.Binding
  | .name name => pure (.identifier name)
  | .pair none first second => return .array [← bindingOf first, ← bindingOf second]
  | .pair (some (firstName, secondName)) first second =>
    return .object [(firstName, ← bindingOf first), (secondName, ← bindingOf second)]
  | .unit => throw .unitComponent

/-- Gives the names that a pattern of the core binds, in order. -/
def boundOf : Core.Pattern → List String
  | .name name => [name]
  | .pair _ first second => boundOf first ++ boundOf second
  | .unit => []

/-- Gives the expression that the body of an arrow function gives: the expression itself, or the
call of a function of no parameters with the block. -/
def expressionOf : JavaScript.Body → JavaScript.Expression
  | .expression expression => expression
  | .block statements => .call (.parenthesized (.arrow [] [] .inline none (.block statements))) []

/-- Gives the statements of a block that gives what the body of an arrow function gives: the
statements of the block itself, or the return of the expression. -/
def statementsOf : JavaScript.Body → List JavaScript.Statement
  | .expression expression => [.«return» expression]
  | .block statements => statements

mutual

/-- Tells whether TypeScript types a value of a type as the literal it is written as, rather than
as the type, where a tuple of constants holds it: a boolean, a natural number, a string, a
character, or a product of which a field is one, as {lit}`[value, true] as const` gives the type
{lit}`readonly [boolean, true]`. -/
def literalTyped : Core.TypeTerm → Bool
  | .boolean | .natural | .string | .character => true
  | .product first second => literalTyped first || literalTyped second
  | .record _ fields => literalTypedFields fields
  | _ => false

/-- Tells whether TypeScript types a value of a field of fields as the literal it is written as. -/
def literalTypedFields : List Core.NamedType → Bool
  | [] => false
  | .mk _ type :: rest => literalTyped type || literalTypedFields rest

end

/-- Gives the body that an arrow function takes to give what a body gives: an object between
parentheses, which JavaScript would read as a block without them, and every other body itself. -/
def arrowBodyOf : JavaScript.Body → JavaScript.Body
  | .expression (.object properties) => .expression (.parenthesized (.object properties))
  | body => body

end Translator.Target.JavaScript
