/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.Python.Syntax

/-!
# Print

The module defines the text of the syntax of Python, with the indentation and the blank lines of
the style guide of Python.

## Implementation Notes

An expression takes parentheses where it binds looser than its place, by the precedence of the
operators of Python. Both operands of a comparison take a place that binds tighter than a
comparison, as Python reads {lit}`a == b == c` as the conjunction of two comparisons. The base of a
power takes a place that binds tighter than a sign, as Python reads {lit}`-a ** b` as the negative
of the power.
-/

public section

namespace Translator.Target.Python

/-- Gives the text of a type. -/
def TypeExpression.print : TypeExpression → String
  | .boolean => "bool"
  | .integer => "int"
  | .fraction => "fractions.Fraction"

/-- Gives the text of a function of the standard library, after the name of its module where a file
imports the module. -/
def LibraryFunction.print : LibraryFunction → String
  | .absolute => "abs"
  | .minimum => "min"
  | .maximum => "max"
  | .fraction => "fractions.Fraction"
  | .floor => "math.floor"
  | .ceiling => "math.ceil"

/-- Gives the text of an operator of two numbers. -/
def BinaryOperator.print : BinaryOperator → String
  | .add => "+"
  | .subtract => "-"
  | .multiply => "*"
  | .divide => "/"
  | .floorDivide => "//"
  | .remainder => "%"
  | .power => "**"
  | .shiftLeft => "<<"

/-- Gives the text of an operator that compares two values. -/
def Comparison.print : Comparison → String
  | .equal => "=="
  | .notEqual => "!="
  | .lessThan => "<"
  | .lessEqual => "<="

/-- Gives the precedence of an operator of two numbers, where an operator of a greater precedence
binds tighter.

See [the precedence of the operators of Python](https://docs.python.org/3/reference/expressions.html#operator-precedence).
-/
def BinaryOperator.precedence : BinaryOperator → Nat
  | .shiftLeft => 6
  | .add | .subtract => 7
  | .multiply | .divide | .floorDivide | .remainder => 8
  | .power => 10

/-- Gives the precedence of an expression on the scale of the operators of two numbers. -/
def Expression.precedence : Expression → Nat
  | .conditional .. => 1
  | .or .. => 2
  | .and .. => 3
  | .not _ => 4
  | .compare .. => 5
  | .binary operator .. => operator.precedence
  | .negative _ => 9
  | .identifier _ | .boolean _ | .integer _ | .library .. | .call .. => 11

mutual

/-- Gives the text of an expression. -/
def Expression.print : Expression → String
  | .identifier name => name
  | .boolean true => "True"
  | .boolean false => "False"
  | .integer value => toString value
  | .library function arguments =>
    s!"{function.print}({", ".intercalate (Expression.printAll arguments)})"
  | .call function arguments =>
    s!"{function}({", ".intercalate (Expression.printAll arguments)})"
  | .not operand => s!"not {Expression.printAt 4 operand}"
  | .negative operand => s!"-{Expression.printAt 9 operand}"
  | .or left right => s!"{Expression.printAt 2 left} or {Expression.printAt 3 right}"
  | .and left right => s!"{Expression.printAt 3 left} and {Expression.printAt 4 right}"
  | .compare comparison left right =>
    s!"{Expression.printAt 6 left} {comparison.print} {Expression.printAt 6 right}"
  -- The exponent of a power may open with a sign, and its base may not.
  | .binary .power base exponent =>
    s!"{Expression.printAt 11 base} ** {Expression.printAt 9 exponent}"
  -- Every other operator groups from the left.
  | .binary operator left right =>
    s!"{Expression.printAt operator.precedence left} {operator.print} \
      {Expression.printAt (operator.precedence + 1) right}"
  | .conditional condition whenTrue whenFalse =>
    s!"{Expression.printAt 2 whenTrue} if {Expression.printAt 2 condition} else \
      {Expression.printAt 2 whenFalse}"

/-- Gives the text of an expression in a place of a precedence, between parentheses where the
expression binds looser. -/
def Expression.printAt (place : Nat) (expression : Expression) : String :=
  if expression.precedence < place then s!"({expression.print})" else expression.print

/-- Gives the texts of expressions in order. -/
def Expression.printAll : List Expression → List String
  | [] => []
  | expression :: rest => expression.print :: Expression.printAll rest

end

/-- Gives the text of a documentation string, its paragraph and a line for every address, with every
backslash and every quotation mark escaped. -/
def printDocumentation (text : String) (addresses : List String) : String :=
  let escape := fun (part : String) ↦ (part.replace "\\" "\\\\").replace "\"" "\\\""
  if addresses.isEmpty then s!"    \"\"\"{escape text}\"\"\"\n"
  else s!"    \"\"\"{escape text}\n\n\
    {String.join (addresses.map (s!"    See {escape ·}\n"))}    \"\"\"\n"

/-- Gives the text of a function. -/
def Function.print (function : Function) : String :=
  let parameters := function.parameters.map fun (name, type) ↦ s!"{name}: {type.print}"
  let assignments := function.assignments.map fun (name, value) ↦ s!"    {name} = {value.print}\n"
  String.join ([s!"def {function.name}({", ".intercalate parameters}) -> \
      {function.result.print}:\n", printDocumentation function.documentation function.addresses] ++
    assignments ++ [s!"    return {function.value.print}\n"])

mutual

/-- Gives the functions of the standard library that an expression calls. -/
def Expression.libraryFunctions : Expression → List LibraryFunction
  | .identifier _ | .boolean _ | .integer _ => []
  | .library function arguments => function :: Expression.libraryFunctionsAll arguments
  | .call _ arguments => Expression.libraryFunctionsAll arguments
  | .not operand | .negative operand => operand.libraryFunctions
  | .and left right | .or left right | .binary _ left right | .compare _ left right =>
    left.libraryFunctions ++ right.libraryFunctions
  | .conditional condition whenTrue whenFalse =>
    condition.libraryFunctions ++ whenTrue.libraryFunctions ++ whenFalse.libraryFunctions

/-- Gives the functions of the standard library that expressions call. -/
def Expression.libraryFunctionsAll : List Expression → List LibraryFunction
  | [] => []
  | expression :: rest => expression.libraryFunctions ++ Expression.libraryFunctionsAll rest

end

/-- Gives the names of the modules of the standard library that a function names, in its types and
in its expressions. -/
def Function.imports (function : Function) : List String :=
  let called := Expression.libraryFunctionsAll
    (function.value :: function.assignments.map (·.2))
  let types := function.result :: function.parameters.map (·.2)
  (if types.contains .fraction || called.contains .fraction then ["fractions"] else []) ++
    if called.contains .floor || called.contains .ceiling then ["math"] else []

/-- Gives the text of a module: the comment that opens it, its imports, and its functions. -/
def Module.print (module : Module) : String :=
  let imported := module.functions.flatMap (·.imports)
  let imports := (["fractions", "math"].filter imported.contains).map (s!"import {·}\n")
  -- Every line of the header opens a comment of its own.
  let header := s!"# {module.header.replace "\n" "\n# "}\n"
  let opening := String.join (header :: if imports.isEmpty then [] else "\n" :: imports)
  "\n\n".intercalate (opening :: module.functions.map (·.print))

end Translator.Target.Python
