/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Lean.Meta.Basic
public import Translator.Target.JavaScript.Syntax
public import Translator.Lean.Export

import Lean.DocString
import Lean.Meta.InferType

/-!
# Exportable

The module defines the declarations of the theory that a library may export, which the palette
offers it: every declaration that the binding of a package exports, by its name in Lean, the path of
the module of the package that the library places it in, its title, its comment, whether it is a
type, a function or a theorem, which the editor draws it in the color of, the declarations among
them that it names, which the editor draws a wire from to its box in the frame of the library, and
the declaration as a design exports it, as the binding states it; and the expression of TypeScript
that each takes in the palette of the editor.

## Implementation Notes

The declarations that a declaration names are those among the declarations that the palette offers
that its counterpart names in the core of the translator, which a package must export beside it, as
the translator refuses a counterpart that names a declaration without one. Of those, the palette
keeps the transitive reduction, those that no other of them needs, through the declarations it
names in turn, so that a function of a kind of system names the kind alone and not the functors
that the kind applies.

The palette offers the declarations that the binding exports today, as the translator writes them
alone, so that every declaration the palette offers is one that a package can export.

The catalog names and places the declarations that it holds: the editor offers such a declaration
under the namespace of its item, by the name of the item. Every other declaration keeps the module
and the name that the binding gives it until its item moves into the catalog. The palette finds the
items in the environment that it runs in and imports no module of the catalog.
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
  {lit}`Coalgebra/MealyMachine`. -/
  module : String
  /-- The path of the namespace of the item of the catalog that forwards the declaration, such as
  {lit}`System`, for a declaration that an item of the catalog forwards, and none for a member of an
  item, which the editor offers with its item alone. -/
  catalog : Option String
  /-- The declaration of the item of the catalog that the declaration is a member of, such as
  {lit}`CategoryTheory.Functor` for {lit}`CategoryTheory.Functor.id`. -/
  owner : Option Lean.Name
  /-- The title of the declaration, the name of its item where the catalog holds it, else the name
  that its package gives it where the binding gives one, and else the last part of its name in
  Lean. -/
  title : String
  /-- The comment that the binding gives the declaration in its package, on one line. -/
  description : String
  /-- The docstring that Mathlib gives the declaration, as Mathlib writes it, its notation in
  backticks, for a declaration of Mathlib that has one, which the editor shows beside the comment
  of the binding. -/
  mathlib : Option String
  /-- Where the declaration comes from, Mathlib or the theory of Falkara, by the module that
  declares it. -/
  source : Exportable.Origin
  /-- What the declaration is: a type, a function or a theorem. -/
  kind : Exportable.Kind
  /-- The word of the subkind of a type as the translator reads it, such as {lit}`bundled`, which
  tells what its package holds of the type, for a declaration that is a type. -/
  subkind : Option String
  /-- The declarations that the palette offers which the declaration names and which no other of
  them needs already, in the order of the palette. -/
  references : List Lean.Name
  /-- The export that the binding states of the declaration, with the comments of its binders and
  of the functions derived from it, which a library that exports the declaration states in its
  design as the binding states them. -/
  exported : Translator.Lean.Export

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
  /-- The name of the item in its namespace, such as {lit}`Coalgebra`. -/
  title : String
  deriving Repr, BEq

/-- Gives every item of the catalog of an environment that forwards a declaration, in the order of
the modules of the catalog, given the namespace of the catalog. -/
def itemsOf (environment : Lean.Environment) (catalog : Lean.Name := `Catalog) : List Item :=
  let modules := environment.header.moduleNames.toList.zip environment.header.moduleData.toList
  (modules.filter fun (module, _) ↦ catalog.isPrefixOf module).flatMap fun (_, data) ↦
    data.constNames.toList.filterMap fun name ↦ do
      let .const declaration _ ← (← environment.find? name).value? | none
      if name.isInternalDetail || !catalog.isPrefixOf name then none
      else some {
        declaration
        place := "/".intercalate
          ((name.getPrefix.components.drop catalog.getNumParts).map (·.toString))
        title := (name.componentsRev.headD .anonymous).toString }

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

/-- Gives every declaration that the binding of a package exports, as the palette offers it, in the
order of the exports, given the namespace of the theory of the package, such as
{lit}`Falkara.Simulation`, whose binding lies under {lit}`Binding.Simulation`, what gives the word
of the subkind of a type as the translator reads it, and what gives the declarations that the
counterpart of a declaration names in the core of the translator. -/
def declarationsOf (theory : Lean.Name)
    (subkindWordOf? : Lean.Name → Lean.MetaM (Option String))
    (referencesOf : Lean.Name → Lean.MetaM (List Lean.Name)) : Lean.MetaM (List Exportable) := do
  let environment ← Lean.getEnv
  let binding := theory.replacePrefix `Falkara `Binding
  let exported := (Translator.Lean.Export.exportsOf environment).filterMap fun declared ↦ do
    let module ← Translator.Lean.Export.exportingModuleOf? environment declared.declaration
    if binding.isPrefixOf module && module != binding then
      some ("/".intercalate ((module.components.drop binding.getNumParts).map (·.toString)),
        declared)
    else none
  let offered := exported.map (·.2.declaration)
  -- What every declaration needs among those that the palette offers, as its counterpart names
  -- them, and of those, what no other of them needs already.
  -- A member has no box of its own, so what needs it needs its item, and its item needs what it needs.
  let boxOf := fun (declaration : Lean.Name) ↦
    ((exported.find? (·.2.declaration == declaration)).bind (·.2.owner?)).getD declaration
  let named ← offered.mapM fun declaration ↦ return (declaration, ← referencesOf declaration)
  let dependencies := transitiveReductionOf (named.map fun (declaration, own) ↦
    let members := named.filter fun (member, _) ↦ member != declaration && boxOf member == declaration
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
        clauses := Translator.Lean.Export.namedClausesOf environment declared }
      kind
      subkind := ← if kind == .type then subkindWordOf? declared.declaration else pure none
      -- A box takes a wire from what it needs first alone.
      references := (dependencies.lookup declared.declaration).getD [] }

/-- Gives the expression of TypeScript of the declaration as a module of a design exports it, an
object of the type {lit}`Declaration` of a design file: its name in Lean, the name that its package
gives it where the binding gives one, its comment, the comments of its binders, a binder by the name
that its package gives it where that differs, the comments of the functions derived from it, and
its clauses for one target, each written as the binding states it, every comment on one line. -/
def designExpressionOf (exported : Translator.Lean.Export) : Translator.Target.JavaScript.Expression :=
  let string := fun (text : String) ↦ Translator.Target.JavaScript.Expression.literal (.string text)
  let field := fun (name : String) (value : Translator.Target.JavaScript.Expression) ↦
    Translator.Target.JavaScript.Property.mk none name value
  -- A field of a value that the binding may give none of, left out where it gives none.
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
    .mk none "declaration" (.literal (.string declaration.name.toString)),
    .mk none "module" (.literal (.string declaration.module))] ++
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
    .mk none "references"
      (.array (declaration.references.map fun name ↦ .literal (.string name.toString))),
    .mk none "design" (designExpressionOf declaration.exported)])

end Design.Exportable
