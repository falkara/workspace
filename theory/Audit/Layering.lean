/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Lean.Environment

import ImportGraph.Imports.ImportGraph

/-!
# Layering

The module defines the layers of the package and what each may import: the table of the layers of
the core, the theory, the catalog, the translation, the syntax of JavaScript and its semantics, the
language that both targets give, the syntax of Python, its semantics, its rules, and its lowering,
the checker, the translator, the runtimes of JavaScript, the design and its palette, the export, the
semantics, the correctness of the lowering, the audit, and the sample theory, each with the layers
whose modules a module of it may import, and the violations of a table in an environment, which the
checks of {lit}`AuditTest/Layering` hold empty for the table of the package: every module of a
library of the package lies in a layer, which its longest prefix in the table names; a module
imports a module of its own layer or of a layer that the table lists for its layer, and no other; no
module imports the root module of a library; a module imports the whole of a module, its private
declarations and proofs included, by {lit}`import all`, within its own layer alone or along an edge
that the table of the whole imports allows; and a layer lists no layer that no module of it imports,
so the table states the imports of the package and nothing beside them.

## Implementation Notes

The table states what a layer may import rather than what it may not, so a module imports nothing
of the package that the table does not list, and what a layer reaches along its imports follows
from the table: the checker in {lit}`Design/Check` reaches the format and the wiring of the design
alone and no palette, the mathematics of the systems, of the colorimetry, of the proportions, and of
the command line reach neither each other nor the translation, no layer of the translator but the
semantics of the core reaches the theory, which the translation, the semantics, and the sample
theory alone import, the semantics reaches the core and the theory alone, the program of the checker
reaches neither the reading of the theory nor another program, neither of the targets JavaScript and
Python reaches the other, no rule of Python reaches the lowering, and the target JavaScript is a
pyramid: what every runtime shares and the lowering reach neither Effect nor plain objects, each of
which lies in one layer with its rules, and neither runtime reaches the other.

The violations read the graph of the imports of an environment that {name}`Lean.Environment.importGraph`
of the package {lit}`importGraph` gives, the imports that Lean records of every module, rather than
the text of the files, so they see every import of every kind, {lit}`public`, {lit}`meta`, and
{lit}`all`, as the compiler resolves it. The graph names no kind of an import, so the violations
read whether an import takes the whole of a module from the header of the environment.

