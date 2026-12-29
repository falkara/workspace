/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

meta import Mathlib.Init -- shake: keep

/-!
# Vocabulary

The module defines the four closed vocabularies of the core, each with every value and the word
that names it: the formers of the types of the core, such as the rational numbers or the options,
the structural parts of a term or a type, such as a pair or the object of a functor, the
primitives, the operations of a library that every target implements by a rule of its own, such as
the sum of two rational numbers, and the combinators of the wiring of machines, such as two
machines in series, which the compiler of a diagram of signals builds its term of.

## Implementation Notes

A rule names a value of a vocabulary by a word, as a rule is read from text, and every vocabulary
lists its values once, so the words and the values stay one to one.

A former, a structural part, and a primitive are kinds of their own, as a reading takes a former
into a type of the core, takes a structural part apart by a reading of its own, and passes a
primitive to the rule of a target alone. A combinator is a kind of its own as well, as it names a
function of the theory that the compiler of a diagram applies, which every reading still reads as
the function that it is.
-/

public section

namespace Translator.Core

/-- A former of a type of the core that a constant of Lean takes. -/
inductive Former where
  /-- The rational numbers. -/
  | rational
  /-- The strings. -/
  | string
  /-- The booleans. -/
  | boolean
  /-- The type of one value. -/
  | unit
  /-- The options of a type. -/
  | option
  /-- The finite arrays of a type. -/
  | array
  /-- The infinite streams of a type. -/
  | stream
  /-- The sequences of a type, which may end. -/
  | sequence
  /-- The product of two types. -/
  | product
  /-- The binary sum of two types. -/
  | sum
  /-- A computation that reads requirements and gives a result that may fail. -/
  | reader
  /-- A result that may fail. -/
  | except
  /-- The identity monad. -/
  | identity
  /-- The streams in a monad of a type, whose elements come one computation after another. -/
  | monadicStream
  /-- The resumptions of a type of outputs and a type of results, which end in a result where they
  end. -/
  | resumption
  /-- The resumptions in a monad of a type of outputs and a type of results, whose steps come one
  computation after another. -/
  | monadicResumption
  /-- The characters, the code points of Unicode. -/
  | character
  /-- The natural numbers. -/
  | natural
  /-- The integers. -/
  | integer
  /-- The orderings, less than, equal to, and greater than. -/
  | ordering
  deriving Repr, DecidableEq

/-- Every former, in the order of its declaration. -/
def Former.all : List Former :=
  [.rational, .string, .boolean, .unit, .option, .array, .stream, .sequence, .product, .sum,
    .reader, .except, .identity, .monadicStream, .resumption, .monadicResumption, .character,
    .natural, .integer, .ordering]

/-- Gives the word that names a former in a rule. -/
def Former.word : Former → String
  | .rational => "rational"
  | .string => "string"
  | .boolean => "boolean"
  | .unit => "unit"
  | .option => "option"
  | .array => "array"
  | .stream => "stream"
  | .sequence => "sequence"
  | .product => "product"
  | .sum => "sum"
  | .reader => "reader"
  | .except => "except"
  | .identity => "identity"
  | .monadicStream => "monadicStream"
  | .resumption => "resumption"
  | .monadicResumption => "monadicResumption"
  | .character => "character"
  | .natural => "natural"
  | .integer => "integer"
  | .ordering => "ordering"

/-- A structural part of a type or a term that a reading takes apart by a reading of its own. -/
inductive Structural where
  /-- The type of the functors between two categories. -/
  | functor
  /-- The object of a functor at an object. -/
  | functorObject
  /-- The morphism of a functor at a morphism. -/
  | functorMap
  /-- The class of the categories. -/
  | category
  /-- The category of types. -/
  | types
  /-- The functor on types of a type constructor. -/
  | typeFunctor
  /-- The identity functor of a category. -/
  | identityFunctor
  /-- The identity morphism of an object. -/
  | identityMorphism
  /-- The composite of two morphisms. -/
  | composition
  /-- The type of the morphisms between two objects of a category. -/
  | hom
  /-- The type of the morphisms between two types. -/
  | typeHom
  /-- The opposite of a type. -/
  | opposite
  /-- The object of the opposite that an object gives. -/
  | toOpposite
  /-- The object that an object of the opposite gives. -/
  | fromOpposite
  /-- The pair of two values. -/
  | pair
  /-- The first component of a pair. -/
  | first
  /-- The second component of a pair. -/
  | second
  /-- The function that a value of a type of functions gives, applied to an argument. -/
  | coercion
  /-- The first element of a stream. -/
  | head
  /-- The morphism of the category of types that a function gives. -/
  | morphism
  /-- The prefix of a resumption at a count of steps, the outputs and the result where it is
  reached, which an evaluation of a vector reads. -/
  | resumptionPrefix
  /-- The character of a code point literal. -/
  | characterLiteral
  /-- The natural number of a literal. -/
  | naturalLiteral
  /-- The list of an element followed by a list. -/
  | arrayCons
  /-- The list without elements. -/
  | arrayNil
  /-- The one value of the type of one value. -/
  | unitValue
  deriving Repr, DecidableEq

