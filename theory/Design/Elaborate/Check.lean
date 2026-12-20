/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Design.Elaborate
public import Translator.Link

import Design.Elaborate.Library
import Design.Elaborate.Wiring
import Translator.Target.JavaScript.Runtime.Effect
import Design.Emit.Package
import Design.Emit.Program
import Design.Palette
import Translator.Package
import Translator.Path
import Translator.Translate
import Translator.Target.JavaScript.Print

/-!
# Check

The module defines the check of a design file of the editor, such as
{lit}`applications/editor/designs/Twice.design.json`: it reads the design, elaborates the term of
every box with the primitives of the palettes of the modules of the theory, has the kernel of Lean
check every term, and gives the diagnostics of the design, such as
{lit}`Twice.design.diagnostics.json`, and, where Lean accepts the design, its program, such as
{lit}`Twice.design.ts`, which imports the package by its name, such as {lit}`@falkara/simulation`,
and the test of the program, such as {lit}`Twice.design.test.ts`, where a box of the design is a
stream. Given a diagram of signals instead, such as
{lit}`applications/editor/designs/Accumulator.wiring.json`, the check compiles the diagram into the
machine of its signals by {module}`Design.Wiring`, elaborates its leaves, inputs, and
delays, or takes the terms of their values, has the kernel of Lean check the machine, its state, its
inputs, and its outputs, and gives the same three files, such as
{lit}`Accumulator.wiring.diagnostics.json`, whose run the checker gives as well,
{lit}`Accumulator.wiring.ts`, and {lit}`Accumulator.wiring.test.ts`. A refusal of the design is a
value of its diagnostics, so the check gives the diagnostics whatever Lean refuses.

## Implementation Notes

Every function here computes a value of an environment and reads and writes no file, so a check
reaches it, and the program {lit}`elaborator` reads the design file and the modules of the theory, calls
the functions, and writes what they give.
-/

public section

namespace Design.Elaborate

open Design Translator Translator.Target

/-- Gives the name and the kind of a design file by the name of the file, its name before the
extension of its kind and the kind, {lit}`design` for a design, {lit}`<Name>.design.json`,
{lit}`wiring` for a diagram of signals, {lit}`<Name>.wiring.json`, and {lit}`library` for a
library, {lit}`<Name>.library.json`, or none where the name of the file is of none of them. -/
def designFileOf? (fileName : String) : Option (String × String) := do
  let extension ← ["design", "wiring", "library"].find? fun extension ↦
    fileName.endsWith s!".{extension}.json" && fileName.length > s!".{extension}.json".length
  return (String.ofList (fileName.toList.take (fileName.length - s!".{extension}.json".length)),
    extension)


/-- Gives the primitive of the palette of every name of a primitive, as a box of a design names it,
given the namespace of the theory and the text of every module of the theory, or the reason why the
module of its declaration has no palette: the primitives of the module that declares the
declaration of the name after the namespace of the theory, or the bundled structure that its prefix
names for the constructor of the structure, such as {lit}`MealyMachine` for
{lit}`MealyMachine.make`, and no primitive for a name of no declaration. -/
def designPrimitivesOf (theory : Lean.Name) (sources : List (Lean.Name × String))
    (names : List String) : Lean.MetaM (List (String × Except String Design.Primitive)) := do
  let environment ← Lean.getEnv
  let moduleOf? := fun (name : String) ↦ do
    let declaration ← [theory ++ name.toName, (theory ++ name.toName).getPrefix].find?
      environment.contains
    let index ← environment.getModuleIdxFor? declaration
    environment.header.moduleNames[index.toNat]?
  let names := names.eraseDups
  let palettes : List (Lean.Name × Except String (List Design.Primitive)) ←
    (names.filterMap moduleOf?).eraseDups.mapM fun module ↦ do
      let some text := sources.lookup module
        | return (module, .error s!"`{module}` has no source.")
      tryCatch (return (module, .ok (← Design.Palette.modulePrimitivesOf theory theory module text)))
        fun error ↦ return (module, .error (← error.toMessageData.toString))
  -- An operation takes its primitive from the operations of the palette.
  let rules ← Lean.rulesOf
  let typeOf := fun (former : Translator.Core.Former) ↦
    ((Translator.Lean.Rule.constantsOf rules (.type former)).take 1).map (Lean.mkConst ·)
  let operations ← ((typeOf .rational).zip (typeOf .boolean)).flatMapM
    fun (rational, boolean) ↦ do (← Design.operations).mapM fun operation ↦ do
      return (s!"Operation.{operation.name}",
        ← tryCatch (return Except.ok (← operation.primitiveOf rules rational boolean).1)
          fun error ↦ return .error (← error.toMessageData.toString))
  return names.filterMap fun name ↦ (operations.lookup name).map (name, ·) <|> do
    match ← palettes.lookup (← moduleOf? name) with
    | .ok primitives => return (name, Except.ok (← primitives.find? (·.name == name)))
    | .error reason => return (name, Except.error reason)

