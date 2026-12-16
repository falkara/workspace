/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Lean.Environment

import ImportGraph.Imports.ImportGraph

/-!
# Layering

The module defines the layers of the package and what each may import: the table of the layers of
the core, the theory, the catalog, the translation, the binding, the syntax of TypeScript, the
checker, the translator, the runtimes of its target JavaScript, the design and its palette, the
export, the semantics, the correctness of the lowering, the audit, and the sample theory, each with
the layers whose modules a module of it may import, and the violations of a table in an
environment, which the module {lit}`Layering` of every library of checks holds empty for the table
of the package: every module of a library of the package lies in a layer, which its longest prefix
in the table names; a module imports a module of its own layer or of a layer that the table lists
for its layer, and no other; no module imports the root module of a library; a module imports the
whole of a module, its private declarations and proofs included, by {lit}`import all`, within its
own layer alone or along an edge that the table of the whole imports allows; and a layer lists no
layer that no module of it imports, so the table states the imports of the package and nothing
beside them.

## Implementation Notes

The table states what a layer may import rather than what it may not, so a module imports nothing
of the package that the table does not list, and what a layer reaches along its imports follows
from the table: the checker beside its program reaches the design alone, the mathematics of the
systems, of the colorimetry, and of the command line reach neither each other nor the translation,
no layer of the translator reaches the theory, which the translation, the binding, the semantics,
and the sample theory alone import, the semantics reaches the core and the theory alone, and the
program of the checker reaches neither the reading of the theory nor another program.

The violations read the graph of the imports of an environment that {name}`Lean.Environment.importGraph`
of the package {lit}`importGraph` gives, the imports that Lean records of every module, rather than
the text of the files, so they see every import of every kind, {lit}`public`, {lit}`meta`, and
{lit}`all`, as the compiler resolves it. The graph names no kind of an import, so the violations
read whether an import takes the whole of a module from the header of the environment.

The root module of a library imports every module of the library and lies in no layer, so no
module may import it. The programs of the translator, the design, and the checker each declare a
{lit}`main`, which one environment holds once, so one check stands for each of them, and each holds
the table at the modules that its environment holds. A layer lists a layer that no module of it
imports where the environment holds the root module of the library of the layer, which holds every
module of the layer, so every check tells of the layers that it sees whole.

The violations take the table as an argument, so that the checks of the audit give them a table
that an import of the package breaks and see the violation named.
-/

public section

open Lean

namespace Audit

/-- A layer of the package: its name, the prefixes of the names of its modules, and the layers
whose modules a module of it may import. A module lies in the layer of its longest prefix. -/
structure Layer where
  /-- The name of the layer. -/
  name : String
  /-- The prefixes of the names of the modules of the layer. -/
  prefixes : List Name
  /-- The names of the layers whose modules a module of the layer may import. -/
  imports : List String

