/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Syntax

/-!
# Print

The module defines the text of the syntax of TypeScript, unformatted, as oxfmt formats every file
after the translator writes it: every documentation comment, statement, member of an interface,
and documented property on a line of its own with no indentation, a blank line before every
documented statement after the first, the parameters of a list on lines where its node sets them
on lines, and every other part on the line of its node.

## Implementation Notes

An object and a type of objects take a line for every property where one of their properties is
documented, and their line alone otherwise, as a documentation comment takes lines of its own.
-/

public section

namespace Translator.Target.JavaScript

/-- Gives the text of a documentation comment, on lines of its own: the paragraph between
{lit}`/**` and {lit}`*/` where it cites no address, and the paragraph, a blank line, and a tag
{lit}`@see` for every address on a line each otherwise. A {lit}`*/` inside the paragraph or an
address takes a space, as it would end the comment and leave the rest of the text as code. -/
def Documentation.print (documentation : Documentation) : String :=
  let within := fun (text : String) ↦ text.replace "*/" "* /"
  if documentation.addresses.isEmpty then s!"/** {within documentation.text} */\n"
  else s!"/**\n * {within documentation.text}\n *\n\
    {String.join (documentation.addresses.map fun address ↦ s!" * @see {within address}\n")} */\n"

/-- Gives the text of a symbol: the name of its member after the namespace of its module, the name
of a declaration of the file alone, and the name of a global value after {lit}`globalThis`, which
no namespace that a file imports shadows, as the namespace {lit}`BigInt` of Effect shadows the
global {lit}`BigInt`. -/
def Symbol.print : Symbol → String
  | .effect qualifier member => s!"{qualifier}.{member}"
  | .theory qualifier _ member => s!"{qualifier}.{member}"
  | .package qualifier _ member => s!"{qualifier}.{member}"
  | .declared member => member
  | .global member => s!"globalThis.{member}"

