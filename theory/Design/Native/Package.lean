/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Design.Format.Read
public import Design.Native.Compile
public import Design.Native.Interface

import Design.Emit.Package
import Design.Native.Header
import Design.Native.Module
import Translator.Target.JavaScript.Print

/-!
# Package

The module defines the package of WebAssembly of a library: the modules of TypeScript that the
elaborator writes from the interface of the library, those that every such package holds, which the
theory holds as templates, the C of the library under {lit}`native`, the {lit}`Makefile` that builds
the engine from it, and the manifests and the configurations of a package for Effect.

## Implementation Notes

The engine itself is no file of the elaborator, as Emscripten builds it with the runtime of Lean,
which the {lit}`Makefile` takes from the checker of the repository. The module that is named after
the library starts the engine, so no module of the design takes that name.
-/

public section

namespace Design.Native

open Design.Package (Published)

/-- The modules that every package of WebAssembly holds beside those of the design and the one that
is named after the library. -/
private def ownPaths : List String :=
  ["Engine", "Entrypoint", "Layouts", "Runtime", "Values"]

/-- The versions of Node.js that load WebAssembly by {lit}`import source`. -/
private def nodeRange : String :=
  "^24.11.0 || ^26.13.0"

/-- Gives the files of the package of WebAssembly of a library, each by its path and its text, given
the header of the files, the package of the design, its interface, what the compiler of Lean gives
of the library, and the names of the licenses that the package ships beside its own, or the reason
where the package cannot be written. -/
def filesOfWebAssembly (header : String) (package : Design.Package) (interface : Interface)
    (compiled : Compiled) (licenses : List String) : Except String (List (String × String)) := do
  let library := interface.library
  let paths := interface.pathsIn (package.modules.map (·.path))
  if paths.isEmpty then
    throw s!"No module of the library `{library}` exports a function or a type for WebAssembly."
  if let some path := paths.find? (library :: ownPaths).contains then
    throw s!"The module `{path}` of the library takes the path of a module that every package of \
      WebAssembly holds."
  let circle := interface.circleOf
  unless circle.isEmpty do
    throw s!"The modules `{"`, `".intercalate circle}` hold types of each other in a circle, \
      which no module of TypeScript loads."
  let modules := paths ++ [library]
  let published ← Published.of { package with modules := modules.map ({ path := · }) }
  let versions ← Design.Package.developmentVersionsOf Design.Package.repositoryManifest package
  let template := fun (text : String) ↦
    (text.replace "{library}" library).replace "{package}" package.name
  let typeScript := fun (text : String) ↦ s!"// {header}\n{template text}"
  let toJsr := package.isPublishedTo "jsr" "webassembly"
  return [
    ("package.json", (Design.Package.manifestOf published versions "webassembly" licenses
      nodeRange).print)] ++
    (if toJsr then [("jsr.json", (Design.Package.jsrManifestOf published licenses).print)]
      else []) ++
    paths.map (fun path ↦ (s!"src/{path}.ts", (interface.moduleOf header path).print)) ++ [
    ("src/Entrypoint.ts", (Design.Package.entrypointOf header published.package).print),
    ("src/Layouts.ts", (interface.layoutsOf header compiled).print),
    (s!"src/{library}.ts", typeScript (include_str "Templates/Library.ts.template")),
    ("src/Runtime.ts", typeScript (include_str "Templates/Runtime.ts.template")),
    ("src/Values.ts", typeScript (include_str "Templates/Values.ts.template")),
    ("src/Engine.d.mts", typeScript (include_str "Templates/Engine.d.mts.template")),
    ("src/Engine.d.wasm.ts", typeScript (include_str "Templates/Engine.d.wasm.ts.template")),
    ("package.test.ts", typeScript (include_str "Templates/package.test.ts.template")),
    ("vite.config.ts", typeScript (include_str "Templates/vite.config.ts.template")),
    ("tsconfig.json", include_str "../Emit/Templates/tsconfig.json.template"),
    ("tsconfig.app.json", include_str "Templates/tsconfig.app.json.template"),
    ("tsconfig.node.json", include_str "../Emit/Templates/tsconfig.node.json.template"),
    ("tsconfig.test.json", Design.Package.testConfigurationOf package),
    (s!"native/{library}.c", compiled.source),
    ("native/values.c", s!"// {header}\n{include_str "Templates/values.c.template"}"),
    ("native/exports.json", (Lean.Json.arr ((["malloc", "free", startOf library] ++
      interface.symbols).map (.str s!"_{·}")).toArray).pretty ++ "\n"),
    ("Makefile", s!"# {header}\n{template (include_str "Templates/Makefile.template")}"),
    (".gitignore", "# Engine, which `make` builds from the C of the library\n/build\n\
      /src/Engine.mjs\n/src/Engine.wasm\n"),
    ("README.md", published.readme), ("LICENSE", published.licenseText),
    ("CHANGELOG.md", s!"# {package.name}\n\n{published.changelog}")]

end Design.Native
