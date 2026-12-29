/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Core.Declaration
public import Translator.Target.Python.Name
public import Translator.Target.Python.Refusal
public import Translator.Target.Python.Rule

/-!
# Lowering

The module defines the Python that a module of the core takes: the expression of a term, the
assignments and the returned expression of a body, the function of a declaration, and the module of
its functions.

## Implementation Notes

A binding becomes an assignment where nothing but bindings stand around it, and refuses inside an
expression, as an assignment of Python is a statement.

A function calls the functions that the module defines before it alone, so the lowering carries the
functions that it has written, the last first.
-/

@[expose] public section

namespace Translator.Target.Python

/-- The functions that a module has defined, each by its declaration, the last first. -/
abbrev Definitions := List (Lean.Name × Function)

/-- Gives the type of Python that a type of the core takes, or none where the target writes none. -/
def lowerType? : Core.TypeTerm → Option TypeExpression
  | .boolean => some .boolean
  | .natural | .integer => some .integer
  | .rational => some .fraction
  | _ => none

mutual

/-- Gives the expression that a term takes, given the functions that the module has defined. -/
def lowerTerm (definitions : Definitions) : Core.Term → Except Refusal Expression
  | .bound name => .ok (.identifier name)
  | .natural value | .number value => .ok (.integer value)
  | .global reference [] arguments =>
    match lowerTerms definitions arguments with
    | .error refusal => .error refusal
    | .ok written => match definitions.lookup reference with
      | none => .error (.undefinedFunction reference)
      | some function =>
        if function.parameters.length = written.length then .ok (.call function.name written)
        else .error (.argumentCount reference)
  | .primitive primitive arguments =>
    match lowerTerms definitions arguments with
    | .error refusal => .error refusal
    | .ok written => match (Language.python.rule primitive).write? written with
      | none => .error (.unwrittenPrimitive primitive.word)
      | some expression => .ok expression
  | _ => .error .unwrittenTerm

/-- Gives the expressions that terms take in order. -/
def lowerTerms (definitions : Definitions) : List Core.Term → Except Refusal (List Expression)
  | [] => .ok []
  | term :: rest =>
    match lowerTerm definitions term, lowerTerms definitions rest with
    | .ok expression, .ok expressions => .ok (expression :: expressions)
    | .error refusal, _ | _, .error refusal => .error refusal

end

/-- Gives the assignments and the returned expression that the term of a body takes. -/
def lowerBody (definitions : Definitions) :
    Core.Term → Except Refusal (List (String × Expression) × Expression)
  | .bind name value body =>
    match lowerTerm definitions value, lowerBody definitions body with
    | .ok assigned, .ok (assignments, returned) => .ok ((name, assigned) :: assignments, returned)
    | .error refusal, _ | _, .error refusal => .error refusal
  | term =>
    match lowerTerm definitions term with
    | .ok returned => .ok ([], returned)
    | .error refusal => .error refusal

/-- Gives the definition of a function by its declaration where Python defines the function as it
stands after the functions of a module, or refuses where a name of the function is no name of a
binding, names two parameters, or hides a function of the module. -/
def checked (definitions : Definitions) (declaration : Lean.Name) (function : Function) :
    Except Refusal (Lean.Name × Function) :=
  match (function.name :: function.locals).find? (!isBindable ·) with
  | some name => .error (.unbindableName declaration name)
  | none =>
    if function.parameterNames.Nodup then
      match (function.name :: function.locals).find? ((definitions.map (·.2.name)).contains ·) with
      | some name => .error (.definedName declaration name)
      | none => .ok (declaration, function)
    else .error (.repeatedParameter declaration)

/-- Gives the definition that a declaration takes, given the name of every declaration in Python and
the functions that the module has defined. -/
def lowerDeclaration (nameOf : Lean.Name → String) (definitions : Definitions) :
    Core.Declaration Core.TypeTerm Core.Argument → Except Refusal (Lean.Name × Function)
  | .function declaration documentation [] [] none (.function [] parameters result) (some body) =>
    match parameters.mapM fun | .mk _ type => lowerType? type, lowerType? result with
    | some types, some resultType =>
      if types.length = body.parameters.length then
        match lowerBody definitions body.term with
        | .error refusal => .error refusal
        | .ok (assignments, returned) => checked definitions declaration
          { documentation := documentation.text, addresses := documentation.addresses
            name := nameOf declaration, parameters := body.parameters.zip types
            result := resultType, assignments, value := returned }
      else .error (.bodyParameters declaration)
    | _, _ => .error (.unwrittenType declaration)
  | declaration => .error (.unwrittenDeclaration declaration.declaration)

/-- Gives the functions that a module has defined after declarations, given those before them. -/
def lowerDeclarations (nameOf : Lean.Name → String) :
    Definitions → List (Core.Declaration Core.TypeTerm Core.Argument) →
      Except Refusal Definitions
  | definitions, [] => .ok definitions
  | definitions, declaration :: rest =>
    match lowerDeclaration nameOf definitions declaration with
    | .error refusal => .error refusal
    | .ok definition => lowerDeclarations nameOf (definition :: definitions) rest

/-- Gives the module of Python that a module of the core takes, given the name of every declaration
in Python and the text of the comment that opens the file. -/
def lowerModule (nameOf : Lean.Name → String) (header : String)
    (module : Core.Module Core.TypeTerm Core.Argument) : Except Refusal Module :=
  match lowerDeclarations nameOf [] module.declarations with
  | .error refusal => .error refusal
  | .ok definitions => .ok { header, functions := (definitions.map (·.2)).reverse }

end Translator.Target.Python
