/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Core.Type
public import Translator.Source.Lean.Rule
public import Translator.Source.Lean.Tree
public import Translator.Source.Lean.Refusal

/-!
# Type

The module defines the translation of the tree of a type of the theory into a type of the core, a
type constructor, a signature, and a type that is a type of data, by the formers that the rules of the translator
give the constants of Lean, such as the rational numbers for {name}`Rat` and the options for
{name}`Option`, and by the form of the tree otherwise: a type parameter as itself, a declaration
that the theory gives a counterpart by its name and its arguments, an object of a functor or a
type constructor that is a parameter as its application, an object of a functor whose declaration
names its fields as a product presented by the declaration, a morphism as a morphism, a function
type as a function, and an implicit type as a type parameter of the function that follows it.
Every other tree refuses with the reason.

## Implementation Notes

The translation names no constant of Lean, as the rules of {module}`Translator.Source.Lean.Rule`,
which resolve every constant when the theory compiles, give it the former of every constant. A
former gives a type of data where it forms one: the rational numbers, the strings, the booleans,
and the options and the arrays of a type of data.

A parameter that the source leaves unnamed takes {lit}`f` where it is a morphism, as Mathlib names
a morphism, and the name Lean gives it otherwise, such as {lit}`a`.

The arguments of a declaration keep the order of the binders, every one of them, also one that
equals the default value of its parameter, as a target orders them and leaves out the ones that
it takes at their defaults. Every argument is translated in that order, so the first argument
without a translation gives the refusal.

A binary sum translates its right summand before its left one, and a computation that reads
requirements its success, its failure, and its requirements in that order, as the target writes
them in that order. A stream in a monad takes a type at the monad of Effect alone, the stream of
the effects of its failures and its requirements, as the declaration that states the monad gives
them, and so does a resumption in a monad, the resumption of those effects.
-/

public section

namespace Translator.Source.Lean

/-- What a translation of a tree knows beyond the tree: the rules of the translator, as the record
of {module}`Translator.Source.Lean.Rule` gives them, and the declaration that labels the identity
functor, the functor of the identity monad, where the theory gives one a counterpart. -/
structure ToCore.Context where
  /-- The rules of the translator. -/
  rules : List Translator.Source.Lean.Rule
  /-- The declaration that labels the identity functor. -/
  identity : Option Lean.Name
  /-- The declaration that states the monad of Effect, where the theory gives one a counterpart. -/
  effect : Option Lean.Name := none

mutual

