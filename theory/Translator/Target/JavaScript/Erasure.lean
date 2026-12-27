/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Syntax

/-!
# Erasure

The module defines the erasure of the types of the syntax of TypeScript, which gives the JavaScript
of a module: it drops the annotations of the types of the parameters, of the constants, and of the
results, the type parameters and the type arguments, the assertions {lit}`as const`, the overloads
and the optional marks of the functions, the aliases of types, the interfaces, and the imports of
types alone, and keeps every other node as it stands.

## Implementation Notes

The erasure is a function on the syntax rather than a mode of the printer, so the JavaScript that
the printer writes is the text of a module of the syntax, and a theorem speaks of the erased module.

The syntax admits only the TypeScript that erasure removes without a trace, as the option
{lit}`erasableSyntaxOnly` of the configuration of TypeScript requires: it holds no enumeration, no
namespace that holds values, and no property of a class that a parameter declares, each of which
TypeScript compiles into JavaScript of its own, so the erasure removes nodes and adds none.

An import whose names are all types alone keeps its specifier and no name, as the strippers of the
types of TypeScript keep the import of a module, which may run code of its own as JavaScript loads
it, while an import of types alone as a whole goes.
-/

@[expose] public section

namespace Translator.Target.JavaScript

/-- Gives a parameter without the annotation of its type. -/
def Parameter.erase : Parameter → Parameter
  | .mk binding _ => .mk binding none

mutual

/-- Gives an expression without its types. -/
def Expression.erase : Expression → Expression
  | .identifier name => .identifier name
  | .symbol symbol => .symbol symbol
  | .literal literal => .literal literal
  | .member object name => .member object.erase name
  | .element object index => .element object.erase index.erase
  | .call callee arguments => .call callee.erase (Expression.eraseAll arguments)
  | .instantiation expression _ => expression.erase
  | .arrow _ parameters layout _ body =>
    .arrow [] (parameters.map Parameter.erase) layout none body.erase
  | .object properties => .object (Property.eraseAll properties)
  | .array elements => .array (Expression.eraseAll elements)
  | .not operand => .not operand.erase
  | .parenthesized expression => .parenthesized expression.erase
  | .asConst expression => expression.erase
  | .binary operator left right => .binary operator left.erase right.erase
  | .conditional condition whenTrue whenFalse =>
    .conditional condition.erase whenTrue.erase whenFalse.erase

/-- Gives expressions without their types, in order. -/
def Expression.eraseAll : List Expression → List Expression
  | [] => []
  | expression :: rest => expression.erase :: Expression.eraseAll rest

/-- Gives a property without its types. -/
def Property.erase : Property → Property
  | .mk documentation name value => .mk documentation name value.erase
  | .computed key value => .computed key value.erase
  | .spread expression => .spread expression.erase
  | .method name value => .method name value.erase

/-- Gives properties without their types, in order. -/
def Property.eraseAll : List Property → List Property
  | [] => []
  | property :: rest => property.erase :: Property.eraseAll rest

/-- Gives the body of an arrow function without its types. -/
def Body.erase : Body → Body
  | .expression expression => .expression expression.erase
  | .block statements => .block (Statement.eraseAll statements)

/-- Gives a statement without its types, or none where the statement is a type alone. -/
def Statement.erase : Statement → Option Statement
  | .constant documentation exported name _ value =>
    some (.constant documentation exported name none value.erase)
  | .typeAlias .. | .interface .. => none
  | .expression documentation expression => some (.expression documentation expression.erase)
  | .returnIf condition => some (.returnIf condition.erase)
  | .returnWhen condition value => some (.returnWhen condition.erase value.erase)
  | .«return» value => some (.return value.erase)
  | .function documentation exported name _ _ parameters _ _ statements =>
    some (.function documentation exported name [] [] (parameters.map Parameter.erase) false none
      (Statement.eraseAll statements))
  | .exportAs binding name => some (.exportAs binding name)
  | .exportNamespace name path => some (.exportNamespace name path)

/-- Gives statements without their types, in order, without the statements that are types
alone. -/
def Statement.eraseAll : List Statement → List Statement
  | [] => []
  | statement :: rest => match statement.erase with
    | some erased => erased :: Statement.eraseAll rest
    | none => Statement.eraseAll rest

end

/-- Gives an import without the names that it takes as types alone, or none where it takes types
alone as a whole. -/
def Import.erase : Import → Option Import
  | .named true .. | .namespaced true .. => none
  | .named false names specifier => some (.named false (names.filter (!·.typeOnly)) specifier)
  | .namespaced false name specifier => some (.namespaced false name specifier)

/-- Gives a module without its types: its header, the imports that take values in their groups,
without the groups that no such import is left in, and its statements without their types. -/
def Module.erase (module : Module) : Module where
  header := module.header
  imports := (module.imports.map (·.filterMap Import.erase)).filter (!·.isEmpty)
  statements := Statement.eraseAll module.statements

end Translator.Target.JavaScript
