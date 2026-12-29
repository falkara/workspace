/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Design.Format.Read
public import Lean.Data.Json.Printer
public import Translator.Target.JavaScript.Syntax

import Lean.Data.Json.Parser
import Translator.Target.JavaScript.Print

/-!
# Package

The module defines the files of the package of a library beside its modules and their tests, which
the program {lit}`elaborator` writes from the package that the design of the library names: the
manifest of npm, {lit}`package.json`, and that of JSR, {lit}`jsr.json`, which export every module
of the package by its path; the entry point, {lit}`src/Entrypoint.ts`, which exports every module
as a namespace named after it; the configurations of TypeScript and of Vite+ of a published
library; the test of the exports and that of the provenance of the files; and the readme, the
license, and the changelog, as the design holds their texts.

## Implementation Notes

The manifest of npm takes the versions of the packages that a library checks and tests itself with,
Effect, {lit}`@effect/vitest`, and those that its design names, from the manifest of the repository
that holds the theory, as the build of the theory reads it, so that a design gives the same package
in one build and the bot that moves the dependencies of the repository moves those of the package
with them. The manifests are written in the order of their fields, as {lit}`JSON.stringify` writes
them, which the objects of {name}`Lean.Json` keep no order of. The configurations and the test of
the exports are the same for every library but for two choices of its design, so the theory holds
them as templates: a library that holds examples resolves the public paths that its examples
import to its source, which the configurations of its tests and of Vite+ add to the templates, and
a library that gives its manifest as a subpath takes a second template of the test of the
exports, which leaves the manifest out of its modules.
-/

public section

namespace Design.Package

open Translator Translator.Target

/-- A value of a manifest, a string, an array, or an object of fields in their order. -/
inductive Manifest where
  /-- A string. -/
  | string (text : String)
  /-- A boolean. -/
  | boolean (value : Bool)
  /-- An array of values. -/
  | array (elements : List Manifest)
  /-- An object of fields, each by its name, in order. -/
  | object (fields : List (String × Manifest))
  deriving Repr, BEq, Inhabited

mutual

/-- Gives the text of a value of a manifest at the indentation of its line, as
{lit}`JSON.stringify` writes it at an indentation of two spaces. -/
def Manifest.printAt (indentation : String) : Manifest → String
  | .string text => (Lean.Json.str text).compress
  | .boolean value => toString value
  | .array [] => "[]"
  | .array elements =>
    s!"[\n{Manifest.printElements (indentation ++ "  ") elements}\n{indentation}]"
  | .object [] => "{}"
  | .object fields =>
    s!"\{\n{Manifest.printFields (indentation ++ "  ") fields}\n{indentation}}"

/-- Gives the text of the elements of an array of a manifest, one on a line. -/
def Manifest.printElements (indentation : String) : List Manifest → String
  | [] => ""
  | [element] => indentation ++ element.printAt indentation
  | element :: rest =>
    indentation ++ element.printAt indentation ++ ",\n" ++ Manifest.printElements indentation rest

/-- Gives the text of the fields of an object of a manifest, one on a line. -/
def Manifest.printFields (indentation : String) : List (String × Manifest) → String
  | [] => ""
  | [(name, value)] => s!"{indentation}{(Lean.Json.str name).compress}: {value.printAt indentation}"
  | (name, value) :: rest =>
    s!"{indentation}{(Lean.Json.str name).compress}: {value.printAt indentation},\n" ++
      Manifest.printFields indentation rest

end

/-- Gives the text of a file of a manifest, with a line break at its end. -/
def Manifest.print (manifest : Manifest) : String :=
  manifest.printAt "" ++ "\n"

/-- The manifest of the repository that holds the theory, which the build of the theory reads. -/
def repositoryManifest : String :=
  include_str "../../../package.json"

/-- The packages that every library checks and tests itself with, which its manifest takes as
development dependencies at the versions of the repository. -/
def sharedDevelopmentDependencies : List String :=
  ["@effect/vitest", "effect"]

/-- Gives the version of every development dependency of a library in the manifest of the
repository, those of every library and those that its package names, by its name in the order of
the names, or the reason where the manifest holds no version of one. -/
def developmentVersionsOf (manifest : String) (package : Design.Package) :
    Except String (List (String × String)) := do
  let json ← Lean.Json.parse manifest
  let names :=
    (sharedDevelopmentDependencies ++ package.developmentDependencies).eraseDups.mergeSort
    fun first second ↦ decide (first ≤ second)
  names.mapM fun dependency ↦ do
    let .ok (.str version) := json.getObjVal? "devDependencies" >>= (·.getObjVal? dependency)
      | throw s!"The manifest of the repository holds no version of `{dependency}`."
    return (dependency, version)

