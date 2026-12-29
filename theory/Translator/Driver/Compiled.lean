/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Core.Specification
public import Translator.Source.Lean.Export
public import Translator.Target.JavaScript.Lowering.Parameter

import Translator.Core.Json

/-!
# Compiled

The module defines the compiled theory: every declaration that the theory offers with its core and
with everything else that the writing of a package reads of it, so that a library is linked from the
compiled theory and the choice of its design without the theory and without Lean.

## Implementation Notes

A declaration without a counterpart stays in the compiled theory with the reason, as a library that
chooses it is refused with the reason, and a library that does not never asks.

The compiled theory holds the core by the names of the theory and the names of the target apart, so
the core is the same for every target. Its JSON is read back only by a program of the package, which
is built from the same declarations, so no form of it is stated for a reader of another language.
-/

public section

namespace Translator.Driver

open Translator.Target

deriving instance Lean.ToJson, Lean.FromJson for Source.Lean.Export.Derived

/-- A declaration of the theory as a library links it. -/
structure CompiledDeclaration where
  /-- The declaration. -/
  declaration : Lean.Name
  /-- The item of the catalog that it is a member of, where it is one. -/
  owner : Option Lean.Name
  /-- The module of Lean that declares it. -/
  module : Lean.Name
  /-- The line of the module that it stands on. -/
  line : Nat
  /-- Whether it is a theorem. -/
  isTheorem : Bool
  /-- The name that the theory describes it by in every package, where it is another than its own. -/
  exportedName : Option String
  /-- The name that it takes in the packages of the target Effect, where it is another than its
  own. -/
  effectName : Option String
  /-- The comments of the functions that Effect derives from it, by their roles. -/
  derived : List (Source.Lean.Export.Derived × String)
  /-- The addresses of the sources that its documentation names. -/
  addresses : List String
  /-- The word of its kind, such as {lit}`bundled`. -/
  kind : String
  /-- The roles of the functions that the translator derives from it. -/
  roles : List Source.Lean.Export.Derived
  /-- What Effect knows of its type parameters. -/
  parameters : List JavaScript.DeclaredParameter
  /-- Its declarations of the core, with their bodies. -/
  core : List (Core.Declaration Core.TypeTerm Core.Argument)
  /-- Its specification, where it is a theorem with a test. -/
  specification : Option Core.Specification
  /-- The laws of the class of functors at its instance. -/
  laws : List Core.InstanceLaw
  /-- The vectors of it, where it is a function with vectors. -/
  vectors : List Core.FunctionVector
  /-- The reason why it has no counterpart, where it has none. -/
  refusal : Option String
  /-- The reason why its tests have no counterpart, where a theorem, an instance, or a vector of it
  has none. -/
  testRefusal : Option String
  deriving Lean.ToJson, Lean.FromJson

/-- A compiled theory. -/
structure Compiled where
  /-- The declarations that the theory offers, every member of an item of the catalog in the order of
  the item where the whole theory is compiled. -/
  declarations : List CompiledDeclaration
  /-- The modules of Lean that hold them, in the order in which Lean imports the modules. -/
  modules : List Lean.Name
  /-- The names that Effect puts in place of the names of the core, by those names. -/
  names : List (String × String)
  /-- The class of functors, where the theory gives one. -/
  functorClass : Option Lean.Name
  deriving Lean.ToJson, Lean.FromJson

/-- The compiled theory of no declaration. -/
def Compiled.empty : Compiled where
  declarations := []
  modules := []
  names := []
  functorClass := none

/-- Gives the JSON text of a compiled theory with every declaration on a line of its own, so that a
change of one declaration changes one line of a file that a repository holds. -/
def Compiled.render (compiled : Compiled) : String :=
  let declarations := compiled.declarations.map fun declared ↦ (Lean.toJson declared).compress
  s!"\{\"declarations\":[\n{",\n".intercalate declarations}\n],\n\
    \"modules\":{(Lean.toJson compiled.modules).compress},\n\
    \"names\":{(Lean.toJson compiled.names).compress},\n\
    \"functorClass\":{(Lean.toJson compiled.functorClass).compress}}\n"

/-- Reads a compiled theory from its JSON text, or refuses with the reason. -/
def Compiled.read (text : String) : Except String Compiled := do
  Lean.fromJson? (← Lean.Json.parse text)

end Translator.Driver
