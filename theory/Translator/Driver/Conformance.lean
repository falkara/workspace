/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Lean.Meta.Basic
public import Translator.Core.Specification
public import Translator.Driver.Refusal

import Translator.Core.Rename
import Translator.Target.JavaScript.Runtime.Audit
import Translator.Driver.Translate
import Translator.Target.JavaScript.Effect.Register
import Translator.Target.JavaScript.Effect.Vector
import Translator.Target.JavaScript.Print
import Translator.Target.JavaScript.Runtime.Effect

/-!
# Conformance

The module defines the conformance suite: the tests of every vector of the rules, which check every
rule of the translator that assumes a statement of Effect against the value that the kernel of Lean
computes, and the register of the assumptions, by {module}`Translator.Target.JavaScript.Effect.Register`, with
the versions of Lean and of Mathlib, which {lit}`lake-manifest.json` pins, and the audit of the
rules of Effect and of the functions that the libraries export, which refuses an assumption and a
function that no vector checks.

## Implementation Notes

A vector names no module of a package, so the suite is written once, rather than into every
package, and every function here computes a value of an environment and reads and writes no file,
so a check reaches it.
-/

public section

namespace Translator.Driver

open Translator.Source.Lean Translator.Target

/-- Gives every vector of the rules of the translator in the core, in the order of the primitives,
or fails with the reason where a vector has no term or no value. -/
def vectorsOf : Lean.MetaM (List Core.Vector) := do
  let environment ← Lean.getEnv
  Core.Primitive.all.flatMapM fun primitive ↦
    (Translator.Source.Lean.Rule.vectorsOf environment primitive).mapM fun vector ↦ do
      let (term, expected) ← vectorTermOf vector.declaration
      return { primitive, term, expected }

/-- Gives every function of the theory that a library exports, a declaration that is no theorem
and takes parameters, in the order of the exports. -/
def exportedFunctionsOf : Lean.MetaM (List Lean.Name) := do
  let environment ← Lean.getEnv
  (Source.Lean.Export.exportsOf environment).filterMapM fun exported ↦ do
    if environment.find? exported.declaration matches some (.thmInfo _) then return none
    return if (← kindOf exported.declaration) matches .function then some exported.declaration
      else none

/-- Gives the refusals of the audit of the rules of Effect and of the functions that the libraries
export, by the vectors that the records of the translation hold. -/
def auditOf : Lean.MetaM (List Refusal) := do
  let environment ← Lean.getEnv
  let refusals := JavaScript.audit JavaScript.Effect.rule
    (fun primitive ↦ !(Translator.Source.Lean.Rule.vectorsOf environment primitive).isEmpty)
    (← exportedFunctionsOf)
    fun function ↦ !(Translator.Source.Lean.Rule.functionVectorsOf environment function).isEmpty
  return refusals.map .javaScript

/-- Gives the file of the tests of every vector of the rules of the translator, or fails with the
reason where a vector has no test. -/
def vectorFileOf : Lean.MetaM String := do
  let names ← targetNamesOf
  match (← vectorsOf).mapM fun vector ↦ JavaScript.Effect.lowerVector (vector.rename names) with
  | .ok tests =>
    return JavaScript.Module.print (JavaScript.Effect.vectorModuleOf
      "Written by the translator from the vectors of its rules, so every change by hand is lost \
        when the translator runs." tests)
  | .error refusal => Lean.throwError refusal.render

/-- Gives the tag and the commit of Mathlib that a manifest of Lake pins, from the text of the
manifest, where the manifest names Mathlib. -/
def mathlibOf? (manifest : String) : Option (String × String) := do
  let packages ← (Lean.Json.parse manifest).toOption.bind fun json ↦
    (json.getObjValAs? (Array Lean.Json) "packages").toOption
  let mathlib ← packages.find? fun package ↦
    (package.getObjValAs? String "name").toOption == some "mathlib"
  return (← (mathlib.getObjValAs? String "inputRev").toOption,
    ← (mathlib.getObjValAs? String "rev").toOption)

/-- Gives the register of the assumptions of the target Effect, given the tag and the commit of
Mathlib, with the model of an effect that the theory gives a counterpart, as its declaration applied
to its parameters, its value, and its comment joined into one paragraph, and every function that
a library exports and whose constant the statement of no theorem that a library exports names. -/
def registerFileOf (mathlib : String × String) : Lean.MetaM String := do
  let environment ← Lean.getEnv
  let rules ← rulesOf
  let model ← match ← effectLabelOf? rules with
    | none => pure none
    | some name => do
      let some value := (environment.find? name).bind (·.value?) | pure none
      Lean.Meta.lambdaTelescope value fun binders body ↦ do
        let comment := (← Source.Lean.Source.textWithoutSourcesOf? name).getD ""
        return some (" ".intercalate (name.toString :: (← binders.toList.mapM binderNameOf)),
          toString (← Lean.Meta.ppExpr body),
          " ".intercalate ((comment.trimAscii.copy.splitOn "\n").map (·.trimAscii.copy)))
  -- Every constant that the statement of a theorem that a library exports names.
  let stated := (Source.Lean.Export.exportsOf environment).flatMap fun exported ↦
    match environment.find? exported.declaration with
    | some (.thmInfo theorem_) => theorem_.type.getUsedConstants.toList
    | _ => []
  return JavaScript.Effect.registerOf rules
    (fun primitive ↦
      (Translator.Source.Lean.Rule.vectorsOf environment primitive).map (·.declaration))
    model ((← exportedFunctionsOf).filter (!stated.contains ·)) Lean.versionString mathlib

end Translator.Driver
