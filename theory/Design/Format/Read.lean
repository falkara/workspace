/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Design.Format.Refusal
public import Design.Format.Value

import Lean.Data.Json.Parser

meta import Mathlib.Init -- shake: keep

/-!
# Read

The module defines a design of the editor, the boxes of an application, each a primitive of the
theory with the texts and the values of its parameters, and the wires between their ports, and the
reading of a design from the JSON text of its file, {lit}`<Name>.design.json`, as the editor writes
it: an object of the boxes, each with its id, its primitive, its position, its parameters, the
values of its parameters where it has any, and the export of its value from a module where a
module exports it, and of the wires, each from an output port to an input port, each port by its
box and its name. The reading refuses a text that is no JSON or no design, and a design that the
editor never makes, one that breaks an invariant of a design: two boxes share an id, a wire joins
a box that the design lacks, or two wires enter one input port. A diagram of signals,
{lit}`<Name>.wiring.json`, and a library, {lit}`<Name>.library.json`, take the same form, and the
package of a library holds in every module a box for every declaration of the theory that the
module exports. The module defines as well the order of the boxes of a design where every box
follows the boxes wired into it.

## Implementation Notes

A box keeps no position, as Lean reads none, while the reading still requires one of numbers, so
that it reads the designs that the schema {lit}`Design` of the editor reads and no other.

The reading takes a role and a target of a declaration as any string, as the layer of the design
imports nothing of the translator, whose lists name the roles and the targets, while the schema
{lit}`Design` of the editor takes the lists from the translator.

The invariants of a design are data, stated once here: the reading holds the JSON of a file to
them by {lit}`Design.Invariant.holds`, and the program {lit}`elaborator` writes from them the checks
of the schema {lit}`Design` of the editor, each with the message of its refusal, so the editor and
Lean refuse the same files for the same reasons.

The order places the boxes round after round, every box whose wires leave placed boxes alone, in the
order of the file within a round, from the boxes placed before the first round, which a diagram of
signals places as the sources of its signals, so the order is one function of the file.
-/

public section

/-- A port of a box: the box by its id, and the port by the name that the primitive of the box
gives it. -/
structure Design.Port where
  /-- The id of the box that the port is on. -/
  box : String
  /-- The name of the port among the inputs or the outputs of the primitive of the box. -/
  port : String
  deriving Repr, BEq

/-- An operand of a property of a library: a value, the value that a module of the library exports,
or an operation of the palette applied to operands. -/
inductive Design.Operand where
  /-- A value, a rational number or a boolean. -/
  | value (value : Value)
  /-- The value that a module of the library exports, by the path of the module and the name that
  the module exports it by. -/
  | exported (module name : String)
  /-- An operation of the palette, by its primitive, such as {lit}`Operation.divide`, applied to an
  operand at every port of the operation, in the order of its ports. -/
  | operation (primitive : String) (arguments : List Design.Operand)
  deriving Repr, BEq

/-- A property of the value of a box of a library: a statement, and the boolean operand that the
statement holds of, which the kernel of Lean computes to be true and a test of the library
checks. -/
structure Design.Property where
  /-- What the property states of the value, a sentence after the name of the value, such as
  {lit}`is positive`. -/
  statement : String
  /-- The operand that the property holds of, which is true. -/
  holds : Design.Operand
  deriving Repr, BEq

/-- The export of the value of a box from a module of a library, which a box of a library may
name. -/
structure Design.Export where
  /-- The path of the module that exports the value, from the source of the library without its
  extension, such as {lit}`Length` or {lit}`Colorimetry/Chromaticity`. -/
  module : String
  /-- The name that the module exports the value by. -/
  name : String
  /-- The comment of the export, a paragraph of what the value is. -/
  documentation : String
  /-- The addresses that the comment cites, in order. -/
  see : List String := []
  /-- The properties of the value, in order. -/
  properties : List Design.Property := []
  deriving Repr, BEq