/-- The fields of the package of a library that its files take, each by its name. -/
structure Published where
  /-- The package as the design names it. -/
  package : Design.Package
  /-- The version of the package. -/
  version : String
  /-- What the package is. -/
  description : String
  /-- The license of the package, as an identifier of SPDX. -/
  license : String
  /-- The author of the package. -/
  author : String
  /-- The repository of GitHub that holds the package, its owner and its name. -/
  repository : String
  /-- The directory of the package in the repository. -/
  directory : String
  /-- The text of the readme. -/
  readme : String
  /-- The text of the license. -/
  licenseText : String
  /-- The changes of every version, below the title of the changelog. -/
  changelog : String

/-- The longest name that npm takes for a package, its scope included. -/
def nameLength : Nat :=
  214

/-- Tells whether a text is a part of a name that npm takes for a package, its scope or what
follows it: lowercase letters, digits, {lit}`-`, {lit}`.`, {lit}`_`, and {lit}`~`, not empty and
opening with neither {lit}`.` nor {lit}`_`. -/
def isNamePart (part : String) : Bool :=
  let taken := fun (character : Char) ↦
    character.isLower || character.isDigit || "-._~".contains character
  match part.toList with
  | [] => false
  | first :: rest => first != '.' && first != '_' && taken first && rest.all taken

/-- Tells whether a text is a name that npm takes for a new package: at most {lean}`nameLength`
characters, a part of a name, under a scope {lit}`@scope/` where it has one. A design names its
package in any words, so the manifests of a library, which carry the name to the registries, are
where the rule of the registries holds. -/
def isName (text : String) : Bool :=
  text.length ≤ nameLength &&
    match text.splitOn "/" with
    | [part] => isNamePart part
    | [scope, part] => scope.startsWith "@" && isNamePart (scope.drop 1).toString && isNamePart part
    | _ => false

/-- Tells whether a package is published to a registry, one of {lit}`Design.registryKinds`, in a
target, one of {lit}`Design.registryTargets`. -/
def isPublishedTo (package : Design.Package) (registry : String)
    (target : String := "typescript") : Bool :=
  package.destinations.contains (.registry registry target)

/-- Gives the fields of a package that its files take, or the reason where the package lacks one or
npm takes no package of its name. -/
def Published.of (package : Design.Package) : Except String Published := do
  let fieldOf := fun (field : String) (value : Option String) ↦ match value with
    | some value => pure value
    | none => throw s!"The package `{package.name}` publishes no library without its `{field}`."
  if !isName package.name then
    throw s!"The package `{package.name}` publishes no library by its name, which npm takes for \
      no package: lowercase letters, digits, `-`, `.`, `_`, and `~`, under a scope `@scope/` \
      where it has one."
  if package.modules.isEmpty then
    throw s!"The package `{package.name}` publishes no library without its `modules`."
  return {
    package
    version := ← fieldOf "version" package.version
    description := ← fieldOf "description" package.description
    license := ← fieldOf "license" package.license
    author := ← fieldOf "author" package.author
    repository := ← fieldOf "repository" package.repository
    directory := ← fieldOf "directory" package.directory
    readme := ← fieldOf "readme" package.readme
    licenseText := ← fieldOf "licenseText" package.licenseText
    changelog := ← fieldOf "changelog" package.changelog }

/-- Gives the name of the namespace that the entry point exports a module by, the last segment of
its path, such as {lit}`Chromaticity` for {lit}`Colorimetry/Chromaticity`. -/
def namespaceOf (path : String) : String :=
  (path.splitOn "/").getLast?.getD path

/-- Gives every module that a package exports, the entry point at its root and every other module
at a subpath of its path, each by its path and its subpath. -/
def subpathsOf (package : Design.Package) : List (String × String) :=
  ("Entrypoint", ".") :: package.modules.map fun module ↦ (module.path, s!"./{module.path}")

