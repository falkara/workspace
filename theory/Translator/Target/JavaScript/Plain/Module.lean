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
import Translator.Target.JavaScript.Lowering.Declaration.Basic
import Translator.Target.JavaScript.Lowering.Declaration.Structure

/-!
# Module

The module defines the declarations of a module of the core in the runtime of plain objects, every
declaration in the order of the module: a structure by its constructor, a bundled structure by its
constructors, which give the object of its fields, and a function by its implementation. A type
lambda and a curried functor give no declaration, as they are types alone. A structure of data, a
refinement, a class of functors, an instance, and a value are refused.

## Implementation Notes

The declarations are meant for a file without its types, so a bundled structure takes no interface
and its constructors no annotation.

The constructor of a bundled structure takes no instance of the class of functors, which the
constructor of Effect takes for the inference of TypeScript alone.

The runtime takes the documentation of the theory alone, as the theory states the documentation of
every derived function in the words of Effect, so a constructor takes that of its structure.
-/

public section

namespace Translator.Target.JavaScript.Plain

/-- Gives the constant of the constructor of a bundled structure by its name, given the
documentation of the structure: the function of the fields that gives an expression. -/
def constructorOf (documentation : Core.Documentation) (name : String)
    (value : JavaScript.Expression) : JavaScript.Statement :=
  .constant (some (documentationOf documentation)) true name none
    (.arrow [] [.mk (.identifier "fields") none] .inline none (.expression value))

/-- Gives the declarations of a module of the core, every declaration in the order of the module,
given the functions that the modules of the package declare, by their modules and their names, and
the bundled structures of the other modules of the theory, or refuses with the reason of the first
declaration of a kind that the runtime does not write or whose body it cannot write. -/
def lowerModule (context : Context) (module : Core.Module Core.TypeTerm Core.Argument)
    (functions : List (Lean.Name × String) := []) (bundles : List Lean.Name := []) :
    Except Refusal (List JavaScript.Statement) := do
  let bundles := bundles ++ module.declarations.filterMap fun
    | .bundled reference .. => some reference
    | _ => none
  module.declarations.flatMapM fun declaration ↦ do
    let naming := context.namingOf declaration.declaration
    -- Every constructor of a bundled structure gives the structure of the primitive constructor.
    let built := JavaScript.Expression.call (.identifier (primitiveNameOf naming))
      [.identifier "fields"]
    match declaration with
    | .function reference documentation typeParameters bundledParameters monad signature
        (some body) =>
      return [← implementationOf context bundles functions reference documentation
        (typeParameters ++ bundledParameters) monad signature body]
    -- A function without a body is no declaration of a module, as a function of the theory takes
    -- its body from the theory or a refusal.
    | .function .. | .lambda .. | .curried .. => return []
    | .structure _ documentation typeParameters fields =>
      return lowerStructure context naming documentation documentation typeParameters fields
    | .alias _ documentation typeParameters type =>
      return lowerAlias context naming documentation typeParameters type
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
    | .data name .. | .refinement name .. | .functorClass name .. | .instance name ..
    | .value name .. => throw (.noPlainDeclaration name)

end Translator.Target.JavaScript.Plain