/-- A box: a primitive of the theory placed in a design. -/
structure Design.Box where
  /-- The name that the box goes by in the design, which no other box of the design shares. -/
  id : String
  /-- The name of the primitive that the box is, as the palette lists it. -/
  primitive : String
  /-- The text of every parameter of the box, by the name of the parameter. -/
  parameters : List (String × String)
  /-- The value of every parameter of the box that takes a value in place of a text, by the name
  of the parameter. -/
  values : List (String × Value) := []
  /-- The export of the value of the box from a module, none for a box that no module exports. -/
  exported : Option Design.Export := none
  deriving Repr, BEq

/-- A wire, from an output port of a box to an input port of another. -/
structure Design.Wire where
  /-- The output port that the wire leaves. -/
  «from» : Design.Port
  /-- The input port that the wire enters. -/
  to : Design.Port
  deriving Repr, BEq

/-- A clause of a binder or a field of an exported declaration: the name that it takes in the
package of every target and its documentation comment there, as the command {lit}`export_api`
states them. -/
structure Design.Clause where
  /-- The binder or the field as the theory names it, such as {lit}`V`. -/
  binder : String
  /-- The name that the binder or the field takes in the package, such as {lit}`State`, none where
  it keeps the name that the theory gives it. -/
  name : Option String := none
  /-- The documentation comment of the field in the package, none where the field takes none. -/
  documentation : Option String := none
  deriving Repr, BEq

/-- A clause of an exported declaration that holds for one target alone. -/
structure Design.TargetClause where
  /-- The target that the clause holds for, one of the words of the targets of the translator. -/
  target : String
  /-- The name that the declaration takes in the package of the target in place of the name that it
  takes in every other, none where the clause gives none. -/
  name : Option String := none
  /-- The roles of the functions that the target leaves out. -/
  omitted : List String := []
  deriving Repr, BEq

/-- A declaration of the theory that a module of a library exports, placed in the module as a box,
which the translator writes in every target, as the command {lit}`export_api` states it. -/
structure Design.Declaration where
  /-- The name of the declaration in Lean, such as {lit}`CategoryTheory.Endofunctor.Coalgebra`. -/
  declaration : String
  /-- The name that the declaration takes in the package in place of its own, none where it keeps
  its own. -/
  name : Option String := none
  /-- The documentation comment that the declaration takes in the package, none while the person
  has written none. -/
  documentation : Option String := none
  /-- The clauses of the binders and the fields of the declaration, in order. -/
  clauses : List Design.Clause := []
  /-- The documentation comment of every function that the translator derives from the
  declaration, by the word of the role of the function, in the order of the roles. -/
  derived : List (String × String) := []
  /-- The clauses of the declaration that hold for one target alone, one for a target at most. -/
  targets : List Design.TargetClause := []
  deriving Repr, BEq

/-- A module of the package of a library: its path from the source of the library, the module that
declares what the translator writes it from, where it writes it, and the declarations of the theory
that it exports, each a box. -/
structure Design.Module where
  /-- The path of the module from the source of the library without its extension, such as
  {lit}`Colorimetry/Chromaticity`. -/
  path : String
  /-- The module that declares what the translator writes the module from: a module of the theory,
  of Mathlib for a declaration that the library publishes as Mathlib states it, such as
  {lit}`Mathlib.CategoryTheory.Endofunctor.Algebra`, none for a module that the boxes of the library
  or a person write. -/
  theory : Option String := none
  /-- The declarations of the theory that the module exports, each a box, in order, none for a
  module that the boxes of the library or a person write, and empty for one that
  exports nothing yet, which the program {lit}`elaborator` writes as an empty module. -/
  declarations : Option (List Design.Declaration) := none
  deriving Repr, BEq

/-- A destination of the package of a design: where the package goes, and the target that it is
written in there, two choices apart from each other. -/
inductive Design.Destination where
  /-- A registry that the package is published to, one of {lit}`Design.registryKinds`, in one of
  {lit}`Design.registryTargets`. -/
  | registry (name target : String)
  /-- Files that nothing publishes, in one of {lit}`Design.packageTargets`. -/
  | files (target : String)
  deriving Repr, BEq

/-- Gives the target that the package is written in at a destination. -/
def Design.Destination.target : Design.Destination → String
  | .registry _ target | .files target => target

/-- Gives the name of the place of a destination, its registry or {lit}`files`. -/
def Design.Destination.place : Design.Destination → String
  | .registry name _ => name
  | .files _ => "files"

