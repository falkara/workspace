/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Core.Declaration
public import Falkara.Simulation.MonadicResumption
public import Mathlib.CategoryTheory.Types.Basic

/-!
# Type

The module defines the meaning of the types of the core: the semantic types, a type of Lean for
each, and the reading of a type of the core, of a bundled structure, and of the signature of a
function as a semantic type.

## Implementation Notes

A semantic type is a type of its own rather than a type of the core, as the two state two things.
A type of the core is what the theory writes: it names its type parameters, applies a type
constructor to a type, names a declaration of the theory with its arguments, and names the
parameters of a function. A semantic type is what the meaning computes with, the form that a type
of the core takes once a reading gives every name of it a type: every type parameter stands for
its type, the object of a monad or of the identity for the computations of a type or for the type,
a bundled structure for the record of its fields at its arguments, and a function of several
parameters for a function of its first parameter to the function of the rest. The meaning of a
term matches on the type that it is given, a function against a function type and a structure
against a record, which a type of Lean allows by no match, so a term means a value at a semantic
type, and the type of Lean follows from the semantic type alone. The meaning compares two semantic
types where a variable of one type stands at another, by the equality that Lean derives, so two
functions whose parameters differ in their names alone are one semantic type.

A type parameter stands for the type of Lean that the interpretation gives it, a computation for
the monad that the interpretation gives, and a stream and a resumption in the monad for those of
the monad. Every type lies in the lowest universe, so the meaning speaks of a definition of the
theory at the lowest universe alone, as the rational numbers, the strings, and every other type of
data lie there, and no universe lifts into another by definition. A record is a chain of fields,
each by its name, which ends in the type of one value, rather than a list of fields, so Lean
derives the equality of the semantic types.

A product holds the names of its two fields where a declaration names them, such as the output and
the next state of a step, as the meaning reads a field of it by its name and a target writes it as
an object rather than a tuple. The meaning ignores the names, while two products of different names
are two types, so an element of a tuple reads a product without names alone and a pair is a product
of its own names alone.

A bundled structure, such as a kind of system, holds a type, its carrier, which lies in a universe
above the semantic types, so it means the record of its other fields alone, at a type parameter of
the function for its carrier, as the signature of a function names the carrier of every bundled
structure that it takes by a type parameter.

Two names of declarations are one where they are one component by component, as the module decides,
since Lean holds the equality of its names opaque to its kernel, which would stop the meaning of a
term that compares two declarations short of a value.
-/

@[expose] public section

namespace Translator.Core

open CategoryTheory

/-- Decides whether two names are one, component by component. -/
def nameDecEq : (first second : Lean.Name) → Decidable (first = second)
  | .anonymous, .anonymous => isTrue rfl
  | .str firstPrefix firstString, .str secondPrefix secondString =>
    match nameDecEq firstPrefix secondPrefix, decEq firstString secondString with
    | isTrue samePrefix, isTrue sameString => isTrue (by subst samePrefix sameString; rfl)
    | isFalse differ, _ => isFalse fun same ↦ differ (Lean.Name.str.inj same).1
    | _, isFalse differ => isFalse fun same ↦ differ (Lean.Name.str.inj same).2
  | .num firstPrefix firstNumber, .num secondPrefix secondNumber =>
    match nameDecEq firstPrefix secondPrefix, decEq firstNumber secondNumber with
    | isTrue samePrefix, isTrue sameNumber => isTrue (by subst samePrefix sameNumber; rfl)
    | isFalse differ, _ => isFalse fun same ↦ differ (Lean.Name.num.inj same).1
    | _, isFalse differ => isFalse fun same ↦ differ (Lean.Name.num.inj same).2
  | .anonymous, .str .. | .anonymous, .num .. | .str .., .anonymous | .str .., .num ..
  | .num .., .anonymous | .num .., .str .. => isFalse Lean.Name.noConfusion

/-- The decision of the module whether two names are one, which the kernel of Lean reduces. -/
local instance (priority := high) decidableEqName : DecidableEq Lean.Name := nameDecEq