/-- Every structural part, in the order of its declaration. -/
def Structural.all : List Structural :=
  [.functor, .functorObject, .functorMap, .category, .types, .typeFunctor, .identityFunctor,
    .identityMorphism, .composition, .hom, .typeHom, .opposite, .toOpposite, .fromOpposite, .pair,
    .first, .second, .coercion, .head, .morphism, .resumptionPrefix, .characterLiteral,
    .naturalLiteral, .arrayCons, .arrayNil, .unitValue]

/-- Gives the word that names a structural part in a rule. -/
def Structural.word : Structural → String
  | .functor => "functor"
  | .functorObject => "functorObject"
  | .functorMap => "functorMap"
  | .category => "category"
  | .types => "types"
  | .typeFunctor => "typeFunctor"
  | .identityFunctor => "identityFunctor"
  | .identityMorphism => "identityMorphism"
  | .composition => "composition"
  | .hom => "hom"
  | .typeHom => "typeHom"
  | .opposite => "opposite"
  | .toOpposite => "toOpposite"
  | .fromOpposite => "fromOpposite"
  | .pair => "pair"
  | .first => "first"
  | .second => "second"
  | .coercion => "coercion"
  | .head => "head"
  | .morphism => "morphism"
  | .resumptionPrefix => "resumptionPrefix"
  | .characterLiteral => "characterLiteral"
  | .naturalLiteral => "naturalLiteral"
  | .arrayCons => "arrayCons"
  | .arrayNil => "arrayNil"
  | .unitValue => "unitValue"

