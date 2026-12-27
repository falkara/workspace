/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Lean.EnvExtension

/-!
# Export

The module defines the export of a declaration that the translator writes in every target, the
documentation comment and the clauses that it takes there, the documentation comments of the
functions that the translator derives from it, each by its role, the targets and the clauses that
hold for one target alone, and the record of every export, which the command {lit}`export_api` of
{lit}`Translator.Source.Lean.Export.Command` fills while a module compiles, or the program
{lit}`elaborator` fills from the design of a library before it translates the library, and the
reading of the translator reads when it runs. An export of a design names the module that the
design places it in.

## Implementation Notes

The record lies apart from the command, as the translator reads it when it runs and the command
fills it while a module compiles, so the record is ordinary code and the command a metaprogram,
which imports this module at both phases.

The exports lie in an extension of the environment rather than in a parametric attribute, as a
parametric attribute takes a single value of a fixed form. An export is looked up in the entries of
every module rather than in a state of the extension, as the translator imports the theory without
the states of the extensions, as {lit}`TagAttribute.hasTag` of Lean looks a tag up.

What the theory describes and what a library chooses are two lists. The reading of the theory asks
for the first alone, so that the core of a declaration is the same whatever a design chooses beside
it, and the writing of a package asks for the second. A program gives the first with the second, as
no name of a library or of a theory is fixed here.
-/

public section

namespace Translator.Source.Lean.Export

/-- A binder or a field of a declaration with the name and the documentation comment that it takes
in TypeScript. -/
structure Clause where
  /-- The binder or the field as the theory names it. -/
  binder : Lean.Name
  /-- The name that the binder or the field takes in TypeScript. -/
  name : String
  /-- The documentation comment that the field takes in TypeScript, where the theory gives one. -/
  comment : Option String

/-- The role of a function that the translator derives from a declaration, such as the constructor
of a structure, which takes a documentation comment of its own in TypeScript. -/
inductive Derived where
  /-- The schema of a structure of data or of a refinement. -/
  | schema
  /-- The constructor of a structure or of a class of functors. -/
  | constructor
  /-- The primitive constructor of a bundled structure that no other declaration labels, which
  builds every value of the structure and of every bundled structure that applies it. -/
  | primitiveConstructor
  /-- The guard of a bundled structure that no other declaration labels, which tells whether a
  value is one that its primitive constructor builds. -/
  | guard
  /-- The constructor of a kind of system in a monad at the monad of Effect. -/
  | effectConstructor
  /-- The predicates of the axioms of a class of functors. -/
  | axioms
  /-- The instance of the class of functors that a functor or a type constructor takes. -/
  | «instance»
  /-- A function in a monad at the monad of Effect. -/
  | effect
  deriving BEq

/-- The roles in the order that the translator writes their functions in, which their comments
take. -/
def Derived.order : List Derived :=
  [.schema, .constructor, .primitiveConstructor, .guard, .effectConstructor, .axioms, .instance,
    .effect]

/-- Gives the name of a type of TypeScript as code after its article, {lit}`an` before a vowel, as
a comment that the translator writes itself names the type. -/
def articledOf (typeName : String) : String :=
  s!"{if "AEIOU".toList.contains typeName.front then "an" else "a"} `{typeName}`"

/-- Gives the documentation comment that the translator writes of the function of a role from the
name that its type takes in TypeScript, where it writes one: that of every constructor and that of
the guard, which say the same of every type, and that of the axioms, which every class of functors
shares, so that no export states them. A constructor is named
as functional programming names it: the data constructor, which takes the fields as they are, the
smart constructor, which checks them or their types, and the unsafe constructor, which brands them
without a check, the word that the constructor of a role takes given where it is not the smart
one. -/
def Derived.writtenComment? (typeName : String) (constructor : String := "smart") :
    Derived → Option String
  | .constructor => some s!"Creates {named} through its {constructor} constructor."
  | .primitiveConstructor => some s!"Creates {named} through its data constructor."
  | .effectConstructor => some s!"Creates an effectful `{typeName}` through its smart \
      constructor."
  | .guard => some s!"Tells whether a value is {named}."
  | .axioms => some "Gives the predicates that tell whether an instance preserves identity \
      morphisms and composition, comparing the values of its endofunctor by the given equivalence."
  | _ => none
where
  /-- The name of the type after its article. -/
  named : String := articledOf typeName

