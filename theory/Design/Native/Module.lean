/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Design.Native.Compile
public import Design.Native.Interface
public import Translator.Target.JavaScript.Syntax

import Translator.Target.JavaScript.Imports
import Translator.Target.JavaScript.Name

/-!
# Module

The module defines the modules of TypeScript of a library that WebAssembly runs: for every module
of the design a schema of Effect for each type that it exports and a function that gives an effect
for each function, and the layouts, {lit}`src/Layouts.ts`, which name the functions of C that make
and read the values of every type.

## Implementation Notes

A structure is an object, a type of several constructors an object that names its constructor by
{lit}`_tag`, capitalized as Effect names the case of a union, a list an array, an optional value an
{lit}`Option`, and a pair a tuple. A natural number and an integer are a {lit}`bigint`, of any size
as in Lean, and a rational number is the {lit}`Rational` of Effect.

The runtime checks every argument by its schema before Lean takes it, as a type of TypeScript
allows values that Lean has none for, such as a negative natural number.
-/

public section

namespace Design.Native

open Translator.Target
open JavaScript (Expression Property Statement TypeExpression)

private instance : Inhabited Expression := ⟨.identifier "undefined"⟩

private instance : Inhabited TypeExpression := ⟨.keyword .unknown⟩

/-- Gives a member of the module {lit}`Schema` of Effect. -/
private def schemaMember (name : String) : Expression :=
  .symbol (.effect "Schema" name)

/-- Gives the documentation comment of a documentation. -/
private def commentOf (documentation : Translator.Core.Documentation) :
    Option JavaScript.Documentation :=
  some { text := documentation.text, addresses := documentation.addresses }

/-- Gives the name of the namespace that a module imports another by, the last segment of its
path. -/
private def qualifierOf (path : String) : String :=
  (path.splitOn "/").getLast?.getD path

/-- Gives the schema of a type, given the path of the module that names it. -/
partial def Interface.schemaOf (interface : Interface) (path : String) : Crossing → Expression
  | .natural => .symbol (.package "Runtime" "Runtime" "Natural")
  | .integer => schemaMember "BigInt"
  | .boolean => schemaMember "Boolean"
  | .string => .symbol (.package "Runtime" "Runtime" "Text")
  | .defined name =>
    let definition : Option Definition := interface.definition? name
    let arguments := (argumentsOf definition).map (interface.schemaOf path)
    match definition with
    | some { form := .rational, .. } => schemaMember "Rational"
    | some { form := .list, .. } => .call (schemaMember "Array") arguments
    | some { form := .option, .. } => .call (schemaMember "Option") arguments
    | some { form := .pair, .. } => .call (schemaMember "Tuple") [.array arguments]
    | some { module? := some module, .. } => if module == path then .identifier name else
      .symbol (.package (qualifierOf module) module name)
    | _ => .identifier name
where
  /-- Gives the types that a list, an optional value, or a pair holds. -/
  argumentsOf (definition : Option Definition) : List Crossing :=
    match definition with
    | none => []
    | some definition => (definition.constructors.flatMap (·.fields)).map (·.type) |>.filter
      (· != .defined definition.name)

/-- Gives the type of TypeScript of the values of a type, given the path of the module that names
it. -/
partial def Interface.typeExpressionOf (interface : Interface) (path : String) :
    Crossing → TypeExpression
  | .natural | .integer => .keyword .bigint
  | .boolean => .keyword .boolean
  | .string => .keyword .string
  | .defined name =>
    let definition : Option Definition := interface.definition? name
    let arguments := (Interface.schemaOf.argumentsOf definition).map
      (interface.typeExpressionOf path)
    match definition with
    | some { form := .rational, .. } => .reference (.symbol (.effect "Rational" "Rational")) []
    | some { form := .list, .. } => .reference (.identifier "ReadonlyArray") arguments
    | some { form := .option, .. } => .reference (.symbol (.effect "Option" "Option")) arguments
    | some { form := .pair, .. } => .tuple arguments
    | some { module? := some module, .. } =>
      if module == path then .reference (.identifier name) []
      else .reference (.symbol (.package (qualifierOf module) module name)) []
    | _ => .reference (.identifier name) []

/-- Gives the schema and the type of a type that a module exports. -/
private def statementsOfDefinition (interface : Interface) (path : String)
    (definition : Definition) : List Statement :=
  let fieldsOf := fun (constructor : Constructor) ↦ Expression.object
    (constructor.fields.map fun field ↦
      .mk (field.documentation.bind commentOf) field.name (interface.schemaOf path field.type))
  let schema := match definition.form with
    | .union => Expression.call (schemaMember "TaggedUnion") [.object
      (definition.constructors.map fun constructor ↦
        .mk (constructor.documentation.bind commentOf) constructor.name.capitalize
          (fieldsOf constructor))]
    | _ => .call (schemaMember "Struct") (definition.constructors.map fieldsOf)
  [.constant (commentOf definition.documentation) true definition.name none schema,
    .typeAlias (commentOf definition.documentation) true definition.name []
      (.query (.qualified definition.name "Type"))]

