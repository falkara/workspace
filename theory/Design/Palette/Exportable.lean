/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Lean.Meta.Basic
public import Translator.Target.JavaScript.Syntax
public import Translator.Source.Lean.Export

import Lean.DocString
import Lean.Meta.InferType
import Translator.Source.Lean.Export.Item

/-!
# Exportable

The module defines the declarations of the theory that a library may export, which the palette
offers it: every declaration that the catalog holds and every other declaration that the design of a
library exports, by its name in Lean, the path of the module of the package that the library places
it in, where it does, its title, its comment, whether it is a type, a function or a theorem, which
the editor draws it in the color of, whether the translator writes a counterpart of it, the
declarations among them that it names, which the editor draws a wire from to its box in the frame of
the library, and the declaration as a design exports it, its export in full; and the expression of
TypeScript that each takes in the palette of the editor.

## Implementation Notes

The declarations that a declaration names are those among the declarations that the palette offers
that its counterpart names in the core of the translator, which a package must export beside it, as
the translator refuses a counterpart that names a declaration without one. Of those, the palette
keeps the transitive reduction, those that no other of them needs, through the declarations it
names in turn, so that a function of a kind of system names the kind alone and not the functors
that the kind applies.

The catalog alone decides what the editor offers, whatever a library exports and whatever the
translator can write, as a design is to state every theory that the catalog holds. The editor says
of a declaration that the translator writes no counterpart of that no package can hold it yet, and
the declaration names no other, as only a counterpart tells what it names. The palette holds no
reason, as the checker gives the reason once a library exports the declaration.

The catalog names and places the declarations that it holds: the editor offers such a declaration
under the namespace of its item, by the name of the item. Every other declaration keeps the module
and the name that the library gives it until its item moves into the catalog, and the editor finds
it for the designs that name it and offers it not. The palette finds the items in the environment
that it runs in and imports no module of the catalog.
-/

public section

namespace Design.Exportable

/-- What a declaration of the theory is, which the editor draws it in the color of: a type, which
defines a kind of thing, as a kind of system or a functor; a function, which does something with
the things that types define; or a theorem, which its package checks by a test. -/
inductive Kind where
  /-- A type, which defines a kind of thing. -/
  | type
  /-- A function, which does something with the things that types define. -/
  | function
  /-- A theorem, which its package checks by a test. -/
  | theorem
  deriving Repr, BEq

/-- Gives the word that names a kind in the palette of the editor. -/
def Kind.word : Kind → String
  | .type => "type"
  | .function => "function"
  | .theorem => "theorem"

/-- Where a declaration of the theory comes from, which the editor names on its card: Mathlib, which
states and proves it, or the theory of Falkara. -/
inductive Origin where
  /-- A declaration that a module of Mathlib declares. -/
  | mathlib
  /-- A declaration that a module of the theory of Falkara declares. -/
  | falkara
  deriving Repr, BEq

/-- Gives the word that names a source in the palette of the editor. -/
def Origin.word : Origin → String
  | .mathlib => "Mathlib"
  | .falkara => "Falkara"

