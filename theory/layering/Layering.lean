/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import ImportGraph.Imports.ImportGraph

/-!
# Layering

The module defines the layers within a library and what each may import: the table of the layers
of the theory, of the boxes, of the translator, of the palette, and of the design, each with the
layers of its library whose modules a module of it may import, and the violations of the table in
an environment, which the module {lit}`Layering` of the checks of each of these libraries holds
empty: every module of the library lies in a layer, which its longest prefix in the table names; a
module imports a module of its own layer or of a layer that the table lists for its layer, and no
other of its library; no module imports the root module of its library; a module imports the whole
of a module of its library, its private declarations and proofs included, by {lit}`import all`,
within its own layer alone or along an edge that the table of the whole imports allows; and a
layer lists no layer that no module of it imports, so the table states the imports within a
library and nothing beside them.

## Implementation Notes

The table states the imports within a library alone, as Lake states those between the libraries: a
module imports a module of another library only where the package of its library requires the
package of the other, so the table names no import that crosses a library, and a library that is
one layer, such as the design file or the checker, has no row.

The table states what a layer may import rather than what it may not, so a module imports nothing
of its library that the table does not list, and what a layer reaches along its imports follows
from the table: the mathematics of the systems, of the colorimetry, and of the command line reach
no other of them, and the semantics reaches the core alone of the translator.

The violations read the graph of the imports of an environment that {name}`Lean.Environment.importGraph`
of the package {lit}`importGraph` gives, the imports that Lean records of every module, rather than
the text of the files, so they see every import of every kind, {lit}`public`, {lit}`meta`, and
{lit}`all`, as the compiler resolves it. The graph names no kind of an import, so the violations
read whether an import takes the whole of a module from the header of the environment.

The root module of a library imports every module of the library and lies in no layer, so no
module may import it. The programs of the translator, the palette, and the design each declare a
{lit}`main`, which one environment holds once, so one check stands for each of them, and each
holds the table at the modules that its environment holds. A layer lists a layer that no
module of it imports where the environment holds the root module of the library of the layer,
which holds every module of the layer, so every check tells of the layers that it sees whole.
-/

public section

open Lean

/-- A layer of a library: its name, the prefixes of the names of its modules, and the layers of
its library whose modules a module of it may import. A module lies in the layer of its longest
prefix. -/
structure Layer where
  /-- The name of the layer. -/
  name : String
  /-- The prefixes of the names of the modules of the layer. -/
  prefixes : List Name
  /-- The names of the layers whose modules a module of the layer may import. -/
  imports : List String

