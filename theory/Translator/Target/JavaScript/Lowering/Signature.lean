/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Lowering.Type

import Translator.Target.JavaScript.Lowering.Polarity

/-!
# Signature

The module defines the signature of a function in TypeScript and the type parameter that it and
every other declaration takes: a type parameter constrained as the runtime constrains a functor or
a type constructor where it is one, with its default value; the channels {lit}`E` and {lit}`R` of
the streams and the computations that a function takes, which it passes on to those it gives, where
the types of the runtime name them; the signature without its last parameter, which gives a function
of a stream, where its last parameter is a stream, so that a stream pipes into the function; and the
signature without its first parameter, where the function is an operation on a type, a function of
two or more parameters whose first parameter has the type of its result or another type of the same
declaration.

## Implementation Notes

The signature without its first parameter takes the type parameters that the other parameters
name, and the function it gives takes the rest, which the first parameter alone names, so that the
type of a value that pipes into it gives them.
-/

public section

namespace Translator.Target.JavaScript

/-- Gives the type parameter of TypeScript that a type parameter of the core takes with a variance,
constrained as the runtime constrains one where it is a functor or a type constructor, and with its
default value. -/
def typeParameterOf (context : Context) (variance : JavaScript.Variance)
    (parameter : Core.TypeParameter Core.Argument) : JavaScript.TypeParameter :=
  .mk variance parameter.name
    (if parameter.kind == .type then none
      else some context.runtime.types.typeConstructor)
    (parameter.default.map (lowerArgument context))

/-- Gives the declaration or the constant of Lean that heads a type, where one heads it, so that
two types of the same declaration tell themselves apart from every other. -/
def headOf : Core.TypeTerm → Option String
  | .rational => some "Rat"
  | .string => some "String"
  | .boolean => some "Bool"
  | .unit => some "PUnit"
  | .character => some "Char"
  | .natural => some "Nat"
  | .integer => some "Int"
  | .ordering => some "Ordering"
  | .option _ => some "Option"
  | .array _ => some "Array"
  | .stream _ => some "Stream'"
  | .sequence _ => some "Stream'.Seq"
  | .product .. => some "Prod"
  | .sum .. => some "Sum"
  | .computation .. => some "ReaderT"
  | .computationStream .. => some "MonadicStream"
  | .resumption .. => some "Resumption"
  | .computationResumption .. => some "MonadicResumption"
  | .declared declaration _ => some declaration.toString
  | .parameter _ | .lambdaParameter | .record .. | .object .. | .function .. | .morphism .. => none

/-- The form that a function takes in TypeScript: one signature, a second signature without its
last parameter where its last parameter is a stream, or a second signature without its first
parameter where it is an operation on a type, so that a pipe applies the function. -/
inductive FunctionForm where
  /-- One signature. -/
  | plain
  /-- A second signature without the last parameter, a stream. -/
  | pipeable
  /-- A second signature without the first parameter, the operand of an operation on a type. -/
  | dual
  deriving Repr, DecidableEq

/-- Gives the form that a function of its parameters and its result takes in TypeScript: a second
signature without its last parameter where the parameter is a stream, a second signature without its
first parameter where the function has more than one parameter and the first is of the type of the
result or of the same declaration, and one signature otherwise. -/
def formOf (parameters : List Core.NamedType) (result : Core.TypeTerm) : FunctionForm :=
  match parameters with
  | [] => .plain
  | first :: rest =>
    let firstType := match first with | .mk _ type => type
    let isStream := fun (type : Core.NamedType) ↦ match type with
      | .mk _ (.stream _) | .mk _ (.sequence _) => true
      | _ => false
    if parameters.getLast?.any isStream then .pipeable
    else if !rest.isEmpty &&
        (firstType == result || (headOf firstType).isSome && headOf firstType == headOf result)
    then .dual
    else .plain

/-- Gives the form that a function of its parameters and its result takes in a runtime: that of its
signature where a pipe applies the functions of the runtime, and one signature otherwise. -/
def formIn (runtime : Runtime) (parameters : List Core.NamedType) (result : Core.TypeTerm) :
    FunctionForm :=
  if runtime.pipes then formOf parameters result else .plain

