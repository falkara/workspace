/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Data.Rat.Floor
public import Translator.Target.Python.Name
public import Translator.Target.Python.Syntax

/-!
# Semantics

The module defines the model of Python: the values of the expressions that the translator writes,
the functions of the standard library and the operators on those values, the evaluation of an
expression and of the body of a function, and the call of a function of a module.

## Implementation Notes

The model is an assumption: that Python evaluates every expression to the value that the model gives
it, wherever the model gives it one. The model gives no value where Python raises an exception, such
as at a division by zero, and gives fewer values than Python in places, which keeps it an
underestimate. Python takes a boolean for an integer, compares an integer with a rational number,
and divides two integers into a floating-point number, and the model gives none of these a value.

The model is a function rather than a relation, as no expression of the syntax is a function and a
function of a module calls the functions before it alone, so every evaluation ends.

A name that a function binds is local to the whole of its body in Python, before its assignment as
well, so a function calls no function of the module by a name that it binds. A function that binds a
name that {name}`Translator.Target.Python.isBindable` refuses, or two parameters by one name, has no
value, as Python refuses its text or the name hides a name of the standard library.

The model leaves out the memory and the time that Python takes, and the limit of Python on the
digits of a literal, beyond which Python refuses the text of the module.
-/

@[expose] public section

namespace Translator.Target.Python

/-- A value of Python. -/
inductive Value where
  /-- A boolean. -/
  | boolean (value : Bool)
  /-- An integer. -/
  | integer (value : Int)
  /-- A rational number, an instance of {lit}`fractions.Fraction`. -/
  | fraction (value : Rat)
  deriving Repr, DecidableEq

/-- An environment, the value of every local name, the name bound last first. -/
abbrev Environment := List (String × Value)

/-- The functions of a module that an expression may call, the value of a call by the name of the
function and the arguments. -/
abbrev Functions := String → List Value → Option Value

/-- Gives the value of a call of a function of the standard library, or none where the model gives
it none. -/
def LibraryFunction.apply? : LibraryFunction → List Value → Option Value
  | .absolute, [.integer x] => some (.integer |x|)
  | .minimum, [.integer x, .integer y] => some (.integer (min x y))
  | .minimum, [.fraction x, .fraction y] => some (.fraction (min x y))
  | .maximum, [.integer x, .integer y] => some (.integer (max x y))
  | .maximum, [.fraction x, .fraction y] => some (.fraction (max x y))
  | .fraction, [.integer x] => some (.fraction x)
  | .fraction, [.integer x, .integer y] => if y = 0 then none else some (.fraction (x / y))
  | .floor, [.fraction x] => some (.integer ⌊x⌋)
  | .ceiling, [.fraction x] => some (.integer ⌈x⌉)
  | _, _ => none

/-- Gives the value of an operator at two numbers, or none where the model gives it none. -/
def BinaryOperator.apply? : BinaryOperator → Value → Value → Option Value
  | .add, .integer x, .integer y => some (.integer (x + y))
  | .add, .fraction x, .fraction y => some (.fraction (x + y))
  | .subtract, .integer x, .integer y => some (.integer (x - y))
  | .subtract, .fraction x, .fraction y => some (.fraction (x - y))
  | .multiply, .integer x, .integer y => some (.integer (x * y))
  | .multiply, .fraction x, .fraction y => some (.fraction (x * y))
  | .divide, .fraction x, .fraction y => if y = 0 then none else some (.fraction (x / y))
  | .floorDivide, .integer x, .integer y => if y = 0 then none else some (.integer (x.fdiv y))
  | .remainder, .integer x, .integer y => if y = 0 then none else some (.integer (x.fmod y))
  | .power, .fraction x, .integer n =>
    if x = 0 ∧ n < 0 then none else some (.fraction (x ^ n))
  | .shiftLeft, .integer x, .integer n =>
    if n < 0 then none else some (.integer (x * 2 ^ n.toNat))
  | _, _, _ => none

/-- Gives the boolean of a comparison of two values, or none where the model gives it none. -/
def Comparison.apply? : Comparison → Value → Value → Option Bool
  | .equal, .boolean x, .boolean y => some (x == y)
  | .equal, .integer x, .integer y => some (decide (x = y))
  | .equal, .fraction x, .fraction y => some (decide (x = y))
  | .notEqual, .boolean x, .boolean y => some (x != y)
  | .notEqual, .integer x, .integer y => some (decide (x ≠ y))
  | .notEqual, .fraction x, .fraction y => some (decide (x ≠ y))
  | .lessThan, .integer x, .integer y => some (decide (x < y))
  | .lessThan, .fraction x, .fraction y => some (decide (x < y))
  | .lessEqual, .integer x, .integer y => some (decide (x ≤ y))
  | .lessEqual, .fraction x, .fraction y => some (decide (x ≤ y))
  | _, _, _ => none

