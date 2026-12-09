/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

import Lean.Data.Name

meta import Mathlib.Init -- shake: keep

/-!
# Naming

The module defines the naming of a declaration of the theory in Effect: the module of the theory
whose file writes the declaration, and the words of the name that the declaration takes there, such
as {lit}`behavior` for {lit}`StreamCoalgebra.behavior` in the module {lit}`StreamCoalgebra`, and
the words of a name in camel case or in Pascal case, which a package of Effect and the palette name
their parts by.

## Implementation Notes

A naming holds the words of a name rather than the name, as a declaration takes its words in Pascal
case where it is a type and in camel case where it is a value.

The module of a declaration is a function of the name of the declaration that the naming is given,
as the module follows from where the theory and its binding declare and export the declaration,
which the name alone does not tell.
-/

public section

namespace Translator.Effect

/-- A naming of a declaration of the theory in Effect. -/
structure Naming where
  /-- The module of the theory whose file writes the declaration. -/
  module : Lean.Name
  /-- The words of the name that the declaration takes. -/
  words : List String
  /-- Whether the declaration takes the name of its module, as the structure
  {lit}`StreamCoalgebra` does in the module {lit}`StreamCoalgebra`, so that its words are those of
  its module. -/
  takesModuleName : Bool := false
  deriving Repr, DecidableEq

/-- Gives the words of the name of a declaration after the namespace of its package. -/
def Naming.wordsOf (packageNamespace declaration : Lean.Name) : List String :=
  (declaration.replacePrefix packageNamespace .anonymous).components.map (·.toString)

/-- Gives the words of the name of a declaration after the namespace of its package and the name of
its module, such as {lit}`behavior` for {lit}`StreamCoalgebra.behavior` in the module
{lit}`StreamCoalgebra`, and none where the declaration takes the name of its module, such as
{lit}`StreamCoalgebra` itself. -/
def Naming.localWordsOf (packageNamespace module declaration : Lean.Name) : List String :=
  match Naming.wordsOf packageNamespace declaration, module with
  | first :: rest, .str _ last => if first.toLower == last.toLower then rest else first :: rest
  | words, _ => words

/-- Gives the naming of a declaration of the theory, given the namespace of its package and the
module of every declaration, with the words of its name after the name of its module, or the words
of the name of the module where the declaration takes it. -/
def namingOf (packageNamespace : Lean.Name) (moduleOf : Lean.Name → Lean.Name)
    (declaration : Lean.Name) : Naming :=
  let module := moduleOf declaration
  let localWords := Naming.localWordsOf packageNamespace module declaration
  {
    module
    words :=
      if localWords.isEmpty then Naming.wordsOf packageNamespace declaration else localWords
    takesModuleName := localWords.isEmpty }

/-- Gives the words of a name in camel case or in Pascal case, each opening at a capital letter but
the first. -/
def wordsOf (name : String) : List String :=
  let (current, words) := name.toList.foldr
    (fun character (current, words) ↦
      if character.isUpper then ([], String.ofList (character :: current) :: words)
      else (character :: current, words))
    ([], [])
  if current.isEmpty then words else String.ofList current :: words

end Translator.Effect
