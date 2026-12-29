/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translation.Rules.Combinator
public import Translation.Rules.Equation
public import Translation.Rules.Primitive
public import Translation.Rules.Structural
public import Translation.Rules.Type

/-!
# Rules

The module gathers every rule by which a translator reads the constants of Lean that the theory
builds on, each in a module of its own by the action that it takes, as the vocabulary of the core
splits them: the formers of the types of the core in {lit}`Translation/Rules/Type`, the structural
parts of the categories, the functors, and the terms of a theorem in
{lit}`Translation/Rules/Structural`, the primitives of a target in
{lit}`Translation/Rules/Primitive`, the combinators of the wiring of machines in
{lit}`Translation/Rules/Combinator`, and the functions that a theorem states by the primitives in
{lit}`Translation/Rules/Equation`.

## Implementation Notes

A program imports the rules by this module alone, so the list of every constant of Lean that a
translator gives a meaning is gathered in one place, and a translator names no constant of Lean but
by its rule, wherever the constant lies, so the modules of the rules import modules of the theory
of several packages.

A translator takes the first rule of an action where several constants take it, so the rules of one
action lie in one module, in their order.
-/
