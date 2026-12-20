/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Lowering.Type

import Translator.Target.JavaScript.Effect.Declaration.Basic
import Translator.Target.JavaScript.Lowering.Declaration.Basic
import Translator.Target.JavaScript.Lowering.Polarity

/-!
# Functor Class

The module defines the declarations of TypeScript that a class of functors of the core takes in
Effect: an interface that extends the type class of Effect, a constructor, and the predicates of its
axioms, a function of an instance and of an equivalence of the values of the functor.
-/

public section

namespace Translator.Target.JavaScript.Effect

/-- Gives the declarations of TypeScript that a class of functors takes, given its naming, its
documentation and that of its constructor and of the predicates of its axioms, the name of its
functor, its fields, and its laws. -/
def lowerFunctorClass (context : Context) (naming : Naming)
    (documentation constructor axioms : Core.Documentation) (functor : String)
    (fields : List (Core.Field Core.TypeTerm)) (laws : List (Core.Law Core.TypeTerm)) :
    List JavaScript.Statement :=
  let typeName := typeNameOf naming
  let generic : JavaScript.TypeParameter :=
    .mk .inferred functor (some (.reference (.symbol (.effect "HKT" "TypeLambda")) [])) none
  let instanceType := JavaScript.TypeExpression.reference (.identifier typeName)
    [.reference (.identifier functor) []]
  [.interface (some (documentationOf documentation)) true typeName
      [.mk (varianceOf context.parametersOf functor (fields.map (·.type))) functor
        (some (.reference (.symbol (.effect "HKT" "TypeLambda")) [])) none]
      (some (.reference (.symbol (.effect "HKT" "TypeClass"))
        [.reference (.identifier functor) []]))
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
              [.mk (.identifier "self")
                  (some (kindOf functor (.reference (.identifier "X") []))),
                .mk (.identifier "that")
                  (some (kindOf functor (.reference (.identifier "X") [])))]
              (.keyword .boolean)))]
        .lines none (.expression (.parenthesized (.object (laws.map (lawOf context))))))]

end Translator.Target.JavaScript.Effect