/-- The package of npm that a design ships as, with what a library publishes beside its modules,
each none or empty while the design states none. -/
structure Design.Package where
  /-- The name of the package on npm, with its scope where it has one. -/
  name : String
  /-- How the package ships, one of {lit}`Design.packageKinds`. -/
  kind : String
  /-- The version of the package, which Changesets moves. -/
  version : Option String := none
  /-- What the package is, in a sentence. -/
  description : Option String := none
  /-- The words that npm finds the package by. -/
  keywords : List String := []
  /-- The license of the package, as an identifier of SPDX. -/
  license : Option String := none
  /-- The author of the package. -/
  author : Option String := none
  /-- The repository of GitHub that holds the package, its owner and its name, such as
  {lit}`falkara/workspace`. -/
  repository : Option String := none
  /-- The directory of the package in the repository. -/
  directory : Option String := none
  /-- The modules of the package, which it exports by their paths, in order. -/
  modules : List Design.Module := []
  /-- The range of every package that the package takes from its consumer, by its name. -/
  peerDependencies : List (String × String) := []
  /-- The packages that the package checks and tests itself with beside those of every library, by
  their names, at the versions of the repository. -/
  developmentDependencies : List String := []
  /-- Whether the package gives its manifest of npm as the subpath {lit}`./package.json`, which a
  package reads the version of this one from. -/
  manifestExported : Bool := false
  /-- Whether the package holds examples in its directory {lit}`examples`, which its tests check
  and which import its public paths, resolved to its source. -/
  examplesIncluded : Bool := false
  /-- The text of the readme of the package, in Markdown. -/
  readme : Option String := none
  /-- The text of the license of the package. -/
  licenseText : Option String := none
  /-- The changes of every version of the package, in Markdown, the newest first, as Changesets
  writes them below the title of the changelog. -/
  changelog : Option String := none
  /-- The destinations of the package, in order, no two of them one place, none for a package that
  goes nowhere. -/
  destinations : List Design.Destination := []
  deriving Repr, BEq

/-- The diagram of a design: the boxes of an application and the wires between them, by the name
of the design, which the name of its file gives. -/
structure Design.Diagram where
  /-- The name of the design. -/
  name : String
  /-- The boxes, in the order that the design places them. -/
  boxes : List Design.Box
  /-- The wires, in the order that the design draws them. -/
  wires : List Design.Wire
  /-- The package that the design ships as, none while the person chose none. -/
  package : Option Design.Package := none
  deriving Repr, BEq

/-- Gives the port that an object of JSON holds, or refuses with the reason where it holds none. -/
def Design.portOf (json : Lean.Json) : Except String Design.Port := do
  let .ok (.str box) := json.getObjVal? "box" | throw "a port takes the id of its box as a string"
  let .ok (.str port) := json.getObjVal? "port" | throw "a port takes its name as a string"
  return { box, port }

/-- The depth that an operand of a property nests to at most, which the reading of an operand takes
as its fuel. -/
def Design.operandDepth : Nat := 64

/-- Gives the operand that an object of JSON holds, which names its case by {lit}`_tag`, given the
depth that it nests to at most, or refuses with the reason where it holds none. -/
def Design.operandOf : Nat → Lean.Json → Except String Design.Operand
  | 0, _ => throw "an operand nests too deeply"
  | fuel + 1, json => match json.getObjVal? "_tag" with
    | .ok (.str "Value") => do
      let .ok value := json.getObjVal? "value" | throw "an operand of a value takes its value"
      return .value (← (Value.ofJson Value.depth value).mapError
        ("the value of an operand is no value: " ++ ·))
    | .ok (.str "Export") => do
      let .ok (.str module) := json.getObjVal? "module"
        | throw "an operand of an export takes its module as a string"
      let .ok (.str name) := json.getObjVal? "name"
        | throw "an operand of an export takes its name as a string"
      return .exported module name
    | .ok (.str "Operation") => do
      let .ok (.str primitive) := json.getObjVal? "operation"
        | throw "an operand of an operation takes its primitive as a string"
      let .ok (.arr arguments) := json.getObjVal? "arguments"
        | throw "an operand of an operation takes its arguments as an array"
      return .operation primitive (← arguments.toList.mapM (Design.operandOf fuel))
    | _ => throw "an operand names its case, `Value`, `Export`, or `Operation`, by `_tag`"

