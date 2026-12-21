/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Refusal
public import Translator.Target.JavaScript.Lowering.Type

import Translator.Target.JavaScript.Lowering.Body
import Translator.Target.JavaScript.Lowering.Declaration.Alias
import Translator.Target.JavaScript.Lowering.Declaration.Structure

/-!
# Module

The module defines the writing of a module of the core in a runtime: what a runtime writes of a
module beyond what every runtime writes alike, and the declarations of a module, every declaration
in the order of the module, which every runtime writes alike for a function by its implementation,
a structure by its constructor, and a type alias, and which the runtime writes for every other
kind.

## Implementation Notes

The writing gives the documentation of the declarations that a runtime derives, a function at the
monad of the computations and the constructor of a structure, as the core holds the documentation
of the theory alone, and a runtime may write it in its own words, as Effect does.

A function without a body is no declaration of a module, as a function of the theory takes its
body from the theory or a refusal.
-/

public section

namespace Translator.Target.JavaScript

/-- What a runtime writes of a module of the core beyond what every runtime writes alike: the
runtime, the documentation of a function at the monad that it is written at and of the constructor
of a structure, given the documentation of the declaration in the theory, and the declarations of
every other kind of declaration, given the module, or a refusal where the runtime writes no
declaration of the kind. -/
structure Writing where
  /-- The runtime. -/
  runtime : Runtime
  /-- The documentation of a function at the monad that it is written at, by the name of the
  function, or a refusal where the function has none. -/
  functionDocumentationOf : Lean.Name → Core.Documentation → Option Core.FunctionMonad →
    Except Refusal Core.Documentation
  /-- The documentation of the constructor of a structure, by the name of the structure, or a
  refusal where the constructor has none. -/
  constructorDocumentationOf : Lean.Name → Core.Documentation → Except Refusal Core.Documentation
  /-- The declarations of every kind of declaration that is no function, structure, or type alias,
  or a refusal where the runtime writes none. -/
  lowerDeclaration : Context → Core.Module Core.TypeTerm Core.Argument →
    Core.Declaration Core.TypeTerm Core.Argument → Except Refusal (List JavaScript.Statement)

/-- Gives the declarations of a module of the core in the runtime of a writing, every declaration in
the order of the module, given the functions that the modules of the package declare, by their
modules and their names, and the bundled structures of the other modules of the theory, or refuses
with the reason of the first declaration that the runtime does not write or whose body or
documentation it cannot write. The context takes the runtime of the writing. -/
def lowerModule (writing : Writing) (context : Context)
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
      return [← implementationOf context bundles functions reference
        (← writing.functionDocumentationOf reference documentation monad)
        (typeParameters ++ bundledParameters) monad signature body]
    | .function .. => return []
    | .structure reference documentation typeParameters fields =>
      return lowerStructure context naming documentation
        (← writing.constructorDocumentationOf reference documentation) typeParameters fields
    | .alias _ documentation typeParameters type =>
      return lowerAlias context naming documentation typeParameters type
    | _ => writing.lowerDeclaration context module declaration

end Translator.Target.JavaScript
