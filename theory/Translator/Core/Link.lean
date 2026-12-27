/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Lean.Data.NameMap.Basic
public import Translator.Core.Declaration

import Translator.Core.References

/-!
# Link

The module defines what the modules of the core take of the declarations that a library chooses: the
module without what it gives only beside a declaration that the library leaves out, and the
declarations that it needs and the library leaves out.

## Implementation Notes

The core of a declaration is the same in every library, so it names every declaration that it needs,
whether a library chooses it or not, as a compiled file names the symbols that a linker finds. The
functions are pure and read no environment of Lean, so a program that holds the core of a theory
links a library without the theory.

The constructor of a kind of system at the monad of a target is an addition to the kind, so a library
that leaves the monad out takes the kind without it, where every other need is an error of the
library.
-/

public section

namespace Translator.Core

/-- Gives the declarations that the body of a declaration names, where it has one. -/
def Declaration.bodyReferences : Declaration TypeTerm Argument → List Lean.Name
  | .function _ _ _ _ _ _ (some body) | .instance _ _ (some body) => body.term.references
  | _ => []

/-- Tells whether the counterpart of a declaration takes an instance of the class of functors: an
instance, and a bundled structure that takes a functor without a default value. -/
def Declaration.takesInstance : Declaration TypeTerm Argument → Bool
  | .instance .. => true
  | .bundled _ _ _ typeParameters _ _ =>
    typeParameters.any fun parameter ↦ parameter.kind == .functor && parameter.default.isNone
  | _ => false

/-- Gives a module with what a library that chooses declarations takes of it: without the
constructors at a monad that the library leaves out, and without a class of functors that it leaves
out. -/
def Module.linked (chosen : Lean.NameSet) (module : Module TypeTerm Argument) :
    Module TypeTerm Argument :=
  { module with
    declarations := module.declarations.filter fun
      | .computationConstructor _ _ _ computation _ => chosen.contains computation
      | _ => true
    functorClass := module.functorClass.filter chosen.contains }

/-- Gives every need of a module that a library that chooses declarations leaves out, the
declaration with the declaration that it needs, each once, in the order of the module, given the
class of functors of the theory, where it has one. -/
def Module.missing (chosen : Lean.NameSet) (functorClass : Option Lean.Name)
    (module : Module TypeTerm Argument) : List (Lean.Name × Lean.Name) :=
  (module.declarations.flatMap fun declaration ↦
    let needed := (if declaration.takesInstance then functorClass.toList else []) ++
      declaration.references ++ declaration.bodyReferences
    (needed.filter fun name ↦ name != declaration.declaration && !chosen.contains name).map
      (declaration.declaration, ·)).eraseDups

end Translator.Core
