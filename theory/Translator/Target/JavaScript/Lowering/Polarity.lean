/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Lowering.Parameter
public import Translator.Target.JavaScript.Syntax

/-!
# Polarity

The module defines where a type parameter occurs in a type of the core: the polarities at which it
occurs, the variance that TypeScript declares of it from them, {lit}`in` where it occurs
negatively in the types of its declaration, {lit}`out` where it occurs positively, both where it
occurs at both polarities, and none where it does not occur, and whether a type names it.

## Implementation Notes

A type parameter occurs at a positive polarity in what a type gives and at a negative polarity in
what a function takes, and an occurrence in an argument of a declaration takes every polarity at
which the declaration takes the argument, reversed where the occurrence is negative.

An object of a type constructor that is a parameter varies with the type constructor in the
direction of a natural transformation, so the type constructor occurs at the polarity of the
object, while TypeScript sees no variance of a type lambda that is a parameter and refuses every
annotation but both, so every type parameter in the object occurs at both polarities.

A computation varies with its success, its failure, and its requirements alike, as a runtime gives
its computation as a value, whereas the requirements of the theory are read.
-/

public section

namespace Translator.Target.JavaScript

section Polarities

variable (parametersOf : Lean.Name → List DeclaredParameter)

mutual

/-- Gives the polarities at which a type parameter occurs in a type, {name}`true` for a positive
occurrence and {name}`false` for a negative one, given what the target knows of the type parameters
of every declaration and the polarity of the type. -/
def polaritiesOf (parameter : String) (positive : Bool) : Core.TypeTerm → List Bool
  | .rational | .string | .boolean | .unit | .character | .natural | .integer | .ordering
  | .lambdaParameter => []
  | .parameter name => if name == parameter then [positive] else []
  | .option element | .array element | .stream element | .sequence element =>
    polaritiesOf parameter positive element
  | .record _ fields => namedPolaritiesOf parameter positive fields
  | .product left right
  | .sum left right => polaritiesOf parameter positive left ++ polaritiesOf parameter positive right
  | .computation success failure requirements
  | .computationStream success failure requirements =>
    polaritiesOf parameter positive success ++ polaritiesOf parameter positive failure ++
      polaritiesOf parameter positive requirements
  | .resumption element result =>
    polaritiesOf parameter positive element ++ polaritiesOf parameter positive result
  | .computationResumption element result failure requirements =>
    polaritiesOf parameter positive element ++ polaritiesOf parameter positive result ++
      polaritiesOf parameter positive failure ++ polaritiesOf parameter positive requirements
  | .object constructor argument =>
    constructorPolaritiesOf parameter positive constructor ++
      polaritiesOf parameter positive argument ++ polaritiesOf parameter (!positive) argument
  | .declared declaration arguments =>
    argumentPolaritiesOf parameter positive arguments
      ((parametersOf declaration).map (·.polarities))
  | .function _ parameters result =>
    namedPolaritiesOf parameter (!positive) parameters ++ polaritiesOf parameter positive result
  | .morphism domain codomain =>
    polaritiesOf parameter (!positive) domain ++ polaritiesOf parameter positive codomain

/-- Gives the polarities at which a type parameter occurs in a type constructor. -/
def constructorPolaritiesOf (parameter : String) (positive : Bool) :
    Core.TypeConstructor → List Bool
  | .parameter name => if name == parameter then [positive] else []
  | .identity _ | .option => []
  | .declared declaration arguments =>
    argumentPolaritiesOf parameter positive arguments
      ((parametersOf declaration).map (·.polarities))

/-- Gives the polarities at which a type parameter occurs in the arguments of a declaration, every
argument at every polarity at which the declaration takes it, reversed where the polarity is
negative. -/
def argumentPolaritiesOf (parameter : String) (positive : Bool) :
    List Core.Argument → List (List Bool) → List Bool
  | [], _ => []
  | .type type :: rest, variances =>
    (variances.headD []).flatMap (fun polarity ↦
      polaritiesOf parameter (positive == polarity) type) ++
      argumentPolaritiesOf parameter positive rest variances.tail
  | .typeConstructor constructor :: rest, variances =>
    (variances.headD []).flatMap (fun polarity ↦
      constructorPolaritiesOf parameter (positive == polarity) constructor) ++
      argumentPolaritiesOf parameter positive rest variances.tail

/-- Gives the polarities at which a type parameter occurs in fields or parameters. -/
def namedPolaritiesOf (parameter : String) (positive : Bool) : List Core.NamedType → List Bool
  | [] => []
  | .mk _ type :: rest =>
    polaritiesOf parameter positive type ++ namedPolaritiesOf parameter positive rest

end

/-- Gives the variance that a type parameter declares from the polarities at which it occurs in the
types of its declaration, given what the target knows of the type parameters of every
declaration. -/
def varianceOf (parameter : String) (types : List Core.TypeTerm) : JavaScript.Variance :=
  let polarities := types.flatMap (polaritiesOf parametersOf parameter true)
  match polarities.contains false, polarities.contains true with
  | true, true => .invariant
  | true, false => .contravariant
  | false, true => .covariant
  | false, false => .inferred

end Polarities

mutual

/-- Tells whether a type names a type parameter. -/
def TypeTerm.mentions (name : String) : Core.TypeTerm → Bool
  | .rational | .string | .boolean | .unit | .character | .natural | .integer | .ordering
  | .lambdaParameter => false
  | .parameter parameter => parameter == name
  | .option element | .array element | .stream element | .sequence element =>
    TypeTerm.mentions name element
  | .record _ fields => fields.any (NamedType.mentions name)
  | .product left right
  | .sum left right => TypeTerm.mentions name left || TypeTerm.mentions name right
  | .computation success failure requirements
  | .computationStream success failure requirements =>
    TypeTerm.mentions name success || TypeTerm.mentions name failure ||
      TypeTerm.mentions name requirements
  | .resumption element result => TypeTerm.mentions name element || TypeTerm.mentions name result
  | .computationResumption element result failure requirements =>
    TypeTerm.mentions name element || TypeTerm.mentions name result ||
      TypeTerm.mentions name failure || TypeTerm.mentions name requirements
  | .object constructor argument =>
    TypeConstructor.mentions name constructor || TypeTerm.mentions name argument
  | .declared _ arguments => arguments.any (Argument.mentions name)
  | .function _ parameters result =>
    parameters.any (NamedType.mentions name) || TypeTerm.mentions name result
  | .morphism domain codomain => TypeTerm.mentions name domain || TypeTerm.mentions name codomain

/-- Tells whether a type constructor names a type parameter. -/
def TypeConstructor.mentions (name : String) : Core.TypeConstructor → Bool
  | .parameter parameter => parameter == name
  | .identity _ | .option => false
  | .declared _ arguments => arguments.any (Argument.mentions name)

/-- Tells whether an argument names a type parameter. -/
def Argument.mentions (name : String) : Core.Argument → Bool
  | .type type => TypeTerm.mentions name type
  | .typeConstructor constructor => TypeConstructor.mentions name constructor

/-- Tells whether the type of a field or a parameter names a type parameter. -/
def NamedType.mentions (name : String) : Core.NamedType → Bool
  | .mk _ type => TypeTerm.mentions name type

end

end Translator.Target.JavaScript