/-- Gives a type of TypeScript with every reference to a type parameter of a name replaced, within
the depth that the fuel allows. -/
def substitute (name : String) (replacement : JavaScript.TypeExpression) :
    Nat → JavaScript.TypeExpression → JavaScript.TypeExpression
  | 0, type => type
  | fuel + 1, type =>
    let replace := substitute name replacement fuel
    match type with
    | .reference (.identifier identifier) [] => if identifier == name then replacement else type
    | .reference typeName arguments => .reference typeName (arguments.map replace)
    | .indexed object index => .indexed (replace object) (replace index)
    | .tuple elements => .tuple (elements.map replace)
    | .object members =>
      .object (members.map fun member ↦ match member with
        | .property documentation memberName memberType =>
          .property documentation memberName (replace memberType)
        | .computed key memberType => .computed key (replace memberType)
        | .call typeParameters parameters result =>
          .call typeParameters (parameters.map fun parameter ↦ match parameter with
            | .mk binding parameterType => .mk binding (parameterType.map replace))
            (replace result))
    | .function typeParameters parameters result =>
      .function typeParameters (parameters.map fun parameter ↦ match parameter with
        | .mk binding parameterType => .mk binding (parameterType.map replace)) (replace result)
    | .union members => .union (members.map replace)
    | .intersection members => .intersection (members.map replace)
    | .predicate parameter predicated => .predicate parameter (replace predicated)
    | .extraction checked generic arguments chosen =>
      .extraction (replace checked) generic arguments chosen
    | .keyword _ | .literal _ | .this | .query _ => type

/-- Tells whether a type of TypeScript names a type parameter of a name, within the depth that the
fuel allows. -/
def namesParameter (name : String) (fuel : Nat) (type : JavaScript.TypeExpression) : Bool :=
  substitute name (.keyword .never) fuel type != type

/-- The signature of a function in TypeScript: its type parameters, each constrained where it is a
monad and with its default where it is a channel of a stream, its parameters, its result, and the
names of the type parameters that every parameter names, in the order of the parameters. -/
structure Signature where
  /-- The type parameters. -/
  typeParameters : List JavaScript.TypeParameter
  /-- The parameters. -/
  parameters : List JavaScript.Parameter
  /-- The result. -/
  result : JavaScript.TypeExpression
  /-- The names of the type parameters that every parameter names. -/
  named : List (List String)
  /-- The names of the channels that every parameter takes. -/
  channels : List (List String)

/-- Gives the names of the channels that a parameter of a function takes at its position among the
parameters that take channels: {lit}`E` and {lit}`R` for the first, {lit}`E2` and {lit}`R2` for the
second, and so on. -/
def channelNamesOf (index : Nat) : String × String :=
  if index == 0 then ("E", "R") else (s!"E{index + 1}", s!"R{index + 1}")