/-- Gives the manifest of npm of a published library, given the versions of its development
dependencies, the target that its files are written in, the files that it ships beside what Vite+
packs, and the versions of Node.js that it runs on where it runs on fewer than its consumers. Every
module of the package is a subpath of its path, after the entry point at the root, which points at
the files that Vite+ packs from the module, followed by the manifest itself where the package gives
it. -/
def manifestOf (published : Published) (versions : List (String × String))
    (target : String := "typescript") (shipped : List String := []) (engine? : Option String := none) :
    Manifest :=
  let repository := s!"https://github.com/{published.repository}"
  .object ([
    ("name", .string published.package.name)] ++
    -- A package that npm takes no copy of is private, so that npm refuses to publish it.
    (if published.package.isPublishedTo "npm" target then []
      else [("private", .boolean true)]) ++ [
    ("version", .string published.version),
    ("description", .string published.description)] ++
    (if published.package.keywords.isEmpty then []
      else [("keywords", .array (published.package.keywords.map .string))]) ++ [
    ("homepage", .string s!"{repository}/tree/main/{published.directory}#readme"),
    ("bugs", .object [("url", .string s!"{repository}/issues")]),
    ("license", .string published.license),
    ("author", .string published.author),
    ("repository", .object [("type", .string "git"), ("url", .string s!"git+{repository}.git"),
      ("directory", .string published.directory)]),
    ("files", .array (("dist" :: shipped).map .string)),
    ("type", .string "module"),
    ("sideEffects", .boolean false),
    ("imports", .object ((if published.package.isPublishedTo "jsr" target then
      [("#jsr.json", .string "./jsr.json")] else []) ++
      [("#package.json", .string "./package.json"), ("#src/*", .string "./src/*.ts")])),
    ("exports", .object (((subpathsOf published.package).map fun (module, subpath) ↦
      (subpath, .object [("types", .string s!"./dist/{module}.d.mts"),
        ("default", .string s!"./dist/{module}.mjs")])) ++
      (if published.package.manifestExported then
        [("./package.json", .string "./package.json")] else [])))] ++
    (if published.package.isPublishedTo "npm" target then
      [("publishConfig", .object [("access", .string "public")])] else []) ++ [
    ("scripts", .object [("prepack", .string "vp pack")]),
    ("devDependencies", .object (versions.map fun (name, version) ↦ (name, .string version)))] ++
    (if published.package.peerDependencies.isEmpty then []
      else [("peerDependencies", .object (published.package.peerDependencies.map
        fun (name, range) ↦ (name, .string range)))]) ++
    (engine?.map fun range ↦ ("engines", .object [("node", .string range)])).toList)

/-- Gives the manifest of JSR of a published library, which exports the same modules as its
manifest of npm and publishes what Vite+ packs, the readme, the license, and the files that the
package ships beside them. -/
def jsrManifestOf (published : Published) (shipped : List String := []) : Manifest :=
  .object [
    ("$schema", .string "https://jsr.io/schema/config-file.v1.json"),
    ("name", .string published.package.name),
    ("license", .string published.license),
    ("exports", .object ((subpathsOf published.package).map fun (module, subpath) ↦
      (subpath, .string s!"./dist/{module}.mjs"))),
    ("publish", .object [("include",
      .array ((["dist", "README.md", "LICENSE"] ++ shipped).map .string))])]

/-- Gives the entry point of a library, given the header of the file, which exports every module of
the package as a namespace named after the last segment of its path. -/
def entrypointOf (header : String) (package : Design.Package) : JavaScript.Module where
  header
  imports := []
  statements := package.modules.map fun module ↦
    .exportNamespace (namespaceOf module.path) s!"#src/{module.path}"

/-- Gives the test of the provenance of the files of a library, given the header of the file, the
paths of the files that the program {lit}`elaborator` writes with its header, and the package: the
files that open with the header of the program are those, and the files that open with the header
of the translator are the modules that it writes from the theory and their tests. -/
def provenanceTestOf (header : String) (written : List String) (package : Design.Package) :
    String :=
  let quoted := fun (texts : List String) ↦
    ", ".intercalate (texts.map fun text ↦ s!"'{text}'")
  let translated := package.modules.filterMap fun module ↦
    module.theory.map fun _ ↦ s!"./src/{module.path}"
  s!"// {header}
import \{ describe, expect, it } from '@effect/vitest';

// The files that the elaborator writes, by their paths from the package, but this test, which `import.meta.glob` leaves out.
const designed = [{quoted written}];
// The modules that the translator writes from the theory, by their paths from the package without their extension.
const translated = [{quoted translated}];

describe('provenance', () => \{
  it('opens every file that the elaborator writes with its header, every module that the translator writes and its test with the header of the translator, and no other file of the package', () => \{
    // Every file of the package by its path and its text, but its dependencies and what Vite+ packs.
    const files = Object.entries(
      import.meta.glob(['./**/*', '!./dist/**'], \{ query: '?raw', import: 'default', eager: true }),
    );
    // The files whose first line is a header of a program, a comment of TypeScript or of Markdown that opens with `Written by`, the program, and `from`.
    const headedBy = (program: string): ReadonlyArray<string> =>
      files
        .filter(([, text]) => text.startsWith(`// Written by $\{program} from`) || text.startsWith(`<!-- Written by $\{program} from`))
        .map(([path]) => path)
        .sort();

    expect(headedBy('the elaborator')).toEqual([...designed].sort());
    expect(headedBy('the translator')).toEqual(
      files
        .map(([path]) => path)
        .filter((path) => translated.some((module) => path === `$\{module}.ts` || path === `$\{module}.test.ts`))
        .sort(),
    );
  });
});
"

