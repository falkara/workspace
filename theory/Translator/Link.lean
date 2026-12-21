/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Compiled
public import Translator.Target.JavaScript.Effect.Declaration
public import Translator.Target.JavaScript.Runtime.Effect

import Translator.Core.Link
import Translator.Core.References
import Translator.Core.Rename
import Translator.Path
import Translator.Target.JavaScript.Effect.Module
import Translator.Target.JavaScript.Effect.Test
import Translator.Target.JavaScript.Effect.Vector
import Translator.Target.JavaScript.Erasure
import Translator.Target.JavaScript.Imports
import Translator.Target.JavaScript.Plain.Module
import Translator.Target.JavaScript.Print
import Translator.Target.JavaScript.Runtime.Plain
import Translator.Write

/-!
# Link

The module defines the link of a library: the files of the package that a compiled theory and the
choice of a design give, the modules, the entry point, and the tests, and the counterpart of every
declaration that the library exports.

## Implementation Notes

Every function here is pure and reads the compiled theory alone, never the theory or an environment
of Lean, so a program links a library in the time that its own declarations take, wherever it runs.

A package takes its entry point from the translator only where it holds no module of its own: where
every file of TypeScript in the directory of its source is the entry point, a test, or a module that
the translator writes, and the entry point is missing or opens with the header of the translator.
-/

public section

namespace Translator

open Translator.Target

/-- A declaration that a design chooses, with the module of the package that the design places it
in, under the namespace of the theory of the package. -/
structure Choice where
  /-- The declaration. -/
  declaration : Lean.Name
  /-- The module that exports it. -/
  module : Lean.Name

/-- A library to link: the namespace of its theory, the compiled theory, and the choice of its
design. -/
structure Linking where
  /-- The namespace of the theory of the package. -/
  theory : Lean.Name
  /-- The compiled theory. -/
  compiled : Compiled
  /-- The declarations that the design chooses, in the order of the design. -/
  choices : List Choice
  /-- The namespace that the package leaves out of the names of its declarations. -/
  packageNamespace : Lean.Name := theory
  /-- The compiled declarations by their names. -/
  held : Std.HashMap Lean.Name CompiledDeclaration :=
    .ofList (compiled.declarations.map fun declared ↦ (declared.declaration, declared))
  /-- The modules that export the declarations, by the names of the declarations. -/
  homes : Std.HashMap Lean.Name Lean.Name :=
    .ofList (choices.map fun choice ↦ (choice.declaration, choice.module))

/-- A runtime that the link writes a file of a module in, with the lowering of a module in it, given
the context of the lowering, the documentation of the functions that Effect derives, the module of
the core, the functions that the modules of the package declare, and the bundled structures of the
package. -/
structure Writing where
  /-- The runtime. -/
  runtime : JavaScript.Runtime
  /-- The lowering of a module of the core in the runtime. -/
  lowerModule : JavaScript.Context → JavaScript.Effect.DerivedComments →
    Core.Module Core.TypeTerm Core.Argument → List (Lean.Name × String) → List Lean.Name →
    Except Refusal (List JavaScript.Statement)

/-- The writing of a module in the runtime of Effect. -/
def Writing.effect : Writing where
  runtime := .effect
  lowerModule context comments module functions bundles :=
    JavaScript.Effect.lowerModule context comments module functions bundles

/-- The writing of a module in the runtime of plain objects, which takes no documentation of the
functions that Effect derives. -/
def Writing.plain : Writing where
  runtime := .plain
  lowerModule context _ module functions bundles :=
    JavaScript.Plain.lowerModule context module functions bundles

namespace Linking

/-- Gives the compiled declarations that a module of the package exports, which are no theorems
where the flag says so, and the theorems otherwise, in the order of their lines, or in the order of
the design where another module of Lean declares them. -/
def declarationsOf (linking : Linking) (module : Lean.Name) (theorems : Bool := false) :
    List CompiledDeclaration :=
  let chosen := (linking.choices.filter (·.module == module)).filterMap
    (linking.held[·.declaration]?)
  let placed := chosen.zipIdx.map fun (declared, index) ↦
    (if declared.module == module then declared.line else index, declared)
  (placed.mergeSort fun first second ↦ first.1 ≤ second.1).map (·.2)
    |>.filter (·.isTheorem == theorems)

