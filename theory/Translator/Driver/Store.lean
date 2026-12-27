/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Driver.Compiled

import Translator.Driver.Compile
import Translator.Source.Lean.Export.Item
import Translator.Driver.Translate

/-!
# Store

The module defines the store of the compiled theory: the compilation of the whole theory, which
imports it with Mathlib, and the compiled theory that a program keeps beside what Lake builds, so
that the theory is imported once for every build of it.

## Implementation Notes

The store holds the compiled theory under a key, the traces that Lake records of every module of the
theory and of the program that compiles it. A trace names the inputs of what Lake builds, down to
Mathlib and the version of Lean, so a theory, a Mathlib, or a translator built anew takes another
key, and the program compiles the theory anew rather than reads what it compiled before. The traces
of the root modules alone do not tell, as Lake builds a module anew only where what it sees of its
imports changes, and the translator reads the bodies of the definitions too.

A program writes the store beside its place and moves it there, as several runs may read and write
it at one time.
-/

public section

namespace Translator.Driver

/-- The root modules of the theory that a program compiles: the theory, the records of its
translation, and the catalog. -/
def theoryRoots : List Lean.Name := [`Falkara, `Translation, `Catalog]

/-- Compiles every declaration that the theory offers, from the modules that Lake built. -/
def compileTheory : IO Compiled := do
  Lean.initSearchPath (← Lean.findSysroot)
  Source.Lean.Source.enableInitializers
  let environment ← Lean.importModules (theoryRoots.map ({ module := · })).toArray {}
    (loadExts := true)
  let offered ← Source.Lean.Export.offeredOf environment
  let compiled ← runIn (Source.Lean.Export.withOffered environment offered [])
    (compiledOf (offered := offered))
  -- The modules tell whether a file of Lean holds a module of a package, which no file of Mathlib
  -- or of Lean does.
  return { compiled with
    modules := compiled.modules.filter fun module ↦ theoryRoots.any (·.isPrefixOf module) }

/-- Gives the key of the compiled theory, the traces of the modules under directories of what Lake
built and of the program, or none where one of them has no trace. -/
def storeKeyOf? (roots : List System.FilePath) (program : System.FilePath) :
    IO (Option String) := do
  let mut traces := #[program.addExtension "trace"]
  for root in roots do
    traces := traces.push (root.addExtension "trace")
    if ← root.isDir then
      traces := traces ++ (← root.walkDir).filter (·.extension == some "trace")
  let mut key : UInt64 := 7
  for trace in traces.qsort (·.toString < ·.toString) do
    if !(← trace.pathExists) then return none
    key := mixHash key (mixHash (hash trace.toString) (hash (← IO.FS.readFile trace)))
  return some (toString key)

/-- Gives the compiled theory that a file holds under a key, where it holds one. -/
def storedOf? (file : System.FilePath) (key : String) : IO (Option Compiled) := do
  if !(← file.pathExists) then return none
  let text ← IO.FS.readFile file
  -- The key stands on the first line, apart from the JSON, which a program reads for its key alone.
  let some json := text.dropPrefix? s!"{key}\n" | return none
  return (Compiled.read json.toString).toOption

/-- Writes a compiled theory under a key to a file. -/
def store (file : System.FilePath) (key : String) (compiled : Compiled) : IO Unit := do
  let beside := file.addExtension s!"{← IO.Process.getPID}"
  IO.FS.writeFile beside s!"{key}\n{compiled.render}"
  IO.FS.rename beside file

/-- Gives the compiled theory of the package that the program runs in, as the store holds it where
the theory is the one that it was compiled from, and else compiles the theory and stores it. -/
def compiledTheory : IO Compiled := do
  let build := System.FilePath.mk ".lake" / "build"
  let file := build / "theory.compiled"
  let key ← storeKeyOf? (theoryRoots.map fun root ↦ build / "lib" / "lean" / root.toString)
    (← IO.appPath)
  if let some key := key then
    if let some compiled ← storedOf? file key then return compiled
  let compiled ← compileTheory
  key.forM (store file · compiled)
  return compiled

end Translator.Driver