/-- Gives the test of the exports of a library from its template, which checks the manifest of JSR
beside that of npm where JSR takes the package, and that of npm alone otherwise. -/
def exportsTestOf (template : String) (package : Design.Package) : String :=
  if package.isPublishedTo "jsr" then template
  else template
    |>.replace "import jsrJson from '#jsr.json' with { type: 'json' };\n" ""
    |>.replace ", in `package.json` and in `jsr.json` alike" ", in `package.json`"
    |>.replace "    expect(jsrJson.exports).toEqual(
      Object.fromEntries(modules.map(([subpath, module]) => [subpath, `./dist/${module}.mjs`])),
    );\n" ""

/-- Gives the configuration of the tests of a library, which takes the examples of the library and
resolves the public paths that they import to its source where the package holds examples. -/
def testConfigurationOf (package : Design.Package) : String :=
  let template := include_str "Templates/tsconfig.test.json.template"
  if !package.examplesIncluded then template else
    (template.replace "    \"types\"" s!"    \"paths\": \{
      \"{package.name}\": [\"./src/Entrypoint.ts\"],
      \"{package.name}/*\": [\"./src/*.ts\"]
    }, // Public paths of the examples resolved to the source of the package.
    \"types\"").replace "\"*.test.ts\"]" "\"*.test.ts\", \"examples/**/*.ts\"]"

/-- Gives the configuration of Vite+ of a library, which resolves the public paths that its
examples import by the paths of the configuration of its tests where the package holds examples. -/
def viteConfigurationOf (package : Design.Package) : String :=
  let template := include_str "Templates/vite.config.ts.template"
  if !package.examplesIncluded then template else
    template.replace "\n});\n" "\n  // The public paths that the examples import, resolved by the \
      paths of tsconfig.test.json to the source of the package.
  resolve: { tsconfigPaths: true },
});\n"

/-- Gives the configurations of TypeScript and of Vite+ of a published library and the test of its
exports, each by its path from the package and its text, as the theory holds them and the package
chooses them. -/
def templatesOf (package : Design.Package) : List (String × String) := [
  ("tsconfig.json", include_str "Templates/tsconfig.json.template"),
  ("tsconfig.app.json", include_str "Templates/tsconfig.app.json.template"),
  ("tsconfig.node.json", include_str "Templates/tsconfig.node.json.template"),
  ("tsconfig.test.json", testConfigurationOf package),
  ("vite.config.ts", viteConfigurationOf package),
  ("package.test.ts", if package.manifestExported then
      include_str "Templates/package.test.ts.manifest.template"
    else include_str "Templates/package.test.ts.template")]

/-- Gives every file of the package of a published library beside its modules and their tests,
each by its path from the package and its text, given the header of the files of TypeScript, the
paths of the modules and the tests that the program {lit}`elaborator` writes, and the versions of the
development dependencies. A file of TypeScript opens with the header, and a manifest, a
configuration, and a text of Markdown or of the license carry none. -/
def filesOf (header : String) (modules : List String) (published : Published)
    (versions : List (String × String)) : List (String × String) :=
  let templates := templatesOf published.package
  let typeScript := templates.filter (·.1.endsWith ".ts") |>.map fun (path, text) ↦
    (path, s!"// {header}\n{if path == "package.test.ts" then
      exportsTestOf text published.package else text}")
  -- The test of the provenance names no file of its own, as `import.meta.glob` leaves it out.
  let written := ((typeScript.map (·.1)) ++ ["src/Entrypoint.ts"] ++ modules).map (s!"./{·}")
  [("package.json", (manifestOf published versions).print)] ++
    -- The manifest of JSR is written alone where JSR takes the package.
    (if published.package.isPublishedTo "jsr" then
      [("jsr.json", (jsrManifestOf published).print)] else []) ++
    [("src/Entrypoint.ts", (entrypointOf header published.package).print),
    ("provenance.test.ts", provenanceTestOf header written published.package)] ++
    typeScript ++ templates.filter (!·.1.endsWith ".ts") ++
    [("README.md", published.readme), ("LICENSE", published.licenseText),
      ("CHANGELOG.md", s!"# {published.package.name}\n\n{published.changelog}")]

end Design.Package
