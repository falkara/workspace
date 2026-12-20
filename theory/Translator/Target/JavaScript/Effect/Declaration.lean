/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Refusal
public import Translator.Target.JavaScript.Lowering.Type

import Translator.Target.JavaScript.Effect.Declaration.Basic
import Translator.Target.JavaScript.Effect.Declaration.Bundled
import Translator.Target.JavaScript.Effect.Declaration.CurriedFunctor
import Translator.Target.JavaScript.Effect.Declaration.DataStructure
import Translator.Target.JavaScript.Effect.Declaration.FunctorClass
import Translator.Target.JavaScript.Effect.Declaration.Refinement
import Translator.Target.JavaScript.Effect.Declaration.TypeLambda
import Translator.Target.JavaScript.Effect.Declaration.Value
import Translator.Target.JavaScript.Lowering.Declaration.Alias
import Translator.Target.JavaScript.Lowering.Declaration.Function
import Translator.Target.JavaScript.Lowering.Declaration.Structure

/-!
# Declaration

The module defines the declarations of TypeScript that a declaration of the core takes in Effect,
by the kind of the declaration, each kind in a module of its own, as the reading of the theory reads
each kind in a module of its own: a structure, a type alias, and a function, which every runtime
writes alike, under {lit}`Translator/Target/JavaScript/Lowering/Declaration`, and a structure of
data, a refinement, a bundled structure, a type lambda, a curried functor, a class of functors, and
a value under {lit}`Translator/Target/JavaScript/Effect/Declaration`. Every declaration and every
field takes its documentation comment.

## Implementation Notes

The core holds the documentation of the theory alone, so the lowering takes that of every function
that Effect derives, such as a constructor or a function at the monad of Effect, from what it is
given, and the palette, which leaves every documentation out, gives none.

An instance takes no declaration here, as the module of the package writes it with its
implementation, {lit}`Translator/Target/JavaScript/Effect/Module`.
-/

public section

namespace Translator.Target.JavaScript.Effect

/-- What gives the documentation that Effect writes of the function of a role that it derives from a
declaration, given the word of the constructor for the role of a constructor, or refuses where the
function has none. -/
abbrev DerivedComments :=
  (declaration : Lean.Name) → (role : Lean.Export.Derived) → (constructor : String) →
    Except Refusal Core.Documentation

/-- Gives no text for every function, for a reader of the declarations that leaves their
documentation out, such as the palette of the editor. -/
def DerivedComments.empty : DerivedComments :=
  fun _ _ _ ↦ pure { text := "", addresses := [] }

/-- Gives the documentation that a function takes at the monad that it is written at, given its
documentation in the theory: that of the role of a function at the monad of the computations, which
Effect writes apart, and its own otherwise, or refuses where the function of the role has none. -/
def functionCommentOf (comments : DerivedComments) (declaration : Lean.Name)
    (documentation : Core.Documentation) (monad : Option Core.FunctionMonad) :
    Except Refusal Core.Documentation :=
  if monad matches some (.computation ..) then comments declaration .effect ""
  else pure documentation

/-- Gives the declarations of TypeScript that a declaration of the core takes in a file of a
module of the theory, with the documentation of the functions that Effect derives from it and the
class of functors, where the theory gives one, or refuses where a structure of data or a refinement
holds a type that takes no schema and where a derived function has no documentation. -/
def lowerDeclaration (context : Context) (comments : DerivedComments)
    (functorClass : Option Lean.Name)
    (declaration : Core.Declaration Core.TypeTerm Core.Argument) :
    Except Refusal (List JavaScript.Statement) := do
  let naming := context.namingOf declaration.declaration
  let commentOf := fun (role : Lean.Export.Derived) (constructor : String) ↦
    comments declaration.declaration role constructor
  match declaration with
  | .data name documentation fields =>
    -- The constructor brands the fields without a check.
    lowerDataStructure context naming name documentation (← commentOf .schema "")
      (← commentOf .constructor "unsafe") fields
  | .refinement name documentation base condition =>
    lowerRefinement context naming name documentation (← commentOf .schema "") base condition
  | .structure _ documentation typeParameters fields =>
    -- The constructor of a structure without a schema gives the fields as they are.
    pure (lowerStructure context naming documentation (← commentOf .constructor "data")
      typeParameters fields)
  | .bundled _ documentation root typeParameters extended fields =>
    let primitive ← commentOf .primitiveConstructor ""
    -- The root alone takes a guard, which tells a value of every structure that applies it.
    let guard ← if root matches .own then some <$> commentOf .guard "" else pure none
    pure (lowerBundled context functorClass naming documentation
      (← commentOf .constructor "smart") primitive guard root typeParameters extended fields)
  | .lambda _ documentation typeParameters object =>
    pure (lowerTypeLambda context naming documentation typeParameters object)
  | .curried _ documentation typeParameters parameter object record =>
    pure (lowerCurriedFunctor context naming documentation typeParameters parameter object record)
  | .functorClass _ documentation functor fields laws =>
    pure (lowerFunctorClass context naming documentation (← commentOf .constructor "data")
      (← commentOf .axioms "") functor fields laws)
  | .alias _ documentation typeParameters type =>
    pure (lowerAlias context naming documentation typeParameters type)
  | .function name documentation typeParameters bundledParameters monad signature _ =>
    pure (lowerFunction context naming (← functionCommentOf comments name documentation monad)
      typeParameters bundledParameters monad signature)
  | .value _ documentation type value =>
    pure (lowerValue context naming documentation type value)
  | .instance .. => pure []
  | .computationConstructor _ typeParameters monad computation fields =>
    pure [lowerComputationConstructor context naming (← commentOf .effectConstructor "")
      typeParameters monad computation fields]

end Translator.Target.JavaScript.Effect