/-- Gives the text of a literal, a string with every backslash, quote, line break, and carriage
return escaped, and a string of lines with every backslash, backtick, opening of a substitution, and
carriage return escaped, as JavaScript reads a bare carriage return there as a line break. -/
def Literal.print : Literal → String
  | .string value =>
    let escaped := (value.replace "\\" "\\\\").replace "'" "\\'"
    s!"'{(escaped.replace "\n" "\\n").replace "\r" "\\r"}'"
  | .template value =>
    let escaped := (value.replace "\\" "\\\\").replace "`" "\\`"
    s!"`{(escaped.replace "${" "\\${").replace "\r" "\\r"}`"
  | .number value => toString value
  | .bigInt value => s!"{value}n"
  | .boolean value => toString value

/-- Gives the text of an operator of two operands. -/
def BinaryOperator.print : BinaryOperator → String
  | .and => "&&"
  | .or => "||"
  | .lessEqual => "<="
  | .strictEquals => "==="
  | .strictNotEquals => "!=="
  | .lessThan => "<"
  | .add => "+"
  | .subtract => "-"
  | .multiply => "*"
  | .divide => "/"
  | .remainder => "%"
  | .shiftLeft => "<<"

/-- Gives the precedence of an operator of two operands, as the table of the operators of
JavaScript ranks it, where an operator of a greater precedence binds tighter.

See [the table of the operators of JavaScript](https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Operators/Operator_precedence).
-/
def BinaryOperator.precedence : BinaryOperator → Nat
  | .or => 3
  | .and => 4
  | .strictEquals | .strictNotEquals => 8
  | .lessEqual | .lessThan => 9
  | .shiftLeft => 10
  | .add | .subtract => 11
  | .multiply | .divide | .remainder => 12

/-- Gives the text of a type that a keyword names. -/
def Keyword.print : Keyword → String
  | .string => "string"
  | .boolean => "boolean"
  | .number => "number"
  | .bigint => "bigint"
  | .void => "void"
  | .never => "never"
  | .unknown => "unknown"

/-- Gives the text of a name that a type refers to. -/
def TypeName.print : TypeName → String
  | .identifier name => name
  | .qualified qualifier name => s!"{qualifier}.{name}"
  | .symbol imported => imported.print

mutual

/-- Gives the text of a pattern that a parameter binds. -/
def Binding.print : Binding → String
  | .identifier name => name
  | .object properties => s!"\{ {", ".intercalate (Binding.printProperties properties)} }"
  | .array elements => s!"[{", ".intercalate (Binding.printElements elements)}]"

/-- Gives the texts of the properties of a pattern of an object, a property that binds its own name
by the name alone. -/
def Binding.printProperties : List (String × Binding) → List String
  | [] => []
  | (name, .identifier bound) :: rest =>
    (if bound == name then name else s!"{name}: {bound}") :: Binding.printProperties rest
  | (name, binding) :: rest => s!"{name}: {binding.print}" :: Binding.printProperties rest

/-- Gives the texts of the elements of a pattern of an array, in order. -/
def Binding.printElements : List Binding → List String
  | [] => []
  | element :: rest => element.print :: Binding.printElements rest

end

mutual

/-- Gives the text of a type. -/
def TypeExpression.print : TypeExpression → String
  | .keyword named => named.print
  | .literal value => value.print
  | .reference name [] => name.print
  | .reference name arguments =>
    s!"{name.print}<{", ".intercalate (arguments.map TypeExpression.print)}>"
  | .this => "this"
  | .indexed whole index => s!"{whole.print}[{index.print}]"
  | .tuple elements => s!"readonly [{", ".intercalate (elements.map TypeExpression.print)}]"
  | .object members =>
    if members.any fun
        | .property documentation .. => documentation.isSome
        | .computed .. | .call .. => false then
      s!"\{\n{String.join (members.map fun member ↦ s!"{member.print};\n")}}"
    else s!"\{ {"; ".intercalate (members.map Member.print)} }"
  | .function [] parameters result =>
    s!"({", ".intercalate (parameters.map Parameter.print)}) => {result.print}"
  | .function typeParameters parameters result =>
    s!"<{", ".intercalate (typeParameters.map TypeParameter.print)}>\
      ({", ".intercalate (parameters.map Parameter.print)}) => {result.print}"
  -- A function type binds looser than a union, so it takes parentheses as a member of one.
  | .union members => " | ".intercalate (members.map fun member ↦ match member with
    | .function .. => s!"({member.print})"
    | _ => member.print)
  -- A function type and a union bind looser than an intersection, so they take parentheses as a
  -- member of one.
  | .intersection members => " & ".intercalate (members.map fun member ↦ match member with
    | .function .. | .union .. => s!"({member.print})"
    | _ => member.print)
  | .query name => s!"typeof {name.print}"
  | .predicate parameter type => s!"{parameter} is {type.print}"
  | .extraction checked generic arguments chosen =>
    s!"{checked.print} extends {generic.print}\
      <{", ".intercalate (arguments.map (s!"infer _{·}"))}> ? _{chosen} : never"

/-- Gives the text of a member of an interface or of a type of objects, its documentation comment
included. -/
def Member.print : Member → String
  | .property documentation name type =>
    s!"{(documentation.map (·.print)).getD ""}readonly {name}: {type.print}"
  | .computed key type => s!"readonly [{key}]: {type.print}"
  | .call [] parameters result =>
    s!"({", ".intercalate (parameters.map Parameter.print)}): {result.print}"
  | .call typeParameters parameters result =>
    s!"<{", ".intercalate (typeParameters.map TypeParameter.print)}>\
      ({", ".intercalate (parameters.map Parameter.print)}): {result.print}"

/-- Gives the text of a parameter, with the type it annotates. -/
def Parameter.print : Parameter → String
  | .mk binding none => binding.print
  | .mk binding (some type) => s!"{binding.print}: {type.print}"

/-- Gives the text of a type parameter, with its variance, its constraint, and its default type. -/
def TypeParameter.print : TypeParameter → String
  | .mk variance name constraint default =>
    let modifiers := match variance with
      | .inferred => ""
      | .contravariant => "in "
      | .covariant => "out "
      | .invariant => "in out "
    let extended := match constraint with
      | some constraint => s!" extends {constraint.print}"
      | none => ""
    let fallback := match default with
      | some default => s!" = {default.print}"
      | none => ""
    s!"{modifiers}{name}{extended}{fallback}"

end

/-- Decides whether an expression binds looser than a member, an element, and a call, so that it
takes parentheses where it is their object: an arrow function, whose body would take them in, an
assertion, a negation, an operator, and a condition. -/
def Expression.isLoose : Expression → Bool
  | .arrow .. | .asConst _ | .not _ | .binary .. | .conditional .. => true
  | _ => false

mutual

/-- Gives the text of an expression. -/
def Expression.print : Expression → String
  | .identifier name => name
  | .symbol imported => imported.print
  | .literal value => value.print
  | .member whole name =>
    let text := whole.print
    if whole.isLoose then s!"({text}).{name}" else s!"{text}.{name}"
  | .element whole index =>
    let text := whole.print
    if whole.isLoose then s!"({text})[{index.print}]" else s!"{text}[{index.print}]"
  | .call callee arguments =>
    let text := callee.print
    let written := if callee.isLoose then s!"({text})" else text
    s!"{written}({", ".intercalate (arguments.map Expression.print)})"
  | .instantiation generic typeArguments =>
    s!"{generic.print}<{", ".intercalate (typeArguments.map TypeExpression.print)}>"
  | .arrow typeParameters parameters layout result body =>
    let generics := if typeParameters.isEmpty then "" else
      s!"<{", ".intercalate (typeParameters.map TypeParameter.print)}>"
    let written := match layout with
      | .inline => s!"({", ".intercalate (parameters.map Parameter.print)})"
      | .lines => s!"(\n{String.join (parameters.map (s!"{Parameter.print ·},\n"))})"
    let annotated := match result with
      | some result => s!": {result.print}"
      | none => ""
    s!"{generics}{written}{annotated} => {body.print}"
  | .object properties =>
    if properties.any fun
        | .mk documentation _ _ => documentation.isSome
        | .computed .. | .spread _ | .method .. => false then
      s!"\{\n{String.join (properties.map fun property ↦ s!"{property.print},\n")}}"
    else s!"\{ {", ".intercalate (properties.map Property.print)} }"
  | .array elements => s!"[{", ".intercalate (elements.map Expression.print)}]"
  -- An arrow function, an assertion, an operator, and a condition bind looser than a negation, so
  -- they take parentheses as its operand.
  | .not operand =>
    let text := operand.print
    match operand with
    | .arrow .. | .asConst _ | .binary .. | .conditional .. => s!"!({text})"
    | _ => s!"!{text}"
  | .parenthesized inner => s!"({inner.print})"
  | .asConst inner => s!"{inner.print} as const"
  -- An operand of an operator that binds looser takes parentheses, and so does a right operand of
  -- one that binds as tightly, as every operator groups from the left, and an arrow function, an
  -- assertion, and a condition.
  | .binary operator left right =>
    let leftText := left.print
    let rightText := right.print
    let leftWritten := match left with
      | .binary inner .. =>
        if inner.precedence < operator.precedence then s!"({leftText})" else leftText
      | .arrow .. | .asConst _ | .conditional .. => s!"({leftText})"
      | _ => leftText
    let rightWritten := match right with
      | .binary inner .. =>
        if inner.precedence ≤ operator.precedence then s!"({rightText})" else rightText
      | .arrow .. | .asConst _ | .conditional .. => s!"({rightText})"
      | _ => rightText
    s!"{leftWritten} {operator.print} {rightWritten}"
  -- A condition takes parentheses as a part of another condition, and so does an arrow function,
  -- whose body would take in the rest of the condition.
  | .conditional condition whenTrue whenFalse =>
    let conditionText := condition.print
    let trueText := whenTrue.print
    let falseText := whenFalse.print
    let written := fun (part : Expression) (text : String) ↦ match part with
      | .arrow .. | .conditional .. => s!"({text})"
      | _ => text
    s!"{written condition conditionText} ? {written whenTrue trueText} : \
      {written whenFalse falseText}"

/-- Gives the text of a property of an object, its documentation comment included. -/
def Property.print : Property → String
  | .mk documentation name value =>
    s!"{(documentation.map (·.print)).getD ""}{name}: {value.print}"
  | .computed key value => s!"[{key}]: {value.print}"
  | .spread inner => s!"...{inner.print}"
  | .method name value => s!"{name}() \{ return {value.print}; }"

/-- Gives the text of the body of an arrow function, a block between braces on lines of its own, and
an expression that opens with the brace of an object between parentheses, as JavaScript reads a
brace there as a block. -/
def Body.print : Body → String
  | .expression inner =>
    let text := inner.print
    if text.startsWith "{" then s!"({text})" else text
  | .block statements => s!"\{\n{Statement.printBlock statements}}"

/-- Gives the text of a statement, on lines of its own, its documentation comment included. -/
def Statement.print : Statement → String
  | .constant documentation exported name type value =>
    let annotated := match type with
      | some type => s!": {type.print}"
      | none => ""
    s!"{(documentation.map (·.print)).getD ""}{if exported then "export " else ""}const \
      {name}{annotated} = {value.print};\n"
  | .typeAlias documentation exported name typeParameters type =>
    let generics := if typeParameters.isEmpty then "" else
      s!"<{", ".intercalate (typeParameters.map TypeParameter.print)}>"
    s!"{(documentation.map (·.print)).getD ""}{if exported then "export " else ""}type \
      {name}{generics} = {type.print};\n"
  | .interface documentation exported name typeParameters extended members =>
    let generics := if typeParameters.isEmpty then "" else
      s!"<{", ".intercalate (typeParameters.map TypeParameter.print)}>"
    let extension := match extended with
      | some extended => s!" extends {extended.print}"
      | none => ""
    s!"{(documentation.map (·.print)).getD ""}{if exported then "export " else ""}interface \
      {name}{generics}{extension} \{\n{String.join (members.map fun member ↦
        s!"{member.print};\n")}}\n"
  | .expression documentation inner =>
    s!"{(documentation.map (·.print)).getD ""}{inner.print};\n"
  | .returnIf condition => s!"if ({condition.print}) \{\nreturn;\n}\n"
  | .returnWhen condition value => s!"if ({condition.print}) return {value.print};\n"
  | .«return» value => s!"return {value.print};\n"
  | .function documentation exported name overloads typeParameters parameters optional result
      statements =>
    let export_ := if exported then "export " else ""
    let generics := if typeParameters.isEmpty then "" else
      s!"<{", ".intercalate (typeParameters.map TypeParameter.print)}>"
    -- The last parameter takes `?` where it is optional.
    let written := parameters.zipIdx.map fun (parameter, index) ↦
      match parameter, optional && index + 1 == parameters.length with
      | .mk binding (some type), true => s!"{binding.print}?: {type.print}"
      | parameter, _ => parameter.print
    s!"{(documentation.map (·.print)).getD ""}\
      {String.join (overloads.map fun overload ↦ s!"{export_}function {name}{overload.print};\n")}\
      {export_}function {name}{generics}(\n{String.join (written.map (s!"{·},\n"))})\
      {(result.map fun result ↦ s!": {result.print}").getD ""} \
      \{\n{String.join (statements.map Statement.print)}}\n"
  | .exportAs binding name => s!"export \{ {binding} as {name} };\n"
  | .exportNamespace name path => s!"export * as {name} from '{path}';\n"

