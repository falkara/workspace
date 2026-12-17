/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Design.Palette.Primitive.Refusal
public import Translator.Target.JavaScript.Effect.Parameter

/-!
# Type

The module defines the types of a primitive, which type every port and every parameter of the
primitive, and the type of a primitive that a type of the core takes, one to one: a
type parameter as a variable, the rational numbers, the integers, the booleans, the orderings, the
strings, the type of one value, a product without a presentation as a pair, a product with a
presentation as a record named after the declaration that presents it, an infinite stream, a
sequence, a declaration of the theory with its arguments, and a function, for a function and for a
morphism of the category of types, while every other type of the core refuses with the kind of the
type.

## Implementation Notes

The object of a type constructor at a type is the type itself where the constructor is the identity
or a type parameter at the identity, as every primitive is stated at the identity monad, the
default value of the monad of every kind of system, and every other object refuses.

A declaration of the theory takes its arguments as the target Effect orders them, which leaves out
every last argument at the default value of its parameter, such as the identity monad of a kind of
system, as a primitive names every type as Effect does.
-/

public section

namespace Design.Primitive

open Translator Translator.Target

/-- A type of a primitive, the type of one of its ports or its parameters. -/
inductive TypeTerm where
  /-- A type parameter of a primitive by its name. -/
  | variable (name : String)
  /-- The rational numbers. -/
  | rational
  /-- The integers. -/
  | integer
  /-- The booleans. -/
  | boolean
  /-- The orderings. -/
  | ordering
  /-- The strings. -/
  | string
  /-- The type of one value. -/
  | unit
  /-- A pair by the types of its two components. -/
  | product (first second : TypeTerm)
  /-- A product by the name of the declaration that presents it and its fields, each by its name
  and its type. -/
  | record (name : String) (fields : List (String × TypeTerm))
  /-- The infinite streams of a type. -/
  | stream (element : TypeTerm)
  /-- The sequences of a type, streams that may end. -/
  | sequence (element : TypeTerm)
  /-- A declaration of the theory by its name with the types it is applied to. -/
  | declared (name : String) (arguments : List TypeTerm)
  /-- A function by the types of its parameters and of its result. -/
  | function (parameters : List TypeTerm) (result : TypeTerm)
  deriving Repr, BEq

variable (parametersOf : Lean.Name → List JavaScript.Effect.DeclaredParameter)

mutual

/-- Gives the type of a primitive that a type of the core takes, given what the target Effect
knows of the type parameters of every declaration, the name that every declaration of the theory
takes as a type, and the type parameters that a primitive takes at the identity, or refuses with
the declaration of the primitive and the kind of the type where no type of a primitive fits it. -/
def typeOf (nameOf : Lean.Name → String) (name : Lean.Name) (identities : List String) :
    Core.TypeTerm → Except Primitive.Refusal TypeTerm
  | .parameter parameter => pure (.variable parameter)
  | .rational => pure .rational
  | .integer => pure .integer
  | .boolean => pure .boolean
  | .ordering => pure .ordering
  | .string => pure .string
  | .unit => pure .unit
  | .product first second =>
    return .product (← typeOf nameOf name identities first) (← typeOf nameOf name identities second)
  | .record functor fields =>
    return .record (nameOf functor) (← fieldsOf nameOf name identities fields)
  | .stream element => return .stream (← typeOf nameOf name identities element)
  | .sequence element => return .sequence (← typeOf nameOf name identities element)
  | .declared declaration arguments =>
    return .declared (nameOf declaration)
      (← (JavaScript.Effect.orderedArgumentsOf (parametersOf declaration)
        (argumentsOf nameOf name identities arguments)).mapM id)
  | .function [] parameters result =>
    return .function ((← fieldsOf nameOf name identities parameters).map Prod.snd)
      (← typeOf nameOf name identities result)
  | .function .. => throw (.untyped name "a function with type parameters of its own")
  | .morphism domain codomain => do
    let parameter ← typeOf nameOf name identities domain
    -- A morphism to a function type takes the parameters of the function type after its own.
    match codomain, ← typeOf nameOf name identities codomain with
    | .function [] .., .function parameters result =>
      return .function (parameter :: parameters) result
    | _, result => return .function [parameter] result
  | .object (.identity _) argument => typeOf nameOf name identities argument
  | .object (.parameter constructor) argument =>
    if identities.contains constructor then typeOf nameOf name identities argument
    else throw (.untyped name "the object of a type constructor")
  | .object .. => throw (.untyped name "the object of a type constructor")
  | .lambdaParameter => throw (.untyped name "the object of a type lambda")
  | .character => throw (.untyped name "a character")
  | .natural => throw (.untyped name "a natural number")
  | .option _ => throw (.untyped name "an option")
  | .array _ => throw (.untyped name "an array")
  | .sum .. => throw (.untyped name "a sum")
  | .computation .. => throw (.untyped name "an effect")
  | .computationStream .. => throw (.untyped name "a stream of effects")
  | .resumption .. => throw (.untyped name "a resumption")
  | .computationResumption .. => throw (.untyped name "a resumption of effects")

/-- Gives the names and the types of a primitive that fields or parameters of the core take, in
order. -/
def fieldsOf (nameOf : Lean.Name → String) (name : Lean.Name) (identities : List String) :
    List Core.NamedType → Except Primitive.Refusal (List (String × TypeTerm))
  | [] => pure []
  | .mk field type :: rest =>
    return (field, ← typeOf nameOf name identities type) :: (← fieldsOf nameOf name identities rest)

/-- Gives the arguments of a declaration of the core, in order, each with the type of a primitive
that it takes, or with the refusal where it is a type constructor. -/
def argumentsOf (nameOf : Lean.Name → String) (name : Lean.Name) (identities : List String) :
    List Core.Argument → List (Core.Argument × Except Primitive.Refusal TypeTerm)
  | [] => []
  | .type type :: rest =>
    (.type type, typeOf nameOf name identities type) :: argumentsOf nameOf name identities rest
  | .typeConstructor constructor :: rest =>
    (.typeConstructor constructor,
      throw (.untyped name "a type constructor as an argument")) ::
      argumentsOf nameOf name identities rest

end

end Design.Primitive
