/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Lean.CoreM

import Lean.Compiler.LCNF.Passes
import all Lean.Compiler.LCNF.EmitC
import Lean.Compiler.LCNF.EmitUtil
import Lean.Compiler.LCNF.SplitSCC
import Lean.Compiler.ModPkgExt
import Lean.Compiler.NameMangling

/-!
# Compile

The module defines the C of definitions of Lean and of everything that they call, one file that
holds no function that they do not reach, as the compiler of Lean writes it.

## Implementation Notes

Lake keeps the C of a module as one file, which holds every function of the module and starts every
module that it imports, so a library that names one function of Mathlib would start all of Mathlib.
Lean keeps beside it, for every function, the code that its compiler gives before the last phase.
The module takes the code of the functions that the definitions reach and runs that last phase of
the compiler of Lean over it, so every function is the one that Lake compiles.

The functions of the toolchain, which the packages of Lake do not hold, stay in the library of Lean,
which whoever links the file links as well. A value of the toolchain that no function computes upon
its first use is set as its module starts, so the file starts every module that holds one it names.

The writer of C of Lean gives a file with the start of every imported module alone, so the module
imports its parts, which Lean keeps private, and writes a start of its own.
-/

public section

namespace Design.Native

open Lean Compiler LCNF ImpureType

/-- What the compiler of Lean gives of definitions. -/
structure Compiled where
  /-- The file of C. -/
  source : String
  /-- The types of C of the result and of the parameters of every definition. -/
  signatures : List (Name × String × List String)
  /-- The packages of Lake whose functions the file holds. -/
  packages : List String

/-- The declarations that definitions reach. -/
private structure Reached where
  /-- Every declaration met so far. -/
  visited : NameSet := {}
  /-- The declarations of other modules that the file is to hold. -/
  imported : Array (Decl .pure) := #[]

/-- Tells whether the toolchain holds a declaration, which no package of Lake does. -/
private def isOfToolchain (environment : Environment) (name : Name) : Bool :=
  (environment.getModuleIdxFor? name).any fun index ↦
    (environment.getModulePackageByIdx? index).isNone