/-- Gives the property that an object of JSON holds for a box of an id, or refuses with the reason
where it holds none. -/
def Design.propertyOf (id : String) (json : Lean.Json) : Except String Design.Property := do
  let .ok (.str statement) := json.getObjVal? "statement"
    | throw s!"a property of the box `{id}` takes its statement as a string"
  let .ok holds := json.getObjVal? "holds"
    | throw s!"a property of the box `{id}` takes the operand that it holds of"
  let holds ← (Design.operandOf Design.operandDepth holds).mapError
    (s!"a property of the box `{id}` holds of no operand: " ++ ·)
  return { statement, holds }

/-- Gives the export that an object of JSON holds for a box of an id, or refuses with the reason
where it holds none. -/
def Design.exportOf (id : String) (json : Lean.Json) : Except String Design.Export := do
  let .ok (.str module) := json.getObjVal? "module"
    | throw s!"the export of the box `{id}` takes its module as a string"
  let .ok (.str name) := json.getObjVal? "name"
    | throw s!"the export of the box `{id}` takes its name as a string"
  let .ok (.str documentation) := json.getObjVal? "documentation"
    | throw s!"the export of the box `{id}` takes its documentation as a string"
  -- The addresses are optional, as a comment that cites none writes none.
  let see ← match json.getObjVal? "see" with
    | .ok (.arr addresses) => addresses.toList.mapM fun
      | .str address => pure address
      | _ => throw s!"the export of the box `{id}` takes every address as a string"
    | .ok _ => throw s!"the export of the box `{id}` takes its addresses as an array"
    | .error _ => pure []
  -- The properties are optional, as a value that states none writes none.
  let properties ← match json.getObjVal? "properties" with
    | .ok (.arr properties) => properties.toList.mapM (Design.propertyOf id)
    | .ok _ => throw s!"the export of the box `{id}` takes its properties as an array"
    | .error _ => pure []
  return { module, name, documentation, see, properties }

/-- Gives the box that an object of JSON holds, or refuses with the reason where it holds none. -/
def Design.boxOf (json : Lean.Json) : Except String Design.Box := do
  let .ok (.str id) := json.getObjVal? "id" | throw "a box takes its id as a string"
  let .ok (.str primitive) := json.getObjVal? "primitive"
    | throw s!"the box `{id}` takes its primitive as a string"
  let .ok (.num _) := json.getObjVal? "position" >>= (·.getObjVal? "x")
    | throw s!"the box `{id}` takes a position of numbers"
  let .ok (.num _) := json.getObjVal? "position" >>= (·.getObjVal? "y")
    | throw s!"the box `{id}` takes a position of numbers"
  let .ok (.obj parameters) := json.getObjVal? "parameters"
    | throw s!"the box `{id}` takes its parameters as an object"
  -- The values are optional, as a design of the editor that takes none writes none.
  let values ← match json.getObjVal? "values" with
    | .ok (.obj values) => values.toList.mapM fun (name, value) ↦
      return (name, ← (Value.ofJson Value.depth value).mapError
        (s!"the value of `{name}` of the box `{id}` is no value: " ++ ·))
    | .ok _ => throw s!"the box `{id}` takes its values as an object"
    | .error _ => pure []
  -- The export is optional, as a box that no module exports writes none.
  let exported ← match json.getObjVal? "export" with
    | .ok exported => some <$> Design.exportOf id exported
    | .error _ => pure none
  return { id, primitive, values, exported, parameters := ← parameters.toList.mapM fun
    | (name, .str text) => pure (name, text)
    | (name, _) => throw s!"the parameter `{name}` of the box `{id}` takes its text as a string" }

/-- Gives the wire that an object of JSON holds, or refuses with the reason where it holds none. -/
def Design.wireOf (json : Lean.Json) : Except String Design.Wire := do
  let .ok source := json.getObjVal? "from" | throw "a wire takes the port that it leaves"
  let .ok target := json.getObjVal? "to" | throw "a wire takes the port that it enters"
  return { «from» := ← Design.portOf source, to := ← Design.portOf target }