mutual

/-- Gives the value that an expression evaluates to in an environment, given the functions that it
may call, or none where the model gives it none. -/
def Expression.evaluate? (functions : Functions) (environment : Environment) :
    Expression → Option Value
  | .identifier name => environment.lookup name
  | .boolean value => some (.boolean value)
  | .integer value => some (.integer value)
  | .library function arguments =>
    (Expression.evaluateAll? functions environment arguments).bind function.apply?
  | .call function arguments =>
    (Expression.evaluateAll? functions environment arguments).bind (functions function)
  | .not operand => match operand.evaluate? functions environment with
    | some (.boolean value) => some (.boolean !value)
    | _ => none
  | .negative operand => match operand.evaluate? functions environment with
    | some (.integer value) => some (.integer (-value))
    | some (.fraction value) => some (.fraction (-value))
    | _ => none
  -- The second operand is evaluated only where the first one leaves the result open.
  | .and left right => match left.evaluate? functions environment with
    | some (.boolean true) => right.evaluate? functions environment
    | some (.boolean false) => some (.boolean false)
    | _ => none
  | .or left right => match left.evaluate? functions environment with
    | some (.boolean true) => some (.boolean true)
    | some (.boolean false) => right.evaluate? functions environment
    | _ => none
  | .binary operator left right =>
    match left.evaluate? functions environment, right.evaluate? functions environment with
    | some x, some y => operator.apply? x y
    | _, _ => none
  | .compare comparison left right =>
    match left.evaluate? functions environment, right.evaluate? functions environment with
    | some x, some y => (comparison.apply? x y).map .boolean
    | _, _ => none
  | .conditional condition whenTrue whenFalse =>
    match condition.evaluate? functions environment with
    | some (.boolean true) => whenTrue.evaluate? functions environment
    | some (.boolean false) => whenFalse.evaluate? functions environment
    | _ => none

/-- Gives the values that expressions evaluate to in an environment in order, or none where one has
none. -/
def Expression.evaluateAll? (functions : Functions) (environment : Environment) :
    List Expression → Option (List Value)
  | [] => some []
  | expression :: rest =>
    match expression.evaluate? functions environment,
      Expression.evaluateAll? functions environment rest with
    | some value, some values => some (value :: values)
    | _, _ => none

end

/-- Gives the value that a body returns in an environment, given its assignments and the expression
that it returns. -/
def evaluateBody? (functions : Functions) (value : Expression) :
    Environment → List (String × Expression) → Option Value
  | environment, [] => value.evaluate? functions environment
  | environment, (name, assigned) :: rest =>
    (assigned.evaluate? functions environment).bind fun result ↦
      evaluateBody? functions value ((name, result) :: environment) rest

/-- Gives an environment extended by the parameters of a function at its arguments, or none where
their numbers differ. -/
def bindParameters? : Environment → List String → List Value → Option Environment
  | environment, [], [] => some environment
  | environment, name :: names, value :: values =>
    bindParameters? ((name, value) :: environment) names values
  | _, _, _ => none

/-- Gives the value of a call of a function, given the functions of the module before it. -/
def Function.call? (functions : Functions) (function : Function) (arguments : List Value) :
    Option Value :=
  if (function.name :: function.locals).all isBindable ∧ function.parameterNames.Nodup then
    (bindParameters? [] function.parameterNames arguments).bind fun environment ↦
      evaluateBody?
        (fun name values ↦ if name ∈ function.locals then none else functions name values)
        function.value environment function.assignments
  else none

/-- Gives the functions that a list of functions defines, the function defined last first, where a
function calls the functions defined before it. -/
def functionsOf : List Function → Functions
  | [], _, _ => none
  | function :: earlier, name, arguments =>
    if function.name = name then function.call? (functionsOf earlier) arguments
    else functionsOf earlier name arguments

/-- Gives the value of a call of a function of a module by its name. -/
def Module.call? (module : Module) : Functions :=
  functionsOf module.functions.reverse

end Translator.Target.Python
