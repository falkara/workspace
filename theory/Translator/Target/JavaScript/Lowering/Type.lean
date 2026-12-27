/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Lowering.Naming
public import Translator.Target.JavaScript.Lowering.Parameter

import Translator.Target.JavaScript.Path
import Translator.Target.JavaScript.Name

/-!
# Type

The module defines the type of TypeScript that a type of the core takes: {lit}`string` for a string
and a character, {lit}`boolean` for a boolean, {lit}`number` for a natural number, {lit}`bigint`
for an integer, {lit}`void` for the type of one value, {lit}`ReadonlyArray` for an array, a
read-only tuple for a product without a presentation and a record for one with it, the name of a
declaration with its arguments, a function type for a function and for a morphism of the category of
types, which takes the parameters of the function type that it gives after its own, and for every
other type the one that the runtime realizes it by, such as {lit}`Stream.Stream` of Effect for a
stream; and the type that a type constructor takes: its name, the label of the identity functor, the
constructor of the options of the runtime, and the name of a declaration with its arguments.

A declaration takes its arguments in the order of TypeScript, which {lit}`Parameter` gives from
what the context knows of the type parameters of the declaration.

## Implementation Notes

A declaration takes its name in Pascal case, after the namespace of its module where another module
declares it, as a file imports every other module as a namespace, such as {lit}`Functor.Comp`.

A stream of a function that takes a stream carries the failure {lit}`E` and the requirements
{lit}`R` of the streams the function takes, where the context asks for the channels and the runtime
writes them, and its elements carry none.
-/

public section

namespace Translator.Target.JavaScript

/-- What a lowering of a type knows beyond the type: the theory of the package, after whose
namespace the modules take their paths, the module of the theory being written, whose declarations
take their names alone, the naming of every declaration of the theory, what the target knows of
the type parameters of every declaration, whether a stream carries the channels {lit}`E` and
{lit}`R`, and the runtime whose types it writes. -/
structure Context where
  /-- The namespace of the theory of the package. -/
  theory : Lean.Name
  /-- The module of the theory being written. -/
  mainModule : Lean.Name
  /-- The naming of a declaration of the theory, by the name of the declaration. -/
  namingOf : Lean.Name → Naming
  /-- What the target knows of the type parameters of a declaration of the theory, in their order,
  by the name of the declaration. -/
  parametersOf : Lean.Name → List DeclaredParameter
  /-- Whether a stream carries the channels {lit}`E` and {lit}`R`. -/
  channels : Bool
  /-- The runtime whose types the lowering writes. -/
  runtime : Runtime

/-- Gives the name of TypeScript that a declaration takes in a file of a module of the theory: its
words in Pascal case, as a symbol of its module where the module is another, which the file
imports as a namespace after the last word of the module. -/
def nameOf (context : Context) (declaration : Lean.Name) : JavaScript.TypeName :=
  let naming := context.namingOf declaration
  match naming.module with
  | .str _ last =>
    if naming.module == context.mainModule then
      .identifier (JavaScript.pascalCaseOf naming.words)
    else .symbol (.theory last (pathOf context.theory naming.module)
      (JavaScript.pascalCaseOf naming.words))
  | _ => .identifier (JavaScript.pascalCaseOf naming.words)

/-- Gives the name that the parameter of a morphism of the category of types takes where the
morphism is written as a function, given the domain of the morphism: the name of the domain where
it is a type parameter whose name is a word, such as {lit}`state` for {lit}`State`, and
{lit}`value` otherwise. -/
def morphismParameterNameOf : Core.TypeTerm → String
  | .parameter name => if name.all Char.isAlphanum then name.decapitalize else "value"
  | _ => "value"

/-- Gives the parameters and the result of a type as TypeScript writes it, where a morphism of the
category of types is a function: those of a function type without type parameters, the parameter of
the domain of a morphism followed by the parameters of the function type without type parameters
that it gives, and no parameters and the type itself otherwise. -/
def parametersAndResultOf : Core.TypeTerm → List Core.NamedType × Core.TypeTerm
  | .function [] parameters result => (parameters, result)
  | .morphism domain (.function [] parameters result) =>
    (.mk (morphismParameterNameOf domain) domain :: parameters, result)
  | .morphism domain codomain => ([.mk (morphismParameterNameOf domain) domain], codomain)
  | type => ([], type)