/-- Gives the diagnostics of what Lean makes of a design of a name, given the namespace of the
theory: the refusals of the elaboration and of every binding whose term has no expression of
Effect, the type of every checked box, the terms of every box with an expression, and the run where
Lean refuses nothing. -/
def outcomeDiagnosticsOf (theory : Lean.Name) (name : String) (outcome : Elaborate.Outcome) :
    Lean.MetaM Design.Diagnostics := do
  -- The expression of Effect of every binding, or the refusal of its box.
  let namingOf ← namingOf theory
  let parametersOf ← effectParametersOf
  let lowered ← outcome.design.bindings.mapM fun binding ↦ do
    match Emit.Program.bindingExpressionOf theory namingOf parametersOf binding with
    | .ok expression => return Except.ok (binding.box, binding.name, expression.print)
    | .error refusal =>
      return .error (DesignRefusal.untranslatable binding.box (← refusal.render.toString))
  let effects := lowered.filterMap (·.toOption)
  let refusals := outcome.refusals ++ lowered.filterMap fun
    | .error refusal => some refusal
    | .ok _ => none
  return {
    design := name
    refusals
    types := outcome.types
    terms := outcome.terms.filterMap fun (box, lean) ↦
      (effects.lookup box).map fun (binding, effect) ↦ (box, { lean, effect, binding })
    run := if refusals.isEmpty then outcome.run else none }

/-- Gives the JSON text of the diagnostics of what Lean makes of a design of a name, and its program
and the test of the program where Lean accepts the design, given the namespace of the theory, the
name of its package, and the extension of the name of its file, such as {lit}`design`, which the
test imports the program by. -/
def designFilesOf (theory : Lean.Name) (package extension name : String)
    (outcome : Elaborate.Outcome) : Lean.MetaM (String × Option (String × Option String)) := do
  let diagnostics ← outcomeDiagnosticsOf theory name outcome
  let header := Emit.Program.designHeaderOf name
  if !diagnostics.refusals.isEmpty then return (diagnostics.render, none)
  let namingOf ← namingOf theory
  match Emit.Program.designModuleOf theory namingOf (← effectParametersOf) package header
      outcome.design with
  | .ok program =>
    return (diagnostics.render, some (program.print,
      if outcome.design.checks.isEmpty then none
      else some (Emit.Program.designTestModuleOf namingOf header s!"./{name}.{extension}"
        outcome.design).print))
  | .error refusal =>
    return ({ diagnostics with refusals := [.untranslatable name (← refusal.render.toString)] }
      |>.render, none)

