/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Core.Declaration
public import Lean.CoreM
public import Translator.Refusal

import Lean.Elab.DocString.Builtin

/-!
# Source

The module defines what the record of the exports gives a module: the declarations and the theorems
that a library exports, in the order of their lines, the module that a declaration lies in, the name
that a field takes in a target, and the documentation that the export gives a declaration, a field,
or a function that a target derives from a declaration, with the address of every source that the
last paragraph of the documentation of the declaration names. The module defines as well the text of
the definition of a declaration as the file of its module writes it, from the ranges that Lean
holds of the declaration, the modules of the theory of a package, by their files, and the
initializers of the imported modules, which every program of the translator, the palette, and the
design runs before it imports the theory.

## Implementation Notes

A comment wraps at 100 columns as the theory writes it, and its lines join into one paragraph, as
Markdown reads them.

The documentation of a declaration of the theory names its sources in its last paragraph, as the
linter {lit}`sourced` of the theory requires: a citation that lies in a link takes the address of
the link, the page of its item, every other citation the address of its work that Lean renders it
with in Markdown followed by its label, as the address leads to the work alone, and a declaration
that the role {lit}`name` names takes its page in the documentation of Mathlib. The role
{lit}`cite` of Mathlib declares its citations at the phase of metaprograms, where a program never
reads them, so the module tells a citation by the name of its type alone and takes the address of
its work from the renderer of Markdown that the theory registers for it, and a program records the
addresses before it reads the theory, as Lean renders Markdown in a computation of its core.

A declaration lies in the module of the theory that declares it, and a declaration that another
module declares, such as a functor of Mathlib, in the module that places it in the package, such as
{lit}`Falkara.Simulation.Functor` for {lit}`CategoryTheory.Functor`. The design of the library names
that module, which no file needs to hold.

The initializers are enabled by the one {lit}`unsafe` declaration of the theory, which
{lit}`opaque` implements, as Lean runs the initializers of the modules that a program imports only
where the program enables them.
-/

public section

namespace Translator.Lean.Source

/-- The declarations and the theorems of a module that a library exports, each in the order of their
lines. -/
structure Module where
  /-- The module of the theory or of the design. -/
  module : Lean.Name
  /-- The declarations of the module, which are no theorems. -/
  declarations : List Lean.Name
  /-- The theorems of the module. -/
  theorems : List Lean.Name
  deriving Repr, DecidableEq

/-- Gives the module that exports a declaration where another module declares it, such as a module of
Mathlib, and none otherwise. -/
def foreignExportingModuleOf? (environment : Lean.Environment) (name : Lean.Name) :
    Option Lean.Name := do
  let index ← environment.getModuleIdxFor? name
  let module ← environment.header.moduleNames[index.toNat]?
  let exporting ← Export.exportingModuleOf? environment name
  if exporting == module then none else some exporting

/-- Gives the module whose file writes a declaration in a target: the module that exports it where
another module declares it, the imported module that declares it otherwise, or the module being
written where the declaration lies in no imported module. -/
def declaringModuleOf (environment : Lean.Environment) (name : Lean.Name) : Lean.Name :=
  match foreignExportingModuleOf? environment name with
  | some exporting => exporting
  | none =>
    match (environment.getModuleIdxFor? name).bind fun index ↦
        environment.header.moduleNames[index.toNat]? with
    | some module => module
    | none => environment.mainModule

