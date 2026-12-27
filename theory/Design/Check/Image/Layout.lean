/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

meta import Mathlib.Init -- shake: keep

/-!
# Layout

The module defines the layout of the image of the checker: the name of every definition that the
program {lit}`palette` adds to the image and the checker reads from it, a field of the grammar of
the wiring of machines, an operation of the palette, the term of the core of its machine, the
declaration of a combinator of the grammar and where its application holds the types that it
takes, the module and the type parameters of every declaration
that a term of the core names, and the namespace of the boxes of the palette.

## Implementation Notes

The palette writes the image and the checker reads it, so both take every name from here, and a
name that one of them changes alone leaves the image that the other reads.

The names under {lit}`Checker.Image` are names of the definitions that the image holds, data that
the image and the tests of the checker in {lit}`applications/checker` share, and not the namespace
of a module of the package, so they keep their prefix wherever the modules of the checker lie.
-/

public section

namespace Design.Check.Image

/-- Gives the name of the definition of the image that holds a field of the grammar, such as
{lit}`Checker.Image.series` for {lit}`series`. -/
def fieldName (field : String) : Lean.Name :=
  .str `Checker.Image field

/-- Gives the name of the definition of the image that holds an operation by its name, such as
{lit}`Checker.Image.Operation.add` for {lit}`add`. -/
def operationName (operation : String) : Lean.Name :=
  .str `Checker.Image.Operation operation

/-- Gives the name of the definition of the image that holds the term of the core of the machine of
an operation as the JSON of the term, by the name of the operation, such as
{lit}`Checker.Image.Core.add` for {lit}`add`. -/
def operationCoreName (operation : String) : Lean.Name :=
  .str `Checker.Image.Core operation

/-- Gives the name of the definition of the image that holds the name of the declaration of the
combinator of a field of the grammar as the JSON of the name, such as
{lit}`Checker.Image.Reference.series` for {lit}`series`. -/
def referenceName (field : String) : Lean.Name :=
  .str `Checker.Image.Reference field

/-- Gives the name of the definition of the image that holds where an application of the
combinator of a field of the grammar holds every type that the combinator takes, by the name that
its declaration gives the type, as the JSON of the pairs of the names and the sources, such as
{lit}`Checker.Image.Instantiation.series` for {lit}`series`. -/
def instantiationName (field : String) : Lean.Name :=
  .str `Checker.Image.Instantiation field

/-- The name of the definition of the image that holds the namespace of the boxes of the palette as
a string. -/
def packageName : Lean.Name := `Checker.Image.package

/-- The name of the definition of the image that holds the module of the theory that every
declaration that a term of the core of the image names lies in, as the JSON of the pairs of the
declarations and their modules. -/
def modulesName : Lean.Name := `Checker.Image.modules

/-- The name of the definition of the image that holds what the target Effect knows of the type
parameters of every declaration that a term of the core of the image names, as the JSON of the
pairs of the declarations and their type parameters. -/
def parametersName : Lean.Name := `Checker.Image.parameters

end Design.Check.Image