/-- Gives the JSON text of the diagnostics of a design of a name whose file holds a text, and its
program and the test of the program where Lean accepts the design, given the namespace of the
theory, the name of its package, and the text of every module of the theory. -/
def designOf (theory : Lean.Name) (package : String) (sources : List (Lean.Name × String))
    (name text : String) : Lean.MetaM (String × Option (String × Option String)) := do
  match Design.read name text with
  | .error refusal =>
    return ({ design := name, refusals := [refusal], types := [], terms := [] :
      Design.Diagnostics }.render, none)
  | .ok design =>
    let primitives ← designPrimitivesOf theory sources (design.boxes.map (·.primitive))
    designFilesOf theory package "design" name (← Elaborate.elaborate (← contextOf) theory
      (JavaScript.unavailableOf JavaScript.Effect.rule) primitives design)

/-- Gives the JSON text of the diagnostics of a diagram of signals of a name whose file holds a
text, and its program and the test of the program where Lean accepts the diagram, given the
namespace of the theory, the name of its package, and the text of every module of the theory. The
outputs of the diagram are the behavior of its machine, the primitive {lit}`MealyMachine.behavior`
of the palette, as a design names it. -/
def wiringOf (theory : Lean.Name) (package : String) (sources : List (Lean.Name × String))
    (name text : String) : Lean.MetaM (String × Option (String × Option String)) := do
  match (Design.read name text).map Design.Diagram.unfold with
  | .error refusal =>
    return ({ design := name, refusals := [refusal], types := [], terms := [] :
      Design.Diagnostics }.render, none)
  | .ok design =>
    let behaviorName := "MealyMachine.behavior"
    let primitives ← designPrimitivesOf theory sources
      (design.boxes.map (·.primitive) ++ [behaviorName])
    let behavior := match primitives.lookup behaviorName with
      | some (.ok primitive) => some primitive.declaration
      | _ => none
    designFilesOf theory package "wiring" name (← Elaborate.Wiring.elaborate
      (← contextOf) theory (JavaScript.unavailableOf JavaScript.Effect.rule) primitives behavior design)

/-- Gives the declarations that modules of a library export, by the path of the module, in the order
of the paths, leaving out every module that exports none, given the library to link, or refuses
with every reason where a declaration has no counterpart. -/
def libraryExportsOf (linking : Linking) (modules : List Lean.Name) :
    Except (List Refusal) (List (String × List Design.ExportedDeclaration)) := do
  let refusals := linking.refusalsOf modules
  unless refusals.isEmpty do throw refusals
  -- The modules in the order of their paths, as the order in which a directory lists its files
  -- differs by the system.
  let modules := modules.mergeSort fun first second ↦
    decide (pathOf linking.theory first ≤ pathOf linking.theory second)
  modules.filterMapM fun module ↦ do
    if (linking.declarationsOf module).isEmpty then return none
    let exported ← (linking.exportedOf module).mapError ([·])
    return some (pathOf linking.theory module, exported.map fun declared ↦ {
      declaration := declared.declaration.toString
      kind := declared.kind
      roles := declared.roles.map (·.word)
      counterparts := declared.counterparts.map fun counterpart ↦ {
        target := counterpart.target.word
        names := counterpart.names
        signature := counterpart.signature } })

