/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Core.Specification

/-!
# References

The module defines the declarations of the theory that a module of the core names, as a fold over
its types, its type constructors, its values, its terms, and its declarations, each declaration
once, in the order in which the module first names it, and the declarations that the specification
of a theorem names.
-/

public section

namespace Translator.Core

mutual

/-- Gives the declarations that a type names, in order. -/
def TypeTerm.references : TypeTerm → List Lean.Name
  | .rational | .string | .boolean | .unit | .character | .natural | .integer | .ordering
  | .parameter _ | .lambdaParameter => []
  | .option element | .array element | .stream element | .sequence element => element.references
  | .record functor fields => functor :: fields.flatMap NamedType.references
  | .product left right | .sum left right => left.references ++ right.references
  | .computation success failure requirements
  | .computationStream success failure requirements =>
    success.references ++ failure.references ++ requirements.references
  | .resumption element result => element.references ++ result.references
  | .computationResumption element result failure requirements =>
    element.references ++ result.references ++ failure.references ++ requirements.references
  | .object constructor argument => constructor.references ++ argument.references
  | .declared reference arguments => reference :: arguments.flatMap Argument.references
  | .function _ parameters result => parameters.flatMap NamedType.references ++ result.references
  | .morphism domain codomain => domain.references ++ codomain.references

/-- Gives the declarations that a type constructor names, in order. -/
def TypeConstructor.references : TypeConstructor → List Lean.Name
  | .parameter _ | .option => []
  | .identity label => [label]
  | .declared reference arguments => reference :: arguments.flatMap Argument.references

/-- Gives the declarations that an argument names, in order. -/
def Argument.references : Argument → List Lean.Name
  | .type type => type.references
  | .typeConstructor constructor => constructor.references

/-- Gives the declarations that the type of a field or a parameter names, in order. -/
def NamedType.references : NamedType → List Lean.Name
  | .mk _ type => type.references

end

mutual

/-- Gives the declarations that a value names, the structures it builds, in order. -/
def Value.references : Value → List Lean.Name
  | .rational .. | .boolean _ | .natural _ | .integer _ | .ordering _ | .character _
  | .string _ => []
  | .structure declaration fields => declaration :: Value.fieldReferences fields
  | .pair first second => first.references ++ second.references
  | .array elements => Value.elementReferences elements

/-- Gives the declarations that the values of the fields of a structure name, in order. -/
def Value.fieldReferences : List (String × Value) → List Lean.Name
  | [] => []
  | (_, contents) :: rest => contents.references ++ Value.fieldReferences rest

/-- Gives the declarations that the elements of a list name, in order. -/
def Value.elementReferences : List Value → List Lean.Name
  | [] => []
  | element :: rest => element.references ++ Value.elementReferences rest

end

mutual

/-- Gives the declarations that a term names, the functions it calls, the structures it builds, and
the declarations that its types name, in order. -/
def Term.references : Term → List Lean.Name
  | .bound _ | .sample _ | .natural _ | .number _ | .character _ | .text _ | .unit => []
  | .array elements | .primitive _ elements => Term.elementReferences elements
  | .element term _ | .field term _ | .morphism term | .functorMap _ term => term.references
  | .pair _ first second | .apply first second | .applyMorphism first second
  | .bind _ first second => first.references ++ second.references
  | .call function arguments => function.references ++ Term.elementReferences arguments
  | .lambda binder body result =>
    binder.type.toList.flatMap TypeTerm.references ++ body.references ++
      result.toList.flatMap TypeTerm.references
  | .construct declaration carrier fields =>
    declaration :: carrier.toList.flatMap TypeTerm.references ++ Term.fieldReferences fields
  -- The types that a call takes are written by no target, so they name nothing that one imports.
  | .global declaration _ arguments => declaration :: Term.elementReferences arguments

/-- Gives the declarations that the terms of a list name, in order. -/
def Term.elementReferences : List Term → List Lean.Name
  | [] => []
  | term :: rest => term.references ++ Term.elementReferences rest

/-- Gives the declarations that the values of the fields of a structure name, in order. -/
def Term.fieldReferences : List (String × Term) → List Lean.Name
  | [] => []
  | (_, term) :: rest => term.references ++ Term.fieldReferences rest

end

/-- Gives the declarations that a morphism of a law names, in order. -/
def Morphism.references : Morphism TypeTerm → List Lean.Name
  | .parameter _ => []
  | .identity type => type.references
  | .compose first second => first.references ++ second.references
  | .map domain codomain morphism =>
    domain.references ++ codomain.references ++ morphism.references

/-- Gives the declarations that the default value of a type parameter names. -/
def TypeParameter.references (parameter : TypeParameter Argument) : List Lean.Name :=
  parameter.default.toList.flatMap Argument.references

/-- Gives the declarations that a declaration names beyond itself, in order. -/
def Declaration.references : Declaration TypeTerm Argument → List Lean.Name
  | .data _ _ _ _ fields => fields.flatMap (·.type.references)
  | .refinement _ _ _ base condition => base.references ++ [condition]
  | .structure _ _ _ typeParameters fields =>
    typeParameters.flatMap TypeParameter.references ++ fields.flatMap (·.type.references)
  | .bundled _ _ _ root typeParameters extended fields =>
    (match root with
      | .own .. => []
      | .label label _ => [label]) ++
      typeParameters.flatMap TypeParameter.references ++
      extended.toList.flatMap TypeTerm.references ++ fields.flatMap (·.type.references)
  | .lambda _ _ typeParameters object =>
    typeParameters.flatMap TypeParameter.references ++ object.references
  | .curried _ _ typeParameters _ object record =>
    typeParameters.flatMap TypeParameter.references ++ object.references ++
      record.toList.flatMap (·.arguments.flatMap TypeTerm.references)
  | .functorClass _ _ _ _ _ fields laws =>
    fields.flatMap (·.type.references) ++ laws.flatMap fun law ↦
      law.parameters.flatMap (·.2.references) ++ law.domain.references ++
        law.equivalence.toList.flatMap TypeTerm.references ++ law.left.references ++
        law.right.references
  | .alias _ _ typeParameters type => typeParameters.flatMap TypeParameter.references ++
    type.references
  | .function _ _ _ _ _ signature _ => signature.references
  | .value _ _ type contents => type.references ++ contents.references
  | .instance _ _ typeParameters _ => typeParameters.flatMap TypeParameter.references
  | .computationConstructor _ _ typeParameters _ computation fields =>
    typeParameters.flatMap TypeParameter.references ++ [computation] ++
      fields.flatMap (·.type.references)

/-- Gives the declarations that a module names, each once, in the order in which it first names
them. -/
def Module.references (module : Module TypeTerm Argument) : List Lean.Name :=
  (module.declarations.flatMap Declaration.references).eraseDups

/-- Gives the declarations that a specification names, each once, in the order in which it first
names them: the declaration of every system that it draws, and what its hypotheses, the values of
its {lit}`have`s, and the sides of its conclusion name. -/
def Specification.references (specification : Specification) : List Lean.Name :=
  (specification.variables.flatMap (fun
      | .system _ declaration .. => [declaration]
      | _ => []) ++
    specification.hypotheses.flatMap (fun hypothesis ↦
      hypothesis.left.references ++ hypothesis.right.references) ++
    specification.haves.flatMap (·.2.references) ++
    specification.left.references ++ specification.right.references).eraseDups

end Translator.Core