/-- The ways that the package of a design ships, one of which its kind names: as a library that
other packages import, or as an application that npm installs as a command. A package that no
registry takes is never published. -/
def Design.packageKinds : List String :=
  ["library", "application"]

/-- The registries that the package of a design is published to: npm and JSR. -/
def Design.registryKinds : List String :=
  ["npm", "jsr"]

/-- The targets of a package that a registry takes, each a package that a program in JavaScript
imports: TypeScript, which the translator writes by the target Effect, and WebAssembly, which
Emscripten builds from the C that the compiler of Lean writes. -/
def Design.registryTargets : List String :=
  ["typescript", "webassembly"]

/-- The targets that the package of a design is written in, all of which files take: those that a
registry takes, and C, which the compiler of Lean writes and no program in JavaScript imports. -/
def Design.packageTargets : List String :=
  Design.registryTargets ++ ["c"]

/-- Gives the destination of a package that an object of JSON holds, which names its case by
{lit}`_tag`, a registry or files placed on the canvas with a target that it takes, or refuses with
the reason where it holds none. The destination keeps no position, as Lean reads none, while the
reading still requires one of numbers, as for a box. -/
def Design.destinationOf (json : Lean.Json) : Except String Design.Destination := do
  let targetOf := fun (place : String) (targets : List String) ↦ do
    let .ok (.str target) := json.getObjVal? "target"
      | throw s!"the destination `{place}` takes its target as a string"
    unless targets.contains target do
      throw s!"the destination `{place}` takes no package of the target `{target}`"
    return target
  let destination ← match json.getObjVal? "_tag" with
    | .ok (.str "Registry") => do
      let .ok (.str registry) := json.getObjVal? "registry"
        | throw "a registry of the package takes its registry as a string"
      unless Design.registryKinds.contains registry do
        throw s!"the package of the design is published to no registry `{registry}`"
      pure (.registry registry (← targetOf registry Design.registryTargets))
    | .ok (.str "Files") => do pure (.files (← targetOf "files" Design.packageTargets))
    | _ => throw "a destination of the package names its case, `Registry` or `Files`, by `_tag`"
  let .ok (.num _) := json.getObjVal? "position" >>= (·.getObjVal? "x")
    | throw s!"the destination `{destination.place}` takes a position of numbers"
  let .ok (.num _) := json.getObjVal? "position" >>= (·.getObjVal? "y")
    | throw s!"the destination `{destination.place}` takes a position of numbers"
  return destination

/-- Gives the string at a field of an object of JSON, none where the object holds no value there,
or refuses with the reason, given what holds the object, where the value is of another shape. -/
def Design.optionalStringOf (owner : String) (json : Lean.Json) (field : String) :
    Except String (Option String) :=
  match json.getObjVal? field with
  | .ok (.str text) => pure (some text)
  | .ok _ => throw s!"{owner} takes its `{field}` as a string"
  | .error _ => pure none

/-- Gives the elements of the array at a field of an object of JSON, none where the object holds no
value there, or refuses with the reason, given what holds the object, where the value is of another
shape. -/
def Design.optionalArrayOf (owner : String) (json : Lean.Json) (field : String) :
    Except String (List Lean.Json) :=
  match json.getObjVal? field with
  | .ok (.arr elements) => pure elements.toList
  | .ok _ => throw s!"{owner} takes its `{field}` as an array"
  | .error _ => pure []

/-- Gives the word of a role of a function that the translator derives from a declaration, which
a string of JSON holds, given what holds the string, or refuses with the reason where it holds
none. -/
def Design.roleOf (owner : String) : Lean.Json → Except String String
  | .str role => pure role
  | _ => throw s!"{owner} takes every role as a string"

