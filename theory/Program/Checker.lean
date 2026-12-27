/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

import Design.Emit.Checked
import Design.Emit.Library

meta import Mathlib.Init -- shake: keep

/-!
# Checker

The module defines the program {lit}`checker`, which checks diagrams of signals against an image
with the kernel of Lean alone, natively and as WebAssembly in a Worker of Cloudflare. It takes
commands one after another, each a word and a file:

- {lit}`init <image>` loads the image, replaying every constant through the kernel of Lean, holds
  it, and prints {lit}`{"image": <identity>, "constants": <count>}`, or prints
  {lit}`{"refused": <reason>}` and exits with {lit}`1` where the kernel refuses the image;
- {lit}`check <diagram>` checks a diagram of signals, such as {lit}`Accumulator.wiring.json`,
  against the image held, and prints its diagnostics, a refusal of the diagram a value of them, as
  the program {lit}`elaborator` writes them, without the texts of Lean and Effect, which only the
  program {lit}`elaborator` gives;
- {lit}`program <diagram>` gives the program of a diagram of signals and its test, checked against
  the image held, and prints {lit}`{"program": <text>, "test": <text>}`, the texts that the program
  {lit}`elaborator` writes to {lit}`<Name>.wiring.ts` and {lit}`<Name>.wiring.test.ts`, or the
  diagnostics of the diagram with the refusals where it gives none;
- {lit}`theory <compiled theory>` holds the compiled theory, such as {lit}`Theory.compiled`, and
  prints {lit}`{"declarations": <count>}`;
- {lit}`check` and {lit}`program` take a library as well, {lit}`<Name>.library.json`, against the
  compiled theory held: the first prints its diagnostics, and the second
  {lit}`{"files": [{"path": <path>, "text": <text>}]}`, every file of its package in the order of
  the paths, the same that the program {lit}`elaborator` writes, or the diagnostics with the
  refusals where it gives none.

## Implementation Notes

The program holds the image between its commands and between the calls of its main in one process,
in a reference that its module initializes, so that a WebAssembly instance that keeps its memory
between calls, as Emscripten keeps it without {lit}`EXIT_RUNTIME`, loads the image once and checks
every diagram after against it, and the compiled theory likewise. The name of a design is the name
of its file before its extensions.

The kernel of Lean checks the image that a diagram is checked against, while the compiled theory is
what the translator read from a theory that the kernel checked as Lake built it, so a library trusts
the file of the compiled theory as a package trusts the translator.
-/

/-- The image that the program holds between its commands and between the calls of its main. -/
initialize heldImage : IO.Ref (Option Design.Check.Image) ← IO.mkRef none

/-- The compiled theory that the program holds between its commands and between the calls of its
main. -/
initialize heldTheory : IO.Ref (Option Translator.Driver.Compiled) ← IO.mkRef none

/-- Runs a command on a library, {lit}`check` or {lit}`program`, against the compiled theory held,
and gives the code that the program exits with where it ends there. -/
def runLibrary (command path : String) : IO (Option UInt32) := do
  let some compiled ← heldTheory.get
    | IO.eprintln "No theory is held: `theory <compiled theory>` loads one."
      return some 2
  match ← (IO.FS.readFile path).toBaseIO with
  | .error error =>
    IO.eprintln s!"The library `{path}` cannot be read: {error}"
    return some 2
  | .ok text =>
    let name := (((System.FilePath.mk path).fileName.getD path).splitOn ".").headD path
    let files ← Design.libraryOf compiled name text
    match if command == "program" then files.folder? name text else none with
    | some folder =>
      IO.println (Lean.Json.mkObj [("files", .arr (folder.map fun (path, text) ↦
        Lean.Json.mkObj [("path", path), ("text", text)]).toArray)]).compress
    | none => IO.print ((files.package.lookup (Design.diagnosticsNameOf name)).getD "")
    return none

/-- Runs the commands one after another, or exits with {lit}`1` where the kernel refuses an image,
and with {lit}`2` where a command is unknown, its file cannot be read, or a check finds no image or
no theory held. -/
def runCommands : List String → IO UInt32
  | [] => return 0
  | "theory" :: path :: rest => do
    match ← (IO.FS.readFile path).toBaseIO with
    | .error error =>
      IO.eprintln s!"The compiled theory `{path}` cannot be read: {error}"
      return 2
    | .ok text =>
      match Translator.Driver.Compiled.read text with
      | .error reason =>
        IO.eprintln s!"The file `{path}` holds no compiled theory: {reason}"
        return 2
      | .ok compiled =>
        heldTheory.set (some compiled)
        IO.println (Lean.Json.mkObj [("declarations", compiled.declarations.length)]).compress
        runCommands rest
  | "init" :: path :: rest => do
    match ← (IO.FS.readBinFile path).toBaseIO with
    | .error error =>
      IO.eprintln s!"The image `{path}` cannot be read: {error}"
      return 2
    | .ok bytes =>
      match ← Design.Check.Image.load bytes with
      | .error reason =>
        IO.println (Lean.Json.mkObj [("refused", reason)]).compress
        return 1
      | .ok image =>
        heldImage.set (some image)
        IO.println (Lean.Json.mkObj [("image", image.identity),
          ("constants", image.environment.constants.toList.length)]).compress
        runCommands rest
  | "check" :: path :: rest => do
    if path.endsWith ".library.json" then
      if let some code ← runLibrary "check" path then return code
      return ← runCommands rest
    let some image ← heldImage.get
      | IO.eprintln "No image is held: `init <image>` loads one."
        return 2
    match ← (IO.FS.readFile path).toBaseIO with
    | .error error =>
      IO.eprintln s!"The diagram `{path}` cannot be read: {error}"
      return 2
    | .ok text =>
      let name := (((System.FilePath.mk path).fileName.getD path).splitOn ".").headD path
      IO.print (image.check name text).render
      runCommands rest
  | "program" :: path :: rest => do
    if path.endsWith ".library.json" then
      if let some code ← runLibrary "program" path then return code
      return ← runCommands rest
    let some image ← heldImage.get
      | IO.eprintln "No image is held: `init <image>` loads one."
        return 2
    match ← (IO.FS.readFile path).toBaseIO with
    | .error error =>
      IO.eprintln s!"The diagram `{path}` cannot be read: {error}"
      return 2
    | .ok text =>
      let name := (((System.FilePath.mk path).fileName.getD path).splitOn ".").headD path
      match ← Design.Emit.Checked.programOf image name text with
      | .ok (program, test) =>
        IO.println (Lean.Json.mkObj [("program", program), ("test", test)]).compress
      | .error refusals =>
        IO.print ({ design := name, refusals, types := [], terms := [] } :
          Design.Diagnostics).render
      runCommands rest
  | _ => do
    IO.eprintln "The checker takes `init <image>`, `theory <compiled theory>`, `check <design>`, \
      and `program <design>`, one after another."
    return 2

/-- Runs the checker on its commands. -/
public def main (arguments : List String) : IO UInt32 :=
  runCommands arguments