The root module of a library imports every module of the library and lies in no layer, so no
module may import it. The programs of the translator, the elaborator, and the checker each declare
a {lit}`main`, which one environment holds once, so they lie in the library {lit}`Program`, which
has no root module. One check holds the table at the root modules of every library together, and
one check for each program imports the program beside the root module of its library, and holds the
table at the modules that its environment holds. A layer lists a layer that no module of it
imports where the environment holds the root module of the library of the layer, which holds every
module of the layer, or the program itself for a layer of a program, so every check tells of the
layers that it sees whole.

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
  ⟨"Proportion", [`Falkara.Proportion], []⟩,
  ⟨"Examples", [`Examples], ["Linter"]⟩,
  ⟨"Catalog", [`Catalog], ["Mathlib"]⟩,
  ⟨"Rule", [`Translator.Source.Lean.Rule], ["Core"]⟩,
  ⟨"Translation", [`Translation],
    ["Cli", "ExportCommand", "Mathlib", "Presentation", "Proportion", "Simulation", "Rule"]⟩,
  ⟨"Export", [`Translator.Source.Lean.Export], []⟩,
  ⟨"ExportCommand", [`Translator.Source.Lean.Export.Command], ["Export"]⟩,
  ⟨"JavaScript", [`Translator.Target.JavaScript], []⟩,
  ⟨"JavaScriptSemantics", [`Translator.Target.JavaScript.Semantics], ["JavaScript"]⟩,
  ⟨"Design", [`Design], []⟩,
  ⟨"DesignSchema", [`Design.Format.Schema], ["Design", "Export", "JavaScript"]⟩,
  ⟨"DesignExports", [`Design.Emit.Exports], ["Design", "Export"]⟩,
  ⟨"DesignWritten", [`Design.Emit.Exports.Command, `Design.Emit.Exports.Written],
    ["Design", "DesignExports", "Export", "Package", "Translate"]⟩,
  ⟨"DesignLink", [`Design.Emit.Link, `Design.Emit.Library],
    ["Checker", "DesignExports", "DesignProgram", "Link", "Path"]⟩,
  ⟨"DesignProgram", [`Design.Emit],
    ["Core", "Design", "Effect", "JavaScript", "Lowering"]⟩,
  ⟨"ImageLayout", [`Design.Check.Image.Layout], []⟩,
  ⟨"Checker", [`Design.Check], ["Design", "ImageLayout"]⟩,
  ⟨"Path", [`Translator.Target.JavaScript.Path], []⟩,
  ⟨"SourceRefusal", [`Translator.Source.Lean.Refusal], []⟩,
  ⟨"Language", [`Translator.Target.Language], ["Core"]⟩,
  ⟨"Runtime", [`Translator.Target.JavaScript.Runtime], ["Core", "JavaScript", "Language"]⟩,
  ⟨"Known", [`Translator.Source.Lean.Known], ["Export", "Rule"]⟩,
  ⟨"Reading", [`Translator.Source.Lean], ["Core", "Export", "Known", "Rule", "SourceRefusal"]⟩,
  ⟨"Lowering", [`Translator.Target.JavaScript.Lowering],
    ["Core", "Export", "JavaScript", "Path", "Runtime"]⟩,
  ⟨"Effect", [`Translator.Target.JavaScript.Effect, `Translator.Target.JavaScript.Runtime.Effect],
    ["Core", "Export", "JavaScript", "Lowering", "Rule", "Runtime"]⟩,
  ⟨"Plain", [`Translator.Target.JavaScript.Plain, `Translator.Target.JavaScript.Runtime.Plain],
    ["JavaScript", "Lowering", "Runtime"]⟩,
  ⟨"Python", [`Translator.Target.Python], []⟩,
  ⟨"PythonSemantics", [`Translator.Target.Python.Semantics], ["Python"]⟩,
  ⟨"PythonRule", [`Translator.Target.Python.Rule], ["Language", "Python"]⟩,
  ⟨"PythonLowering", [`Translator.Target.Python.Lowering, `Translator.Target.Python.Module,
      `Translator.Target.Python.Vector],
    ["Core", "Python", "PythonRule"]⟩,
  ⟨"Print", [`Translator.Source.Lean.Print], ["Core", "Rule"]⟩,
  ⟨"Translate", [`Translator.Driver.Translate],
    ["Core", "Effect", "JavaScript", "Lowering", "Reading"]⟩,
  ⟨"Refusal", [`Translator.Driver.Refusal], ["Export", "JavaScript", "Python", "SourceRefusal"]⟩,
  ⟨"Write", [`Translator.Driver.Write], ["Refusal"]⟩,
  ⟨"Compiled", [`Translator.Driver.Compiled], ["Core", "Export", "Lowering"]⟩,
  ⟨"Link", [`Translator.Driver.Link],
    ["Compiled", "Core", "Effect", "JavaScript", "Path", "Refusal", "Write"]⟩,
  ⟨"Package", [`Translator.Driver.Compile, `Translator.Driver.Package],
    ["Compiled", "Core", "Effect", "Link", "Reading", "Refusal", "Translate"]⟩,
  ⟨"Store", [`Translator.Driver.Store],
    ["Compiled", "Export", "Package", "Translate"]⟩,
  ⟨"Conformance", [`Translator.Driver.Conformance],
    ["Core", "Effect", "JavaScript", "Refusal", "Runtime", "Translate"]⟩,
  ⟨"PythonPackage", [`Translator.Driver.Python],
    ["Python", "PythonLowering", "Reading", "Refusal", "Translate"]⟩,
  ⟨"TranslatorProgram", [`Program.Translator],
    ["Conformance", "DesignExports", "DesignWritten", "Export", "Package", "PythonPackage",
      "Reading", "Store", "Translate", "Write"]⟩,
  ⟨"DesignPrimitive",
    [`Design.Wiring.Grammar, `Design.Palette.Primitive, `Design.Palette.Operation,
      `Design.Palette.Exportable],
    ["Design", "Effect", "Export", "JavaScript", "Lowering", "Rule"]⟩,
  ⟨"DesignPalette", [`Design.Palette],
    ["Design", "DesignPrimitive", "JavaScript", "Package", "Translate"]⟩,
  ⟨"DesignNative", [`Design.Native],
    ["Core", "Design", "DesignExports", "DesignProgram", "Export", "JavaScript", "Reading"]⟩,
  ⟨"Elaborator", [`Design.Elaborate.Refusal], []⟩,
  ⟨"ElaboratorImage", [`Design.Elaborate.Image],
    ["Core", "DesignPalette", "DesignPrimitive", "Effect", "Elaborator", "ImageLayout", "Reading",
      "Translate"]⟩,
  ⟨"ElaboratorCheck", [`Design.Elaborate],
    ["Checker", "DesignLink", "DesignPalette", "DesignPrimitive", "DesignProgram", "JavaScript",
      "Link", "Package", "Reading", "Translate"]⟩,
  ⟨"ElaboratorProgram", [`Program.Elaborator],
    ["Checker", "DesignExports", "DesignLink", "DesignNative", "DesignPalette", "DesignProgram",
      "DesignSchema", "DesignWritten", "Elaborator", "ElaboratorCheck", "ElaboratorImage",
      "Export", "JavaScript", "Package", "Store", "Translate", "Write"]⟩,
  ⟨"CheckerProgram", [`Design.Emit.Checked, `Program.Checker],
    ["Checker", "Core", "Design", "DesignLink", "DesignProgram", "ImageLayout", "JavaScript",
      "Lowering"]⟩,
  ⟨"Semantics", [`Translator.Core.Semantics], ["Core", "Mathlib", "Simulation"]⟩,
  ⟨"Correctness", [`Correctness],
    ["Effect", "JavaScript", "JavaScriptSemantics", "Lowering", "Mathlib", "Plain",
      "PythonLowering", "PythonRule", "PythonSemantics", "Runtime", "Semantics"]⟩,
  ⟨"Audit", [`Audit], []⟩,
  ⟨"Fixture", [`Fixture], ["ExportCommand", "Rule"]⟩]