mutual

/-- Gives the type of TypeScript that a type of the core takes. -/
def lowerType (context : Context) : Core.TypeTerm → JavaScript.TypeExpression
  | .rational => context.runtime.types.rational
  | .string => .keyword .string
  | .boolean => .keyword .boolean
  | .unit => .keyword .void
  | .character => .keyword .string
  | .natural => .keyword .number
  | .integer => .keyword .bigint
  | .ordering => context.runtime.types.ordering
  | .parameter name => .reference (.identifier name) []
  | .lambdaParameter => context.runtime.types.lambdaParameter
  | .option element => context.runtime.types.option (lowerType context element)
  | .array element => .reference (.identifier "ReadonlyArray") [lowerType context element]
  | .stream element | .sequence element =>
    context.runtime.types.stream (lowerType { context with channels := false } element)
      (if context.channels then
        some (.reference (.identifier "E") [], .reference (.identifier "R") []) else none)
  | .product first second => .tuple [lowerType context first, lowerType context second]
  | .record _ fields =>
    .object ((fields.map (lowerNamedType context)).map fun (name, type) ↦ .property none name type)
  | .sum left right =>
    context.runtime.types.sum (lowerType context left) (lowerType context right)
  | .computation success failure requirements =>
    context.runtime.types.computation (lowerType context success) (lowerType context failure)
      (lowerType context requirements)
  | .computationStream element failure requirements =>
    context.runtime.types.computationStream (lowerType context element) (lowerType context failure)
      (lowerType context requirements)
  | .resumption element result =>
    context.runtime.types.resumption (lowerType context element) (lowerType context result)
  | .computationResumption element result failure requirements =>
    context.runtime.types.computationResumption (lowerType context element)
      (lowerType context result) (lowerType context failure) (lowerType context requirements)
  | .object constructor argument =>
    context.runtime.types.object (lowerTypeConstructor context constructor)
      (lowerType context argument)
  | .declared reference arguments =>
    .reference (nameOf context reference) (orderedArgumentsOf (context.parametersOf reference)
      (arguments.map fun argument ↦ (argument, lowerArgument context argument)))
  | .function typeParameters parameters result =>
    let generics := typeParameters.map fun name ↦
      JavaScript.TypeParameter.mk .inferred name none none
    -- A function of type parameters alone to a morphism takes the parameters of the morphism as
    -- its own.
    let written := (parameters.map (lowerNamedType context)).map fun (name, type) ↦
      JavaScript.Parameter.mk (.identifier name) (some type)
    match result, lowerType context result with
    | .morphism .., .function [] morphismParameters morphismResult =>
      if parameters.isEmpty then .function generics morphismParameters morphismResult
      else .function generics written (.function [] morphismParameters morphismResult)
    | _, lowered => .function generics written lowered
  | .morphism domain codomain =>
    let parameter := JavaScript.Parameter.mk (.identifier (morphismParameterNameOf domain))
      (some (lowerType context domain))
    -- A morphism to a function type takes the parameters of the function type after its own.
    match codomain, lowerType context codomain with
    | .function [] .., .function [] parameters result =>
      .function [] (parameter :: parameters) result
    | _, result => .function [] [parameter] result

/-- Gives the type of TypeScript that a type constructor of the core takes. -/
def lowerTypeConstructor (context : Context) : Core.TypeConstructor → JavaScript.TypeExpression
  | .parameter name => .reference (.identifier name) []
  | .identity label => .reference (nameOf context label) []
  | .option => context.runtime.types.optionConstructor
  | .declared reference arguments =>
    .reference (nameOf context reference) (orderedArgumentsOf (context.parametersOf reference)
      (arguments.map fun argument ↦ (argument, lowerArgument context argument)))

/-- Gives the type argument of TypeScript that an argument of the core takes. -/
def lowerArgument (context : Context) : Core.Argument → JavaScript.TypeExpression
  | .type type => lowerType context type
  | .typeConstructor constructor => lowerTypeConstructor context constructor

/-- Gives the name and the type of TypeScript that a field or a parameter of the core takes. -/
def lowerNamedType (context : Context) : Core.NamedType → String × JavaScript.TypeExpression
  | .mk name type => (name, lowerType context type)

end

end Translator.Target.JavaScript