/-- Gives the naming of Effect of a declaration of the package. -/
def namingOf (linking : Linking) (declaration : Lean.Name) : JavaScript.Naming :=
  let held := linking.held[declaration]?
  { JavaScript.namingOf linking.packageNamespace
      (fun name ↦ (linking.homes[name]?).getD ((held.map (·.module)).getD .anonymous))
      (fun _ ↦ held.bind (·.effectName)) declaration with
    -- The constructor of a structure of data brands a value without a check, which its name says.
    unchecked := held.any (·.kind == "dataStructure") }

/-- Gives what Effect knows of the type parameters of a declaration. -/
def parametersOf (linking : Linking) (declaration : Lean.Name) :
    List JavaScript.DeclaredParameter :=
  ((linking.held[declaration]?).map (·.parameters)).getD []

/-- Gives the documentation of the functions that Effect derives from the declarations. -/
def comments (linking : Linking) : JavaScript.Effect.DerivedComments :=
  fun name role constructor ↦ do
    let some declared := linking.held[name]? | throw (.unknownChoice name)
    let typeName := declared.exportedName.getD name.getString!
    let some comment := role.commentOf? typeName constructor (declared.derived.lookup role)
      | throw (.noDerivedComment name role)
    return .ofText comment declared.addresses

/-- Gives the names of the declarations that the library exports. -/
def chosen (linking : Linking) : Lean.NameSet :=
  linking.choices.foldl (·.insert ·.declaration) {}

/-- Gives the refusals of the choice in modules of the package: a declaration that the compiled
theory does not hold or that has no counterpart, and every need of a declaration that the library
leaves out, those of the tests of the modules among them where the caller writes the tests. -/
def refusalsOf (linking : Linking) (modules : List Lean.Name) (tests : Bool := false) :
    List Refusal :=
  let chosen := linking.chosen
  -- Several declarations lack a counterpart for one reason, such as a field of a structure that all
  -- of them take, and the reason is given once.
  let isRepeated : Refusal → Refusal → Bool := fun
    | .uncompiled first, .uncompiled second => first == second
    | _, _ => false
  List.eraseDupsBy isRepeated <|
  (linking.choices.filter (modules.contains ·.module)).flatMap fun { declaration := name, .. } ↦
    match linking.held[name]? with
    | none => [.unknownChoice name]
    | some { refusal := some reason, .. } => [.uncompiled reason]
    | some declared =>
      let core : Core.Module Core.TypeTerm Core.Argument :=
        { module := declared.module, declarations := declared.core,
          functorClass := linking.compiled.functorClass }
      let missing := ((core.linked chosen).missing chosen linking.compiled.functorClass).map (·.2)
      let tested := if tests then (declared.specification.toList.flatMap (·.references) ++
          declared.vectors.flatMap (·.term.references)).filter (!chosen.contains ·)
        else []
      (missing ++ tested).eraseDups.map (.unchosenNeed name) ++
        if tests then declared.testRefusal.toList.map .uncompiled else []

/-- Gives the core of a module of the package, by the names that Effect gives. -/
def coreOf (linking : Linking) (module : Lean.Name) : Core.Module Core.TypeTerm Core.Argument :=
  let core : Core.Module Core.TypeTerm Core.Argument := {
    module := module
    declarations := (linking.declarationsOf module).flatMap (·.core)
    functorClass := linking.compiled.functorClass }
  (core.linked linking.chosen).rename (Lean.Export.renamedBy linking.compiled.names)

/-- Gives what the header of a file says that the file comes from: the module, where a file of Lean
holds it, and else the module of the design that places the declarations of the file there, such as
the module {lit}`Functor` of the design {lit}`Simulation`. -/
def originOf (linking : Linking) (module : Lean.Name) : String :=
  if linking.compiled.modules.contains module then s!"`{module}`"
  else s!"the module `{pathOf linking.theory module}` of the design \
    `{linking.theory.getString!}`"

/-- Gives the functions that a module of the core declares with a body, each by its module and the
name that it takes in a runtime. -/
def functionsOf (linking : Linking) (core : Core.Module Core.TypeTerm Core.Argument)
    (runtime : JavaScript.Runtime := .effect) : List (Lean.Name × String) :=
  core.declarations.filterMap fun
    | .function name _ _ _ monad _ (some _) => some (core.module, JavaScript.valueNameOf
        (JavaScript.functionNamingOf runtime monad (linking.namingOf name)))
    | _ => none

