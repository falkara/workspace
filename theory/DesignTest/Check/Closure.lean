module

public import Lean.Environment
public meta import Lean.Environment

import Design
import Program.Checker

meta import Lean.CoreM
meta import Lean.ToExpr

/-!
# Closure

The module defines the check of the closure of the checker: every module that the program
{lit}`checker` initializes as it runs, every module that its root {module}`Program.Checker` imports
along its imports that are no {lit}`meta import`, is the program itself or lies under {lit}`Init`,
{lit}`Std`, {lit}`Lean`, {lit}`LeanExport`, the folders of the design that the program of a
diagram takes, {lit}`Design/Check`, {lit}`Design/Emit`, {lit}`Design/Format`, and
{lit}`Design/Wiring`, or {lit}`Translator`, and none under the palette of the design, which reads
the theory, nor under the elaborator, the parser, the printer, the server, or the linters of Lean,
so the checker that runs as WebAssembly links the kernel of Lean and no elaborator, and neither
Mathlib nor any other package.

## Implementation Notes

The check reads the imports that Lean records of every module in the header of the environment,
rather than the text of the files. A {lit}`meta import`, such as that of {lit}`Mathlib.Init` for the
linters of Mathlib as the modules of the checker compile, runs at the compilation alone, and Lean
initializes it in no program, so the closure leaves it out.

The module imports the program {module}`Program.Checker`, the root of the program {lit}`checker`,
and the library {module}`Design`, whose public imports give the header the imports of every module
of the checker, which the program imports privately. It imports no other program, as each declares
a {lit}`main`, and no module imports two.

The messages of Lean, {lit}`Lean.Message`, which every refusal renders by, import two modules
under the excluded prefixes that declare data alone, the types of the tree of the information of
the elaborator, {lit}`Lean.Elab.InfoTree.Types`, and of a call of the server, which they import in
turn, {lit}`Lean.Server.Rpc.Basic`, so the check lets these two modules alone through, by name.

The check compares the result with its expected value by {lit}`#guard_msgs` on {lit}`#eval`, as
{lit}`#guard` emits no message on success, which the linter {lit}`linter.hashCommand` of Mathlib
refuses.
-/

public section

open Lean

/-- The prefixes of the modules that the checker may link: the program, Lean, and the folders of
the design and the library of the translator that the program of a diagram takes. -/
def checkerLinks : List Name :=
  [`Program.Checker, `Init, `Std, `Lean, `LeanExport, `Design.Check, `Design.Emit,
    `Design.Format, `Design.Wiring, `Translator]

/-- The prefixes of the modules of Lean that the checker never links: the elaborator, the parser,
the printer, the server, and the linters. -/
def checkerExcludes : List Name :=
  [`Lean.Elab, `Lean.Meta, `Lean.Parser, `Lean.PrettyPrinter, `Lean.Server, `Lean.Linter]

/-- The modules under the excluded prefixes that the messages of Lean import and the checker links,
each of which declares data alone. -/
def checkerExceptions : List Name :=
  [`Lean.Elab.InfoTree.Types, `Lean.Server.Rpc.Basic]

/-- Gives every module that a program of a root module initializes, the modules that it imports
along its imports that are no {lit}`meta import`, each once, a step of the fuel for every module. -/
def runtimeClosureOf (header : EnvironmentHeader) (root : Name) : List Name :=
  let importsOf := fun (module : Name) ↦
    (((header.moduleNames.zip header.moduleData).find? (·.1 == module)).map fun (_, data) ↦
      (data.imports.filter (!·.isMeta)).toList.map (·.module)).getD []
  let rec visit : Nat → List Name → List Name → List Name
    | 0, _, visited => visited
    | _ + 1, [], visited => visited
    | fuel + 1, module :: rest, visited =>
      if visited.contains module then visit fuel rest visited
      else visit fuel (importsOf module ++ rest) (module :: visited)
  visit 1000000 [root] []

/-- Gives every module of the closure of the checker that it may not link, as a sentence. -/
def checkerViolationsOf (header : EnvironmentHeader) : List String :=
  (runtimeClosureOf header `Program.Checker).filterMap fun module ↦
    if checkerExceptions.contains module ||
        checkerLinks.any (·.isPrefixOf module) && !checkerExcludes.any (·.isPrefixOf module) then
      none
    else some s!"the checker links `{module}`"

/-- info: [] -/
#guard_msgs in
#eval show CoreM (List String) from return checkerViolationsOf (← getEnv).header

-- The closure follows the imports: it holds the program, the replay of the kernel, the parser of
-- the export, and the printer of TypeScript, and leaves out Mathlib, which the modules of the
-- checker import by `meta import`.
/-- info: (true, true, true, true, false) -/
#guard_msgs in
#eval show CoreM (Bool × Bool × Bool × Bool × Bool) from do
  let closure := runtimeClosureOf (← getEnv).header `Program.Checker
  return (closure.contains `Design.Emit.Checked, closure.contains `Lean.Replay,
    closure.contains `LeanExport.Parse, closure.contains `Translator.Target.JavaScript.Print,
    closure.any (`Mathlib).isPrefixOf)