/-- Gives the signature in TypeScript of a function of the core by its type parameters, the monad
that it is written at, and its signature. A stream carries the channels {lit}`E` and {lit}`R`, and
the monad of the computations its failures and its requirements, which every parameter that names
them takes apart, {lit}`E` and {lit}`R` for the first, {lit}`E2` and {lit}`R2` for the second, and
so on, with the default {lit}`never` for a stream, and which the result takes the unions of, so that
a function passes the channels of what it takes on to what it gives, while a result whose channels
no parameter names takes them as type parameters of its own, {lit}`never` by default. A monad that
is a type parameter is constrained as a type constructor, after every other type parameter. -/
def signatureOf (context : Context) (typeParameters : List String)
    (monad : Option Core.FunctionMonad) (signature : Core.TypeTerm) : Signature :=
  let (parameters, result) := parametersAndResultOf signature
  let isStream := fun (type : Core.TypeTerm) ↦ match type with
    | .stream _ | .sequence _ => true
    | _ => false
  let lowering := { context with channels := parameters.any fun | .mk _ type => isStream type }
  let (failure, requirements) := match monad with
    | some (.computation failure requirements) => (failure, requirements)
    | _ => ("E", "R")
  let fuel := 256
  let lowered := parameters.map fun | .mk name type => (name, type, lowerType lowering type)
  -- The parameters that name a channel, each with its position among them.
  let channelled := (lowered.filter fun (_, _, written) ↦
    namesParameter failure fuel written || namesParameter requirements fuel written).map (·.1)
  let channelsOf := fun (name : String) ↦ (channelled.idxOf? name).map channelNamesOf
  let rename := fun (name : String) (type : JavaScript.TypeExpression) ↦
    match channelsOf name with
    | some (failureName, requirementsName) =>
      substitute requirements (.reference (.identifier requirementsName) []) fuel
        (substitute failure (.reference (.identifier failureName) []) fuel type)
    | none => type
  let unionOf := fun (names : List String) ↦ match names with
    | [single] => JavaScript.TypeExpression.reference (.identifier single) []
    | names => .union (names.map fun name ↦ .reference (.identifier name) [])
  let pairs := (List.range channelled.length).map channelNamesOf
  let resultType := if pairs.isEmpty then lowerType lowering result else
    substitute requirements (unionOf (pairs.map (·.2))) fuel
      (substitute failure (unionOf (pairs.map (·.1))) fuel (lowerType lowering result))
  let ordinary := typeParameters.filter fun name ↦
    !(monad matches some (.computation ..) && (name == failure || name == requirements)) &&
      !(monad == some (.parameter name))
  let monadParameters := match monad with
    | some (.parameter name) =>
      [JavaScript.TypeParameter.mk .inferred name
        (some context.runtime.types.typeConstructor) none]
    | _ => []
  let channels := (lowered.filter fun (name, _, _) ↦ channelled.contains name).flatMap
    fun (name, type, _) ↦
      let (failureName, requirementsName) := (channelsOf name).getD ("E", "R")
      let default := if isStream type then some (.keyword .never) else none
      [JavaScript.TypeParameter.mk .inferred failureName none default,
        .mk .inferred requirementsName none default]
  -- A result in the monad of the computations whose channels no parameter names, such as the machine
  -- of a function, takes them as type parameters of its own, `never` by default, as nothing that it
  -- takes may fail or need services.
  let unnamed := if monad matches some (.computation ..) && channelled.isEmpty &&
      (namesParameter failure fuel resultType || namesParameter requirements fuel resultType) then
      [JavaScript.TypeParameter.mk .inferred failure none (some (.keyword .never)),
        .mk .inferred requirements none (some (.keyword .never))]
    else []
  { typeParameters := ordinary.map (fun name ↦ .mk .inferred name none none) ++ monadParameters ++
      channels ++ unnamed
    parameters := lowered.map fun (name, _, written) ↦
      .mk (.identifier name) (some (rename name written))
    result := resultType
    named := lowered.map fun (name, type, _) ↦
      (typeParameters.filter fun parameter ↦
        !(monad matches some (.computation ..) &&
          (parameter == failure || parameter == requirements)) &&
          TypeTerm.mentions parameter type) ++
        ((channelsOf name).map fun (failureName, requirementsName) ↦
          [failureName, requirementsName]).getD []
    channels := lowered.map fun (name, _, _) ↦
      ((channelsOf name).map fun (failureName, requirementsName) ↦
        [failureName, requirementsName]).getD [] }

/-- Gives the type parameters of a signature that some of its parameters name, in their order. -/
def namedBy (signature : Signature) (parameters : List (List String)) :
    List JavaScript.TypeParameter :=
  signature.typeParameters.filter fun | .mk _ name _ _ => parameters.any (·.contains name)

/-- Gives the declaration of TypeScript of the signature of a function: a type alias of its function
type, or an interface with the signature and the signature without its last parameter where its
last parameter is a stream, or without its first parameter where it is an operation on a type, as
{name}`signatureOf` gives its parameters and its channels. -/
def functionStatementOf (context : Context) (documentation : JavaScript.Documentation)
    (name : String) (typeParameters : List String) (monad : Option Core.FunctionMonad)
    (signature : Core.TypeTerm) : JavaScript.Statement :=
  let (parameters, result) := parametersAndResultOf signature
  let written := signatureOf context typeParameters monad signature
  let functionType := JavaScript.Statement.typeAlias (some documentation) true name []
    (.function written.typeParameters written.parameters written.result)
  match formIn context.runtime parameters result with
  | .plain => functionType
  | .pipeable =>
    -- The function that waits for the stream takes the channels of the stream.
    let inner := namedBy written written.channels.getLast?.toList
    .interface (some documentation) true name [] none
      [.call written.typeParameters written.parameters written.result,
        .call (written.typeParameters.filter (!inner.contains ·)) written.parameters.dropLast
          (.function inner written.parameters.getLast?.toList written.result)]
  | .dual =>
    let outer := namedBy written written.named.tail
    .interface (some documentation) true name [] none
      [.call written.typeParameters written.parameters written.result,
        .call outer written.parameters.tail
          (.function (written.typeParameters.filter (!outer.contains ·))
            written.parameters.head?.toList written.result)]

end Translator.Target.JavaScript