/-- Gives the declaration of a module of a package that an object of JSON holds, or refuses with
the reason where it holds none. The declaration keeps no position, as Lean reads none, while the
reading still requires one of numbers where it holds one, as for the package. -/
def Design.declarationOf (json : Lean.Json) : Except String Design.Declaration := do
  let .ok (.str declaration) := json.getObjVal? "declaration"
    | throw "a declaration of the package takes its name as a string"
  let owner := s!"the declaration `{declaration}`"
  -- The position is optional, as a box that the canvas has not placed yet keeps none.
  match json.getObjVal? "position" with
    | .ok position =>
      let .ok (.num _) := position.getObjVal? "x" | throw s!"{owner} takes a position of numbers"
      let .ok (.num _) := position.getObjVal? "y" | throw s!"{owner} takes a position of numbers"
    | .error _ => pure ()
  -- Every other field is optional, as a box just placed holds none and the command `export_api`
  -- may leave out every one but the documentation.
  let clauses ← (← Design.optionalArrayOf owner json "clauses").mapM fun clause ↦ do
    let .ok (.str binder) := clause.getObjVal? "binder"
      | throw s!"a clause of the declaration `{declaration}` takes its binder as a string"
    let owner := s!"the clause `{binder}` of the declaration `{declaration}`"
    return {
      binder
      name := ← Design.optionalStringOf owner clause "name"
      documentation := ← Design.optionalStringOf owner clause "documentation" }
  let derived ← (← Design.optionalArrayOf owner json "derived").mapM fun function ↦ do
    let .ok role := function.getObjVal? "role"
      | throw s!"a function derived from the declaration `{declaration}` takes its role"
    let role ← Design.roleOf owner role
    let .ok (.str documentation) := function.getObjVal? "documentation"
      | throw s!"the function `{role}` of the declaration `{declaration}` takes its documentation \
          as a string"
    return (role, documentation)
  let targets ← (← Design.optionalArrayOf owner json "targets").mapM fun clause ↦ do
    let .ok (.str target) := clause.getObjVal? "target"
      | throw s!"a clause of a target of the declaration `{declaration}` takes its target as a \
          string"
    let owner := s!"the clause of the target `{target}` of the declaration `{declaration}`"
    return {
      target
      name := ← Design.optionalStringOf owner clause "name"
      omitted := ← (← Design.optionalArrayOf owner clause "omitted").mapM (Design.roleOf owner) }
  unless (targets.map (·.target)).eraseDups.length == targets.length do
    throw s!"{owner} takes two clauses for one target"
  return {
    declaration, clauses, derived, targets
    name := ← Design.optionalStringOf owner json "name"
    documentation := ← Design.optionalStringOf owner json "documentation" }