/-- An operation of a library that a target implements by a rule of its own. -/
inductive Primitive where
  /-- A rational number of a natural number literal. -/
  | rationalLiteral
  /-- A rational number of the fraction of two natural number literals, the second positive. -/
  | rationalFraction
  /-- The negation of a rational number. -/
  | rationalNegate
  /-- The sum of two rational numbers. -/
  | rationalAdd
  /-- The difference of two rational numbers. -/
  | rationalSubtract
  /-- The product of two rational numbers. -/
  | rationalMultiply
  /-- The option that holds a value. -/
  | optionSome
  /-- The option that holds no value. -/
  | optionNone
  /-- The stream of the values that a function gives at the elements of a stream. -/
  | streamMap
  /-- The sequence of the values that a function gives at the elements of a sequence. -/
  | sequenceMap
  /-- The stream of the values that a function gives at the elements of two streams, pairwise. -/
  | streamZip
  /-- The stream of an element followed by a stream. -/
  | streamCons
  /-- The stream after its first element. -/
  | streamTail
  /-- The first element and the rest of a sequence, where it has a first element. -/
  | sequenceDestruct
  /-- The stream that repeats a value. -/
  | streamConst
  /-- The sequence without elements. -/
  | sequenceNil
  /-- The sequence of an element followed by a sequence. -/
  | sequenceCons
  /-- The option of the value that a function gives at the value of an option. -/
  | optionMap
  /-- The stream of the first components of the pairs that a step gives from a seed on, each from
  the second component of the pair before. -/
  | streamUnfold
  /-- The sequence of the first components of the pairs that a step gives from a seed on, each from
  the second component of the pair before, until the step gives none. -/
  | sequenceUnfold
  /-- The right summand of a sum as an option, none where the sum is its left summand. -/
  | sumGetRight
  /-- The sum that is its right summand. -/
  | sumRight
  /-- The stream of the outputs that a step gives from a state upon the elements of a stream one
  after another, each from the state that the step before gives. -/
  | streamMapAccum
  /-- The stream of a state and of every state that a step gives upon the elements of a stream one
  after another. -/
  | streamScan
  /-- The computation of a monad that gives a value. -/
  | monadPure
  /-- The computation of a monad that gives the value that a function gives at the value of a
  computation. -/
  | monadMap
  /-- The computation of a monad that runs a computation and then the computation that a function
  gives at its value. -/
  | monadBind
  /-- The computation that fails with a value. -/
  | computationFail
  /-- The stream in a monad of the first components of the pairs that a step in the monad gives
  from a seed on, each from the second component of the pair before. -/
  | monadicStreamUnfold
  /-- The stream in a monad of the first components of the pairs that a step in the monad gives
  from a seed on, each from the second component of the pair before, until the step gives none. -/
  | monadicStreamUnfoldOption
  /-- The stream in a monad of the outputs that a step in the monad gives from a state upon the
  elements of a stream one after another, each from the state that the step before gives. -/
  | monadicStreamMapAccum
  /-- The stream in a monad of a state and of every state that a step in the monad gives upon the
  elements of a stream one after another. -/
  | monadicStreamScan
  /-- The stream in a monad of the values that a function gives at the elements of a stream in
  the monad. -/
  | monadicStreamMap
  /-- The value that an option holds, and a default where it holds none. -/
  | optionGetD
  /-- The sum whose right summand a function maps, and whose left summand stays as it is. -/
  | sumMap
  /-- The sum that is its left summand. -/
  | sumLeft
  /-- The resumption of the outputs that a step gives from a seed on, each from the state that the
  step before gives, which ends with the result that a step gives. -/
  | resumptionUnfold
  /-- The resumption in a monad of the outputs that a step in the monad gives from a seed on, each
  from the state that the step before gives, which ends with the result that a step gives. -/
  | monadicResumptionUnfold
  /-- The quotient of two rational numbers, and none where the divisor is 0. -/
  | rationalDivide
  /-- The quotient of two rational numbers, and 0 where the divisor is 0. -/
  | rationalQuotient
  /-- The power of a rational number to an integer exponent, and 0 where the base is 0 and the
  exponent is negative. -/
  | rationalPower
  /-- The lesser of two rational numbers. -/
  | rationalMinimum
  /-- The greater of two rational numbers. -/
  | rationalMaximum
  /-- Whether a rational number is less than another. -/
  | rationalLessThan
  /-- Whether a rational number is at most another. -/
  | rationalLessEqual
  /-- Whether two rational numbers are equal. -/
  | rationalEquals
  /-- The disjunction of two booleans. -/
  | booleanOr
  /-- The first of two values where a boolean holds, and the second where it does not. -/
  | booleanCond
  /-- The option of the value that a function gives at the values of two options, and none where
  either holds none. -/
  | optionMap₂
  /-- The computation of a monad that runs two computations one after another and gives the value
  that a function gives at their values. -/
  | monadMap₂
  /-- The sequence of the outputs of a resumption, which forgets its result. -/
  | resumptionOutputs
  /-- The stream in a monad of the outputs of a resumption in the monad, which forgets its
  result. -/
  | monadicResumptionOutputs
  /-- The boolean that holds. -/
  | booleanTrue
  /-- The boolean that does not hold. -/
  | booleanFalse
  /-- The list of the characters of a string, one for every code point. -/
  | stringCharacters
  /-- The string of a list of characters. -/
  | stringOfCharacters
  /-- The number of the elements of a list. -/
  | arrayLength
  /-- Whether a natural number is at most another. -/
  | naturalLessEqual
  /-- Whether two booleans both hold. -/
  | booleanAnd
  /-- Whether a boolean does not hold. -/
  | booleanNot
  /-- Whether a boolean implies another, their material implication. -/
  | booleanImplies
  /-- Whether exactly one of two booleans holds, their exclusive or. -/
  | booleanExclusiveOr
  /-- Whether two booleans are equivalent, both holding or neither. -/
  | booleanEquivalent
  /-- Whether a boolean holds and another does not, their difference. -/
  | booleanDifference
  /-- Whether a predicate holds of every element of a list. -/
  | arrayEvery
  /-- Whether a value is an element of a list. -/
  | arrayContains
  /-- The option of the first element of a list, which holds none where the list is empty. -/
  | arrayHead
  /-- The option of the last element of a list, which holds none where the list is empty. -/
  | arrayLast
  /-- Whether an option holds a value of which a predicate holds. -/
  | optionAny
  /-- The elements of a list before the first of which a predicate does not hold. -/
  | arrayTakeWhile
  /-- The list of the values that a function gives at the elements of a list. -/
  | arrayMap
  /-- The capital of a letter from {lit}`a` to {lit}`z`, and every other character as it is. -/
  | characterToUpper
  /-- Whether two characters are one. -/
  | characterEquals
  /-- Whether two characters differ. -/
  | characterNotEquals
  /-- An integer by a literal of its natural number. -/
  | integerLiteral
  /-- The integer of a natural number. -/
  | integerOfNatural
  /-- The negation of an integer. -/
  | integerNegate
  /-- The sum of two integers. -/
  | integerAdd
  /-- The difference of two integers. -/
  | integerSubtract
  /-- The product of two integers. -/
  | integerMultiply
  /-- The quotient of two integers rounded toward negative infinity, and 0 where the divisor is
  0. -/
  | integerFloorDivide
  /-- The remainder of the division of two integers, at least 0 and less than the absolute value of
  the divisor, and the dividend where the divisor is 0. -/
  | integerModulo
  /-- An integer times 2 to the power of a natural number. -/
  | integerShiftLeft
  /-- Whether an integer is less than another. -/
  | integerLessThan
  /-- Whether an integer is at most another. -/
  | integerLessEqual
  /-- Whether two integers are equal. -/
  | integerEquals
  /-- The sum of two natural numbers. -/
  | naturalAdd
  /-- The difference of two natural numbers, and 0 where the second is at least the first. -/
  | naturalSubtract
  /-- The product of two natural numbers. -/
  | naturalMultiply
  /-- The rational number of an integer. -/
  | rationalOfInteger
  /-- The greatest integer at most a rational number. -/
  | rationalFloor
  /-- The least integer at least a rational number. -/
  | rationalCeil
  /-- The number of the bits of the absolute value of an integer. -/
  | integerSize
  /-- The floor of the root of an integer of a degree, 0 for an integer below 0, and 1 at the degree
  0. -/
  | integerNthRoot
  /-- The natural number of an integer, and 0 for an integer below 0. -/
  | integerToNatural
  /-- The root of a rational number of a degree, rounded down to a number of decimal places, and 0
  where the rational number is below 0 or the degree is not positive. -/
  | rationalNthRoot
  /-- The floor of the logarithm of a rational number to a natural base, and 0 where the rational
  number is at most 0 or the base at most 1. -/
  | rationalLogarithm
  /-- The option of a function that gives an option at the value of an option, and none where the
  option holds none. -/
  | optionBind
  /-- A function applied to a value a natural number of times. -/
  | naturalIterate
  /-- The ordering of a value less than another. -/
  | orderingLess
  /-- The ordering of a value equal to another. -/
  | orderingEqual
  /-- The ordering of a value greater than another. -/
  | orderingGreater
  /-- The ordering of two rational numbers, the first relative to the second. -/
  | rationalCompare
  /-- The first of three values where an ordering is less than, the second where it is equal to, and
  the third where it is greater than. -/
  | orderingCases
  /-- The computation of a monad that runs a computation and gives a value in place of its value. -/
  | monadMapConst
  /-- The computation of a monad that runs a computation of a function and then the computation
  that a thunk gives, and gives the value that the function gives at its value. -/
  | monadSeq
  /-- The computation of a monad that runs a computation and then the computation that a thunk
  gives, and gives the value of the first. -/
  | monadSeqLeft
  /-- The computation of a monad that runs a computation and then the computation that a thunk
  gives, and gives the value of the second. -/
  | monadSeqRight
  /-- The computation that runs a computation and, where it fails, the computation that a handler
  gives at its error. -/
  | computationTryCatch
  deriving Repr, DecidableEq