/-- Gives the type of the core that a tree takes, or refuses with the reason. -/
def Tree.toType (context : ToCore.Context) : Tree → Except Refusal Core.TypeTerm
  | .parameter name _ => pure (.parameter name)
  | .lambdaParameter _ => pure .lambdaParameter
  | .constant name arguments _ =>
    match Translator.Source.Lean.Rule.formerOf? context.rules name, arguments with
    | some .rational, [] => pure .rational
    | some .string, [] => pure .string
    | some .boolean, [] => pure .boolean
    | some .unit, [] => pure .unit
    | some .character, [] => pure .character
    | some .natural, [] => pure .natural
    | some .integer, [] => pure .integer
    | some .ordering, [] => pure .ordering
    | some .option, [element] => return .option (← element.toType context)
    | some .array, [element] => return .array (← element.toType context)
    | some .stream, [element] => return .stream (← element.toType context)
    | some .sequence, [element] => return .sequence (← element.toType context)
    | some .product, [first, second] => do
      let first ← first.toType context
      return .product first (← second.toType context)
    | some .sum, [left, right] => do
      let right ← right.toType context
      return .sum (← left.toType context) right
    | some .reader, [requirements, .constant except [failure] _, success] =>
      -- A computation reads its requirements in the monad of a result that may fail.
      if Translator.Source.Lean.Rule.formerOf? context.rules except == some .except then do
        let success ← success.toType context
        let failure ← failure.toType context
        return .computation success failure (← requirements.toType context)
      else throw (.notExported name)
    -- A stream in a monad is a stream of effects at the monad of Effect, as the theory states the
    -- monad or as it unfolds, and has no type at any other monad.
    | some .monadicStream,
        [monad@(.declared reference _ [.mk failure _, .mk requirements _] _), element] =>
      if context.effect == some reference then do
        let element ← element.toType context
        let failure ← failure.toType context
        return .computationStream element failure (← requirements.toType context)
      else throw (Refusal.foreignMonadicStream monad.source)
    | some .monadicStream,
        [monad@(.constant reader [requirements, .constant except [failure] _] _), element] =>
      if Translator.Source.Lean.Rule.formerOf? context.rules reader == some Core.Former.reader &&
          Translator.Source.Lean.Rule.formerOf? context.rules except ==
            some Core.Former.except then do
        let element ← element.toType context
        let failure ← failure.toType context
        return .computationStream element failure (← requirements.toType context)
      else throw (Refusal.foreignMonadicStream monad.source)
    | some .monadicStream, [monad, _] => throw (Refusal.foreignMonadicStream monad.source)
    | some .resumption, [element, result] => do
      let element ← element.toType context
      return .resumption element (← result.toType context)
    -- A resumption in a monad is a resumption of effects at the monad of Effect, as a stream in a
    -- monad is.
    | some .monadicResumption,
        [monad@(.declared reference _ [.mk failure _, .mk requirements _] _), element,
          result] =>
      if context.effect == some reference then do
        let element ← element.toType context
        let result ← result.toType context
        let failure ← failure.toType context
        return .computationResumption element result failure (← requirements.toType context)
      else throw (Refusal.foreignMonadicResumption monad.source)
    | some .monadicResumption,
        [monad@(.constant reader [requirements, .constant except [failure] _] _), element,
          result] =>
      if Translator.Source.Lean.Rule.formerOf? context.rules reader == some Core.Former.reader &&
          Translator.Source.Lean.Rule.formerOf? context.rules except ==
            some Core.Former.except then do
        let element ← element.toType context
        let result ← result.toType context
        let failure ← failure.toType context
        return .computationResumption element result failure (← requirements.toType context)
      else throw (Refusal.foreignMonadicResumption monad.source)
    | some .monadicResumption, [monad, _, _] =>
      throw (Refusal.foreignMonadicResumption monad.source)
    | _, _ => throw (.notExported name)
  | .declared reference _ arguments _ =>
    return .declared reference (← DeclaredArgument.toArguments context arguments)
  | .object functor object _ => do
    let constructor ← functor.toTypeConstructor context
    return .object constructor (← object.toType context)
  | .record reference fields _ =>
    return .record reference (← RecordField.toFields context fields)
  | .morphism domain codomain _ =>
    return .morphism (← domain.toType context) (← codomain.toType context)
  | .function parameters result _ => do
    let parameters ← FunctionParameter.toParameters context parameters
    match result with
    | .dependent name source => throw (.dependentResult source name)
    | .implicit name source | .generic name _ source => throw (.implicitParameter source name)
    | result => return .function [] parameters (← result.toType context)
  | .dependent name source => throw (.dependentResult source name)
  | .implicit name source => throw (.implicitParameter source name)
  | .generic name body source => do
    -- An implicit type takes a type parameter of the function that follows it, and of a morphism,
    -- as a function of that type parameter alone to the morphism.
    match ← body.toType context with
    | .function typeParameters parameters result =>
      return .function (name.toString :: typeParameters) parameters result
    | morphism@(.morphism ..) => return .function [name.toString] [] morphism
    | _ => throw (.noType source)
  | .other source => throw (.noType source)

