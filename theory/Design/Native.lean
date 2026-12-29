/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Design.Format.Read
public import Lean.Meta.Basic
public import Translator.Source.Lean.Export

import Design.Emit.Exports
import Design.Native.Bridge
import Design.Native.Header
import Design.Native.Package

/-!
# Native

The module defines the packages of a library that the compiler of Lean compiles, given the
environment of the theory of the library with the exports that its design states: that of C, which a
destination of the target {lit}`c` takes, and that of WebAssembly, which one of the target
{lit}`webassembly` takes.
-/

public section

namespace Design.Native

/-- The targets whose packages the compiler of Lean compiles. -/
def targets : List String :=
  ["c", "webassembly"]

/-- The files of a package that Lean compiles. -/
structure Files where
  /-- The files, each by its path in the directory of the package and its text. -/
  files : List (String × String)
  /-- The packages of Lake whose functions the files hold, beside the theory, whose licenses the
  package ships. -/
  packages : List String

/-- Gives the name of the file that holds the license of a package of Lake. -/
def licenseOf (package : String) : String :=
  s!"LICENSE-{package}"

/-- The licenses of the toolchain of Lean, whose runtime the engine of a package of WebAssembly
holds, each by the name of its file in the toolchain and that in the package. -/
def toolchainLicenses : List (String × String) :=
  [("LICENSE", licenseOf "Lean"), ("LICENSES", "LICENSES-Lean-dependencies")]

/-- Gives the package of the design of a library of a name that goes to a destination in a target,
or refuses a design that goes to none, as the design alone chooses what is written of it. -/
def packageIn (target name text : String) : Except String Design.Package := do
  let .ok design := Design.read name text | throw s!"The file of `{name}` is no design."
  let some package := design.package | throw s!"The design `{name}` names no package."
  unless package.destinations.any (·.target == target) do
    throw s!"The package `{package.name}` goes to no destination in the target `{target}`."
  return package

/-- Gives the files of a package in a target that Lean compiles, given the name of the library and
its exports, each with the path of its module, or fails with the reason where an export does not
cross into C. The environment keeps none of the definitions of the bridge. -/
def filesOfPackage (target name : String) (package : Design.Package)
    (exports : List (Translator.Source.Lean.Export × String)) : Lean.MetaM Files :=
    Lean.withoutModifyingEnv do
  let (interface, definitions) ← bridgeOf name exports
  let header := s!"Written by the elaborator from the design `{name}`, so every change by hand is \
    lost when the elaborator runs."
  let compiled ← compile [header] (startOf name) definitions
  -- The theory is the work of the author of the library, whose license the design holds.
  let packages := compiled.packages.filter (· != "falkara")
  let files ← if target == "c" then pure (filesOfC header interface compiled) else
    Lean.ofExcept (filesOfWebAssembly header package interface compiled
      (toolchainLicenses.map (·.2) ++ packages.map licenseOf))
  return { files, packages }

/-- Gives the files of the package of a library in a target that Lean compiles, given the name and
the text of its design, or fails with the reason where the design goes to no destination in the
target or an export of the library does not cross into C. -/
def filesOf (target name text : String) : Lean.MetaM Files := do
  let package ← Lean.ofExcept (packageIn target name text)
  filesOfPackage target name package
    ((Translator.Source.Lean.Export.exportsOf (← Lean.getEnv)).filterMap fun exported ↦ do
      let module := (← exported.module?).replacePrefix (Design.theoryOf name) .anonymous
      return (exported, "/".intercalate (module.components.map toString)))

end Design.Native
