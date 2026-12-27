/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Source.Lean.Export
public import Translator.Target.JavaScript.Refusal
public import Translator.Target.JavaScript.Lowering.Type

import Translator.Target.JavaScript.Lowering.Body
import Translator.Target.JavaScript.Lowering.Declaration.Alias
import Translator.Target.JavaScript.Lowering.Declaration.CurriedFunctor
import Translator.Target.JavaScript.Lowering.Declaration.FunctorClass
import Translator.Target.JavaScript.Lowering.Declaration.Instance
import Translator.Target.JavaScript.Lowering.Declaration.Structure
import Translator.Target.JavaScript.Lowering.Declaration.TypeLambda

/-!
# Module

The module defines the writing of a module of the core in a runtime: what a runtime writes of a
module beyond what every runtime writes alike, and the declarations of a module, every declaration
in the order of the module, which every runtime writes alike for a function by its implementation,
a structure by its constructor, a type alias, a type lambda, a curried functor, a class of functors,
and an instance, and which the runtime writes for every other kind.

## Implementation Notes

The core holds the documentation of the theory alone, so the lowering takes that of every function
that it derives, such as a constructor, the predicates of the axioms of a class of functors, and an
instance, from what it is given, and the palette, which leaves every documentation out, gives none.
A runtime gives the documentation of a function at the monad of the computations itself, as Effect
writes it in its own words.

A function without a body is no declaration of a module, as a function of the theory takes its
body from the theory or a refusal.
-/

public section

namespace Translator.Target.JavaScript

/-- What gives the documentation of the function of a role that the translator derives from a
declaration, given the word of the constructor for the role of a constructor, or refuses where the
function has none. -/
abbrev DerivedComments :=
  (declaration : Lean.Name) → (role : Source.Lean.Export.Derived) → (constructor : String) →
    Except Refusal Core.Documentation

/-- Gives no text for every function, for a reader of the declarations that leaves their
documentation out, such as the palette of the editor. -/
def DerivedComments.empty : DerivedComments :=
  fun _ _ _ ↦ pure { text := "", addresses := [] }

/-- What a runtime writes of a module of the core beyond what every runtime writes alike: the
runtime, the documentation of a function at the monad of the computations, given the documentation
of the functions that the translator derives and that of the function in the theory, and the
declarations of every other kind of declaration, given the documentation of the derived functions
and the module, or a refusal where the runtime writes no declaration of the kind. -/
structure Writing where
  /-- The runtime. -/
  runtime : Runtime
  /-- The documentation of a function at the monad of the computations, by the name of the
  function, or a refusal where the function has none. -/
  computationDocumentationOf : DerivedComments → Lean.Name → Core.Documentation →
    Except Refusal Core.Documentation
  /-- The declarations of every kind of declaration that every runtime does not write alike, or a
  refusal where the runtime writes none. -/
  lowerDeclaration : Context → DerivedComments → Core.Module Core.TypeTerm Core.Argument →
    Core.Declaration Core.TypeTerm Core.Argument → Except Refusal (List JavaScript.Statement)

/-- Gives the declarations of a module of the core in the runtime of a writing, every declaration in
the order of the module, given the documentation of the functions that the translator derives, the
functions that the modules of the package declare, by their modules and their names, and the
bundled structures of the other modules of the theory, or refuses with the reason of the first
declaration that the runtime does not write or whose body or documentation it cannot write. The
context takes the runtime of the writing. -/
def lowerModule (writing : Writing) (context : Context) (comments : DerivedComments)
    (module : Core.Module Core.TypeTerm Core.Argument)
    (functions : List (Lean.Name × String) := []) (bundles : List Lean.Name := []) :
    Except Refusal (List JavaScript.Statement) := do
  let context := { context with runtime := writing.runtime }
  let bundles := bundles ++ module.declarations.filterMap fun
    | .bundled reference .. => some reference
    | _ => none
  module.declarations.flatMapM fun declaration ↦ do
    let naming := context.namingOf declaration.declaration
    match declaration with
    | .function reference documentation typeParameters bundledParameters monad signature
        (some body) =>
      let documentation ← if monad matches some (.computation ..) then
          writing.computationDocumentationOf comments reference documentation
        else pure documentation
      return [← implementationOf context bundles functions reference documentation
        (typeParameters ++ bundledParameters) monad signature body]
    | .function .. => return []
    | .structure reference documentation typeParameters fields =>
      return lowerStructure context naming documentation
        (← comments reference .constructor "data") typeParameters fields
    | .alias _ documentation typeParameters type =>
      return lowerAlias context naming documentation typeParameters type
    | .lambda _ documentation typeParameters object =>
      return lowerTypeLambda context naming documentation typeParameters object
    | .curried _ documentation typeParameters parameter object record =>
      return lowerCurriedFunctor context naming documentation typeParameters parameter object
        record
    | .functorClass reference documentation functor fields laws =>
      return lowerFunctorClass context naming documentation
        (← comments reference .constructor "data") (← comments reference .axioms "") functor
        fields laws
    | .instance reference typeParameters (some body) =>
      instanceImplementationOf context module.functorClass reference
        (← comments reference .instance "") typeParameters body
    | .instance .. => return []
    | _ => writing.lowerDeclaration context comments module declaration

end Translator.Target.JavaScript