/-- The edges along which a layer may import the whole of a module of another layer, its proofs
included, each with its reason. -/
def wholeImports : List ((String × String) × String) := [
  (("Translation", "Presentation"), "The values of the translation take the equations of the whites \
    with their proofs, as a theorem imported without its proof is an axiom, which the command \
    `translation_value` refuses."),
  (("Correctness", "Lowering"), "The correctness proves theorems of the lowering of a term and of \
    the declaration of a function, with the bindings, the blocks, the names, and the signatures \
    they take, which unfold their definitions."),
  (("Correctness", "Runtime"), "The correctness proves the assumptions of the rules that every \
    runtime shares, whose templates it reads, which unfolds the rules."),
  (("Correctness", "Effect"), "The correctness proves the assumptions of the rules of the runtime \
    Effect, whose templates it reads, which unfolds the rules."),
  (("Correctness", "Plain"), "The correctness proves the assumptions of the rules of the runtime \
    of plain objects, whose templates it reads, which unfolds the rules."),
  (("Correctness", "JavaScript"), "The correctness proves the assumptions of the rules whose \
    templates are operators or literals, which unfolds the instantiation of a template.")]

/-- The root modules of the libraries of the package, each of which imports every module of its
library. -/
def roots : List Name :=
  [`Falkara, `Examples, `Catalog, `Translator, `Translation, `Correctness, `Design, `Audit,
    `Fixture]

/-- The library of the programs, which has no root module, as each program declares a
{lit}`main`, which one environment holds once. -/
def programs : Name := `Program

/-- Gives the names of the layers that a layer of a table reaches along the imports that the table
lists, the layer itself left out, the table of the package unless another is given. -/
def reachedOf (name : String) (table : List Layer := layers) : List String :=
  let importsOf := fun (layer : String) ↦ ((table.find? (·.name == layer)).map (·.imports)).getD []
  -- A path through every layer at most once is no longer than the table.
  let step := fun (reached : List String) ↦ (reached ++ reached.flatMap importsOf).eraseDups
  (Nat.repeat step table.length (importsOf name)).erase name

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
  let ours := fun (module : Name) ↦
    programs.isPrefixOf module || roots.any (·.isPrefixOf module)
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
  -- A layer is whole where the environment holds the root module of its library, or the program
  -- itself for a program, which no root module imports.
  let seen := table.filter fun layer ↦ layer.prefixes.all fun name ↦
    (environment.getModuleIdx? (if programs.isPrefixOf name then name else name.getRoot)).isSome
  let stale := seen.flatMap fun layer ↦ layer.imports.filterMap fun imported ↦
    if used.contains (layer.name, imported) then none
    else some s!"the layer {layer.name} may import the layer {imported}, which no module of it \
      imports"
  (unlayered ++ forbidden).eraseDups ++ stale

end Audit
