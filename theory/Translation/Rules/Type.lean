/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

import Aesop.BuiltinRules
import Falkara.Simulation.MonadicResumption
import Mathlib.CategoryTheory.Category.Init
import Mathlib.Data.Rat.Floor
import Translator.Source.Lean.Rule.Command

/-!
# Type

The module lists the rules by which a translator reads the constants of Lean that are the formers of
the types of the core, each at the number of arguments that an application of its constant takes:
the types of data, the containers, the products and the sums, the monads that the theory states its
computations by, and the streams in a monad and the resumptions of the theory.

## Implementation Notes

A list and an array take the same former, as a target writes both as an array.

A character is a code point of Unicode and a string a list of them in Lean, while a string of
TypeScript is a sequence of units of UTF-16, which may hold a lone surrogate that no string of Lean
holds, and a target writes a character as a string of one code point, which a string of TypeScript
of any other length passes for. The rules of the strings and the characters state the strings and
the characters of Lean alone, and the theory states nothing of the others, which the conditions of
a filename that the rules write refuse, the safe side, as a lone surrogate and a string of other
than one code point are no portable filename character.

The streams in a monad, {name (full := Falkara.Simulation.MonadicStream)}`MonadicStream`, the
resumptions, {name (full := Falkara.Simulation.Resumption)}`Resumption`, which face the final
coalgebra of Mathlib, and the resumptions in a monad,
{name (full := Falkara.Simulation.MonadicResumption)}`MonadicResumption`, are types of the theory,
which Mathlib lacks, so the module imports the module of the theory that states them.
-/

translation_rule Rat 0 type rational
translation_rule String 0 type string
translation_rule Bool 0 type boolean
translation_rule PUnit 0 type unit
translation_rule Unit 0 type unit
translation_rule Option 1 type option
translation_rule Array 1 type array
translation_rule List 1 type array
translation_rule Stream' 1 type stream
translation_rule Stream'.Seq 1 type sequence
translation_rule Prod 2 type product
translation_rule Sum 2 type sum
translation_rule ReaderT 3 type reader
translation_rule Except 2 type except
translation_rule Id 1 type identity
translation_rule Char 0 type character
translation_rule Nat 0 type natural
translation_rule Int 0 type integer
translation_rule Ordering 0 type ordering
translation_rule Falkara.Simulation.MonadicStream 2 type monadicStream
translation_rule Falkara.Simulation.Resumption 2 type resumption
translation_rule Falkara.Simulation.MonadicResumption 3 type monadicResumption
