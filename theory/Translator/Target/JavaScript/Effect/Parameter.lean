/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Core.Declaration
public import Lean.Data.Json.FromToJson.Basic

import Translator.Core.Json

meta import Mathlib.Init -- shake: keep

/-!
# Parameter

The module defines what the target Effect knows of a type parameter of a declaration of the theory
beside the type of the core that names the declaration, the default value of the parameter and the
polarities at which the declaration takes it, and the order in which TypeScript takes the type
parameters of a declaration and the arguments of a type that names one.

## Implementation Notes

TypeScript takes a type parameter with a default value after every other one, so the parameters
and the arguments without a default value come first, in the order of the theory, and those with
one follow. An argument past the parameters of the declaration, such as the state space of a kind
of system, has no default value. A type leaves out every last argument that equals the default
value of its parameter, as TypeScript takes the default value in its place.

An argument equals a default value where the two are one argument of the core, which tells a
default value that names no other parameter, as the default value of the monad of a kind of system,
the identity, does not.
-/

public section

namespace Translator.Target.JavaScript.Effect

/-- What the target knows of a type parameter of a declaration of the theory. -/
structure DeclaredParameter where
  /-- The default value of the parameter, where it takes one. -/
  default : Option Core.Argument
  /-- The polarities at which the declaration takes the parameter, {name}`true` for a positive
  one. -/
  polarities : List Bool
  deriving Repr, BEq, Lean.ToJson, Lean.FromJson

/-- Gives the type parameters of a declaration in the order that TypeScript takes them: every
parameter without a default value, and then every parameter with one. -/
def orderedParametersOf {κ : Type} (parameters : List (Core.TypeParameter κ)) :
    List (Core.TypeParameter κ) :=
  parameters.filter (·.default.isNone) ++ parameters.filter (·.default.isSome)

/-- Gives what a target writes for the arguments of a declaration in the order that TypeScript
takes them, from the arguments in the order of the type parameters of the declaration, each with
what the target writes for it: every argument of a parameter without a default value and every
argument past the parameters, and then every argument of a parameter with a default value, up to
the last one that differs from the default value. -/
def orderedArgumentsOf {α : Type} (parameters : List DeclaredParameter)
    (arguments : List (Core.Argument × α)) : List α :=
  let paired := arguments.zipIdx.map fun ((argument, written), index) ↦
    (argument, written, (parameters[index]?).bind (·.default))
  let required := paired.filterMap fun
    | (_, written, none) => some written
    | _ => none
  let defaulted := paired.filterMap fun
    | (argument, written, some default) => some (written, argument == default)
    | _ => none
  required ++ (defaulted.reverse.dropWhile (·.2)).reverse.map (·.1)

end Translator.Target.JavaScript.Effect