/-- Every primitive, in the order of its declaration. -/
def Primitive.all : List Primitive :=
  [.rationalLiteral, .rationalFraction, .rationalNegate, .rationalAdd, .rationalSubtract,
    .rationalMultiply, .optionSome, .optionNone, .streamMap, .sequenceMap, .streamZip,
    .streamCons, .streamTail, .sequenceDestruct, .streamConst, .sequenceNil, .sequenceCons,
    .optionMap, .streamUnfold, .sequenceUnfold, .sumGetRight, .sumRight, .streamMapAccum,
    .streamScan, .monadPure, .monadMap, .monadBind, .computationFail, .monadicStreamUnfold,
    .monadicStreamUnfoldOption, .monadicStreamMapAccum, .monadicStreamScan, .monadicStreamMap,
    .optionGetD, .sumMap, .sumLeft, .resumptionUnfold, .monadicResumptionUnfold, .rationalDivide,
    .rationalQuotient, .rationalPower, .rationalMinimum, .rationalMaximum, .rationalLessThan,
    .rationalLessEqual, .rationalEquals, .booleanOr, .booleanCond, .optionMap₂, .monadMap₂,
    .resumptionOutputs, .monadicResumptionOutputs, .booleanTrue, .booleanFalse,
    .stringCharacters, .stringOfCharacters, .arrayLength, .naturalLessEqual, .booleanAnd,
    .booleanNot, .booleanImplies, .booleanExclusiveOr, .booleanEquivalent, .booleanDifference,
    .arrayEvery,
    .arrayContains, .arrayHead, .arrayLast, .optionAny, .arrayTakeWhile, .arrayMap,
    .characterToUpper, .characterEquals, .characterNotEquals, .integerLiteral, .integerOfNatural,
    .integerNegate, .integerAdd, .integerSubtract, .integerMultiply, .integerFloorDivide,
    .integerModulo,
    .integerShiftLeft, .integerLessThan, .integerLessEqual, .integerEquals, .naturalAdd,
    .naturalSubtract, .naturalMultiply, .rationalOfInteger, .rationalFloor, .rationalCeil,
    .integerSize, .integerNthRoot, .integerToNatural, .rationalNthRoot, .rationalLogarithm,
    .optionBind, .naturalIterate, .orderingLess, .orderingEqual, .orderingGreater,
    .rationalCompare, .orderingCases, .monadMapConst, .monadSeq, .monadSeqLeft, .monadSeqRight,
    .computationTryCatch]