/-- Gives the documentation comment that the function of a role takes from the name that its type
takes in TypeScript where no command gives it one, as an item of the catalog gives none: that of the
instance of a functor. -/
def Derived.defaultComment? (typeName : String) : Derived → Option String
  | .instance => some s!"Gives the instance of `{typeName}`."
  | _ => none

/-- Gives the documentation comment that the function of a role takes from the name that its type
takes in TypeScript, the word of its constructor, and the comment that the theory or a target gives
the role, where one gives it: the comment that the translator writes itself, and else the comment
given, and else the comment that the role takes by default. -/
def Derived.commentOf? (typeName constructor : String) (stated : Option String) (role : Derived) :
    Option String :=
  (role.writtenComment? typeName constructor).orElse fun _ ↦ stated.orElse fun _ ↦
    role.defaultComment? typeName.capitalize

/-- Gives the word that names a role in the command {lit}`export_api`. -/
def Derived.word : Derived → String
  | .schema => "schema"
  | .constructor => "constructor"
  | .primitiveConstructor => "primitiveConstructor"
  | .guard => "guard"
  | .effectConstructor => "effectConstructor"
  | .axioms => "axioms"
  | .instance => "instance"
  | .effect => "effect"

/-- A target that the translator writes a package in, such as Effect, whose packages are of
TypeScript. -/
inductive Target where
  /-- Effect, whose packages are of TypeScript. -/
  | effect
  deriving BEq, Repr

/-- Every target, in the order that the diagnostics of a library list the counterparts of a
declaration in. -/
def Target.all : List Target :=
  [.effect]

/-- Gives the word that names a target in the command {lit}`export_api`. -/
def Target.word : Target → String
  | .effect => "effect"

/-- A clause of a declaration that holds for one target alone: the name that the declaration takes
in the package of the target in place of the name that it takes in every other, where the clause
gives one, and the roles whose functions the target leaves out. -/
structure TargetClause where
  /-- The target that the clause holds for. -/
  target : Target
  /-- The name that the declaration takes in the package of the target, where the clause gives
  one. -/
  name : Option String
  /-- The roles of the functions that the target leaves out. -/
  omitted : List Derived

/-- A declaration that the translator writes in every target, with the documentation comment that
it takes in TypeScript, the clauses of its binders and fields, the documentation comments of the
functions that the translator derives from it, and the clauses that hold for one target alone. -/
structure _root_.Translator.Source.Lean.Export where
  /-- The declaration that the translator writes. -/
  declaration : Lean.Name
  /-- The name that the declaration takes in its package in place of its own, where the library
  gives one. -/
  exportedName : Option String := none
  /-- The documentation comment that the declaration takes in TypeScript. -/
  comment : String
  /-- The clauses of the binders and the fields of the declaration. -/
  clauses : List Clause
  /-- The documentation comment that every function the translator derives from the declaration
  takes in TypeScript, by the role of the function. -/
  derived : List (Derived × String)
  /-- The clauses of the declaration that hold for one target alone, one for a target at most. -/
  targetClauses : List TargetClause := []
  /-- The declaration of the item of the catalog that the declaration is a member of, such as
  {lit}`CategoryTheory.Functor` for {lit}`CategoryTheory.Functor.id`, which a library exports
  wherever it exports the item, and none for an item and for every other declaration. -/
  owner? : Option Lean.Name := none
  /-- The module that a design of a library places the declaration in, named under the theory of the
  library, such as {lit}`Falkara.Simulation.Coalgebra` for the module {lit}`Coalgebra` of the design,
  which no file needs to hold, and none for an export that a command states. -/
  module? : Option Lean.Name := none

/-- The record of the declarations that the translator writes as TypeScript. -/
initialize exportExtension : Lean.SimplePersistentEnvExtension Export Unit ←
  Lean.registerSimplePersistentEnvExtension {
    addEntryFn := fun _ _ ↦ ()
    addImportedFn := fun _ ↦ ()
  }

/-- The record of the declarations that a design may choose and that the command
{lit}`describe_api` describes, which no command exports. -/
initialize descriptionExtension : Lean.SimplePersistentEnvExtension Export Unit ←
  Lean.registerSimplePersistentEnvExtension {
    addEntryFn := fun _ _ ↦ ()
    addImportedFn := fun _ ↦ ()
  }

/-- Gives the description of every declaration that a command of the imported modules describes. -/
def descriptionsOf (environment : Lean.Environment) : List Export :=
  (List.range environment.header.moduleNames.size).flatMap fun index ↦
    (descriptionExtension.getModuleEntries environment index).toList