/-- Gives the text of the header of a file that the link writes for a module. -/
def headerOf (linking : Linking) (module : Lean.Name) : String :=
  s!"Written by the translator from {linking.originOf module}, so every change by hand is lost \
    when the translator runs."

/-- Gives the file of TypeScript that holds the declarations of a module of the core, as
{name}`coreOf` gives it, or its JavaScript, the file without its types, where it is to be erased,
given the functions that the modules of the package declare, by their modules and their names, and
the bundled structures of the package, or refuses with the reason of the first declaration that
the runtime cannot write. A runtime that gives no type to some type of the core, such as that of
plain objects, gives JavaScript alone. -/
def fileOf (linking : Linking) (core : Core.Module Core.TypeTerm Core.Argument)
    (functions : List (Lean.Name × String)) (bundles : List Lean.Name := [])
    (erased : Bool := false) (writing : Writing := .effect) :
    Except Refusal String := do
  let context : JavaScript.Context :=
    { theory := linking.theory, mainModule := core.module, namingOf := linking.namingOf,
      parametersOf := linking.parametersOf, channels := false, runtime := writing.runtime }
  let statements ← writing.lowerModule context linking.comments core functions bundles
  let erased := erased || !writing.runtime.typed
  let module : JavaScript.Module := {
    header := linking.headerOf core.module
    imports := JavaScript.importsOf (statements.flatMap JavaScript.Statement.symbols)
    statements }
  return (if erased then module.erase else module).print

/-- Gives the test of a theorem, given the functions that the modules of the package declare, or
none where the declaration has no specification. -/
def testOf? (linking : Linking) (declared : CompiledDeclaration)
    (functions : List (Lean.Name × String)) : Except Refusal (Option JavaScript.Statement) :=
  declared.specification.mapM fun specification ↦
    JavaScript.Effect.lowerSpecification linking.theory linking.namingOf linking.parametersOf
      -- The compiled theory holds no namespace of a package, so the link names the test.
      ({ specification with
        name := (declared.declaration.replacePrefix linking.packageNamespace .anonymous).toString
        }.rename (Lean.Export.renamedBy linking.compiled.names)) functions

/-- Gives the tests of the laws of the class of functors at the instances among declarations, and
none where the library leaves the class out. -/
def lawTestsOf (linking : Linking) (declared : List CompiledDeclaration) :
    List JavaScript.Statement :=
  match linking.compiled.functorClass.filter linking.chosen.contains with
  | some functorClass => (declared.flatMap (·.laws)).map fun law ↦
      JavaScript.Effect.lowerInstanceLaw linking.theory linking.namingOf functorClass
        (law.rename (Lean.Export.renamedBy linking.compiled.names))
  | none => []

/-- Gives the file of tests of a module that holds tests, which imports the modules that the tests
name in the order of the modules of the design, as no file needs to hold them, and then of the
modules of Lean. -/
def testFileOf (linking : Linking) (module : Lean.Name) (tests : List JavaScript.Statement) :
    String :=
  let ranked := linking.choices.map (·.module) ++ linking.compiled.modules
  JavaScript.Module.print (JavaScript.Effect.testModuleOf (linking.headerOf module)
    (pathOf linking.theory module)
    (fun path ↦ (ranked.findIdx? (pathOf linking.theory · == path)).getD ranked.length) tests)

end Linking