/-- Every primitive lies in the list of every primitive, so a function over the list sees every
primitive that the vocabulary declares. -/
theorem Primitive.mem_all (primitive : Primitive) : primitive ∈ Primitive.all := by
  cases primitive <;> decide

/-- The list of every primitive names every primitive once. -/
theorem Primitive.nodup_all : Primitive.all.Nodup := by
  decide

/-- Gives the primitive whose application the reading of Lean gives a primitive in place of, where
no rule gives the primitive a constant of its own: the fraction of two natural number literals in
place of the quotient of their rational numbers, the second positive, and none for every other
primitive. -/
def Primitive.readFrom? : Primitive → Option Primitive
  | .rationalFraction => some .rationalQuotient
  | _ => none

/-- Gives the word that names a primitive in a rule. -/
def Primitive.word : Primitive → String
  | .rationalLiteral => "rationalLiteral"
  | .rationalFraction => "rationalFraction"
  | .rationalNegate => "rationalNegate"
  | .rationalAdd => "rationalAdd"
  | .rationalSubtract => "rationalSubtract"
  | .rationalMultiply => "rationalMultiply"
  | .optionSome => "optionSome"
  | .optionNone => "optionNone"
  | .streamMap => "streamMap"
  | .sequenceMap => "sequenceMap"
  | .streamZip => "streamZip"
  | .streamCons => "streamCons"
  | .streamTail => "streamTail"
  | .sequenceDestruct => "sequenceDestruct"
  | .streamConst => "streamConst"
  | .sequenceNil => "sequenceNil"
  | .sequenceCons => "sequenceCons"
  | .optionMap => "optionMap"
  | .streamUnfold => "streamUnfold"
  | .sequenceUnfold => "sequenceUnfold"
  | .sumGetRight => "sumGetRight"
  | .sumRight => "sumRight"
  | .streamMapAccum => "streamMapAccum"
  | .streamScan => "streamScan"
  | .monadPure => "monadPure"
  | .monadMap => "monadMap"
  | .monadBind => "monadBind"
  | .computationFail => "computationFail"
  | .monadicStreamUnfold => "monadicStreamUnfold"
  | .monadicStreamUnfoldOption => "monadicStreamUnfoldOption"
  | .monadicStreamMapAccum => "monadicStreamMapAccum"
  | .monadicStreamScan => "monadicStreamScan"
  | .monadicStreamMap => "monadicStreamMap"
  | .optionGetD => "optionGetD"
  | .sumMap => "sumMap"
  | .sumLeft => "sumLeft"
  | .resumptionUnfold => "resumptionUnfold"
  | .monadicResumptionUnfold => "monadicResumptionUnfold"
  | .rationalDivide => "rationalDivide"
  | .rationalQuotient => "rationalQuotient"
  | .rationalPower => "rationalPower"
  | .rationalMinimum => "rationalMinimum"
  | .rationalMaximum => "rationalMaximum"
  | .rationalLessThan => "rationalLessThan"
  | .rationalLessEqual => "rationalLessEqual"
  | .rationalEquals => "rationalEquals"
  | .booleanOr => "booleanOr"
  | .booleanCond => "booleanCond"
  | .optionMap₂ => "optionMap₂"
  | .monadMap₂ => "monadMap₂"
  | .resumptionOutputs => "resumptionOutputs"
  | .monadicResumptionOutputs => "monadicResumptionOutputs"
  | .booleanTrue => "booleanTrue"
  | .booleanFalse => "booleanFalse"
  | .stringCharacters => "stringCharacters"
  | .stringOfCharacters => "stringOfCharacters"
  | .arrayLength => "arrayLength"
  | .naturalLessEqual => "naturalLessEqual"
  | .booleanAnd => "booleanAnd"
  | .booleanNot => "booleanNot"
  | .booleanImplies => "booleanImplies"
  | .booleanExclusiveOr => "booleanExclusiveOr"
  | .booleanEquivalent => "booleanEquivalent"
  | .booleanDifference => "booleanDifference"
  | .arrayEvery => "arrayEvery"
  | .arrayContains => "arrayContains"
  | .arrayHead => "arrayHead"
  | .arrayLast => "arrayLast"
  | .optionAny => "optionAny"
  | .arrayTakeWhile => "arrayTakeWhile"
  | .arrayMap => "arrayMap"
  | .characterToUpper => "characterToUpper"
  | .characterEquals => "characterEquals"
  | .characterNotEquals => "characterNotEquals"
  | .integerLiteral => "integerLiteral"
  | .integerOfNatural => "integerOfNatural"
  | .integerNegate => "integerNegate"
  | .integerAdd => "integerAdd"
  | .integerSubtract => "integerSubtract"
  | .integerMultiply => "integerMultiply"
  | .integerFloorDivide => "integerFloorDivide"
  | .integerModulo => "integerModulo"
  | .integerShiftLeft => "integerShiftLeft"
  | .integerLessThan => "integerLessThan"
  | .integerLessEqual => "integerLessEqual"
  | .integerEquals => "integerEquals"
  | .naturalAdd => "naturalAdd"
  | .naturalSubtract => "naturalSubtract"
  | .naturalMultiply => "naturalMultiply"
  | .rationalOfInteger => "rationalOfInteger"
  | .rationalFloor => "rationalFloor"
  | .rationalCeil => "rationalCeil"
  | .integerSize => "integerSize"
  | .integerNthRoot => "integerNthRoot"
  | .integerToNatural => "integerToNatural"
  | .rationalNthRoot => "rationalNthRoot"
  | .rationalLogarithm => "rationalLogarithm"
  | .optionBind => "optionBind"
  | .naturalIterate => "naturalIterate"
  | .orderingLess => "orderingLess"
  | .orderingEqual => "orderingEqual"
  | .orderingGreater => "orderingGreater"
  | .rationalCompare => "rationalCompare"
  | .orderingCases => "orderingCases"
  | .monadMapConst => "monadMapConst"
  | .monadSeq => "monadSeq"
  | .monadSeqLeft => "monadSeqLeft"
  | .monadSeqRight => "monadSeqRight"
  | .computationTryCatch => "computationTryCatch"

/-- A combinator of the wiring of machines, a function of the theory that the compiler of a diagram
of signals applies to build the machine of the diagram. -/
inductive Combinator where
  /-- The machine that gives every input as its output. -/
  | identity
  /-- The machine that gives upon every input the value of a function at the input. -/
  | ofFunction
  /-- The machine that feeds every output of a machine into another as its input. -/
  | series
  /-- The machine that runs two machines side by side, each upon its part of every input. -/
  | parallel
  /-- The machine that feeds a part of every output of a machine back into its next input. -/
  | feedback
  deriving Repr, DecidableEq

/-- Every combinator, in the order of its declaration. -/
def Combinator.all : List Combinator :=
  [.identity, .ofFunction, .series, .parallel, .feedback]

/-- Gives the word that names a combinator in a rule. -/
def Combinator.word : Combinator → String
  | .identity => "identity"
  | .ofFunction => "ofFunction"
  | .series => "series"
  | .parallel => "parallel"
  | .feedback => "feedback"

end Translator.Core
