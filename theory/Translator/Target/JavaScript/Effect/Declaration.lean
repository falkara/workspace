/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Refusal
public import Translator.Target.JavaScript.Effect.Type

import Translator.Target.JavaScript.Effect.Declaration.Alias
import Translator.Target.JavaScript.Effect.Declaration.Basic
import Translator.Target.JavaScript.Effect.Declaration.Bundled
import Translator.Target.JavaScript.Effect.Declaration.CurriedFunctor
import Translator.Target.JavaScript.Effect.Declaration.DataStructure
import Translator.Target.JavaScript.Effect.Declaration.Function
import Translator.Target.JavaScript.Effect.Declaration.FunctorClass
import Translator.Target.JavaScript.Effect.Declaration.Refinement
import Translator.Target.JavaScript.Effect.Declaration.Structure
import Translator.Target.JavaScript.Effect.Declaration.TypeLambda
import Translator.Target.JavaScript.Effect.Declaration.Value

/-!
# Declaration

The module defines the declarations of TypeScript that a declaration of the core takes in Effect,
by the kind of the declaration, each kind in a module of its own under
{lit}`Translator/Target/JavaScript/Effect/Declaration`, as the reading of the theory reads each kind in a
module of its own: a structure of data, a refinement, a structure, a bundled structure, a type
lambda, a curried functor, a class of functors, a type alias, a function, and a value. Every
declaration and every field takes its documentation comment.

## Implementation Notes

An instance takes no declaration here, as the module of the package writes it with its
implementation, {lit}`Translator/Target/JavaScript/Effect/Module`.
-/

public section

namespace Translator.Target.JavaScript.Effect

/-- Gives the declarations of TypeScript that a declaration of the core takes in a file of a
module of the theory, with the class of functors, where the theory gives one, or refuses where a
structure of data or a refinement holds a type that takes no schema. -/
def lowerDeclaration (context : Context) (functorClass : Option Lean.Name)
    (declaration : Core.Declaration Core.TypeTerm Core.Argument) :
    Except Refusal (List JavaScript.Statement) :=
  let naming := context.namingOf declaration.declaration
  match declaration with
  | .data name documentation schema constructor fields =>
    lowerDataStructure context naming name documentation schema constructor fields
  | .refinement name documentation schema base condition =>
    lowerRefinement context naming name documentation schema base condition
  | .structure _ documentation constructor typeParameters fields =>
    pure (lowerStructure context naming documentation constructor typeParameters fields)
  | .bundled _ documentation constructor root typeParameters extended fields =>
    pure (lowerBundled context functorClass naming documentation constructor root typeParameters
      extended fields)
  | .lambda _ documentation typeParameters object =>
    pure (lowerTypeLambda context naming documentation typeParameters object)
  | .curried _ documentation typeParameters parameter object record =>
    pure (lowerCurriedFunctor context naming documentation typeParameters parameter object record)
  | .functorClass _ documentation constructor axioms functor fields laws =>
    pure (lowerFunctorClass context naming documentation constructor axioms functor fields laws)
  | .alias _ documentation typeParameters type =>
    pure (lowerAlias context naming documentation typeParameters type)
  | .function _ documentation typeParameters bundledParameters monad signature _ =>
    pure (lowerFunction context naming documentation typeParameters bundledParameters monad
      signature)
  | .value _ documentation type value =>
    pure (lowerValue context naming documentation type value)
  | .instance .. => pure []
  | .computationConstructor _ documentation typeParameters monad computation fields =>
    pure [lowerComputationConstructor context naming documentation typeParameters monad
      computation fields]

end Translator.Target.JavaScript.Effect