/-- Gives where a declaration of an environment comes from, by the module that declares it: Mathlib
where its module is one of Mathlib, and the theory of Falkara otherwise. -/
def sourceOf (name : Lean.Name) : Lean.MetaM Origin := do
  let environment ← Lean.getEnv
  let module := (environment.getModuleIdxFor? name).bind fun index ↦
    environment.header.moduleNames[index.toNat]?
  return if (module.map (·.getRoot)) == some `Mathlib then .mathlib else .falkara

/-- Gives the docstring that Mathlib gives a declaration, as Mathlib writes it, its paragraphs apart
by blank lines and its notation in backticks, none for a declaration that a module of Mathlib
declares without one, or that no module of Mathlib declares, by {name}`sourceOf`. -/
def mathlibDocOf (name : Lean.Name) : Lean.MetaM (Option String) := do
  if (← sourceOf name) != .mathlib then return none
  Lean.findDocString? (← Lean.getEnv) name

/-- Gives the kind of a declaration of an environment: a theorem, a type where its type is a type
former, as for a structure, an inductive type or a definition of a kind of system, and a function
otherwise. -/
def kindOf (name : Lean.Name) : Lean.MetaM Kind := do
  match (← Lean.getEnv).find? name with
  | some (.thmInfo _) => return .theorem
  | some info => return if ← Lean.Meta.isTypeFormerType info.type then .type else .function
  | none => return .function

end Design.Exportable

namespace Design

/-- A declaration of the theory that a library may export, which the palette offers it, as its box
in the frame of the library takes it. -/
structure Exportable where
  /-- The name of the declaration in Lean. -/
  name : Lean.Name
  /-- The path of the module of the package that the library places the declaration in, such as
  {lit}`Coalgebra/MealyMachine`, and none for a declaration of the catalog that the library exports
  not. -/
  module : Option String
  /-- The path of the namespace of the item of the catalog that forwards the declaration, such as
  {lit}`System`, for a declaration that an item of the catalog forwards, and none for a member of an
  item, which the editor offers with its item alone. -/
  catalog : Option String
  /-- The declaration of the item of the catalog that the declaration is a member of, such as
  {lit}`CategoryTheory.Functor` for {lit}`CategoryTheory.Functor.id`. -/
  owner : Option Lean.Name
  /-- The title of the declaration, the name of its item where the catalog holds it, else the name
  that its package gives it where the design gives one, and else the last part of its name in
  Lean. -/
  title : String
  /-- The comment that the declaration takes in its package, on one line. -/
  description : String
  /-- The docstring that Mathlib gives the declaration, as Mathlib writes it, its notation in
  backticks, for a declaration of Mathlib that has one, which the editor shows beside the comment
  of the package. -/
  mathlib : Option String
  /-- Where the declaration comes from, Mathlib or the theory of Falkara, by the module that
  declares it. -/
  source : Exportable.Origin
  /-- What the declaration is: a type, a function or a theorem. -/
  kind : Exportable.Kind
  /-- The word of the subkind of a type as the translator reads it, such as {lit}`bundled`, which
  tells what its package holds of the type, for a declaration that is a type. -/
  subkind : Option String
  /-- Whether the translator writes a counterpart of the declaration, so that a package can hold it,
  a member of an item as well as an item. -/
  translated : Bool
  /-- The declarations that the palette offers which the declaration names and which no other of
  them needs already, in the order of the palette. -/
  references : List Lean.Name
  /-- The export of the declaration in full, with the comments of its binders and of the functions
  derived from it. -/
  exported : Translator.Source.Lean.Export

end Design

namespace Design.Exportable

/-- Gives a comment with every run of whitespace collapsed into one space, as a design writes it. -/
def flatOf (text : String) : String :=
  " ".intercalate ((text.splitToList Char.isWhitespace).filter (!·.isEmpty))

/-- An item of the catalog, the place that the editor offers a declaration in. -/
structure Item where
  /-- The declaration that the item forwards, by its name in Lean. -/
  declaration : Lean.Name
  /-- The path of the namespace of the item in the catalog, such as {lit}`System`. -/
  place : String
  /-- The name of the item in its namespace, such as {lit}`Coalgebra`, and of a member under its
  item, such as {lit}`Hom.id`. -/
  title : String
  deriving Repr, BEq

/-- Gives every item of the catalog of an environment that forwards a declaration, in the order of
the modules of the catalog, given the namespace of the catalog. -/
def itemsOf (environment : Lean.Environment) (catalog : Lean.Name := `Catalog) : List Item :=
  let modules := environment.header.moduleNames.toList.zip environment.header.moduleData.toList
  (modules.filter fun (module, _) ↦ catalog.isPrefixOf module).flatMap fun (module, data) ↦
    data.constNames.toList.filterMap fun name ↦ do
      let .const declaration _ ← (← environment.find? name).value? | none
      if name.isInternalDetail || !catalog.isPrefixOf name then none
      else some {
        declaration
        place := "/".intercalate
          ((name.getPrefix.components.drop catalog.getNumParts).map (·.toString))
        -- An item takes the name of its module, and a member lies under it.
        title := match name.components.drop module.getNumParts with
          | [] => (name.componentsRev.headD .anonymous).toString
          | member => ".".intercalate (member.map (·.toString)) }

/-- Gives the transitive reduction of a relation upon a list, given every element of the list with
the elements that it relates to: every element with those that it relates to and that no other of
them reaches already, through the elements that it relates to in turn, each in the order of the
list. -/
def transitiveReductionOf (related : List (Lean.Name × List Lean.Name)) :
    List (Lean.Name × List Lean.Name) :=
  let relatedOf := fun (name : Lean.Name) ↦ (related.lookup name).getD []
  -- Every element that an element reaches, in as many steps as the list holds elements.
  let rec reach : Nat → List Lean.Name → List Lean.Name
    | 0, names => names
    | fuel + 1, names =>
      let next := (names ++ names.flatMap relatedOf).eraseDups
      if next.length == names.length then names else reach fuel next
  related.map fun (element, direct) ↦
    (element, direct.filter fun target ↦ !direct.any fun other ↦
      other != target && ((reach related.length [other]).drop 1).contains target)

