module

meta import Lean.Meta.Basic
meta import Translator.Target.Python.Lowering
meta import Translator.Target.Python.Print

/-!
# Lowering

The module defines the checks of the refusals of the target Python: a declaration that is no
function or has no body, a type and a primitive that the target does not write, a function and a
binding inside an expression, a call of a function that the module does not define before it, a
call and a body with another number of arguments and of parameters, a name that no binding of Python
takes, two parameters by one name, and a name that hides a function of the module. A quotient by a
variable compares it with zero, and a quotient by a positive literal does not.

## Implementation Notes

The checks compare a message with its expected text by {lit}`#guard_msgs` on {lit}`#eval`, as
{lit}`#guard` emits no message on success, which the linter {option}`linter.hashCommand` of Mathlib
refuses.
-/

open Translator Translator.Target.Python

/-- A function of integers by its name, its parameters, and the term that it gives. -/
meta def functionOf (name : Lean.Name) (parameters : List String) (term : Core.Term)
    (types : List Core.TypeTerm := parameters.map fun _ ↦ .integer) :
    Core.Declaration Core.TypeTerm Core.Argument :=
  .function name ⟨"Gives an integer.", []⟩ [] [] none
    (.function [] (types.map (.mk "x")) .integer) (some ⟨parameters, term⟩)

/-- Prints the module that declarations take, or logs the reason for a refusal. -/
meta def printOf (declarations : List (Core.Declaration Core.TypeTerm Core.Argument)) :
    Lean.MetaM Unit := do
  match lowerModule (·.toString) "Written by a check."
      { module := `Fixture, declarations, functorClass := none } with
  | .ok written => IO.print written.print
  | .error refusal => Lean.logError refusal.render

/--
info: # Written by a check.


def quotient(x: int, y: int) -> int:
    """Gives an integer."""
    return 0 if y == 0 else x // y


def remainder(x: int, y: int) -> int:
    """Gives an integer."""
    return x if y == 0 else x % abs(y)


def half(x: int) -> int:
    """Gives an integer."""
    return x // 2
-/
#guard_msgs in
#eval printOf [
  functionOf `quotient ["x", "y"] (.primitive .integerFloorDivide [.bound "x", .bound "y"]),
  functionOf `remainder ["x", "y"] (.primitive .integerModulo [.bound "x", .bound "y"]),
  functionOf `half ["x"]
    (.primitive .integerFloorDivide [.bound "x", .primitive .integerLiteral [.natural 2]])]

/-- error: `one` has no declaration in Python, as it is no function without type parameters that has a body. -/
#guard_msgs in
#eval printOf [.function `one ⟨"", []⟩ [] [] none (.function [] [] .integer) none]

/-- error: `one` has no signature in Python, as the target writes booleans, natural numbers, integers, and rational numbers alone. -/
#guard_msgs in
#eval printOf [functionOf `one ["x"] (.bound "x") [.string]]

/-- error: The primitive `arrayLength` has no expression in Python, as no rule of the target writes it. -/
#guard_msgs in
#eval printOf [functionOf `one ["x"] (.primitive .arrayLength [.bound "x"])]

/-- error: A term has no expression in Python, as the target writes variables, primitives, and calls alone, and a binding only before the value that a function returns. -/
#guard_msgs in
#eval printOf [functionOf `one ["x"]
  (.primitive .integerNegate [.bind "y" (.bound "x") (.bound "y")])]

/-- error: A call of `two` has no expression in Python, as the module does not define the function before the call. -/
#guard_msgs in
#eval printOf [functionOf `one ["x"] (.global `two [] [.bound "x"]),
  functionOf `two ["x"] (.bound "x")]

/-- error: A call of `two` has no expression in Python, as the number of its arguments differs from the number of parameters of the function. -/
#guard_msgs in
#eval printOf [functionOf `two ["x"] (.bound "x"),
  functionOf `one ["x"] (.global `two [] [.bound "x", .bound "x"])]

/-- error: `one` has no body in Python, as its definition opens no function for every parameter of its signature. -/
#guard_msgs in
#eval printOf [functionOf `one ["x"] (.bound "x") [.integer, .integer]]

/-- error: `one` has no definition in Python, as no binding of Python takes the name `lambda`. -/
#guard_msgs in
#eval printOf [functionOf `one ["lambda"] (.bound "lambda")]

/-- error: `one` has no definition in Python, as it takes two parameters by one name. -/
#guard_msgs in
#eval printOf [functionOf `one ["x", "x"] (.bound "x")]

/-- error: `one` has no definition in Python, as the module defines a function `two` before it, whose name the definition would hide. -/
#guard_msgs in
#eval printOf [functionOf `two ["x"] (.bound "x"), functionOf `one ["two"] (.bound "two")]