/-- The comparison of two names by that decision, by which the meaning looks a declaration up, as
the kernel of Lean does not reduce the comparison of names of Lean itself. -/
local instance (priority := high) beqName : BEq Lean.Name := instBEqOfDecidableEq

/-- A semantic type, a type of the core as the meaning reads it, whose type parameters, monad, and
structures stand for the types of Lean that an interpretation gives them. -/
inductive SemanticType where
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
  /-- The orderings. -/
  | ordering
  /-- A structure of the theory by its declaration. -/
  | declared (reference : Lean.Name)
  /-- A type parameter by its name. -/
  | parameter (name : String)
  /-- The options of a type. -/
  | option (element : SemanticType)
  /-- The finite arrays of a type. -/
  | array (element : SemanticType)
  /-- The infinite streams of a type. -/
  | stream (element : SemanticType)
  /-- The sequences of a type, streams that may end. -/
  | sequence (element : SemanticType)
  /-- The resumptions of a type of outputs that end in a result where they end. -/
  | resumption (element result : SemanticType)
  /-- The product of two types, with the names of its two fields where a declaration names
  them. -/
  | product (fields : Option (String × String)) (first second : SemanticType)
  /-- The binary sum of two types. -/
  | sum (left right : SemanticType)
  /-- The functions from a type to a type. -/
  | function (domain codomain : SemanticType)
  /-- The morphisms of the category of types from a type to a type. -/
  | morphism (domain codomain : SemanticType)
  /-- The computations of a type in the monad of the interpretation. -/
  | monadic (element : SemanticType)
  /-- The streams of a type in the monad of the interpretation. -/
  | monadicStream (element : SemanticType)
  /-- The resumptions of a type of outputs in the monad of the interpretation. -/
  | monadicResumption (element result : SemanticType)
  /-- The record without fields. -/
  | recordNil
  /-- A record by its first field, its name and its type, and the record of the rest. -/
  | recordCons (name : String) (type rest : SemanticType)
  deriving Repr, DecidableEq

/-- The types of Lean that the names of the semantic types stand for: a structure of the theory by
its declaration, a type parameter by its name, and the monad of the computations. -/
structure Types where
  /-- The type of Lean that every structure stands for. -/
  declared : Lean.Name → Type
  /-- The type of Lean that every type parameter stands for. -/
  parameters : String → Type
  /-- The monad of the computations. -/
  monad : Type → Type

/-- Gives the type of Lean that a semantic type stands for, given the types that its names stand
for. -/
def SemanticType.Denotation (types : Types) : SemanticType → Type
  | .rational => Rat
  | .string => String
  | .boolean => Bool
  | .unit => Unit
  | .character => Char
  | .natural => ℕ
  | .integer => ℤ
  | .ordering => Ordering
  | .declared reference => types.declared reference
  | .parameter name => types.parameters name
  | .option element => Option (element.Denotation types)
  | .array element => List (element.Denotation types)
  | .stream element => Stream' (element.Denotation types)
  | .sequence element => Stream'.Seq (element.Denotation types)
  | .resumption element result =>
    Falkara.Simulation.Resumption (element.Denotation types) (result.Denotation types)
  | .product _ first second => first.Denotation types × second.Denotation types
  | .sum left right => left.Denotation types ⊕ right.Denotation types
  | .function domain codomain => domain.Denotation types → codomain.Denotation types
  | .morphism domain codomain => domain.Denotation types ⟶ codomain.Denotation types
  | .monadic element => types.monad (element.Denotation types)
  | .monadicStream element =>
    Falkara.Simulation.MonadicStream types.monad (element.Denotation types)
  | .monadicResumption element result =>
    Falkara.Simulation.MonadicResumption types.monad (element.Denotation types)
      (result.Denotation types)
  | .recordNil => Unit
  | .recordCons _ type rest => type.Denotation types × rest.Denotation types

