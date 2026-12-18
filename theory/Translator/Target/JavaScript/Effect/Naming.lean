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
which the name alone does not tell. The name that the export of a declaration gives is a function of
the name as well, as the binding gives it.

A declaration of Mathlib takes the words of its name from the last word that names its module, such
as {lit}`Functor` and {lit}`comp` for {lit}`CategoryTheory.Functor.comp` in the module
{lit}`Functor`, as the namespaces of Mathlib before that word place the declaration in Mathlib
rather than in the package.
-/

public section

namespace Translator.Target.JavaScript.Effect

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
  /-- Whether the constructor of the declaration brands a value without a check, as that of a
  structure of data does, whose schema checks a value. -/
  unchecked : Bool := false
  deriving Repr, DecidableEq

/-- Gives the words of the name of a declaration in its package, given its module: the words after
the namespace of the package where the declaration lies in it, and else the words from the last
word that names the module, such as {lit}`Functor` and {lit}`comp` for
{lit}`CategoryTheory.Functor.comp` in the module {lit}`Functor`, or every word where none names
it. A word is the text of its component as it stands, never escaped, which the kernel of Lean
computes, as the certificate of a declaration that names others asks it to. -/
def Naming.wordsOf (packageNamespace module declaration : Lean.Name) : List String :=
  let words := (declaration.replacePrefix packageNamespace .anonymous).components.map
    (·.toString (escape := false))
  match module with
  | .str _ last =>
    if packageNamespace.isPrefixOf declaration then words
    else match (words.zipIdx.filter (·.1.toLower == last.toLower)).getLast? with
      | some (_, index) => words.drop index
      | none => words
  | _ => words

/-- Gives the words of a name after the name of its module, such as {lit}`behavior` for
{lit}`StreamCoalgebra` and {lit}`behavior` in the module {lit}`StreamCoalgebra`, and none where the
name is the name of its module, such as {lit}`StreamCoalgebra` itself. -/
def Naming.localWordsOf (module : Lean.Name) (words : List String) : List String :=
  match words, module with
  | first :: rest, .str _ last => if first.toLower == last.toLower then rest else first :: rest
  | words, _ => words

/-- Gives the naming of a declaration of the theory, given the namespace of its package, the module
of every declaration, and the name that the export of every declaration gives in place of its own,
where it gives one, with the words of its name after the name of its module, or the words of the
name of the module where the declaration takes it. -/
def namingOf (packageNamespace : Lean.Name) (moduleOf : Lean.Name → Lean.Name)
    (nameOf : Lean.Name → Option String) (declaration : Lean.Name) : Naming :=
  let module := moduleOf declaration
  let words := match nameOf declaration with
    | some name => [name]
    | none => Naming.wordsOf packageNamespace module declaration
  let localWords := Naming.localWordsOf module words
  {
    module
    words := if localWords.isEmpty then words else localWords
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

end Translator.Target.JavaScript.Effect
