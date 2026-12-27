/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Design.Palette.Primitive
public import Design.Wiring.Derived
public import Lean.Meta.Basic

import Design.Palette.Module
import Design.Palette.Operation
import Translator.Driver.Compile
import Translator.Driver.Package
import Translator.Driver.Translate
import Translator.Target.JavaScript.Print

/-!
# Palette

The module defines the palette of the editor, what modules of the theory give it: the primitives of
the palette that a module takes, as the translator reads the module into the core at the identity
monad, each with the definition of its declaration as the file of the module writes it, and the file
of TypeScript of the palette of the editor with the operations of the palette, such as
{lit}`applications/editor/src/Palette.theory.ts`.

## Implementation Notes

Every function here computes a value of an environment and reads and writes no file, so a check
reaches it, and the program {lit}`palette` reads the texts of the modules and the image of the
checker that it writes, calls the functions, and writes what they give.
-/

public section

namespace Design.Palette

open Translator Translator.Driver Translator.Source.Lean

/-- Gives the primitives of the palette that a module of the theory of a package takes, given the
namespaces of the theory and of the package and the text of the file of the module, whose lines give
the definition of every declaration at the ranges that Lean holds of it, or fails with the reason of
the first declaration without a primitive. -/
def modulePrimitivesOf (theory packageNamespace module : Lean.Name) (text : String) :
    Lean.MetaM (List Primitive) := do
  -- A design builds its systems in the identity monad.
  let core ← targetModuleOf (← coreModuleOf module (identityAlone := true))
  let definitions ← (Source.Lean.Source.moduleOf (← Lean.getEnv) module).declarations.filterMapM
    fun name ↦ return (← Lean.findDeclarationRanges? name).map fun ranges ↦
      (name, Source.Lean.Source.definitionOf ranges text)
  match Primitive.primitivesOf theory packageNamespace (← namingOf packageNamespace)
      (← effectParametersOf) definitions core with
  | .ok primitives => return primitives
  | .error refusal => Lean.throwError refusal.render

/-- Gives the primitive of a derived form and the form, given the primitives that its diagram may
hold: an input port for every input of the diagram and an output port for every output, each by
the id of its box and of the type of the port of the diagram that it is wired to, or fails where an
input or an output is wired to no port of a primitive that the diagram may hold. -/
def derivedPrimitiveOf (known : List Primitive) (form : Design.Derived) :
    Lean.MetaM (Primitive × Design.Derived) := do
  -- The type of a port of the diagram, among the inputs or the outputs of the primitive of its box.
  let typeAt := fun (port : Design.Port) (isInput : Bool) ↦ do
    let some type := (form.design.boxes.find? (·.id == port.box)).bind fun box ↦
        (known.find? (·.name == box.primitive)).bind fun primitive ↦
          ((if isInput then primitive.inputs else primitive.outputs).find?
            (·.name == port.port)).map (·.type)
      | Lean.throwError m!"The derived form `{form.name}` wires its port to `{port.box}` \
          `{port.port}`, which no primitive gives."
    pure type
  let inputs ← form.inputs.mapM fun box ↦ do
    let some wire := form.design.wires.find? (·.from.box == box.id)
      | Lean.throwError m!"The input `{box.id}` of the derived form `{form.name}` feeds no box."
    return ({ name := box.id, type := ← typeAt wire.to true } : Primitive.Port)
  let outputs ← form.outputs.mapM fun box ↦ do
    let some wire := form.design.wires.find? (·.to.box == box.id)
      | Lean.throwError m!"The output `{box.id}` of the derived form `{form.name}` takes no wire."
    return ({ name := box.id, type := ← typeAt wire.from false } : Primitive.Port)
  let primitive : Primitive := {
    name := form.primitive
    declaration := Lean.Name.anonymous
    title := Primitive.titleOf form.name
    description := form.description
    typeParameters := []
    inputs
    outputs
    parameters := []
    source := { lean := "", effect := "" } }
  return (primitive, form)

/-- Gives the file of TypeScript that holds the palette of the editor that modules of the theory of
a package take, given the namespaces of the theory and of the package, the text of the file of every
module, and the identity of the image of the checker, or fails with the reason of the first
declaration without a primitive. -/
def paletteOf (theory packageNamespace : Lean.Name) (modules : List (Lean.Name × String))
    (image : String) : Lean.MetaM String := do
  let rules ← rulesOf
  -- The operations take the rational numbers and the booleans that the rules of the translator
  -- give.
  let typeOf := fun (former : Translator.Core.Former) ↦
    ((Translator.Source.Lean.Rule.constantsOf rules (.type former)).take 1).map (Lean.mkConst ·)
  let operations ← ((typeOf .rational).zip (typeOf .boolean)).flatMapM fun (rational, boolean) ↦
    do (← Design.operations).mapM fun operation ↦ do
      let (primitive, operate) ← operation.primitiveOf rules rational boolean
      return (primitive, operation.category.word, operate)
  let plumbing ← Primitive.plumbing
  return (moduleOf (modules.map (·.1)) image (← modules.flatMapM fun (module, text) ↦
      modulePrimitivesOf theory packageNamespace module text) plumbing operations
    -- A form may hold the boxes of a form before it, so every form knows the primitives of those.
    (← Design.derivedForms.foldlM (fun derived form ↦ do
        let known := plumbing ++ operations.map (·.1) ++ derived.map (·.1)
        return derived ++ [← derivedPrimitiveOf known form])
      [])
    (← Exportable.declarationsOf theory subkindWordOf? referencesOf fun exported ↦
      return (← implementationOf (← interfaceOf exported)).refusal.isNone)).print

end Design.Palette