/-- Gives every file that a library takes in the directory of the source of its package, each by its
path and its text, in the order that the program writes them: the file of every module with a
declaration, the entry point, where the package keeps no module of its own among the paths that the
directory holds and the directory holds no entry point by hand, and the file of tests of every
module with a theorem with a test, an instance, whose laws its tests check, or a function with a
vector, given the modules of the package, the paths that the directory holds, and the text of the
entry point that it holds, where it holds one, or the JavaScript of the file of every module with a
declaration alone, where the files are to be erased. It refuses every choice without a counterpart
and every need that the library leaves out. -/
def Linking.filesOf (linking : Linking) (modules : List Lean.Name)
    (directory : System.FilePath) (held : List System.FilePath) (entrypoint : Option String)
    (erased : Bool := false) : Except (List Refusal) (List (System.FilePath × String)) := do
  let refusals := linking.refusalsOf modules (tests := !erased)
  unless refusals.isEmpty do throw refusals
  let theory := linking.theory
  let pathOf := fun (module : Lean.Name) ↦ directory / Translator.pathOf theory module
  let cores := (modules.filter fun module ↦ !(linking.declarationsOf module).isEmpty).map
    fun module ↦ (module, linking.coreOf module)
  -- A term at the monad of Effect calls a function of any module at the monad of Effect, where the
  -- module writes it there.
  let functions := cores.flatMap fun (_, core) ↦ linking.functionsOf core
  -- The body of a function builds a bundled structure of any module by its primitive constructor.
  let bundles := modules.flatMap fun module ↦
    ((linking.declarationsOf module).filter (·.kind == "bundled")).map (·.declaration)
  let moduleFiles ← cores.mapM fun (module, core) ↦ do
    let file ← (linking.fileOf core functions bundles erased).mapError ([·])
    return ((pathOf module).addExtension (if erased then "js" else "ts"), file)
  -- The package takes its entry point from the translator where it keeps no module of its own,
  -- every module of the theory as a namespace after the last word of its path.
  let entrypointPath := directory / "Entrypoint.ts"
  let written : List String := cores.map fun (module, _) ↦ Translator.pathOf theory module
  let ownModules := held.all fun file ↦
    file == entrypointPath || file.toString.endsWith ".test.ts" || file.extension != some "ts" ||
      written.any fun path ↦ (directory / path).addExtension "ts" == file
  let entrypointFile := if !cores.isEmpty && ownModules &&
      entrypoint.all (writerOf? · == some "the translator") then
      [(entrypointPath, JavaScript.Module.print {
        header := s!"Written by the translator from the modules of `{theory}`, so every change by \
          hand is lost when the translator runs."
        imports := []
        statements := (written.mergeSort fun first second ↦ decide (first ≤ second)).map
          fun path ↦
            .exportNamespace ((System.FilePath.mk path).fileName.getD path) s!"#src/{path}" })]
    else []
  -- The JavaScript of a package is the JavaScript of its modules and of its entry point, which
  -- holds no type, as the type check and the lint of the TypeScript, which precede the erasure,
  -- check the tests.
  if erased then
    return moduleFiles ++
      entrypointFile.map fun (path, file) ↦ (path.withExtension "js", file)
  -- A module takes a file of tests where it has a theorem with a test, an instance, whose laws its
  -- tests check, or a function with a vector.
  let testFiles ← modules.filterMapM fun module ↦ do
    let declared := linking.declarationsOf module
    let vectors ← ((declared.flatMap (·.vectors)).mapM fun vector ↦
      JavaScript.Effect.lowerFunctionVector theory linking.namingOf linking.parametersOf functions
        bundles (vector.rename (Lean.Export.renamedBy linking.compiled.names))).mapError ([·])
    let theorems ← ((linking.declarationsOf module (theorems := true)).filterMapM
      (linking.testOf? · functions)).mapError ([·])
    let tests := theorems ++ linking.lawTestsOf declared ++ vectors
    if tests.isEmpty then return none
    return some ((pathOf module).addExtension "test.ts", linking.testFileOf module tests)
  return moduleFiles ++ entrypointFile ++ testFiles

/-- The counterpart of an exported declaration in the package of a target: the names that the
package exports it and the functions derived from it by, and its signature there. -/
structure Counterpart where
  /-- The target whose package holds the counterpart. -/
  target : Lean.Export.Target
  /-- The names that the package exports the declaration and the functions derived from it by, in
  the order of the package. -/
  names : List String
  /-- The signature of the declaration in the package, on one line. -/
  signature : String

/-- A declaration that a module of the theory of a package exports, with the word of its kind, the
roles of the functions that the translator derives from it, and its counterpart in every target. -/
structure ExportedDeclaration where
  /-- The declaration. -/
  declaration : Lean.Name
  /-- The word of the kind of the declaration. -/
  kind : String
  /-- The roles of the functions that the translator derives from the declaration. -/
  roles : List Lean.Export.Derived
  /-- The counterpart of the declaration in every target, in the order of the targets. -/
  counterparts : List Counterpart

/-- Gives the name that a statement of TypeScript exports, where it exports one. -/
def exportedNameOf? : JavaScript.Statement → Option String
  | .constant _ true name .. | .typeAlias _ true name .. | .interface _ true name ..
  | .function _ true name .. | .exportAs _ name => some name
  | _ => none