/-- Collects the declarations that declarations reach. -/
private partial def reach (names : Array Name) : StateRefT Reached CoreM Unit :=
  names.forM fun name ↦ do
    if (← get).visited.contains name then return
    modify fun reached ↦ { reached with visited := reached.visited.insert name }
    let environment ← getEnv
    -- The library of Lean holds the functions of the toolchain, and the last phase writes a
    -- constructor where it stands.
    if isOfToolchain environment name || environment.isConstructor name then return
    let some declaration ← getMonoDecl? name
      | throwError m!"Lean compiles no `{name}`, which the library reaches."
    -- A function that C gives is declared alone.
    let .code code := declaration.value | return
    if (environment.getModuleIdxFor? name).isSome then
      modify fun reached ↦ { reached with imported := reached.imported.push declaration }
    let collect : StateRefT (Array Name) CoreM Unit := code.forM fun
      | .let { value := .const called .., .. } _ => modify (·.push called)
      | _ => return
    reach (← collect.run #[]).2

/-- Runs passes of the compiler over declarations. -/
private def runPasses (first last : Purity) (passes : Array Pass) (declarations : Array (Decl first)) :
    CompilerM (Array (Decl last)) := do
  let mut state : (purity : Purity) × Array (Decl purity) := ⟨first, declarations⟩
  for pass in passes do
    let passed ← withPhase pass.phase do
      state.fst.withAssertPurity pass.phase.toPurity fun equal ↦ pass.run (equal ▸ state.snd)
    state := ⟨_, passed⟩
  return state.fst.withAssertPurity last fun equal ↦ equal ▸ state.snd

/-- Runs the last phase of the compiler over declarations of other modules, those that call each
other at once and every other after the declarations that it calls. -/
private def finish (declarations : Array (Decl .pure)) : CoreM Unit := do
  let manager ← getPassManager
  let known := manager.monoPassesNoLambda.findIdx? (·.name == `saveMono)
  let some saved := known | throwError "The compiler of Lean saves no code before its last phase."
  -- The passes that follow the code that Lean keeps, but the one that marks what other modules see.
  let rest := (manager.monoPassesNoLambda.extract (saved + 1)
    manager.monoPassesNoLambda.size).filter (·.name != `inferVisibility)
  CompilerM.run (phase := .mono) do
    for group in ← splitScc declarations do
      let group ← runPasses .pure .impure rest group
      withPhase .impure do discard <| runPasses .impure .impure manager.impurePasses group

/-- Writes the function that starts the runtime of Lean and the values that no function computes
upon their first use, given its name and the modules of the toolchain to start. -/
private def emitStart (name : String) (modules : List String) : EmitM Unit := do
  emitLns (["void lean_initialize_runtime_module(void);",
    "void lean_io_mark_end_initialization(void);"] ++
    modules.map (s!"lean_object* {·}(uint8_t builtin);") ++
    ["static lean_object* start_values(void) {", "lean_object * res;"])
  for module in modules do
    withErrRet (emit s!"{module}(1)")
    emitLn "lean_dec_ref(res);"
  for declaration in ← getLocalDecls do emitDeclInit declaration (isBuiltin := false)
  emitLns ["return lean_io_result_mk_ok(lean_box(0));", "}",
    s!"LEAN_EXPORT uint8_t {name}(void) \{",
    "static uint8_t started = 0;",
    "if (started) return 1;",
    "lean_initialize_runtime_module();",
    "lean_object* res = start_values();",
    "started = lean_io_result_is_ok(res);",
    "lean_dec_ref(res);",
    "lean_io_mark_end_initialization();",
    "return started;", "}"]

/-- Writes a file of C, given the lines of the comment that opens it and what starts it. -/
private def emitFile (header : List String) (start : String) (modules : List String) :
    EmitM Unit := do
  emitLns (header.map (s!"// {·}") ++ ["#include <lean/lean.h>",
    "#if defined(__clang__)",
    "#pragma clang diagnostic ignored \"-Wunused-parameter\"",
    "#pragma clang diagnostic ignored \"-Wunused-label\"",
    "#elif defined(__GNUC__)",
    "#pragma GCC diagnostic ignored \"-Wunused-parameter\"",
    "#pragma GCC diagnostic ignored \"-Wunused-label\"",
    "#pragma GCC diagnostic ignored \"-Wunused-but-set-variable\"",
    "#endif"])
  emitFnDecls
  emitFns
  emitStart start modules

/-- Compiles definitions of the current module with everything that they reach, given the lines of
the comment that opens the file and the name of the function that starts it. -/
def compile (header : List String) (start : String) (definitions : Array Name) :
    CoreM Compiled := do
  let (_, reached) ← (reach definitions).run {}
  finish reached.imported
  let environment ← getEnv
  let (localDecls, otherModuleDecls) ← collectUsedDecls definitions
  let order := getImpureDeclIndices environment (localDecls.map (·.name))
  let localDecls := localDecls.qsort fun first second ↦ order[first.name]! < order[second.name]!
  -- The modules of the toolchain that set a value of the library as they start.
  let modules := (otherModuleDecls.filter fun signature ↦ signature.params.isEmpty &&
      (getExternNameFor environment `c signature.name).isNone).toList.filterMap fun signature ↦ do
    let index ← environment.getModuleIdxFor? signature.name
    let module ← environment.header.moduleNames[index.toNat]?
    return mkModuleInitializationFunctionName (phases := .runtime) module none
  let ((), { buf, .. }) ← emitFile header start modules.eraseDups
    |>.run { localDecls, otherModuleDecls, modName := .anonymous }
    |>.run {}
    |>.run (phase := .impure)
  let signatures ← definitions.toList.mapM fun name ↦ do
    let some declaration ← getLocalImpureDecl? name | throwError m!"Lean compiles no `{name}`."
    return (name, declaration.type.toCType,
      (paramsWithoutVoid declaration.params).toList.map (·.type.toCType))
  let packages := reached.imported.toList.filterMap fun declaration ↦ do
    (← environment.getModuleIdxFor? declaration.name) |> environment.getModulePackageByIdx?
  return { source := buf, signatures, packages := (packages.map toString).eraseDups }

end Design.Native
