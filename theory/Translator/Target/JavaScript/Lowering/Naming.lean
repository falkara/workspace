/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Core.Declaration
public import Translator.Target.JavaScript.Runtime

import Lean.Data.Name
import Translator.Target.JavaScript.Path
import Translator.Target.JavaScript.Name

meta import Mathlib.Init -- shake: keep

/-!
# Naming

The module defines the naming of a declaration of the theory in JavaScript: the module of the
theory whose file writes the declaration, and the words of the name that the declaration takes
there, such as {lit}`behavior` for {lit}`StreamCoalgebra.behavior` in the module
{lit}`StreamCoalgebra`; the names that the declaration, its constructors, and its instance take from
the words, with the expressions that name them from another module; and the words of a name in camel
case or in Pascal case, which a package and the palette name their parts by.

## Implementation Notes

A naming holds the words of a name rather than the name, as a declaration takes its words in Pascal
case where it is a type and in camel case where it is a value.

The module of a declaration is a function of the name of the declaration that the naming is given,
as the module follows from where the theory declares and the design exports the declaration,
which the name alone does not tell. The name that the export of a declaration gives is a function of
the name as well, as the design gives it.

The core holds the words of a function at every monad, as every target names a function at a monad
by conventions of its own.

A declaration of Mathlib takes the words of its name from the last word that names its module, such
as {lit}`Functor` and {lit}`comp` for {lit}`CategoryTheory.Functor.comp` in the module
{lit}`Functor`, as the namespaces of Mathlib before that word place the declaration in Mathlib
rather than in the package.
-/

public section

namespace Translator.Target.JavaScript

/-- A naming of a declaration of the theory in JavaScript. -/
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

/-- Gives the name that a declaration takes as a type, its words in Pascal case. -/
def typeNameOf (naming : Naming) : String :=
  pascalCaseOf naming.words

/-- Gives the name that a declaration takes as a value, its words in camel case. -/
def valueNameOf (naming : Naming) : String :=
  camelCaseOf naming.words

/-- Gives the naming that a function takes in a runtime at the monad that it is written at: at the
monad of the computations, the words of the function without a final {lit}`M`, which names a
function in a monad in Lean, as {lit}`behaviorM`, followed by the word of the runtime, such as
{lit}`behaviorEffect`, and the naming itself at every other monad. -/
def functionNamingOf (runtime : Runtime) (monad : Option Core.FunctionMonad) (naming : Naming) :
    Naming :=
  if monad matches some (.computation ..) then
    { naming with
      words := match naming.words.getLast? with
        | some last =>
          if last.endsWith "M" then
            naming.words.dropLast ++ [String.ofList last.toList.dropLast, runtime.computationWord]
          else naming.words ++ [runtime.computationWord]
        | none => [runtime.computationWord] }
  else naming

/-- Gives the name that the instance of the class of functors that a functor takes takes, given the
class: the name of the class in camel case where the functor takes the name of its module, such as
{lit}`functor`, and the name of the functor otherwise. -/
def instanceNameOf (functorClass : Option Naming) (naming : Naming) : String :=
  if naming.takesModuleName then ((functorClass.map typeNameOf).getD "").decapitalize
  else valueNameOf naming

/-- Gives the name of the constructor of a structure: {lit}`make` where it takes the name of its
module, and its words in camel case otherwise, followed by {lit}`Unsafe` where the constructor
brands a value without a check. -/
def constructorNameOf (naming : Naming) : String :=
  s!"{if naming.takesModuleName then "make" else valueNameOf naming}\
    {if naming.unchecked then "Unsafe" else ""}"

/-- Gives the name of the primitive constructor of a bundled structure: {lit}`of` where it takes the
name of its module, and its words in camel case followed by {lit}`Of` otherwise. -/
def primitiveNameOf (naming : Naming) : String :=
  if naming.takesModuleName then "of" else s!"{valueNameOf naming}Of"

/-- Gives the expression of a member of the module that holds a declaration, in a module: the name
alone where the module is the same, and the symbol of the module of the declaration otherwise,
which the file imports as a namespace after the last word of the module of the theory. -/
def theoryMemberOf (theory module : Lean.Name) (naming : Naming) (member : String) :
    JavaScript.Expression :=
  if naming.module == module then .identifier member
  else .symbol (.theory (match naming.module with
      | .str _ last => last
      | _ => "")
    (pathOf theory naming.module) member)

/-- Gives the symbol of a member of the module of the package that holds a declaration, which a
test imports as a namespace after the last word of the module of the theory. -/
def packageOf (theory : Lean.Name) (naming : Naming) (member : String) :
    JavaScript.Symbol :=
  .package (match naming.module with
      | .str _ last => last
      | _ => "")
    (pathOf theory naming.module) member

end Translator.Target.JavaScript
