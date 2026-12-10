/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

import Translator.Export.Command
import Mathlib.CategoryTheory.Yoneda

/-!
# Exponent Functor

The module gives the coyoneda embedding of {module}`Mathlib.CategoryTheory.Yoneda` at the category
of types, the exponent functor, which maps every type $`k` to the functor $`Y \mapsto (k \to Y)`,
the exponent $`Y^k`, and which the translator writes as TypeScript, its name and its comments
there, as a module of the package of the systems.

## Implementation Notes

The exponent functor takes the name {lit}`exponentFunctor` in the package, as Jacobs calls the
functor $`Y \mapsto Y^k` an exponent, whereas Mathlib names the embedding after Yoneda. The type
that the exponent functor maps takes the type parameter {lit}`Exponent` in TypeScript, as the type
is the exponent of $`Y^k`. The exponent functor takes a documentation comment of its own in
TypeScript, which writes it as the type of the functor it gives at an exponent, a type whose
comment opens with an article and names the exponent as the type parameter does.
-/

export_typescript CategoryTheory.coyoneda as "exponentFunctor"
  r"An exponent functor, which maps every type to the functions from the exponent into the type."
  (k → "Exponent")
  instance
    r"Gives the instance of an exponent functor, which maps the result of a function."