/-- The layers of every library, from the bottom up: those of the theory, of the boxes, of the
translator, with the semantics and the certificate beside them, of the palette, and of the
design. -/
def layers : List Layer := [
  ⟨"Linter", [`Falkara.Linter], []⟩,
  ⟨"Mathlib", [`Falkara.Mathlib], ["Linter"]⟩,
  ⟨"Simulation", [`Falkara.Simulation], ["Linter", "Mathlib"]⟩,
  ⟨"Presentation", [`Falkara.Presentation], ["Linter"]⟩,
  ⟨"Cli", [`Falkara.Cli], []⟩,
  ⟨"Copyedit", [`Falkara.Copyedit], []⟩,
  ⟨"Circuits", [`Falkara.Circuits], []⟩,
  ⟨"Notion", [`Editor.Notion], []⟩,
  ⟨"Box", [`Editor.Box], ["Notion"]⟩,
  ⟨"Core", [`Translator.Core], []⟩,
  ⟨"Rule", [`Translator.Rule], ["Core"]⟩,
  ⟨"Lists",
    [`Translator.Rule.Rules, `Translator.Rule.Vectors,
      `Translator.Rule.Instances, `Translator.Rule.Values],
    ["Rule"]⟩,
  ⟨"Binding", [`Translator.Binding], ["Rule", "TypeScript"]⟩,
  ⟨"Model", [`Translator.Binding.Effect.Model], ["Rule"]⟩,
  ⟨"Exports", [`Translator.Binding.Effect.Export], []⟩,
  ⟨"ExportCommand", [`Translator.Binding.Effect.ExportTypeScript], ["Exports"]⟩,
  ⟨"Bindings",
    [`Translator.Binding.Effect.Simulation, `Translator.Binding.Effect.Presentation,
      `Translator.Binding.Effect.Cli],
    ["ExportCommand", "Model"]⟩,
  ⟨"TypeScript", [`Translator.TypeScript], []⟩,
  ⟨"Path", [`Translator.Path], []⟩,
  ⟨"Support", [`Translator.Refusal, `Translator.Target], ["Binding", "Exports"]⟩,
  ⟨"Reading", [`Translator.Lean], ["Core", "Support", "Rule"]⟩,
  ⟨"Effect", [`Translator.Target.Effect],
    ["Binding", "Core", "Path", "Support", "Rule", "TypeScript"]⟩,
  ⟨"LeanTarget", [`Translator.Target.Lean], ["Core", "Rule"]⟩,
  ⟨"Translate", [`Translator.Translate],
    ["Core", "Effect", "Path", "Reading", "Support", "TypeScript"]⟩,
  ⟨"TranslatorProgram", [`Translator.Main], ["Reading", "Translate"]⟩,
  ⟨"Semantics", [`Translator.Semantics], ["Core"]⟩,
  ⟨"Certificate", [`Translator.Certificate], ["Binding", "Effect", "Semantics", "TypeScript"]⟩,
  ⟨"Palette", [`Palette], []⟩,
  ⟨"PaletteTheory", [`Palette.Theory], ["Palette"]⟩,
  ⟨"PaletteProgram", [`Palette.Main], ["PaletteTheory"]⟩,
  ⟨"Elaborator", [`Elaborator], []⟩,
  ⟨"Schema", [`Elaborator.Schema], []⟩,
  ⟨"ElaboratorCheck", [`Elaborator.Elaborate, `Elaborator.Check], ["Elaborator"]⟩,
  ⟨"ElaboratorProgram", [`Elaborator.Main], ["Elaborator", "ElaboratorCheck", "Schema"]⟩]

/-- The edges along which a layer may import the whole of a module of another layer, its proofs
included, each with its reason. -/
def wholeImports : List ((String × String) × String) := [
  (("Certificate", "Effect"), "The certificate proves a theorem of the lowering of a term, which \
    unfolds its definition."),
  (("Certificate", "Binding"), "The certificate proves the assumptions of the rules whose \
    templates are operators or literals, which unfolds the rules."),
  (("Certificate", "TypeScript"), "The certificate proves the assumptions of the rules whose \
    templates are operators or literals, which unfolds the instantiation of a template.")]

/-- The root modules of the libraries that the table gives layers, each of which imports every
module of its library. -/
def roots : List Name := [`Falkara, `Editor, `Translator, `Palette, `Elaborator]

/-- Gives the layer of a module of a library of the table, the layer of its longest prefix in
the table, or none where it is a root module or no prefix of the table names it. -/
def layerOf? (module : Name) : Option Layer :=
  if roots.contains module then none else
    ((layers.flatMap fun layer ↦ layer.prefixes.map (layer, ·)).filter
        (·.2.isPrefixOf module)).foldl (fun (best : Option (Layer × Name)) candidate ↦
      match best with
      | some (_, longest) =>
        if candidate.2.getNumParts > longest.getNumParts then some candidate else best
      | none => some candidate) none |>.map (·.1)

/-- Gives the violations of the table of the layers in an environment, each as a sentence: every
module of a library of the table in no layer, every import of a module of a layer of its library
that the layer of the module does not list, every import of the root module of its library, every
import of the whole of a module across layers of its library along no edge of the table of the
whole imports, and every layer that a layer lists and no module of it imports, where the
environment holds the root module of its library. -/
def violationsOf (environment : Environment) : List String :=
  let ours := fun (module : Name) ↦ roots.any (·.isPrefixOf module)
  let graph := environment.importGraph.toList.filter fun (module, _) ↦
    ours module && !roots.contains module
  -- The imports within a library alone, as Lake states those between the libraries.
  let edges := graph.flatMap fun (module, imports) ↦
    (imports.toList.filter (·.getRoot == module.getRoot)).map (module, ·)
  let whole := fun (module imported : Name) ↦ match environment.getModuleIdx? module with
    | some index => environment.header.moduleData[index.toNat]!.imports.any fun candidate ↦
      candidate.module == imported && candidate.importAll
    | none => false
  let unlayered := graph.filterMap fun (module, _) ↦
    if (layerOf? module).isNone then some s!"`{module}` lies in no layer" else none
  let forbidden := edges.filterMap fun (module, imported) ↦
    match layerOf? module, layerOf? imported with
    | some layer, some importedLayer =>
      if layer.name != importedLayer.name && !layer.imports.contains importedLayer.name then
        some s!"`{module}` ({layer.name}) imports `{imported}` ({importedLayer.name}), which \
          the layer {layer.name} may not import"
      else if whole module imported && layer.name != importedLayer.name &&
          (wholeImports.lookup (layer.name, importedLayer.name)).isNone then
        some s!"`{module}` ({layer.name}) imports all of `{imported}` ({importedLayer.name})"
      else none
    | some _, none =>
      if roots.contains imported then some s!"`{module}` imports the root module `{imported}`"
      else none
    | none, _ => none
  let used := edges.filterMap fun (module, imported) ↦
    match layerOf? module, layerOf? imported with
    | some layer, some importedLayer => some (layer.name, importedLayer.name)
    | _, _ => none
  -- A layer is whole where the environment holds the root module of its library.
  let seen := layers.filter fun layer ↦ layer.prefixes.all fun name ↦
    (environment.getModuleIdx? name.getRoot).isSome
  let stale := seen.flatMap fun layer ↦ layer.imports.filterMap fun imported ↦
    if used.contains (layer.name, imported) then none
    else some s!"the layer {layer.name} may import the layer {imported}, which no module of it \
      imports"
  (unlayered ++ forbidden).eraseDups ++ stale
