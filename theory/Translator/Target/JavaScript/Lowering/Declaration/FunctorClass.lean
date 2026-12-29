/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Lowering.Type

import Translator.Target.JavaScript.Lowering.Declaration.Basic
import Translator.Target.JavaScript.Lowering.Polarity

/-!
# Functor Class

The module defines the declarations of TypeScript that a class of functors of the core takes: an
interface that extends the type class of the runtime, such as that of Effect, a constructor, and the
predicates of its axioms, a function of an instance and of an equivalence of the values of the
functor, each a law that compares two morphisms at a value.

## Implementation Notes

A morphism of a law is a variable by its name, an identity and a composite as the runtime writes
them, such as {lit}`Function.identity` and {lit}`Function.flow` of Effect, and the action of the
functor on a morphism as {lit}`instance.map`, each with its types.
-/

public section

namespace Translator.Target.JavaScript

/-- Gives the expression of TypeScript that a morphism of a law takes: a variable by its name, an
identity and a composite as the runtime writes them, and the action of the functor on a morphism as
{lit}`instance.map`, each with its types. -/
def morphismOf (context : Context) : Core.Morphism Core.TypeTerm → JavaScript.Expression
  | .parameter name => .identifier name
  | .identity type => context.runtime.identity (lowerType context type)
  | .compose first second =>
    context.runtime.compose (morphismOf context first) (morphismOf context second)
  | .map domain codomain morphism =>
    .call (.instantiation (.member (.identifier "instance") "map")
        [lowerType context domain, lowerType context codomain])
      [morphismOf context morphism]

/-- Gives the predicate of TypeScript that a law takes, a function of the variables of the law and
of a value of the domain of its morphisms that tells by {lit}`equivalence` whether the two morphisms
give one value. -/
def lawOf (context : Context) (law : Core.Law Core.TypeTerm) : JavaScript.Property :=
  let equivalence : JavaScript.Expression := match law.equivalence with
    | some object => .instantiation (.identifier "equivalence") [lowerType context object]
    | none => .identifier "equivalence"
  .mk (some (documentationOf law.documentation)) law.name
    (.arrow (law.typeParameters.map fun parameter ↦ .mk .inferred parameter none none)
      ((law.parameters.map fun (name, type) ↦
          .mk (.identifier name) (some (lowerType context type))) ++
        [.mk (.identifier "value") (some (lowerType context law.domain))])
      .inline (some (.keyword .boolean))
      (.expression (.call equivalence
        [.call (.parenthesized (morphismOf context law.left)) [.identifier "value"],
          .call (.parenthesized (morphismOf context law.right)) [.identifier "value"]])))

/-- Gives the declarations of TypeScript that a class of functors takes, given its naming, its
documentation and that of its constructor and of the predicates of its axioms, the name of its
functor, its fields, and its laws. -/
def lowerFunctorClass (context : Context) (naming : Naming)
    (documentation constructor axioms : Core.Documentation) (functor : String)
    (fields : List (Core.Field Core.TypeTerm)) (laws : List (Core.Law Core.TypeTerm)) :
    List JavaScript.Statement :=
  let typeName := typeNameOf naming
  let types := context.runtime.types
  let functorType := JavaScript.TypeExpression.reference (.identifier functor) []
  let generic : JavaScript.TypeParameter := .mk .inferred functor (some types.typeConstructor) none
  let instanceType := JavaScript.TypeExpression.reference (.identifier typeName) [functorType]
  let kindAtX := types.object functorType (.reference (.identifier "X") [])
  [.interface (some (documentationOf documentation)) true typeName
      [.mk (varianceOf context.parametersOf functor (fields.map (·.type))) functor
        (some types.typeConstructor) none]
      (some (types.typeClass functorType))
      (membersOf context fields),
    .constant (some (documentationOf constructor)) true (constructorNameOf naming) none
      (.arrow [generic] [.mk (.identifier "fields") (some instanceType)] .inline none
        (.expression (.identifier "fields"))),
    .constant (some (documentationOf axioms)) true
      (if naming.takesModuleName then "axioms" else s!"{valueNameOf naming}Axioms") none
      (.arrow [generic]
        [.mk (.identifier "instance") (some instanceType),
          .mk (.identifier "equivalence")
            (some (.function [.mk .inferred "X" none none]
              [.mk (.identifier "self") (some kindAtX), .mk (.identifier "that") (some kindAtX)]
              (.keyword .boolean)))]
        .lines none (.expression (.parenthesized (.object (laws.map (lawOf context))))))]

end Translator.Target.JavaScript