/-- Gives the equality of Lean of a rational number, a string, a boolean, a character, a natural
number, an integer, or an ordering, or none for every other semantic type. -/
def SemanticType.equality? (types : Types) :
    (type : SemanticType) → Option (BEq (type.Denotation types))
  | .rational => some (inferInstanceAs (BEq Rat))
  | .string => some (inferInstanceAs (BEq String))
  | .boolean => some (inferInstanceAs (BEq Bool))
  | .character => some (inferInstanceAs (BEq Char))
  | .natural => some (inferInstanceAs (BEq ℕ))
  | .integer => some (inferInstanceAs (BEq ℤ))
  | .ordering => some (inferInstanceAs (BEq Ordering))
  | _ => none

/-- Gives the type of a field of a product that names its fields or of a record by its name, and
its value at a value of the product or the record, or none where it has no field of the name. -/
def SemanticType.field? (types : Types) : (whole : SemanticType) → String →
    Option ((type : SemanticType) × (whole.Denotation types → type.Denotation types))
  | .product (some (firstName, secondName)) first second, name =>
    if firstName = name then some ⟨first, fun value ↦ value.1⟩
    else if secondName = name then some ⟨second, fun value ↦ value.2⟩
    else none
  | .recordCons field type rest, name =>
    if field = name then some ⟨type, fun value ↦ value.1⟩
    else (rest.field? types name).map fun found ↦ ⟨found.1, fun value ↦ found.2 value.2⟩
  | _, _ => none

/-- What a type of the core reads as beside itself: the semantic type of every type parameter that
stands for another type than itself, the type parameters of type constructors that stand for the
monad of the computations or for the identity, the declaration whose object at a type stands for
the computations of the type, where one does, and the type that the object of a type lambda maps,
where the reading reads one. -/
structure TypeReading where
  /-- The semantic type of every type parameter that stands for another type than itself. -/
  parameters : List (String × SemanticType) := []
  /-- The type parameters of type constructors that stand for the monad of the computations. -/
  monads : List String := []
  /-- The type parameters of type constructors that stand for the identity. -/
  identities : List String := []
  /-- The declaration whose object at a type stands for the computations of the type. -/
  computation : Option Lean.Name := none
  /-- The type that the object of a type lambda maps, where the reading reads an object. -/
  lambdaParameter : Option SemanticType := none

mutual

/-- Gives the semantic type that a type of the core reads as, or none where it has none: a type
parameter as the type that the reading gives it or else as itself, the object of a type lambda as
the type that the reading maps, a product as the product of its types, a record of two fields as
the product of their types by their names, a computation and the object of the monad at a type as
the computations of the type, the object of the identity as its argument, a function without type
parameters as the function of its first parameter to the function of the rest, and a morphism as
the morphism of its domain to its codomain. -/
def TypeTerm.semantic? (reading : TypeReading) : TypeTerm → Option SemanticType
  | .rational => some .rational
  | .string => some .string
  | .boolean => some .boolean
  | .unit => some .unit
  | .character => some .character
  | .natural => some .natural
  | .integer => some .integer
  | .ordering => some .ordering
  | .parameter name => some ((reading.parameters.lookup name).getD (.parameter name))
  | .lambdaParameter => reading.lambdaParameter
  | .declared reference [] => some (.declared reference)
  | .option element => return .option (← element.semantic? reading)
  | .array element => return .array (← element.semantic? reading)
  | .stream element => return .stream (← element.semantic? reading)
  | .sequence element => return .sequence (← element.semantic? reading)
  | .resumption element result =>
    return .resumption (← element.semantic? reading) (← result.semantic? reading)
  | .product first second =>
    return .product none (← first.semantic? reading) (← second.semantic? reading)
  | .record _ [.mk firstName first, .mk secondName second] =>
    return .product (some (firstName, secondName))
      (← first.semantic? reading) (← second.semantic? reading)
  | .sum left right => return .sum (← left.semantic? reading) (← right.semantic? reading)
  | .computation success _ _ => return .monadic (← success.semantic? reading)
  | .computationStream element _ _ => return .monadicStream (← element.semantic? reading)
  | .computationResumption element result _ _ =>
    return .monadicResumption (← element.semantic? reading) (← result.semantic? reading)
  | .object (.parameter name) argument => do
    let element ← argument.semantic? reading
    if reading.monads.contains name then some (.monadic element)
    else if reading.identities.contains name then some element
    else none
  | .object (.identity _) argument => argument.semantic? reading
  | .object .option argument => return .option (← argument.semantic? reading)
  | .object (.declared reference _) argument => do
    let element ← argument.semantic? reading
    if reading.computation = some reference then some (.monadic element) else none
  | .function [] parameters result =>
    return (← TypeTerm.semanticParameters? reading parameters).foldr .function
      (← result.semantic? reading)
  | .morphism domain codomain =>
    return .morphism (← domain.semantic? reading) (← codomain.semantic? reading)
  | _ => none

