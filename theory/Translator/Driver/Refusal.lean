/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Source.Lean.Export
public import Translator.Source.Lean.Refusal
public import Translator.Target.JavaScript.Refusal
public import Translator.Target.Python.Refusal

meta import Mathlib.Init -- shake: keep

/-!
# Refusal

The module defines the refusals of the driver of the translator: a refusal of the source or of a
target, which the driver holds as it composes the two, and a failure of its own for a clause of an
export that names a role the translator never derives, for a library that chooses a declaration the
compiled theory lacks or leaves out one that another needs, for a path that holds a file by hand or
that a run writes twice, for a file that a program wrote and its run no longer writes, and for a
call of a program with other arguments than it takes, each with the message that it renders. The
refusals of a design of the editor lie in {lit}`Design/Format/Refusal`, as the checker links them,
and those of a primitive of the palette in {lit}`Design/Palette/Primitive/Refusal`, as the
translator writes no palette.

## Implementation Notes

A computation of the source or of a target that refuses lifts into a computation of the driver by
the refusal it gives, so a phase of the driver reads and lowers without naming the phase that
refuses.
-/

public section

namespace Translator.Driver

/-- A reason why the translator writes no file for the theory or a check fails. -/
inductive Refusal where
  /-- The reading of Lean refuses. -/
  | source (refusal : Source.Lean.Refusal)
  /-- The target JavaScript refuses. -/
  | javaScript (refusal : Target.JavaScript.Refusal)
  /-- The target Python refuses. -/
  | python (refusal : Target.Python.Refusal)
  /-- A declaration takes a comment under the role of a function that the translator never derives
  from it, or under a role whose comment the translator writes itself. -/
  | surplusComment (name : Lean.Name) (role : Source.Lean.Export.Derived)
  /-- The clause of a target of a declaration omits a role whose function the translator never
  derives from the declaration. -/
  | surplusOmission (name : Lean.Name) (target : Source.Lean.Export.Target)
      (role : Source.Lean.Export.Derived)
  /-- The clause of a target of a declaration omits a role whose function the packages of the
  target cannot leave out. -/
  | unsupportedOmission (name : Lean.Name) (target : Source.Lean.Export.Target)
      (role : Source.Lean.Export.Derived)
  /-- A declaration that a library chooses has no counterpart, for the reason that the compiled
  theory holds. -/
  | uncompiled (reason : String)
  /-- A library chooses a declaration that the compiled theory does not hold. -/
  | unknownChoice (name : Lean.Name)
  /-- A declaration that a library chooses needs another that the library leaves out. -/
  | unchosenNeed (name needed : Lean.Name)
  /-- The program takes other arguments than the directory of a theory and of a source, the word
  {lit}`javascript` or {lit}`python` and the directory of a theory and of a source, the words
  {lit}`python conformance` and a directory, the word {lit}`rules` and the directories of theories,
  or the word {lit}`conformance` and a directory. -/
  | arguments
  /-- A run writes two files to one path. -/
  | repeatedPath (path : String)
  /-- A path that a program writes holds a file that no program of the theory wrote. -/
  | handwrittenFile (path : String)
  /-- A file that a program wrote, among the files that its run looks after, is no file that the
  run writes. -/
  | staleFile (path program : String)
  /-- The manifest of Lake names no tag and no commit of Mathlib, which the register of the
  assumptions names. -/
  | noMathlib

/-- Gives the message of a refusal. -/
def Refusal.render : Refusal → Lean.MessageData
  | .source refusal => refusal.render
  | .javaScript refusal => refusal.render
  | .python refusal => refusal.render
  | .surplusComment name role =>
    if (role.writtenComment? "").isSome then m!"`{name}` takes no comment under `{role.word}` in \
      its command `export_api`, as the translator writes the comment of every {role.word} itself."
    else m!"`{name}` takes no comment under `{role.word}` in its \
      command `export_api`, as the translator derives no {role.word} from the \
      declaration."
  | .surplusOmission name clause role => m!"The clause of `{clause.word}` of `{name}` omits \
      `{role.word}`, which the translator never derives from the declaration."
  | .unsupportedOmission name clause role => m!"The clause of `{clause.word}` of `{name}` omits \
      `{role.word}`, and the packages of `{clause.word}` write every function that the \
      translator derives from a declaration."
  | .uncompiled reason => m!"{reason}"
  | .unknownChoice name => m!"The compiled theory holds no `{name}`."
  | .unchosenNeed name needed => m!"`{name}` needs `{needed}`, which the library does not export."
  | .arguments => m!"The translator takes the directory of the theory of a package, such as \
      `Presentation`, and the directory of the source of the package to write the files of \
      TypeScript into, `javascript`, the directory of the theory of a package, and the directory \
      to write the JavaScript of its modules into, `python`, the design of a library, and the \
      directory to write the Python of its modules and their tests into, `python conformance` and \
      the directory to write the sample theory and its tests into, `rules` and the packages whose \
      reading every rule is to meet, each by the design of its library or by the directory of its \
      theory, or `conformance`, the directory of the conformance suite to write the tests of the \
      vectors and the register of the assumptions into, and the designs of the libraries that \
      state their declarations."
  | .repeatedPath path => m!"The run writes two files to `{path}`, as two modules take one name, \
      so it writes nothing."
  | .handwrittenFile path => m!"`{path}` is written by hand, as its first line is no header of the \
      translator, of the palette program, or of the elaborator, so the program leaves it as \
      it is and writes nothing."
  | .staleFile path program => m!"`{path}` is written by {program}, as its first line is its \
      header, and the run writes it no longer, so {program} writes nothing until the file is \
      deleted."
  | .noMathlib => m!"`lake-manifest.json` names no tag and no commit of Mathlib, which the \
      register of the assumptions names."

/-- A refusal of the source is a refusal of the driver. -/
instance : Coe Source.Lean.Refusal Refusal := ⟨.source⟩

/-- A refusal of the target JavaScript is a refusal of the driver. -/
instance : Coe Target.JavaScript.Refusal Refusal := ⟨.javaScript⟩

/-- A refusal of the target Python is a refusal of the driver. -/
instance : Coe Target.Python.Refusal Refusal := ⟨.python⟩

/-- A computation of the source that refuses is a computation of the driver. -/
instance : MonadLift (Except Source.Lean.Refusal) (Except Refusal) := ⟨(·.mapError .source)⟩

/-- A computation of the target JavaScript that refuses is a computation of the driver. -/
instance : MonadLift (Except Target.JavaScript.Refusal) (Except Refusal) :=
  ⟨(·.mapError .javaScript)⟩

/-- A computation of the target Python that refuses is a computation of the driver. -/
instance : MonadLift (Except Target.Python.Refusal) (Except Refusal) := ⟨(·.mapError .python)⟩

end Translator.Driver