/-- The layers of the package, from the bottom up, with the semantics and the correctness of the
lowering beside them. -/
def layers : List Layer := [
  ⟨"Core", [`Translator.Core], []⟩,
  ⟨"Linter", [`Falkara.Linter], []⟩,
  ⟨"Mathlib", [`Falkara.Mathlib], ["Linter"]⟩,
  ⟨"Simulation", [`Falkara.Simulation], ["Linter", "Mathlib"]⟩,
  ⟨"Presentation", [`Falkara.Presentation], ["Linter", "Mathlib"]⟩,
  ⟨"Cli", [`Falkara.Cli], []⟩,
  ⟨"Examples", [`Examples], ["Linter"]⟩,
  ⟨"Catalog", [`Catalog], ["Mathlib"]⟩,
  ⟨"Rule", [`Translator.Rule], ["Core"]⟩,
  ⟨"Translation", [`Translation], ["Cli", "Mathlib", "Presentation", "Simulation", "Rule"]⟩,
  ⟨"Model", [`Binding.Effect.Model], ["Rule"]⟩,
  ⟨"Export", [`Translator.Export.Basic], []⟩,
  ⟨"ExportCommand", [`Translator.Export.Command], ["Export"]⟩,
  ⟨"Binding", [`Binding],
    ["Catalog", "Cli", "ExportCommand", "Mathlib", "Model", "Presentation", "Simulation"]⟩,
  ⟨"TypeScript", [`Translator.TypeScript], []⟩,
  ⟨"Design", [`Design], []⟩,
  ⟨"DesignSchema", [`Design.Schema], ["Design", "Export", "TypeScript"]⟩,
  ⟨"DesignExports", [`Design.Exports], ["Design", "Export"]⟩,
  ⟨"DesignProgram", [`Design.Core, `Design.Program, `Design.Package],
    ["Core", "Design", "Effect", "Support", "TypeScript"]⟩,
  ⟨"ImageLayout", [`Checker.Image.Layout], []⟩,
  ⟨"Checker", [`Checker], ["Design", "ImageLayout"]⟩,
  ⟨"Path", [`Translator.Path], []⟩,
  ⟨"Support", [`Translator.Refusal, `Translator.Target], ["Core", "Export", "TypeScript"]⟩,
  ⟨"JavaScript", [`Translator.Target.JavaScript], ["Support"]⟩,
  ⟨"Reading", [`Translator.Lean], ["Core", "Support", "Rule"]⟩,
  ⟨"Effect", [`Translator.Target.Effect],
    ["Core", "Export", "JavaScript", "Path", "Support", "Rule", "TypeScript"]⟩,
  ⟨"LeanTarget", [`Translator.Target.Lean], ["Core", "Rule"]⟩,
  ⟨"Translate", [`Translator.Translate],
    ["Core", "Effect", "JavaScript", "Reading", "TypeScript"]⟩,
  ⟨"Write", [`Translator.Write], ["Support"]⟩,
  ⟨"Package", [`Translator.Package],
    ["Core", "Effect", "Path", "Reading", "Translate", "TypeScript", "Write"]⟩,
  ⟨"Conformance", [`Translator.Conformance],
    ["Core", "Effect", "Support", "Translate", "TypeScript"]⟩,
  ⟨"TranslatorProgram", [`Translator.Main],
    ["Conformance", "Package", "Reading", "Translate", "Write"]⟩,
  ⟨"DesignPrimitive",
    [`Design.Grammar, `Design.Primitive, `Design.Operation, `Design.Exportable],
    ["Design", "Effect", "Export", "JavaScript", "Support", "Rule", "TypeScript"]⟩,
  ⟨"DesignPalette", [`Design.Palette],
    ["Design", "DesignPrimitive", "Package", "Translate", "TypeScript"]⟩,
  ⟨"Elaborator", [`Elaborator], []⟩,
  ⟨"ElaboratorImage", [`Elaborator.Image],
    ["Core", "DesignPalette", "DesignPrimitive", "Elaborator", "ImageLayout", "JavaScript",
      "Reading", "Translate"]⟩,
  ⟨"ElaboratorCheck", [`Elaborator.Elaborate, `Elaborator.Check],
    ["Checker", "Design", "DesignPalette", "DesignPrimitive", "DesignProgram", "JavaScript",
      "Path", "Reading", "Translate", "TypeScript"]⟩,
  ⟨"ElaboratorProgram", [`Elaborator.Main],
    ["Checker", "DesignExports", "DesignPalette", "DesignProgram", "DesignSchema", "Elaborator",
      "ElaboratorCheck", "ElaboratorImage", "Package", "Translate", "TypeScript", "Write"]⟩,
  ⟨"CheckerProgram", [`Checker.Program, `Checker.Main],
    ["Checker", "Core", "Design", "DesignProgram", "Effect", "ImageLayout", "TypeScript"]⟩,
  ⟨"Semantics", [`Semantics], ["Core", "Mathlib", "Simulation"]⟩,
  ⟨"Correctness", [`Correctness],
    ["Effect", "JavaScript", "Mathlib", "Semantics", "TypeScript"]⟩,
  ⟨"Audit", [`Audit], []⟩,
  ⟨"Fixture", [`Fixture], ["ExportCommand", "Rule"]⟩]

/-- The edges along which a layer may import the whole of a module of another layer, its proofs
included, each with its reason. -/
def wholeImports : List ((String × String) × String) := [
  (("Binding", "Catalog"), "The binding takes the comment of an item from its documentation, \
    which a module reads of a declaration that it imports whole alone."),
  (("Translation", "Presentation"), "The values of the translation take the equations of the whites \
    with their proofs, as a theorem imported without its proof is an axiom, which the command \
    `translation_value` refuses."),
  (("Correctness", "Effect"), "The correctness proves a theorem of the lowering of a term, which \
    unfolds its definition."),
  (("Correctness", "JavaScript"), "The correctness proves the assumptions of the rules of a \
    runtime whose templates it reads, which unfolds the rules."),
  (("Correctness", "TypeScript"), "The correctness proves the assumptions of the rules whose \
    templates are operators or literals, which unfolds the instantiation of a template.")]

/-- The root modules of the libraries of the package, each of which imports every module of its
library. -/
def roots : List Name :=
  [`Falkara, `Examples, `Catalog, `Translator, `Translation, `Binding, `Semantics,
    `Correctness, `Design, `Checker, `Elaborator, `Audit, `Fixture]

/-- Gives the layer of a module of a library of the package, the layer of its longest prefix in
a table, or none where it is a root module or no prefix of the table names it. -/
def layerOf? (table : List Layer) (module : Name) : Option Layer :=
  if roots.contains module then none else
    ((table.flatMap fun layer ↦ layer.prefixes.map (layer, ·)).filter
        (·.2.isPrefixOf module)).foldl (fun (best : Option (Layer × Name)) candidate ↦
      match best with
      | some (_, longest) =>
        if candidate.2.getNumParts > longest.getNumParts then some candidate else best
      | none => some candidate) none |>.map (·.1)

/-- Gives the violations of a table of the layers in an environment, the table of the package
unless another is given, each as a sentence: every module of a library of the package in no layer,
every import of a module of a layer that the layer of the module does not list, every import of a
root module, every import of the whole of a module across layers along no edge of the table of the
whole imports, and every layer that a layer lists and no module of it imports, where the
environment holds the root module of its library. -/
def violationsOf (environment : Environment) (table : List Layer := layers) : List String :=
  let layerOf? := layerOf? table
  let ours := fun (module : Name) ↦ roots.any (·.isPrefixOf module)
  let graph := environment.importGraph.toList.filter fun (module, _) ↦
    ours module && !roots.contains module
  let edges := graph.flatMap fun (module, imports) ↦
    (imports.toList.filter ours).map (module, ·)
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
  let seen := table.filter fun layer ↦ layer.prefixes.all fun name ↦
    (environment.getModuleIdx? name.getRoot).isSome
  let stale := seen.flatMap fun layer ↦ layer.imports.filterMap fun imported ↦
    if used.contains (layer.name, imported) then none
    else some s!"the layer {layer.name} may import the layer {imported}, which no module of it \
      imports"
  (unlayered ++ forbidden).eraseDups ++ stale

end Audit