/-- The name that a binder or a field of a declaration takes in every package of a target, such as
{lit}`Endofunctor` for the field {lit}`obj` of {lit}`CategoryTheory.Functor` in Effect. -/
structure TargetName where
  /-- The target that the name holds in. -/
  target : Target
  /-- The declaration that binds the binder or the field. -/
  declaration : Lean.Name
  /-- The binder or the field as the theory names it. -/
  binder : Lean.Name
  /-- The name that the binder or the field takes in the target. -/
  name : String

/-- The record of the names that the targets give the binders and the fields of declarations. -/
initialize targetNameExtension : Lean.SimplePersistentEnvExtension TargetName Unit ←
  Lean.registerSimplePersistentEnvExtension {
    addEntryFn := fun _ _ ↦ ()
    addImportedFn := fun _ ↦ ()
  }

/-- Gives every name that a target gives a binder or a field, those of the imported modules and
those of the current one, in the order of the commands that give them. -/
def targetNamesOf (environment : Lean.Environment) : List TargetName :=
  (List.range environment.header.moduleNames.size).flatMap (fun index ↦
    (targetNameExtension.getModuleEntries environment index).toList) ++
    -- The extension keeps the entries of the current module with the latest first.
    (targetNameExtension.getEntries environment).reverse

/-- The documentation comment that the function of a role that the translator derives from a
declaration takes in every package of a target, such as that of the behavior of a stream coalgebra
at the monad of Effect. -/
structure TargetComment where
  /-- The target that the comment holds in. -/
  target : Target
  /-- The declaration that the translator derives the function from. -/
  declaration : Lean.Name
  /-- The role of the function. -/
  role : Derived
  /-- The documentation comment of the function. -/
  comment : String

/-- The record of the comments that the targets give the functions derived from declarations. -/
initialize targetCommentExtension : Lean.SimplePersistentEnvExtension TargetComment Unit ←
  Lean.registerSimplePersistentEnvExtension {
    addEntryFn := fun _ _ ↦ ()
    addImportedFn := fun _ ↦ ()
  }

/-- Gives every comment that a target gives the function of a role, those of the imported modules
and those of the current one, in the order of the commands that give them. -/
def targetCommentsOf (environment : Lean.Environment) : List TargetComment :=
  (List.range environment.header.moduleNames.size).flatMap (fun index ↦
    (targetCommentExtension.getModuleEntries environment index).toList) ++
    -- The extension keeps the entries of the current module with the latest first.
    (targetCommentExtension.getEntries environment).reverse

/-- Tells whether a declaration labels a structure: whether it is the structure, such as
{lit}`CategoryTheory.Endofunctor.Coalgebra`, or a declaration whose value is the structure, such as
{lit}`abbrev Clockwork := @CategoryTheory.Endofunctor.Coalgebra` of the sample theory. -/
def labels (environment : Lean.Environment) (declaration structureName : Lean.Name) : Bool :=
  declaration == structureName ||
    match (environment.find? declaration).bind (·.value?) with
    | some (.const name _) => name == structureName
    | _ => false

/-- Gives every declaration that a command of the imported modules exports, such as those of the
sample theory, with the comments that the command gives it, whatever a design states. An
export of an imported module that names a module of its own is one that a design states for the
imported module alone, such as a check, and is left out. -/
def catalogOf (environment : Lean.Environment) : List Export :=
  (List.range environment.header.moduleNames.size).flatMap fun index ↦
    (exportExtension.getModuleEntries environment index).toList.filter (·.module?.isNone)

/-- Gives every declaration that the translator writes as TypeScript, those of the imported modules
and those of the current one. Where the current module holds the exports that a design of a library
states, they alone are the exports, whatever the name of the library, as the design chooses the
declarations that the library exports and the modules that export them. -/
def exportsOf (environment : Lean.Environment) : List Export :=
  let stated := exportExtension.getEntries environment
  if stated.any (·.module?.isSome) then stated else catalogOf environment ++ stated

/-- The exports that a design of a library may choose, each as the design states it where it does,
which a program records with the exports that the design chooses. -/
initialize offeredExtension : Lean.EnvExtension (List Export) ←
  Lean.registerEnvExtension (pure [])

