/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

meta import Mathlib.Init -- shake: keep

/-!
# Type

The module defines the types of the core of the translator, which neither the theory nor a target
dictates: the primitive types, the characters and the natural numbers among them, the type
parameters, the object of a type lambda, options, arrays, streams, sequences, products, records,
sums, computations, objects of type constructors, declarations of the theory with their arguments,
functions, and morphisms of the category of types, with the type constructors and the arguments
they take.

## Implementation Notes

A record is a type of its own beside a product, as the object of a functor that is a product and
any other product are one type in Lean, but the declaration of the functor names the fields of its
object, which a target may write by those names.

An infinite stream and a sequence, which may end, are types of their own, so a target tells them
apart even where it writes both alike. A stream in the monad of the computations that read
requirements and may fail is a type of its own as well, with the failure and the requirements of
its computations, as a target that writes the monad as computations of its own writes such a stream
as a stream of them.

A morphism of the category of types is a type of its own beside a function type, as Lean tells
{lit}`X ⟶ Y` from {lit}`X → Y`, so a target that is Lean writes each back as it was read, while
every other target writes a morphism as a function, which takes the parameters of the function type
that the morphism gives after its own.

A declaration of the theory takes every argument, in the order of its type parameters, also one
that equals the default value of its parameter, as the order in which a target writes the
arguments, the arguments that it leaves out, and the polarities at which a declaration takes an
argument are what a target knows of the declaration, not a part of the type.

The types, the type constructors, and the arguments derive {name}`BEq` in place of
{name}`DecidableEq`, as Lean derives no decidable equality for an inductive type nested in a list.
-/

public section

namespace Translator.Core

mutual

/-- A type of the core. -/
inductive TypeTerm where
  /-- The rational numbers. -/
  | rational
  /-- The strings. -/
  | string
  /-- The booleans. -/
  | boolean
  /-- The type of one value. -/
  | unit
  /-- The characters, the code points of Unicode. -/
  | character
  /-- The natural numbers. -/
  | natural
  /-- The integers. -/
  | integer
  /-- A type parameter by its name. -/
  | parameter (name : String)
  /-- The object of a type lambda, the type it maps. -/
  | lambdaParameter
  /-- The options of a type. -/
  | option (element : TypeTerm)
  /-- The finite arrays of a type. -/
  | array (element : TypeTerm)
  /-- The infinite streams of a type. -/
  | stream (element : TypeTerm)
  /-- The sequences of a type, streams that may end. -/
  | sequence (element : TypeTerm)
  /-- A binary product. -/
  | product (first second : TypeTerm)
  /-- A record, the object of a functor of the theory that is a product, by the declaration of the
  functor and the fields that the declaration names. -/
  | record (declaration : Lean.Name) (fields : List NamedType)
  /-- A binary sum, whose right summand is the one a computation goes on with. -/
  | sum (left right : TypeTerm)
  /-- A computation that reads requirements and either fails or succeeds. -/
  | computation (success failure requirements : TypeTerm)
  /-- A stream whose elements come one computation after another, each of which reads
  requirements and may fail. -/
  | computationStream (element failure requirements : TypeTerm)
  /-- A resumption, a stream of outputs that may end in a result. -/
  | resumption (element result : TypeTerm)
  /-- A resumption whose steps come one computation after another, each of which reads
  requirements and may fail. -/
  | computationResumption (element result failure requirements : TypeTerm)
  /-- The object of a type constructor at a type. -/
  | object (typeConstructor : TypeConstructor) (argument : TypeTerm)
  /-- A declaration of the theory with its arguments, in the order of its type parameters. -/
  | declared (declaration : Lean.Name) (arguments : List Argument)
  /-- A function by its type parameters, its parameters, and its result. -/
  | function (typeParameters : List String) (parameters : List NamedType) (result : TypeTerm)
  /-- A morphism of the category of types by its domain and its codomain. -/
  | morphism (domain codomain : TypeTerm)

/-- A type constructor of the core. -/
inductive TypeConstructor where
  /-- A type constructor that is a parameter, by its name. -/
  | parameter (name : String)
  /-- The identity, by the declaration that labels the identity functor. -/
  | identity (label : Lean.Name)
  /-- The options. -/
  | option
  /-- A declaration of the theory with its arguments, in the order of its type parameters. -/
  | declared (declaration : Lean.Name) (arguments : List Argument)

/-- An argument of a declaration, a type or a type constructor. -/
inductive Argument where
  /-- A type. -/
  | type (type : TypeTerm)
  /-- A type constructor. -/
  | typeConstructor (typeConstructor : TypeConstructor)

/-- A type with a name, a field of a product or a parameter of a function. -/
inductive NamedType where
  /-- A type by its name. -/
  | mk (name : String) (type : TypeTerm)

end

deriving instance Repr, BEq for TypeTerm, TypeConstructor, Argument, NamedType

end Translator.Core