/-- Gives the function that calls a function of a library, the schemas and the types of its
arguments and its result bound to a constant of their own, as the schemas are built once. -/
private def statementsOfFunction (interface : Interface) (path : String) (function : Function) :
    List Statement :=
  let name := JavaScript.unreservedOf function.name
  let call := s!"call{function.name.capitalize}"
  let parameters := function.parameters.map fun (parameter, type) ↦
    (JavaScript.unreservedOf parameter, type)
  let nameOf := fun (type : Crossing) ↦ Expression.literal (.string type.name)
  let result := TypeExpression.reference (.symbol (.effect "Effect" "Effect")) [
    interface.typeExpressionOf path function.result,
    .reference (.symbol (.effect "Schema" "SchemaError")) [],
    .reference (.symbol (.package "Runtime" "Runtime" "Engine")) []]
  let callee := Expression.call (.identifier call)
    [.array (parameters.map (.identifier ·.1))]
  let written : Statement := if parameters.isEmpty then
      .constant (commentOf function.documentation) (name == function.name) name (some result) callee
    else .constant (commentOf function.documentation) (name == function.name) name none
      (.arrow [] (parameters.map fun (parameter, type) ↦ .mk (.identifier parameter)
        (some (interface.typeExpressionOf path type))) .inline (some result) (.expression callee))
  [.constant none false call none
    (.call (.symbol (.package "Runtime" "Runtime" "define")) [.object [
      .mk none "symbol" (.literal (.string s!"_{function.symbol}")),
      .mk none "parameters" (.array (function.parameters.map (nameOf ·.2))),
      .mk none "result" (nameOf function.result),
      .mk none "input" (.call (schemaMember "Tuple")
        [.array (function.parameters.map (interface.schemaOf path ·.2))]),
      .mk none "output" (interface.schemaOf path function.result)]]),
    written] ++
    if name == function.name then [] else [.exportAs name function.name]

/-- Gives the paths of the modules of an interface that export a type or a function, in the order
of the design. -/
def Interface.pathsIn (interface : Interface) (paths : List String) : List String :=
  paths.filter fun path ↦ interface.functions.any (·.module == path) ||
    interface.definitions.any (·.module? == some path)

/-- Gives the module of TypeScript of a module of the design, given the header of the file. -/
def Interface.moduleOf (interface : Interface) (header path : String) : JavaScript.Module :=
  let statements := (interface.definitions.filter (·.module? == some path)).flatMap
      (statementsOfDefinition interface path) ++
    (interface.functions.filter (·.module == path)).flatMap (statementsOfFunction interface path)
  { header, statements
    imports := JavaScript.importsOf (statements.flatMap Statement.symbols) }

/-- Gives the module of the layouts of an interface, given the header of the file and what the
compiler of Lean gives of the library. -/
def Interface.layoutsOf (interface : Interface) (header : String) (compiled : Compiled) :
    JavaScript.Module :=
  let text := fun (value : String) ↦ Expression.literal (.string value)
  let isObject := fun (definition : Definition) ↦ definition.constructors.head?.all fun first ↦
    ((compiled.signatures.lookup (`Design.Native.Bridge |>.str first.symbol)).map (·.1)).all
      (· == "lean_object*")
  let layouts : List Property := interface.definitions.map fun definition ↦
    .mk none definition.name (.object ([
      .mk none "form" (text (match definition.form with
        | .rational => "rational"
        | .record => "record"
        | .union => "union"
        | .list => "list"
        | .option => "option"
        | .pair => "pair")),
      .mk none "isObject" (.literal (.boolean (isObject definition)))] ++
      (match definition.tag? with
        | some tag => [Property.mk none "tag" (text s!"_{tag}")]
        | none => []) ++ [
      .mk none "constructors" (.array (definition.constructors.map fun constructor ↦ .object [
        .mk none "name" (text constructor.name.capitalize),
        .mk none "make" (text s!"_{constructor.symbol}"),
        .mk none "fields" (.array (constructor.fields.map fun field ↦ .object [
          .mk none "name" (text field.name),
          .mk none "type" (text field.type.name),
          .mk none "read" (text s!"_{field.symbol}")]))]))]))
  let statements : List Statement := [.constant
    (some { text := "The functions of Lean that make and read the values of every type.",
            addresses := [] }) true "layouts"
    (some (.reference (.symbol (.package "Values" "Values" "Layouts")) [])) (.object layouts)]
  { header, statements
    imports := JavaScript.importsOf (statements.flatMap Statement.symbols) }

/-- Gives the paths of the modules of an interface that name types of each other in a circle, whose
schemas no order of the modules loads. -/
partial def Interface.circleOf (interface : Interface) : List String :=
  let modules := (interface.definitions.filterMap (·.module?)).eraseDups
  remaining (modules.map fun module ↦ (module, (usedBy module).filter (· != module))) modules
where
  /-- Gives the modules whose types the types of a module hold. -/
  usedBy (module : String) : List String :=
    ((interface.definitions.filter (·.module? == some module)).flatMap (heldBy ·)).eraseDups
  /-- Gives the modules of the types that a type holds, through lists, options, and pairs. -/
  heldBy (definition : Definition) : List String :=
    (definition.constructors.flatMap (·.fields)).flatMap fun field ↦ match field.type with
      | .defined name => if name == definition.name then [] else
        match interface.definition? name with
        | some held => match held.module? with
          | some module => [module]
          | none => heldBy held
        | none => []
      | _ => []
  /-- Takes away every module whose types hold those of no module that is left. -/
  remaining (uses : List (String × List String)) (modules : List String) : List String :=
    let left := modules.filter fun module ↦
      ((uses.lookup module).getD []).any modules.contains
    if left.length == modules.length then modules else remaining uses left

end Design.Native