/-- Gives the package of a design that an object of JSON holds, a name and one of the kinds of a
package, with the fields that a library publishes where it holds them, or refuses with the reason
where it holds none or a field of another shape. -/
def Design.packageOf (json : Lean.Json) : Except String Design.Package := do
  let .ok (.str name) := json.getObjVal? "name" | throw "the package of the design takes its name"
  let .ok (.str kind) := json.getObjVal? "kind" | throw "the package of the design takes its kind"
  unless Design.packageKinds.contains kind do
    throw s!"the package of the design ships as no kind `{kind}`"
  -- Every other field is optional, as a design that publishes no library writes none.
  let stringOf := fun (field : String) ↦ match json.getObjVal? field with
    | .ok (.str text) => pure (some text)
    | .ok _ => throw s!"the package of the design takes its `{field}` as a string"
    | .error _ => pure none
  let arrayOf := fun (field : String) ↦ match json.getObjVal? field with
    | .ok (.arr elements) => pure elements.toList
    | .ok _ => throw s!"the package of the design takes its `{field}` as an array"
    | .error _ => pure []
  let booleanOf := fun (field : String) ↦ match json.getObjVal? field with
    | .ok (.bool value) => pure value
    | .ok _ => throw s!"the package of the design takes its `{field}` as a boolean"
    | .error _ => pure false
  let keywords ← (← arrayOf "keywords").mapM fun
    | .str keyword => pure keyword
    | _ => throw "the package of the design takes every keyword as a string"
  let developmentDependencies ← (← arrayOf "developmentDependencies").mapM fun
    | .str dependency => pure dependency
    | _ => throw "the package of the design takes every development dependency as a string"
  let modules ← (← arrayOf "modules").mapM fun module ↦ do
    let .ok (.str path) := module.getObjVal? "path"
      | throw "a module of the package takes its path as a string"
    let theory ← match module.getObjVal? "theory" with
      | .ok (.str theory) => pure (some theory)
      | .ok _ => throw s!"the module `{path}` of the package takes its theory as a string"
      | .error _ => pure none
    -- The declarations are none where the module states none, as an empty list states a module
    -- that exports nothing yet.
    let declarations ← match module.getObjVal? "declarations" with
      | .error _ => pure none
      | .ok _ => some <$> ((← Design.optionalArrayOf s!"the module `{path}` of the package"
          module "declarations").mapM Design.declarationOf)
    -- The position is optional, as a group that the person has not placed keeps none, and Lean
    -- keeps none of it, while the reading still requires one of numbers where it holds one.
    match module.getObjVal? "position" with
      | .ok position =>
        let .ok (.num _) := position.getObjVal? "x"
          | throw s!"the module `{path}` of the package takes a position of numbers"
        let .ok (.num _) := position.getObjVal? "y"
          | throw s!"the module `{path}` of the package takes a position of numbers"
      | .error _ => pure ()
    -- The size is optional as the position is, and kept by the editor alone.
    match module.getObjVal? "size" with
      | .ok size =>
        let .ok (.num _) := size.getObjVal? "width"
          | throw s!"the module `{path}` of the package takes a size of numbers"
        let .ok (.num _) := size.getObjVal? "height"
          | throw s!"the module `{path}` of the package takes a size of numbers"
      | .error _ => pure ()
    return { path, theory, declarations }
  let declared := modules.flatMap fun module ↦
    (module.declarations.getD []).map (·.declaration)
  unless declared.eraseDups.length == declared.length do
    throw "the package of the design holds one declaration twice"
  -- The position is optional, as a package that the canvas has not placed yet keeps none.
  match json.getObjVal? "position" with
    | .ok position =>
      let .ok (.num _) := position.getObjVal? "x"
        | throw "the package of the design takes a position of numbers"
      let .ok (.num _) := position.getObjVal? "y"
        | throw "the package of the design takes a position of numbers"
    | .error _ => pure ()
  -- The size is optional as the position is, and kept by the editor alone.
  match json.getObjVal? "size" with
    | .ok size =>
      let .ok (.num _) := size.getObjVal? "width"
        | throw "the package of the design takes a size of numbers"
      let .ok (.num _) := size.getObjVal? "height"
        | throw "the package of the design takes a size of numbers"
    | .error _ => pure ()
  -- A file written before the destinations is refused, as its package would go nowhere in silence.
  if (json.getObjVal? "registries").toOption.isSome then
    throw "the package of the design names its `registries`, while it goes to `destinations`"
  let destinations ← (← arrayOf "destinations").mapM Design.destinationOf
  unless (destinations.map (·.place)).eraseDups.length == destinations.length do
    throw "the package of the design goes twice to one destination"
  let peerDependencies ← match json.getObjVal? "peerDependencies" with
    | .ok (.obj ranges) => ranges.toList.mapM fun
      | (dependency, .str range) => pure (dependency, range)
      | (dependency, _) => throw s!"the package of the design takes the range of `{dependency}` \
          as a string"
    | .ok _ => throw "the package of the design takes its peer dependencies as an object"
    | .error _ => pure []
  return {
    name, kind, keywords, modules, peerDependencies, developmentDependencies, destinations
    manifestExported := ← booleanOf "manifestExported"
    examplesIncluded := ← booleanOf "examplesIncluded"
    version := ← stringOf "version"
    description := ← stringOf "description"
    license := ← stringOf "license"
    author := ← stringOf "author"
    repository := ← stringOf "repository"
    directory := ← stringOf "directory"
    readme := ← stringOf "readme"
    licenseText := ← stringOf "licenseText"
    changelog := ← stringOf "changelog" }

/-- Gives the design of a name that the JSON text of its file holds, or refuses with the reason
where the text is no JSON or no design. -/
def Design.ofJson (name text : String) : Except String Design.Diagram := do
  let json ← (Lean.Json.parse text).mapError fun _ ↦ "the text is no JSON"
  let .ok (.arr boxes) := json.getObjVal? "boxes" | throw "the design takes its boxes as an array"
  let .ok (.arr wires) := json.getObjVal? "wires" | throw "the design takes its wires as an array"
  let boxes ← boxes.toList.mapM Design.boxOf
  let wires ← wires.toList.mapM Design.wireOf
  -- The package is optional, as a design whose person chose none writes none.
  let package ← match json.getObjVal? "package" with
    | .ok package => some <$> Design.packageOf package
    | .error _ => pure none
  return { name, boxes, wires, package }

