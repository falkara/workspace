/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Lean.Reify.Declaration.Basic

/-!
# Function

The module defines the reading of a function of the theory into the declarations of the core: its
signature after its type parameters, at every monad that it is written at where its type takes a
monad as a type parameter.

## Implementation Notes

A function in a monad is read at every monad that it is written at, each under the name of the
function, as every target names a function at a monad by conventions of its own, and the one at the
monad of the computations takes the comment of its role.
-/

public section

namespace Translator.Lean

/-- Gives the declaration of the core that a function takes at a monad, given its documentation,
its type parameters, the rest of its type, and its value: its signature with a type parameter for
every field whose value is a type of a bundled structure among its parameters, such as
{lit}`State` of a coalgebra. Its body is read apart, where a target takes the function from the
theory. -/
def functionOf (subject : Subject) (documentation : Core.Documentation)
    (typeParameters : List (Core.TypeParameter Tree)) (monad : Option Core.FunctionMonad)
    (rest : Lean.Expr) (value? : Option Lean.Expr) :
    Lean.MetaM (List (Core.Declaration Tree Tree)) :=
  unbundledOf rest value? fun bundledParameters unbundled ↦ do
    let unbundled ← normalizedOf subject.rules unbundled
    return [Core.Declaration.function subject.name documentation
      (typeParameters.map (·.name)) (← bundledParameters.mapM binderNameOf) monad
      (← reify subject.context (fuelOf unbundled) unbundled) none]

/-- Gives the declarations of the core that a function takes, one at every monad that it is written
at, or refuses with the reason where it has none. -/
def readFunction (subject : Subject) : Lean.MetaM (List (Core.Declaration Tree Tree)) := do
  if let some readings ← functionMonadsOf subject.rules (← Lean.getConstInfo subject.name)
      subject.identityAlone then
    return ← readings.flatMapM fun (information, monad) ↦
      parametersOf subject.rules information fun parameters rest value? ↦ do
        let typeParameters ← parameters.toList.mapM (typeParameterOf subject.context)
        match monad with
        | .computation .. =>
          functionOf subject (← subject.derived .effect) typeParameters (some monad) rest value?
        | _ => functionOf subject (← subject.comment) typeParameters (some monad) rest value?
  subject.withParameters fun _ typeParameters rest value? ↦ do
    functionOf subject (← subject.comment) typeParameters none rest value?

end Translator.Lean