/-- Gives an environment that records the exports that a design of a library may choose and those
that the design alone states, each declaration once and as the design states it where it does,
given the exports that the design chooses. The exports take the order in which Lean imports the
modules of their declarations, so a declaration stands before every other that labels it, and a
theory that another imports stands before the other, whatever the other labels. -/
def withOffered (environment : Lean.Environment) (offered chosen : List Export) :
    Lean.Environment :=
  let (once, _) := (chosen ++ offered).foldl (init := (#[], ({} : Lean.NameSet)))
    fun (kept, seen) exported ↦
      if seen.contains exported.declaration then (kept, seen)
      else (kept.push exported, seen.insert exported.declaration)
  let placed := once.toList.map fun exported ↦
    (((environment.getModuleIdxFor? exported.declaration).map (·.toNat)).getD
      environment.header.moduleNames.size, exported)
  offeredExtension.setState environment
    ((placed.mergeSort fun first second ↦ first.1 < second.1 ||
      first.1 == second.1 && first.2.declaration.quickCmp second.2.declaration != .gt).map (·.2))

/-- Gives every export that the theory describes, whether a library chooses it or not: those that a
program records, and else those that the translator writes, where no design chooses any. The order
is that of the theory, never that of a design. -/
def describedOf (environment : Lean.Environment) : List Export :=
  match offeredExtension.getState environment with
  | [] => exportsOf environment
  | offered => offered

/-- Tells whether the translator writes a declaration as TypeScript. -/
def isExported (environment : Lean.Environment) (declaration : Lean.Name) : Bool :=
  (exportsOf environment).any (·.declaration == declaration)

/-- Gives the module that exports a declaration as TypeScript, where one exports it: the module
that a design states for it, among the entries of the current module, where the program that reads
the design adds them, and else the imported module whose command exports it. -/
def exportingModuleOf? (environment : Lean.Environment) (declaration : Lean.Name) :
    Option Lean.Name :=
  ((exportExtension.getEntries environment).findSome? fun declared ↦
      if declared.declaration == declaration then declared.module? else none).orElse fun _ ↦
    (List.range environment.header.moduleNames.size).findSome? fun index ↦
      if (exportExtension.getModuleEntries environment index).any fun declared ↦
          declared.declaration == declaration && declared.module?.isNone then
        environment.header.moduleNames[index]?
      else none

/-- Gives the name that a declaration takes in the package of a target in place of its own, where
the export gives one: the name of the clause of the target, and else the name that the declaration
takes in every target. -/
def exportedNameOf? (environment : Lean.Environment) (target : Target) (declaration : Lean.Name) :
    Option String :=
  (describedOf environment).findSome? fun declared ↦
    if declared.declaration == declaration then
      ((declared.targetClauses.find? (·.target == target)).bind (·.name)).orElse fun _ ↦
        declared.exportedName
    else none

/-- Gives the roles of the functions that a target leaves out of a declaration, as the clause of
the target names them. -/
def omittedOf (environment : Lean.Environment) (target : Target) (declaration : Lean.Name) :
    List Derived :=
  ((describedOf environment).findSome? fun declared ↦
    if declared.declaration == declaration then
      (declared.targetClauses.find? (·.target == target)).map (·.omitted)
    else none).getD []

/-- Gives the documentation comment that a declaration takes in TypeScript, where the translator
writes the declaration. -/
def commentOf? (environment : Lean.Environment) (declaration : Lean.Name) : Option String :=
  (describedOf environment).findSome? fun declared ↦
    if declared.declaration == declaration then some declared.comment else none

/-- Gives the comments of the functions that the translator derives from the declaration of an
export in a target, each by its role: those of the export, and after them those that the target
gives under every other role. -/
def derivedCommentsOf (environment : Lean.Environment) (exported : Export)
    (target : Target := .effect) : List (Derived × String) :=
  exported.derived ++ ((targetCommentsOf environment).filter fun given ↦
    given.target == target && given.declaration == exported.declaration &&
      !exported.derived.any (·.1 == given.role)).map fun given ↦ (given.role, given.comment)

/-- Gives the documentation comment in TypeScript of the function of a role that the translator
derives from a declaration, where the export or the target gives one. -/
def derivedCommentOf? (environment : Lean.Environment) (declaration : Lean.Name) (role : Derived) :
    Option String := do
  let declared ← (describedOf environment).find? (·.declaration == declaration)
  ((derivedCommentsOf environment declared).find? (·.1 == role)).map (·.2)

/-- Gives the clause of a binder of a declaration, where the theory gives one. -/
def clauseOf? (environment : Lean.Environment) (declaration binder : Lean.Name) : Option Clause :=
  (describedOf environment).findSome? fun declared ↦
    if declared.declaration == declaration then declared.clauses.find? (·.binder == binder)
    else none

/-- Gives the name that a binder or a field takes in a target from its clause and from the name that
the target gives it, where either gives one: the name of the clause where it is another than the
name in the theory, as a library chooses it, and else the name of the target. -/
def chosenNameOf? (clause? : Option Clause) (targetName? : Option TargetName) : Option String :=
  match clause? with
  | some clause =>
    if clause.name != clause.binder.toString then some clause.name
    else (targetName?.map (·.name)).getD clause.name
  | none => targetName?.map (·.name)

/-- Gives the full name of the binder or the field that a target names, such as
{lit}`CategoryTheory.Functor.obj`, which stands for it in the core until a target puts its own name
there. -/
def TargetName.coreName (named : TargetName) : String :=
  (named.declaration ++ named.binder).toString

/-- Gives the name that a binder or a field takes in the core from its clause and from a name that a
target gives it, where either gives one: the name of the clause where it is another than the name in
the theory, as it holds in every target, and else the full name of the theory where a target names
the binder or the field. -/
def coreNameOf? (clause? : Option Clause) (named? : Option TargetName) : Option String :=
  chosenNameOf? clause? (named?.map fun named ↦ { named with name := named.coreName })

/-- Gives the name that a binder of a declaration takes in the core, where a clause or a target
names one. -/
def nameOf? (environment : Lean.Environment) (declaration binder : Lean.Name) : Option String :=
  coreNameOf? (clauseOf? environment declaration binder)
    ((targetNamesOf environment).find? fun named ↦
      named.declaration == declaration && named.binder == binder)

/-- Gives every full name of a binder or a field that some target names, with the name that a target
puts in its place, the name that the target gives it, or else its name in the theory. -/
def nameTableOf (environment : Lean.Environment) (target : Target) : List (String × String) :=
  let names := targetNamesOf environment
  -- The name of the target where it gives one, and else that of the theory.
  (names.map (·.coreName)).eraseDups.map fun coreName ↦
    let given := names.filter (·.coreName == coreName)
    (coreName, ((given.find? (·.target == target)).map (·.name)).getD
      ((given.head?.map (·.binder.toString)).getD coreName))

/-- Gives the name that a table puts in place of a name of the core: for a full name of the table,
after the name of a parameter or alone, the name that the table gives it, and every other name as
it stands. -/
def renamedBy (table : List (String × String)) (name : String) : String :=
  match table.find? fun (coreName, _) ↦ name.endsWith coreName with
  | some (coreName, chosen) => (name.dropEnd coreName.length).toString ++ chosen
  | none => name

/-- Gives the name that a target puts in place of a name of the core, as {name}`nameTableOf` gives
it. -/
def targetNameOf (environment : Lean.Environment) (target : Target) : String → String :=
  renamedBy (nameTableOf environment target)

/-- Gives the clauses of an export with the names that a target gives its binders and fields, first
those that the target names, in the order of their names, and then every other. -/
def namedClausesOf (environment : Lean.Environment) (exported : Export)
    (target : Target := .effect) : List Clause :=
  let named := (targetNamesOf environment).filter fun named ↦
    named.target == target && named.declaration == exported.declaration
  let (chosen, others) := exported.clauses.partition fun clause ↦
    named.any (·.binder == clause.binder)
  named.map (fun named ↦
    let clause? := chosen.find? (·.binder == named.binder)
    { binder := named.binder
      name := (chosenNameOf? clause? (some named)).getD named.name
      comment := clause?.bind (·.comment) }) ++ others

/-- Gives the clause of a field of a structure, given by the declaration that labels the structure,
where the theory gives one. -/
def fieldClauseOf? (environment : Lean.Environment) (structureName field : Lean.Name) :
    Option Clause :=
  (describedOf environment).findSome? fun declared ↦
    if labels environment declared.declaration structureName then
      declared.clauses.find? (·.binder == field)
    else none

/-- Gives the name that a field of a structure takes in the core, where a clause of the declaration
that labels the structure or a target names one. -/
def fieldNameOf? (environment : Lean.Environment) (structureName field : Lean.Name) :
    Option String :=
  coreNameOf? (fieldClauseOf? environment structureName field)
    ((targetNamesOf environment).find? fun named ↦
      named.binder == field && labels environment named.declaration structureName)

end Translator.Source.Lean.Export
