/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Lowering.Module

import Translator.Target.JavaScript.Lowering.Declaration.Basic
import Translator.Target.JavaScript.Runtime.Plain

/-!
# Module

The module defines the writing of a module of the core in the runtime of plain objects: every
declaration that every runtime does not write alike, a bundled structure by its constructors, which
give the object of its fields, and the constructor of a kind of system in a monad. A structure of
data, a refinement, and a value are refused.

## Implementation Notes

The declarations are meant for a file without its types, so a bundled structure takes no interface
and its constructors no annotation.

The constructor of a bundled structure takes no instance of the class of functors, which the
constructor of Effect takes for the inference of TypeScript alone.

The runtime takes the documentation of the theory for a function at the monad of the computations,
as the documentation that the translator derives for it speaks of Effect, and a constructor of a
bundled structure takes that of its structure.
-/

public section

namespace Translator.Target.JavaScript

namespace Plain

/-- Gives the constant of the constructor of a bundled structure by its name, given the
documentation of the structure: the function of the fields that gives an expression. -/
def constructorOf (documentation : Core.Documentation) (name : String)
    (value : JavaScript.Expression) : JavaScript.Statement :=
  .constant (some (documentationOf documentation)) true name none
    (.arrow [] [.mk (.identifier "fields") none] .inline none (.expression value))

/-- Gives the declarations of a declaration of the core of a module that every runtime does not
write alike, given the module, or refuses where the runtime writes none of its kind. -/
def lowerDeclaration (context : Context) (module : Core.Module Core.TypeTerm Core.Argument)
    (declaration : Core.Declaration Core.TypeTerm Core.Argument) :
    Except Refusal (List JavaScript.Statement) := do
  let naming := context.namingOf declaration.declaration
  -- Every constructor of a bundled structure gives the structure of the primitive constructor.
  let built := JavaScript.Expression.call (.identifier (primitiveNameOf naming))
    [.identifier "fields"]
  match declaration with
  | .bundled _ documentation .. =>
    return [constructorOf documentation (constructorNameOf naming) built,
      constructorOf documentation (primitiveNameOf naming) (.identifier "fields")]
  | .computationConstructor reference .. =>
    let documentation := (module.declarations.findSome? fun
      | .bundled name documentation .. =>
        if name == reference then some documentation else none
      | _ => none).getD { text := "", addresses := [] }
    return [constructorOf documentation
      s!"{constructorNameOf naming}{context.runtime.computationWord}" built]
  | .function .. | .structure .. | .alias .. | .lambda .. | .curried .. | .functorClass ..
  | .instance .. => return []
  | .data name .. | .refinement name .. | .value name .. => throw (.noPlainDeclaration name)

end Plain

/-- The writing of a module in the runtime of plain objects. -/
def Writing.plain : Writing where
  runtime := .plain
  computationDocumentationOf _ _ documentation := pure documentation
  lowerDeclaration context _ := Plain.lowerDeclaration context

end Translator.Target.JavaScript