/-- Gives the semantic types of the parameters of a function, in order, or none where one has
none. -/
def TypeTerm.semanticParameters? (reading : TypeReading) :
    List NamedType → Option (List SemanticType)
  | [] => some []
  | .mk _ type :: rest =>
    return (← type.semantic? reading) :: (← TypeTerm.semanticParameters? reading rest)

end

/-- Gives the reading of the types of the fields of a bundled structure at the arguments that a
reading reads: every type parameter of the structure bound to the semantic type of its argument,
or to the monad of the computations or to the identity where its argument stands for one, and a
type parameter without an argument to the identity where the identity is its default, or none
where an argument stands for no type of the reading. -/
def TypeReading.bind (reading : TypeReading) :
    List (TypeParameter Argument) → List Argument → Option TypeReading
  | [], _ => some { computation := reading.computation }
  | parameter :: parameters, arguments => do
    let inner ← reading.bind parameters arguments.tail
    match arguments.head?, parameter.default with
    | some (.type type), _ =>
      return { inner with parameters := (parameter.name, ← type.semantic? reading) ::
        inner.parameters }
    | some (.typeConstructor (.parameter name)), _ =>
      if reading.monads.contains name then
        return { inner with monads := parameter.name :: inner.monads }
      else if reading.identities.contains name then
        return { inner with identities := parameter.name :: inner.identities }
      else none
    | some (.typeConstructor (.identity _)), _ | none, some (.typeConstructor (.identity _)) =>
      return { inner with identities := parameter.name :: inner.identities }
    | some (.typeConstructor (.declared reference _)), _ =>
      if reading.computation = some reference then
        return { inner with monads := parameter.name :: inner.monads }
      else none
    | _, _ => none

/-- Gives the semantic type of a type of the core as the type of a parameter or of the result of a
function: a bundled structure among the declarations of a list as the record of its fields at the
types of its arguments, and every other type as the reading reads it. -/
def TypeTerm.semanticBundle? (reading : TypeReading)
    (bundles : List (Lean.Name × List (TypeParameter Argument) × List (Field TypeTerm))) :
    TypeTerm → Option SemanticType
  | .declared reference arguments =>
    match bundles.find? fun bundle ↦ decide (bundle.1 = reference) with
    | some (_, typeParameters, fields) => do
      let inner ← reading.bind typeParameters arguments
      fields.foldrM (init := .recordNil) fun field rest ↦ do
        return .recordCons field.name (← field.type.semantic? inner) rest
    | none => TypeTerm.semantic? reading (.declared reference arguments)
  | type => type.semantic? reading

/-- Gives the semantic type of the signature of a function, the function of its first parameter to
the function of the rest, every bundled structure among the declarations of a list that it takes
or gives as the record of its fields, or none where a type has none. -/
def TypeTerm.semanticSignature? (reading : TypeReading)
    (bundles : List (Lean.Name × List (TypeParameter Argument) × List (Field TypeTerm))) :
    TypeTerm → Option SemanticType
  | .function [] parameters result => do
    let types ← parameters.mapM fun | .mk _ type => type.semanticBundle? reading bundles
    return types.foldr .function (← result.semanticBundle? reading bundles)
  | type => type.semanticBundle? reading bundles

end Translator.Core