/-- Gives the characters of a text without its comments, each from {lit}`/*` to {lit}`*/`, given
whether a comment is open. -/
def withoutComments : Bool → List Char → List Char
  | false, '/' :: '*' :: rest => withoutComments true rest
  | false, character :: rest => character :: withoutComments false rest
  | true, '*' :: '/' :: rest => withoutComments false rest
  | true, _ :: rest => withoutComments true rest
  | _, [] => []

/-- Gives a text without its comments and with every run of white space in it as one space, and
none at either end. -/
def oneLineOf (text : String) : String :=
  let characters := withoutComments false text.toList
  let (words, current) := characters.foldl (init := ([], [])) fun (words, current) character ↦
    if character.isWhitespace then
      (if current.isEmpty then words else String.ofList current.reverse :: words, [])
    else (words, character :: current)
  let words := if current.isEmpty then words else String.ofList current.reverse :: words
  " ".intercalate words.reverse

/-- Gives a declaration of the core without its body, which gives its signature alone. -/
def Core.Declaration.withoutBody {τ κ : Type} : Core.Declaration τ κ → Core.Declaration τ κ
  | .function name documentation typeParameters bundledParameters monad signature _ =>
    .function name documentation typeParameters bundledParameters monad signature none
  | .instance name typeParameters _ => .instance name typeParameters none
  | declaration => declaration

/-- Gives the declarations that a module of a library exports, each with its kind, its roles, and
its counterpart in Effect: the names of every statement that Effect exports for it, the name of
every reading of a function at a monad and of its instance among them, and as its signature, on one
line, the name of its first reading and the type of the function where it is a function, and else
the first statement that bears its own name, or else the first, without its documentation comment,
or refuses with the reason where a declaration has no counterpart. -/
def Linking.exportedOf (linking : Linking) (module : Lean.Name) :
    Except Refusal (List ExportedDeclaration) := do
  let core := linking.coreOf module
  let context : JavaScript.Context :=
    { theory := linking.theory, mainModule := module, namingOf := linking.namingOf,
      parametersOf := linking.parametersOf, channels := false, runtime := .effect }
  (linking.declarationsOf module).mapM fun declared ↦ do
    let naming := linking.namingOf declared.declaration
    let own := (core.declarations.filter (·.declaration == declared.declaration)).map
      (·.withoutBody)
    let statements ← own.flatMapM
      (JavaScript.Effect.lowerDeclaration context linking.comments core.functorClass)
    -- The module writes the instance of a functor apart from its declarations.
    let instances := own.filterMap fun
      | .instance .. => some (JavaScript.instanceNameOf
          (core.functorClass.map linking.namingOf) naming)
      | _ => none
    -- A function without its body takes the statement of its type, named as a type, so the names
    -- of a function are those of its readings at their monads, each a value.
    let readings := own.filterMap fun
      | .function _ _ _ _ monad .. =>
        some (JavaScript.valueNameOf (JavaScript.functionNamingOf .effect monad naming))
      | _ => none
    let exported := statements.filter (exportedNameOf? · |>.isSome)
    let ownNames := [JavaScript.typeNameOf naming, JavaScript.valueNameOf naming]
    let principal := (exported.find? fun statement ↦
      (exportedNameOf? statement).any ownNames.contains).orElse fun _ ↦ exported.head?
    let signature := match readings.head?, principal with
      | some reading, some (.typeAlias _ _ _ _ type) => s!"{reading}: {type.print}"
      | some reading, some (.interface _ _ _ _ _ members) =>
        s!"{reading}: {(JavaScript.TypeExpression.object members).print}"
      | _, some (.constant _ exported name type value) =>
        JavaScript.Statement.printBlock [.constant none exported name type value]
      | _, some (.typeAlias _ exported name typeParameters type) =>
        JavaScript.Statement.printBlock [.typeAlias none exported name typeParameters type]
      | _, some (.interface _ exported name typeParameters extended members) =>
        JavaScript.Statement.printBlock
          [.interface none exported name typeParameters extended members]
      | _, some statement => JavaScript.Statement.printBlock [statement]
      | _, none => ""
    let names := if readings.isEmpty then exported.filterMap exportedNameOf? else readings
    return {
      declaration := declared.declaration
      kind := declared.kind
      roles := declared.roles
      counterparts := [{
        target := .effect
        names := (names ++ instances).eraseDups
        signature := oneLineOf signature }] }

end Translator