/-- Gives the declarations that the type of a declaration names, and for an inductive type those
that the types of its constructors name as well, or none where the environment holds no declaration
of the name. -/
def typeReferencesOf (environment : Lean.Environment) (declaration : Lean.Name) :
    List Lean.Name :=
  match environment.find? declaration with
  | some information =>
    let constructors := match information with
      | .inductInfo type => type.ctors.filterMap environment.find?
      | _ => []
    ((information :: constructors).flatMap (·.type.getUsedConstants.toList)).eraseDups
  | none => []

/-- Gives every declaration that a library may export, as the palette offers it: those that the
catalog of the environment holds, each item with its members in the order of the catalog, and after
them every other declaration that a library exports, in the order of its exports, given the
namespace of the theory of the library, such as {lit}`Falkara.Simulation`, under which the design
of the library names the modules that it places them in, what gives the word of the subkind of a
type as the translator reads it, what gives the declarations that the counterpart of a declaration
names in the core of the translator, and what tells whether the translator writes a counterpart of
a declaration. -/
def declarationsOf (theory : Lean.Name)
    (subkindWordOf? : Lean.Name → Lean.MetaM (Option String))
    (referencesOf : Lean.Name → Lean.MetaM (List Lean.Name))
    (isTranslated : Translator.Source.Lean.Export → Lean.MetaM Bool) :
    Lean.MetaM (List Exportable) := do
  let environment ← Lean.getEnv
  let placed := (Translator.Source.Lean.Export.exportsOf environment).filterMap fun declared ↦ do
    let module ← Translator.Source.Lean.Export.exportingModuleOf? environment declared.declaration
    if theory.isPrefixOf module && module != theory then
      some (some ("/".intercalate ((module.components.drop theory.getNumParts).map (·.toString))),
        declared)
    else none
  -- A declaration of the catalog is offered whether the library exports it or not, and as the
  -- library exports it where it does.
  let held := (← Translator.Source.Lean.Export.itemExportsOf environment).map fun item ↦
    (placed.find? (·.2.declaration == item.declaration)).getD (none, item)
  let exported := held ++ placed.filter fun (_, declared) ↦
    !held.any (·.2.declaration == declared.declaration)
  -- The declarations that the translator writes no counterpart of.
  let untranslated := (← exported.filterM fun (_, declared) ↦
    return !(← isTranslated declared)).map (·.2.declaration)
  let offered := exported.map (·.2.declaration)
  -- What every declaration needs among those that the palette offers, as its counterpart names
  -- them, or its type where it has none, and of those, what no other of them needs already.
  -- A member has no box of its own, so what needs it needs its item, and its item needs what it
  -- needs, unless a package holds the item without it.
  let boxOf := fun (declaration : Lean.Name) ↦
    ((exported.find? (·.2.declaration == declaration)).bind (·.2.owner?)).getD declaration
  let named ← offered.mapM fun declaration ↦ return (declaration,
    ← if untranslated.contains declaration then pure (typeReferencesOf environment declaration)
      else referencesOf declaration)
  let dependencies := transitiveReductionOf (named.map fun (declaration, own) ↦
    let members := named.filter fun (member, _) ↦
      member != declaration && boxOf member == declaration &&
        (untranslated.contains declaration || !untranslated.contains member)
    let needed := ((own ++ members.flatMap (·.2)).map boxOf)
    (declaration, offered.filter fun other ↦ other != declaration && needed.contains other))
  let items := itemsOf environment
  exported.mapM fun (module, declared) ↦ do
    let item? := items.find? (·.declaration == declared.declaration)
    let kind ← kindOf declared.declaration
    return {
      name := declared.declaration
      module
      catalog := if declared.owner?.isSome then none else item?.map (·.place)
      owner := declared.owner?
      title := (item?.map (·.title)).getD (declared.exportedName.getD
        (declared.declaration.componentsRev.headD .anonymous).toString)
      description := flatOf declared.comment
      mathlib := ← mathlibDocOf declared.declaration
      source := ← sourceOf declared.declaration
      -- The editor shows the binders and the fields by their names in the package.
      exported := { declared with
        clauses := Translator.Source.Lean.Export.namedClausesOf environment declared
        derived := Translator.Source.Lean.Export.derivedCommentsOf environment declared }
      kind
      subkind := ← if kind == .type then subkindWordOf? declared.declaration else pure none
      -- A package holds an item without the members that have no counterpart.
      translated := !untranslated.contains declared.declaration
      -- A box takes a wire from what it needs first alone.
      references := (dependencies.lookup declared.declaration).getD [] }