/-- An invariant of a design that the form of its file states nothing of, by the message of the
refusal of a file that breaks it: the elements of the array at a field of the design are distinct
at the paths of a key, or the value at every path of every element of the array at a field is the
value at the path of a key of an element of the array at another field. A path names the fields
from an element down to a value. -/
inductive Design.Invariant where
  /-- No two elements of the array at a field agree at every path of a key. -/
  | distinct (field : String) (key : List (List String)) (message : String)
  /-- The value at every path of every element of the array at a field is the value at the path of
  a key of an element of the array at the target field. -/
  | joins (field : String) (paths : List (List String)) (target : String) (key : List String)
    (message : String)
  deriving Repr, BEq

/-- Gives the message of the refusal of a file that breaks an invariant. -/
def Design.Invariant.message : Design.Invariant → String
  | .distinct _ _ message | .joins _ _ _ _ message => message

/-- The invariants of a design, in the order that the reading holds a file to them: no two boxes
share an id, every wire joins boxes of the design, and no two wires enter one input port. -/
def Design.invariants : List Design.Invariant := [
  .distinct "boxes" [["id"]] "two boxes share an id, while a wire names its boxes by id",
  .joins "wires" [["from", "box"], ["to", "box"]] "boxes" ["id"]
    "a wire joins a box that the design lacks",
  .distinct "wires" [["to", "box"], ["to", "port"]]
    "two wires enter one input port, while an input takes one value"]

/-- Tells whether an object of JSON holds an invariant, its arrays read as empty where it holds
none, and a path of an element read as none where the element holds no value there. -/
def Design.Invariant.holds (json : Lean.Json) (invariant : Design.Invariant) : Bool :=
  let elementsOf := fun (field : String) ↦
    ((json.getObjVal? field >>= Lean.Json.getArr?).toOption.getD #[]).toList
  let valueAt := fun (element : Lean.Json) (path : List String) ↦
    path.foldlM (fun value field ↦ (value.getObjVal? field).toOption) element
  match invariant with
  | .distinct field key _ =>
    let keys := (elementsOf field).map fun element ↦ key.map (valueAt element)
    keys.eraseDups.length == keys.length
  | .joins field paths target key _ =>
    let targets := (elementsOf target).map (valueAt · key)
    (elementsOf field).all fun element ↦
      paths.all fun path ↦ targets.contains (valueAt element path)

/-- Gives the design of a name that the JSON text of its file holds, or refuses with the reason
where the text is no JSON or no design, or where it breaks an invariant of a design. -/
def Design.read (name text : String) : Except DesignRefusal Design.Diagram :=
  match Design.ofJson name text, Lean.Json.parse text with
  | .error reason, _ | .ok _, .error reason => throw (.designJson s!"{reason}.")
  | .ok design, .ok json => match Design.invariants.find? (!·.holds json) with
    | some invariant => throw (.designJson s!"{invariant.message}.")
    | none => pure design

/-- Gives the boxes of a design in an order where every box follows the boxes wired into it, after
the boxes placed before it, and the boxes that lie on a cycle of wires or follow one, which no such
order places. -/
def Design.Diagram.orderOf (design : Design.Diagram) (placed : List Design.Box := []) :
    List Design.Box × List Design.Box :=
  loop design.boxes.length placed (design.boxes.filter (!placed.contains ·))
where
  /-- Places every box whose wires leave placed boxes alone, round after round, a round for a step
  of the fuel, which the number of the boxes gives, as every round places a box. -/
  loop : Nat → List Design.Box → List Design.Box → List Design.Box × List Design.Box
    | 0, placed, remaining => (placed, remaining)
    | fuel + 1, placed, remaining =>
      let ready := remaining.filter fun box ↦ design.wires.all fun wire ↦
        wire.to.box != box.id || placed.any (·.id == wire.from.box)
      if ready.isEmpty then (placed, remaining)
      else loop fuel (placed ++ ready) (remaining.filter (!ready.contains ·))
