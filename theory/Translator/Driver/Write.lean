/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Driver.Refusal

/-!
# Write

The module defines the guard on the files that a program of the theory writes, the translator, the
palette program, or the elaborator: the program that wrote a file, by the header of the file, the
refusals of a run, every path that the run writes twice or that holds a file by hand, and every file
that the program wrote and that the run writes no longer, a stale file, and the writing of the files
of a run, which writes nothing where the run has a refusal.

## Implementation Notes

A program writes over no file by hand and deletes nothing itself, so a file that it wrote and writes
no longer, such as that of a module deleted from the theory, fails it until a person deletes the
file. The header names the program and what the file comes from, so a file by hand is one whose
first line is no header of a program of the theory.

The refusals are a function of the texts that the run looks after and of the paths that it writes,
so a check reaches them, and the writing alone reads and writes files.
-/

public section

namespace Translator.Driver

/-- Gives the program of the theory that wrote the text of a file, {lit}`the translator`,
{lit}`the palette program`, or {lit}`the elaborator`, whose header is the first line of the
text, a comment of TypeScript, of Markdown, or of Python that opens with {lit}`Written by`, the
program, and {lit}`from`, or none where the text is written by hand. -/
def writerOf? (text : String) : Option String :=
  ["the translator", "the palette program", "the elaborator"].find? fun program ↦
    ["// ", "<!-- ", "# "].any fun opening ↦ text.startsWith s!"{opening}Written by {program} from"

/-- Gives the refusals of a run of a program of the theory, such as {lit}`the translator`, that
writes files at paths, given the files that the run looks after, each by its path and its text:
every path that the run writes twice, every path that the run writes and that holds a file by hand,
and every file that the program wrote and that the run writes no longer, a stale file, which would
stay behind, as a program writes over no file by hand and leaves no file of its own that the theory
no longer gives. -/
def writingRefusalsOf (program : String) (held : List (System.FilePath × String))
    (written : List System.FilePath) : List Refusal :=
  ((written.filter (written.count · > 1)).eraseDups.map (.repeatedPath ·.toString)) ++
  held.filterMap fun (path, text) ↦
    if written.contains path then
      if (writerOf? text).isNone then some (.handwrittenFile path.toString) else none
    else if writerOf? text == some program then some (.staleFile path.toString program)
    else none

/-- Writes the files that a run of a program of the theory, such as {lit}`the translator`, gives,
each by its path and its text, with the directories of their paths, given the paths of the files
that the run looks after, or writes nothing and fails with every refusal that
{name}`writingRefusalsOf` gives of them and of the paths that the run writes. A file that is no
text of UTF-8 is written by hand. -/
def writeOwnFiles (program : String) (held : List System.FilePath)
    (files : List (System.FilePath × String)) : IO Unit := do
  let texts ← (held ++ files.map (·.1)).eraseDups.filterMapM fun path ↦ do
    if !(← path.pathExists) || (← path.isDir) then return none
    return some (path, (String.fromUTF8? (← IO.FS.readBinFile path)).getD "")
  let refusals := writingRefusalsOf program texts (files.map (·.1))
  unless refusals.isEmpty do
    throw (IO.userError ("\n\n".intercalate (← refusals.mapM (·.render.toString))))
  files.forM fun (path, text) ↦ do
    if let some parent := path.parent then IO.FS.createDirAll parent
    IO.FS.writeFile path text

end Translator.Driver