/-- Gives the type constructor of the core that a tree takes, or refuses with the reason. -/
def Tree.toTypeConstructor (context : ToCore.Context) : Tree → Except Refusal Core.TypeConstructor
  | .parameter name _ => pure (.parameter name)
  | .constant name _ source =>
    match Translator.Source.Lean.Rule.formerOf? context.rules name, context.identity with
    | some .option, _ => pure .option
    | some .identity, some label => pure (.identity label)
    | some .identity, none => throw (.noIdentityLabel source)
    | _, _ => throw (.unexportedTypeLambda source name)
  | .declared reference _ arguments _ =>
    return .declared reference (← DeclaredArgument.toArguments context arguments)
  | .lambdaParameter source | .object _ _ source | .record _ _ source | .morphism _ _ source
  | .function _ _ source | .dependent _ source | .implicit _ source | .generic _ _ source
  | .other source => throw (.noTypeLambda source)

/-- Gives the arguments of the core that the arguments of a declaration take, in the order of the
binders, or refuses with the reason of the first without one. -/
def DeclaredArgument.toArguments (context : ToCore.Context) :
    List DeclaredArgument → Except Refusal (List Core.Argument)
  | [] => pure []
  | .mk tree constructor :: rest => do
    let argument ← if constructor then Core.Argument.typeConstructor <$> tree.toTypeConstructor context
      else Core.Argument.type <$> tree.toType context
    return argument :: (← DeclaredArgument.toArguments context rest)

/-- Gives the fields of a product of the core that the fields of a record take, or refuses with
the reason of the first without one. -/
def RecordField.toFields (context : ToCore.Context) :
    List RecordField → Except Refusal (List Core.NamedType)
  | [] => pure []
  | .mk name tree :: rest => do
    let field := Core.NamedType.mk name (← tree.toType context)
    return field :: (← RecordField.toFields context rest)

/-- Gives the parameters of a function of the core that the parameters of a function type take,
named by their binders, or refuses with the reason of the first without one. -/
def FunctionParameter.toParameters (context : ToCore.Context) :
    List FunctionParameter → Except Refusal (List Core.NamedType)
  | [] => pure []
  | .mk name domain source :: rest => do
    if name.isAnonymous then throw (.unnamedParameter source)
    let parameterName := match domain with
      | .morphism .. => if name.hasMacroScopes then "f" else name.eraseMacroScopes.toString
      | _ => name.eraseMacroScopes.toString
    let parameter := Core.NamedType.mk parameterName (← domain.toType context)
    return parameter :: (← FunctionParameter.toParameters context rest)

end

/-- Gives the parameters and the result of the core that the signature of a function takes, or
refuses with the reason: the parameters and the result of a function type, and no parameters and
the type itself otherwise. -/
def Tree.toSignature (context : ToCore.Context) (tree : Tree) :
    Except Refusal (List Core.NamedType × Core.TypeTerm) :=
  match tree with
  | .generic name _ source => throw (.implicitParameter source name)
  | .function .. => do
    match ← tree.toType context with
    | .function _ parameters result => return (parameters, result)
    | result => return ([], result)
  | tree => return ([], ← tree.toType context)

/-- Gives the type of the core that a tree takes where it is a type of data, or refuses with the
reason: a function type is none, a declaration that the theory gives a counterpart is one where it
is a structure of data or a refinement, and every other type is one where a rule gives it. -/
def Tree.toDataType (context : ToCore.Context) : Tree → Except Refusal Core.TypeTerm
  | .function _ _ source | .dependent _ source | .implicit _ source | .generic _ _ source =>
    throw (.functionNotData source)
  | .constant name arguments source =>
    match Translator.Source.Lean.Rule.formerOf? context.rules name, arguments with
    | some .rational, [] => pure .rational
    | some .string, [] => pure .string
    | some .boolean, [] => pure .boolean
    | some .option, [element] => return .option (← element.toDataType context)
    | some .array, [element] => return .array (← element.toDataType context)
    | _, [] => throw (.notExported name)
    | _, _ => throw (.notData source)
  | .declared declaration data [] _ =>
    if data then pure (.declared declaration []) else throw (.declarationNotData declaration)
  | tree => throw (.notData tree.source)

end Translator.Source.Lean