/-- Tells whether a declaration is one of Mathlib or of the core of Lean that the theory describes as
it stands, such as {lit}`CategoryTheory.Endofunctor.Coalgebra`, rather than one that the theory
declares, whether a library chooses it or not. -/
def isAdopted (environment : Lean.Environment) (name : Lean.Name) : Bool :=
  match (environment.getModuleIdxFor? name).bind fun index ↦
      environment.header.moduleNames[index.toNat]? with
  | some module => !(`Falkara).isPrefixOf module &&
    match Export.exportingModuleOf? environment name with
    | some exporting => exporting != module
    -- No library chooses the declaration and no command of its module exports it.
    | none => (Export.describedOf environment).any (·.declaration == name)
  | none => false

/-- Gives what the record of the exports gives a module, its declarations and its theorems that a
library exports, each in the order of their lines, or in the order of their exports where another
module declares them. -/
def moduleOf (environment : Lean.Environment) (module : Lean.Name) : Module :=
  let marked := (Export.exportsOf environment).filterMap fun declared ↦
    if (environment.getModuleIdxFor? declared.declaration).isSome &&
        declaringModuleOf environment declared.declaration == module then
      some declared.declaration
    else none
  -- A declaration that another module declares, such as one of Mathlib, keeps the place of its
  -- export among the exports of the module, as its own line lies in the file of that module.
  let lineOf := fun (name : Lean.Name) ↦
    if (foreignExportingModuleOf? environment name).isSome then marked.idxOf name
    else ((Lean.declRangeExt.find? environment name).map (·.range.pos.line)).getD 0
  let ordered := (marked.map fun name ↦ (name, lineOf name)).mergeSort
    fun first second ↦ first.snd ≤ second.snd
  let isTheorem := fun (name : Lean.Name) ↦ environment.find? name matches some (.thmInfo _)
  {
    module
    declarations := (ordered.filter (!isTheorem ·.1)).map Prod.fst
    theorems := (ordered.filter (isTheorem ·.1)).map Prod.fst }

/-- Gives the name that a field of a structure takes in the core, as the clause of the command
{lit}`export_api` of the declaration that labels the structure names it, else the full name of the
field where a target names it, or else as the structure names it. -/
def fieldNameOf (environment : Lean.Environment) (structureName field : Lean.Name) : String :=
  (Export.fieldNameOf? environment structureName field).getD field.toString

/-- Gives the text of an inline of a documentation, as a reader reads it, a break of a line as a
space. -/
partial def textOf : Lean.Doc.Inline Lean.ElabInline → String
  | .text text | .code text => text
  | .linebreak _ => " "
  | .other _ content | .emph content | .bold content | .link content _ | .concat content =>
    String.join (content.toList.map textOf)
  | _ => ""

/-- Tells whether an inline of a documentation is a citation of the role {lit}`cite` of Mathlib, by
the name of its type alone, as the role declares the type at the phase of metaprograms. -/
def isCitation : Lean.Doc.Inline Lean.ElabInline → Bool
  | .other (.custom value) _ => value.typeName == `Mathlib.VersoRoles.Citation
  | _ => false

/-- Gives the address of the link that Lean renders a citation as in Markdown, the address after
the last {lit}`](` of the rendering, where the rendering ends in a link. -/
def linkedAddressOf? (markdown : String) : Option String :=
  match (markdown.splitOn "](").getLast? with
  | some last => if markdown.contains '(' && last.endsWith ")" then
      some (last.dropEnd 1).copy else none
  | none => none

/-- Gives the page of a declaration in the documentation of Mathlib. -/
def pageOf (name : Lean.Name) : String :=
  s!"https://leanprover-community.github.io/mathlib4_docs/find/#doc/{name}"

/-- Gives the addresses of the sources that an inline of a documentation names: the page of the
item of a citation that lies in a link, the address that Lean renders every other citation with in
Markdown, followed by the label of the citation, and the page of a declaration that the role
{lit}`name` names in the documentation of Mathlib. -/
partial def addressesOfInline : Lean.Doc.Inline Lean.ElabInline → Lean.CoreM (List String)
  | .link content url => return if content.any isCitation then [url] else []
  | inline@(.other (.custom value) content) => do
    if isCitation inline then
      let markdown ← Lean.Doc.MarkdownM.run' (Lean.Doc.ToMarkdown.toMarkdown inline)
      return ((linkedAddressOf? markdown).map
        (s!"{·} {String.join (content.toList.map textOf)}")).toList
    return match value.get? Lean.Doc.Data.Const with
      | some constant => [pageOf constant.name]
      | none => []
  | .emph content | .bold content | .concat content =>
    return (← content.toList.mapM addressesOfInline).flatten
  | _ => return []

/-- Gives the addresses of the sources that the last paragraph of the documentation of a declaration
names, each once, and none where the declaration has no documentation of Verso. -/
def renderedAddressesOf (name : Lean.Name) : Lean.CoreM (List String) := do
  match Lean.versoDocStringExt.find? (level := .server) (← Lean.getEnv) name with
  | some documentation =>
    match documentation.text.back? with
    | some (.para content) => return (← content.toList.mapM addressesOfInline).flatten.eraseDups
    | _ => return []
  | none => return []

/-- The addresses of the sources that the documentation of every declaration that a library
exports, of the structure that it labels, and of their fields names, by the name of what the
documentation documents, which a program records before it reads the theory. -/
initialize addressesExtension : Lean.EnvExtension (Lean.NameMap (List String)) ←
  Lean.registerEnvExtension (pure {})

/-- Records the addresses of the sources that the documentation of every declaration that a
library exports, of the structure that it labels, and of their fields names, as Lean renders the
documentation in Markdown. -/
def recordAddresses : Lean.CoreM Unit := do
  let environment ← Lean.getEnv
  let labelled := (Export.describedOf environment).flatMap fun declared ↦
    match (environment.find? declared.declaration).bind (·.value?) with
    | some (.const name _) => [declared.declaration, name]
    | _ => [declared.declaration]
  let documented := labelled ++ labelled.flatMap fun structureName ↦
    if Lean.isStructure environment structureName then
      (Lean.getStructureFieldsFlattened environment structureName).toList.map (structureName ++ ·)
    else []
  let addresses ← documented.foldlM (init := {}) fun recorded name ↦ do
    -- A declaration of Mathlib that a library exports is its own source.
    return match ← renderedAddressesOf name with
      | [] => if isAdopted environment name then recorded.insert name [pageOf name] else recorded
      | addresses => recorded.insert name addresses
  Lean.modifyEnv (addressesExtension.setState · addresses (log := .unlogged))

/-- Gives the addresses of the sources that the documentation of a declaration names, as a program
records them, and none where it records none. -/
def addressesOf (environment : Lean.Environment) (name : Lean.Name) : List String :=
  ((addressesExtension.getState environment).find? name).getD []

/-- Gives the documentation of a declaration in Markdown as Lean renders it, without its last
paragraph where the paragraph names the sources of the declaration, as the paragraph names them
alone, and none where the declaration has no documentation of Verso. -/
def textWithoutSourcesOf? (name : Lean.Name) : Lean.CoreM (Option String) := do
  let some documentation := Lean.versoDocStringExt.find? (level := .server) (← Lean.getEnv) name
    | return none
  let named := !(← renderedAddressesOf name).isEmpty
  let text := if named then documentation.text.pop else documentation.text
  return some (← Lean.Doc.MarkdownM.run'
    (Lean.Doc.ToMarkdown.toMarkdown { documentation with text }))

/-- Gives the documentation of a text, its lines joined into one paragraph, with the address of
every source that the documentation of a declaration names, each once. -/
def documentationOf (environment : Lean.Environment) (text : String) (source : Option Lean.Name) :
    Core.Documentation := {
  text := " ".intercalate ((text.trimAscii.copy.splitOn "\n").map (·.trimAscii.copy))
  addresses := (source.map (addressesOf environment)).getD [] }

/-- Gives the documentation of a declaration, the comment that the command
{lit}`export_api` gives, with the address of every source that the declaration names, or
refuses where the command gives none. -/
def commentOf (environment : Lean.Environment) (name : Lean.Name) :
    Except Refusal Core.Documentation := do
  let some comment := Export.commentOf? environment name | throw (.noComment name)
  return documentationOf environment comment name

/-- Gives the documentation of a field of a structure, the comment that the clause of the command
{lit}`export_api` of the declaration that labels the structure gives, with the address of
every source that the field names, or refuses where no clause gives one. -/
def fieldCommentOf (environment : Lean.Environment) (structureName field : Lean.Name) :
    Except Refusal Core.Documentation := do
  let some comment :=
      (Export.fieldClauseOf? environment structureName field).bind (·.comment)
    | throw (.noFieldComment structureName field)
  return documentationOf environment comment (structureName ++ field)

/-- Gives the documentation of the function of a role that a target derives from a declaration,
such as its constructor, the comment that the command {lit}`export_api` gives under the
role, or else the comment that the role takes by default, with the address of every source that the
declaration names, or refuses where neither gives one. -/
def derivedCommentOf (environment : Lean.Environment) (name : Lean.Name)
    (role : Export.Derived) (constructor : String := "smart") :
    Except Refusal Core.Documentation := do
  -- The translator writes the comment of a role that says the same of every type, from the name
  -- that the declaration takes in its package.
  let typeName := ((Export.describedOf environment).findSome? fun declared ↦
    if declared.declaration == name then declared.exportedName else none).getD
      name.getString!
  if let some written := role.writtenComment? typeName constructor then
    return documentationOf environment written name
  let some comment := (Export.derivedCommentOf? environment name role).orElse fun _ ↦
      role.defaultComment? typeName.capitalize
    | throw (.noDerivedComment name role)
  return documentationOf environment comment name

/-- Gives the text of the definition of a declaration as the file of its module writes it, from the
start of the line that names the declaration to the end of the declaration, so that the
documentation comment and the attributes above that line stay out, given the ranges that Lean holds
of the declaration and the text of the file. -/
def definitionOf (ranges : Lean.DeclarationRanges) (text : String) : String :=
  let lines := ((text.splitOn "\n").drop (ranges.selectionRange.pos.line - 1)).take
    (ranges.range.endPos.line + 1 - ranges.selectionRange.pos.line)
  "\n".intercalate (lines.dropLast ++
    lines.getLast?.toList.map fun line ↦ (line.take ranges.range.endPos.column).copy)

/-- Gives every module of the theory of a package and of the vectors of its functions, the files of
Lean under the directory of the theory, such as {lit}`Falkara/Presentation`, and then under the
directory of the theory in the vectors, such as {lit}`Translation/Vectors/Presentation`, each in
the order of their names, as the order in which a directory lists its files differs by the
system. -/
def modulesOf (directoryOfTheory : String) : IO (List Lean.Name) :=
  [System.FilePath.mk "Falkara" / directoryOfTheory,
    System.FilePath.mk "Translation" / "Vectors" / directoryOfTheory].flatMapM fun root ↦ do
      let modules := (← root.walkDir).filterMap fun path ↦
        if path.extension == some "lean" then
          some ((path.withExtension "").components.foldl Lean.Name.mkStr .anonymous)
        else none
      return (modules.qsort (·.toString < ·.toString)).toList

/-- Enables the initializers of the imported modules, as {lit}`enableInitializers` does. -/
unsafe def enableInitializersUnsafe : IO Unit := Lean.enableInitializersExecution

/-- Enables the initializers of the imported modules before a program imports the theory, which the
extensions of the environment, the instances of the monads, the information of the matchers, and
the notations of the theory and of Mathlib that the parser of a term of Lean takes are loaded
by. -/
@[implemented_by enableInitializersUnsafe]
opaque enableInitializers : IO Unit

end Translator.Lean.Source