/-- Gives the text of the statements of a block or a module, with a blank line before every
documented statement after the first. -/
def Statement.printBlock : List Statement → String
  | [] => ""
  | first :: rest => first.print ++ String.join (rest.map fun statement ↦
    let opening := match statement with
      | .constant (some _) .. | .typeAlias (some _) .. | .interface (some _) ..
      | .expression (some _) _ | .function (some _) .. => "\n"
      | _ => ""
    opening ++ statement.print)

end

/-- Gives the text of a name that an import takes, after {lit}`type` where it takes it as a type
alone. -/
def ImportName.print (importName : ImportName) : String :=
  s!"{if importName.typeOnly then "type " else ""}{importName.name}"

/-- Gives the text of an import, on a line of its own. -/
def Import.print : Import → String
  | .named typeOnly names specifier =>
    s!"import {if typeOnly then "type " else ""}\{ {", ".intercalate (names.map (·.print))} } \
      from '{specifier}';\n"
  | .namespaced typeOnly name specifier =>
    s!"import {if typeOnly then "type " else ""}* as {name} from '{specifier}';\n"

/-- Gives the text of a module: the comment that opens it, then every group of imports and the
statements, each apart from the next by a blank line. -/
def Module.print (module : Module) : String :=
  let sections := module.imports.map (fun group ↦ String.join (group.map (·.print))) ++
    [Statement.printBlock module.statements]
  s!"// {module.header}\n{"\n".intercalate (sections.filter (!·.isEmpty))}"

end Translator.Target.JavaScript
