/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

meta import Mathlib.Init -- shake: keep

/-!
# Syntax

The module defines the syntax of the Python that the translator writes: the types, the functions of
the standard library, the expressions, the functions, and the modules.

## Implementation Notes

The syntax holds the Python that the translator writes rather than the whole of Python, so the body
of a function is a list of assignments before one returned expression, and no expression is a
function.

A function of the standard library is a value of a closed type rather than a name, so the imports of
a module follow from its syntax, and the model gives every such function a meaning.

A literal of an integer holds a natural number, as Python reads a sign as an operator.
-/

@[expose] public section

namespace Translator.Target.Python

/-- A type that a function annotates a parameter or its result with. -/
inductive TypeExpression where
  /-- The type of booleans, {lit}`bool`. -/
  | boolean
  /-- The type of integers of arbitrary size, {lit}`int`. -/
  | integer
  /-- The type of rational numbers, {lit}`fractions.Fraction`. -/
  | fraction
  deriving Repr, DecidableEq

/-- A function of the standard library of Python. -/
inductive LibraryFunction where
  /-- The absolute value of a number, {lit}`abs`. -/
  | absolute
  /-- The least of two numbers, {lit}`min`. -/
  | minimum
  /-- The greatest of two numbers, {lit}`max`. -/
  | maximum
  /-- The rational number of an integer or of a numerator and a denominator,
  {lit}`fractions.Fraction`. -/
  | fraction
  /-- The greatest integer that is at most a number, {lit}`math.floor`. -/
  | floor
  /-- The least integer that is at least a number, {lit}`math.ceil`. -/
  | ceiling
  deriving Repr, DecidableEq

/-- An operator of two numbers. -/
inductive BinaryOperator where
  /-- The sum, {lit}`+`. -/
  | add
  /-- The difference, {lit}`-`. -/
  | subtract
  /-- The product, {lit}`*`. -/
  | multiply
  /-- The quotient, {lit}`/`. -/
  | divide
  /-- The quotient rounded toward negative infinity, {lit}`//`. -/
  | floorDivide
  /-- The remainder of the rounded quotient, which takes the sign of the divisor, {lit}`%`. -/
  | remainder
  /-- The power, {lit}`**`. -/
  | power
  /-- The shift of the bits of an integer to the left, {lit}`<<`. -/
  | shiftLeft
  deriving Repr, DecidableEq

/-- An operator that compares two values. -/
inductive Comparison where
  /-- The equality, {lit}`==`. -/
  | equal
  /-- The inequality, {lit}`!=`. -/
  | notEqual
  /-- The strict order, {lit}`<`. -/
  | lessThan
  /-- The order, {lit}`<=`. -/
  | lessEqual
  deriving Repr, DecidableEq

/-- An expression. -/
inductive Expression where
  /-- A parameter or an assigned name. -/
  | identifier (name : String)
  /-- A boolean, {lit}`True` or {lit}`False`. -/
  | boolean (value : Bool)
  /-- An integer. -/
  | integer (value : Nat)
  /-- A call of a function of the standard library. -/
  | library (function : LibraryFunction) (arguments : List Expression)
  /-- A call of a function of the module by its name. -/
  | call (function : String) (arguments : List Expression)
  /-- The negation of a boolean, {lit}`not`. -/
  | not (operand : Expression)
  /-- The negative of a number, {lit}`-`. -/
  | negative (operand : Expression)
  /-- The conjunction of two booleans, {lit}`and`. -/
  | and (left right : Expression)
  /-- The disjunction of two booleans, {lit}`or`. -/
  | or (left right : Expression)
  /-- An operator applied to two numbers. -/
  | binary (operator : BinaryOperator) (left right : Expression)
  /-- A comparison of two values. -/
  | compare (comparison : Comparison) (left right : Expression)
  /-- The value of one of two expressions by a condition,
  {lit}`whenTrue if condition else whenFalse`. -/
  | conditional (condition whenTrue whenFalse : Expression)
  deriving Repr, BEq

/-- A function of a module. -/
structure Function where
  /-- The paragraph of the documentation string. -/
  documentation : String
  /-- The addresses that the documentation string cites. -/
  addresses : List String
  /-- The name of the function. -/
  name : String
  /-- The parameters by their names and their types. -/
  parameters : List (String × TypeExpression)
  /-- The type of the result. -/
  result : TypeExpression
  /-- The assignments of the body in order, each by the name and the value that it assigns. -/
  assignments : List (String × Expression)
  /-- The expression that the function returns. -/
  value : Expression
  deriving Repr, BEq

/-- Gives the names of the parameters of a function. -/
def Function.parameterNames (function : Function) : List String :=
  function.parameters.map (·.1)

/-- Gives the names that are local to a function, its parameters and the names that it assigns. -/
def Function.locals (function : Function) : List String :=
  function.parameterNames ++ function.assignments.map (·.1)

/-- A module, a file of Python. -/
structure Module where
  /-- The text of the comment that opens the file. -/
  header : String
  /-- The functions of the file in order. -/
  functions : List Function
  deriving Repr, BEq

end Translator.Target.Python