/-- Gives every file that the check of a library of a name whose file holds a text gives, each by
its path from the directory of the library and its text, given the library to link with its modules,
where it has any: the diagnostics, {lit}`<Name>.library.diagnostics.json`, with the declarations
that every one of the modules exports, and, where Lean accepts the library, the module of every
module of the library in its source, such as {lit}`src/Length.ts`, the test of every module
whose values state properties, such as {lit}`src/Length.test.ts`, and, where the library names its
package, every other file of the package that {module}`Design.Emit.Package` gives, or a refusal
where the package lacks a field that the files take or a module that the boxes name. The namespace
of the library is that of a theory of its name, such as {lit}`Falkara.Presentation`, which no
declaration of the terms of a library lies under, as they are declarations of Mathlib. -/
def libraryFilesOf (library : Option (Linking × List Lean.Name)) (name text : String) :
    Lean.MetaM (List (String × String)) := do
  let diagnosticsName := s!"{name}.library.diagnostics.json"
  match Design.read name text with
  | .error refusal =>
    return [(diagnosticsName, ({ design := name, refusals := [refusal], types := [], terms := [] :
      Design.Diagnostics }.render))]
  | .ok design =>
    let theory := Lean.Name.mkStr `Falkara name
    let outcome ← Elaborate.Library.elaborate (← contextOf)
      (JavaScript.unavailableOf JavaScript.Effect.rule) design
    let exports ← library.mapM fun (linking, modules) ↦
      linkedOrFail (libraryExportsOf linking modules)
    let diagnostics := { ← outcomeDiagnosticsOf theory name outcome with modules := exports }
    if !diagnostics.refusals.isEmpty then return [(diagnosticsName, diagnostics.render)]
    let header := Emit.Program.designHeaderOf name
    let namingOf ← namingOf theory
    let parametersOf ← effectParametersOf
    match do
        return (
          ← Emit.Program.libraryModulesOf theory namingOf parametersOf header design.boxes
            outcome.design,
          ← Emit.Program.libraryTestModulesOf theory namingOf parametersOf header design.boxes
            outcome.design) with
    | .ok (modules, tests) =>
      let sources := modules.map (fun (module, program) ↦ (s!"src/{module}.ts", program.print)) ++
        tests.map fun (module, test) ↦ (s!"src/{module}.test.ts", test.print)
      let refusedFor := fun (reason : String) ↦
        [(diagnosticsName, { diagnostics with
          refusals := [.untranslatable name reason] }.render)]
      -- The files of the package, where the design names one.
      let some package := design.package
        | return (diagnosticsName, diagnostics.render) :: sources
      match Package.Published.of package,
          Package.developmentVersionsOf Package.repositoryManifest package with
      | .error reason, _ | _, .error reason => return refusedFor reason
      | .ok published, .ok versions =>
        let unexported := modules.find? fun (module, _) ↦ !package.modules.any (·.path == module)
        match unexported with
        | some (module, _) =>
          let reason :=
            s!"The package `{package.name}` exports no module `{module}` that the boxes name."
          return refusedFor reason
        | none =>
          -- A module that exports nothing yet, which no box names and no theory writes, is an
          -- empty module, so that the entry point that exports it as a namespace resolves.
          let empty := package.modules.filterMap fun module ↦
            if module.declarations == some [] && module.theory.isNone &&
                !modules.any (·.1 == module.path) then
              some (s!"src/{module.path}.ts", s!"// {header}\nexport \{};\n")
            else none
          let sources := sources ++ empty
          return (diagnosticsName, diagnostics.render) :: sources ++
            Package.filesOf header (sources.map (·.1)) published versions
    | .error refusal =>
      return [(diagnosticsName, { diagnostics with
        refusals := [.untranslatable name (← refusal.render.toString)] }.render)]

/-- Gives every file that the check of a design file of a name and a kind gives, each by its name
and its text: the diagnostics, {lit}`<Name>.<kind>.diagnostics.json`, and, where Lean accepts the
design, its program, {lit}`<Name>.<kind>.ts`, and the test of the program,
{lit}`<Name>.<kind>.test.ts`, where a box is a stream, given the namespace of the theory, the name
of its package, the text of every module of the theory, and the text of the design file. -/
def checkedFilesOf (theory : Lean.Name) (package : String) (sources : List (Lean.Name × String))
    (name kind text : String) : Lean.MetaM (List (String × String)) := do
  let (diagnostics, program) ← if kind == "wiring" then wiringOf theory package sources name text
    else designOf theory package sources name text
  return (s!"{name}.{kind}.diagnostics.json", diagnostics) :: match program with
    | none => []
    | some (program, test) =>
      (s!"{name}.{kind}.ts", program) :: (test.map (s!"{name}.{kind}.test.ts", ·)).toList

end Design.Elaborate