/-- Gives the expression of TypeScript of the declaration as a module of a design exports it, an
object of the type {lit}`Declaration` of a design file: its name in Lean, the name that its package
gives it where the design gives one, its comment, the comments of its binders, a binder by the name
that its package gives it where that differs, the comments of the functions derived from it, and
its clauses for one target, each written as the export states it, every comment on one line. -/
def designExpressionOf (exported : Translator.Source.Lean.Export) :
    Translator.Target.JavaScript.Expression :=
  let string := fun (text : String) ↦ Translator.Target.JavaScript.Expression.literal (.string text)
  let field := fun (name : String) (value : Translator.Target.JavaScript.Expression) ↦
    Translator.Target.JavaScript.Property.mk none name value
  -- A field of a value that the export may give none of, left out where it gives none.
  let optional := fun (name : String) (value : Option Translator.Target.JavaScript.Expression) ↦
    (value.map fun value ↦ [field name value]).toList.flatten
  -- A field of a list, left out where it is empty, as a design writes none.
  let listed := fun (name : String) (values : List Translator.Target.JavaScript.Expression) ↦
    if values.isEmpty then [] else [field name (.array values)]
  .object ([field "declaration" (string exported.declaration.toString)] ++
    optional "name" (exported.exportedName.map string) ++
    [field "documentation" (string (flatOf exported.comment))] ++
    listed "clauses" (exported.clauses.map fun clause ↦
      .object ([field "binder" (string clause.binder.toString)] ++
        (if clause.name == clause.binder.toString then [] else [field "name" (string clause.name)]) ++
        optional "documentation" (clause.comment.map (string ∘ flatOf)))) ++
    listed "derived" (exported.derived.map fun (role, text) ↦
      .object [field "role" (string role.word), field "documentation" (string (flatOf text))]) ++
    listed "targets" (exported.targetClauses.map fun clause ↦
      .object ([field "target" (string clause.target.word)] ++
        optional "name" (clause.name.map string) ++
        listed "omitted" (clause.omitted.map (string ·.word)))))

/-- Gives the expression of TypeScript that a declaration takes in the palette of the editor, an
object of the type {lit}`Declaration` of the editor, with the declaration as a module of a design
exports it. -/
def declarationExpressionOf (declaration : Exportable) : Translator.Target.JavaScript.Expression :=
  .object ([
    .mk none "declaration" (.literal (.string declaration.name.toString))] ++
    -- The module of the library, where the library exports the declaration.
    (declaration.module.map fun path ↦ [.mk none "module" (.literal (.string path))]).getD [] ++
    -- The place of its item, where the catalog holds the declaration.
    (declaration.catalog.map fun place ↦ [.mk none "catalog" (.literal (.string place))]).getD []
    ++ (declaration.owner.map fun name ↦
      [.mk none "owner" (.literal (.string name.toString))]).getD [] ++ [
    .mk none "title" (.literal (.string declaration.title)),
    .mk none "description" (.literal (.string declaration.description))] ++
    -- The docstring of Mathlib, where the declaration is one of Mathlib that has one.
    (declaration.mathlib.map fun text ↦ [.mk none "mathlib" (.literal (.string text))]).getD [] ++ [
    .mk none "source" (.literal (.string declaration.source.word)),
    .mk none "kind" (.literal (.string declaration.kind.word))] ++
    -- The subkind of a type as the translator reads it, where the declaration is a type.
    (declaration.subkind.map fun word ↦ [.mk none "subkind" (.literal (.string word))]).getD []
    ++ [
    .mk none "translated" (.literal (.boolean declaration.translated)),
    .mk none "references"
      (.array (declaration.references.map fun name ↦ .literal (.string name.toString))),
    .mk none "design" (designExpressionOf declaration.exported)])

end Design.Exportable
