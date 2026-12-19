/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public meta import Translator.Lean.Export.Item
public meta import Lean.DocString
public meta import Lean.Elab.Command
public import Lean.Meta.Basic

import Translator.Lean.Export
import Lean.Structure
-- The documentation records its example of the command by the code block of Mathlib.
meta import Mathlib.Util.VersoRoles -- shake: keep

/-!
# Command

The module defines the command {lit}`export_api`, which gives a declaration of the theory the
export that the translator writes in every target, as

```code lean
export_api Falkara.Presentation.Chromaticity
  r"A property of a color stimulus that its chromaticity coordinates $x$ and $y$ define."
  (x
    r"The quotient of the tristimulus value $X$ and the sum $X + Y + Z$.")
  (y
    r"The quotient of the tristimulus value $Y$ and the sum $X + Y + Z$.")
  schema
    r"A schema that decodes a chromaticity from its coordinates $x$ and $y$."
  constructor
    r"Creates a chromaticity from its coordinates $x$ and $y$ without checking them."
```

with the declaration, the name that it takes in its package after {lit}`as`, where it is another
than its own, as {lit}`export_api CategoryTheory.coyoneda as "exponentFunctor"`, the
documentation comment that it takes in the package of every target as a raw string literal, a
clause for every binder or field with the name that it takes there, as {lit}`(V → "State")`, where
it is another than its own, and its documentation comment, then, for every function that the
translator derives from the declaration, the word of its role, {lit}`schema`, {lit}`constructor`,
{lit}`primitiveConstructor`, {lit}`guard`, {lit}`effectConstructor`, {lit}`axioms`,
{lit}`instance`, or {lit}`effect`, in that order, and the documentation comment that the function
takes in TypeScript, where {lit}`primitiveConstructor` is the constructor that builds every value
of a bundled structure that no other declaration labels and of every bundled structure that
applies it, {lit}`guard` the function that tells such a value, {lit}`effectConstructor` the
constructor of a kind of system in a monad at the monad of Effect, and {lit}`effect` a function in
a monad at the monad of Effect, and last, for every target where the declaration differs from every
other target, {lit}`for` and the word of the target, the name that the declaration takes in the
package of the target after {lit}`as`, and the roles of the functions that the target leaves out
after {lit}`omit`, as {lit}`for effect as "exponent"` or {lit}`for effect omit instance`. In short,
the command takes the form

```
export_api <declaration> [as <name>] [<comment>]
  (<binder> [→ <name>] [<comment>])*
  (<role> <comment>)*
  (for <target> [as <name>] [omit <role>+])*
```

with brackets around what a declaration may leave out, {lit}`*` after what it may repeat, and
{lit}`+` after what it repeats at least once, {lit}`<comment>` a raw string literal, {lit}`<name>`
a string, {lit}`<role>` one of {lit}`schema`, {lit}`constructor`, {lit}`primitiveConstructor`,
{lit}`guard`, {lit}`effectConstructor`, {lit}`axioms`, {lit}`instance`, and {lit}`effect`, in that
order after the clauses, and {lit}`<target>` the word of a target, {lit}`effect` alone today.

The module defines as well the command {lit}`name_api`, which gives the binders and the fields of a
declaration the names that they take in every package of one target, as
{lit}`name_api CategoryTheory.Functor for effect (obj → "Endofunctor")`. A binder or a field without
such a name keeps the name of the theory, and the name of a clause of {lit}`export_api` stands
before the name of the target.

## Implementation Notes

The command gives a declaration its counterpart in the packages by hand rather than every
declaration of a library, so a declaration that the theory alone needs, such as a data table
licensed otherwise than the packages, stays out of the packages. It lies in a module of the binding
under {lit}`Binding` and the directory of the package, such as
{lit}`Binding/Simulation/Coalgebra.lean`, apart from the module of the theory that declares the
declaration, so the theory names no target, and under no directory of a target, as it states the
export once for every target. It resolves
the declaration and checks every clause against the binders and the fields of the declaration as
the module compiles, so a renamed binder or a declaration that no module declares fails to
elaborate.

A type parameter or a field takes in TypeScript the term that names what it is, such as
{lit}`State` for the carrier of a coalgebra, {lit}`Endofunctor` for its functor, or
{lit}`structure` for its structure, rather than the letter or the abbreviation that the mathematics
gives it, such as {lit}`V`, {lit}`F`, or {lit}`str`, as the packages lie a layer above Effect,
whose own modules name a type lambda {lit}`F`. A clause that names no name keeps the name of the
binder or the field.

A declaration of Mathlib that a package takes, such as {lit}`CategoryTheory.Functor`, is exported
under its own name, and the design of the library places it in the package, or the module of the
binding that exports it where the design states no declaration, so the
theory forwards no declaration of Mathlib to give it a counterpart. A command that gives no comment
names a forward instead, an item of the catalog such as {lit}`Catalog.System.Coalgebra`, and exports
the declaration that the item forwards, with the first paragraph of the documentation of the item as
its comment and that of every field that no clause names as the comment of the field, so the item
states the comment once, for the editor and for every target. An item whose export needs nothing
more takes no command, as {module}`Translator.Lean.Export.Item` gives its export. Its name in the
package keeps the words of its name from the word that names its module, such as {lit}`comp` of
{lit}`CategoryTheory.Functor.comp` in the module {lit}`Functor`, and takes the name after
{lit}`as` where Mathlib names it otherwise than the work that the package follows, as
{lit}`exponentFunctor` for {lit}`CategoryTheory.coyoneda`, the functor of Mathlib that maps every
type to the functions from a type.

Every other declaration and every field that a package writes takes its comment from the command,
which requires the comment, and never from the documentation comment of the theory, as
the theory speaks of mathematics and a package to the developers who use it, even where the two
comments say the same. The comment is one for every target, written in the terms of a developer of
any language, TypeScript the first that the translator writes, and the editor shows it as what the
declaration is. A comment in TypeScript is a raw string literal rather than a documentation
comment of Lean, so it reads as the text that the translator writes into another language rather
than as the documentation of Lean code, and keeps every backslash of a formula unescaped; the syntax
refuses an ordinary string literal there, which would escape them. A comment in TypeScript cites no
work of its own, as it speaks in the terms of a developer rather than of a work, and the source
that the documentation of the declaration names gives the developer the source of the declaration.

A function that the translator derives from a declaration, such as the constructor of a structure,
takes its comment from the command as the declaration does, under the word of its role, as a person
tells a developer what the function does and a sentence that the translator composes from the names
of the declaration tells only what its type already names. A role takes one comment alone, and the
comments take the order that the translator writes their functions in, so every declaration lists
them alike. The command records a comment under any role, and the translator, which alone knows the
functions it derives from a declaration, refuses a declaration that lacks the comment of one of them
or gives a comment that no function takes. The words of the roles but {lit}`instance` are no
keywords, so a binder or a field of such a name still takes a clause, and a comment of a role
stands after the last clause without parentheses.

The clauses of a structure of Mathlib lie on the command of the structure itself, such as
{lit}`CategoryTheory.Endofunctor.Coalgebra`, or on the declaration that labels it, a declaration
whose value is the structure, as either is what TypeScript writes, so the translator finds the
clauses of a field by the label of its structure, which a structure that the binding exports is
itself.

A label that no other declaration labels the structure of, such as
{lit}`CategoryTheory.Endofunctor.Coalgebra`, takes the comments of a primitive constructor and of a
guard, as Effect writes a value that holds functions,
such as a schedule, by one constructor that gives it a brand and {lit}`pipe`, which every other
constructor calls, and tells it by the brand alone; every bundled structure that applies the
label, such as a Mealy machine, is built by the primitive constructor of the label, so it takes
neither.

The command states the export of a declaration once for every target, the declaration, its name,
its roles, and its comments, so the packages of every target hold the same declarations under the
same names, each in the casing of its target, and a clause of a target states only where the target
differs, which the command checks against the targets as the module compiles, so a clause of a
target that the translator lacks fails to elaborate. The translator, which alone knows the
functions it derives from a declaration, refuses a clause that omits a role whose function it never
derives, and a target refuses an omission of a function that its packages cannot leave out, rather
than writing the function regardless.

The command runs while a module compiles, so it lies in a meta section, and it writes into the
record of {module}`Translator.Lean.Export`, which it imports at both phases.
-/

public meta section

namespace Translator.Lean.Export.Command

/-- Gives the structure that a functor gives at every object and its fields, such as {name}`Prod`
with {name}`Prod.fst` and {name}`Prod.snd` for the product that the functor of binary products
gives, where it gives one, following the functors that a curried functor gives, with at most as
many steps as the fuel. -/
def objectFieldsOf : (fuel : Nat) → (functor type : Lean.Expr) → Lean.MetaM (List Lean.Name)
  | 0, _, _ => return []
  | fuel + 1, functor, type => do
  let type ← Lean.Meta.whnfR type
  let .const `CategoryTheory.Functor levels := type.getAppFn | return []
  Lean.Meta.withLocalDeclD `object (type.getArg! 0) fun object ↦ do
    let image := Lean.mkAppN (.const `CategoryTheory.Functor.obj levels)
      (type.getAppArgs ++ #[functor, object])
    let imageType ← Lean.Meta.inferType image
    if (← Lean.Meta.whnfR imageType).isAppOf `CategoryTheory.Functor then
      return ← objectFieldsOf fuel image imageType
    let .const structureName _ := (← Lean.Meta.whnfD image).getAppFn | return []
    let environment ← Lean.getEnv
    return if Lean.isStructure environment structureName then
      structureName :: (Lean.getStructureFields environment structureName).toList
    else []

/-- Gives the names that a declaration binds: the binders of its type, its fields and those of the
structure that it labels, the object that its definition names where its type is a functor, such as
{lit}`X` of {lit}`CategoryTheory.Limits.Types.binaryProductFunctor`, which maps every type
{lit}`X` to a functor, and the structure that the functor gives at every object with its fields,
such as {name}`Prod` with {name}`Prod.fst` and {name}`Prod.snd` for the product that the functor
gives. -/
def bindersOf (declaration : Lean.Name) : Lean.MetaM (List Lean.Name) := do
  let information ← Lean.getConstInfo declaration
  let environment ← Lean.getEnv
  let labelled := match information.value? with
    | some (.const name _) => [declaration, name]
    | _ => [declaration]
  let fields := labelled.flatMap fun structureName ↦
    if Lean.isStructure environment structureName then
      (Lean.getStructureFieldsFlattened environment structureName).toList
    else []
  -- The definition gives the object of a functor as a function, whose binder names the object.
  let objects ← Lean.Meta.forallTelescope information.type fun arguments body ↦ do
    let body ← Lean.Meta.whnfR body
    let .const `CategoryTheory.Functor levels := body.getAppFn | return []
    let functor := Lean.mkAppN (.const declaration (information.levelParams.map .param)) arguments
    let .lam name .. ← Lean.Meta.whnfD (Lean.mkAppN (.const `CategoryTheory.Functor.obj levels)
        (body.getAppArgs.push functor)) | return []
    return [name]
  -- A functor names the structure that it gives and its fields, such as the product of a functor of
  -- binary products, through at most two functors, as a curried functor gives a functor in turn.
  let objectFields ← Lean.Meta.forallTelescope information.type fun arguments body ↦
    objectFieldsOf 2
      (Lean.mkAppN (.const declaration (information.levelParams.map .param)) arguments) body
  return information.type.getForallBinderNames ++ fields ++ objects ++ objectFields

/-- Passes where a raw string literal follows and fails otherwise, reading nothing, so that a
comment in TypeScript is a raw string literal and never an ordinary one. -/
def rawStringAheadFn : Lean.Parser.ParserFn := fun context state ↦
  if context.get state.pos == 'r' then state else state.mkError "raw string literal"

/-- The parser that passes where a raw string literal follows, reading nothing. -/
def rawStringAhead : Lean.Parser.Parser := { fn := rawStringAheadFn }

/-- The formatter of {name}`rawStringAhead`, which writes nothing, as the parser reads nothing. -/
@[combinator_formatter rawStringAhead]
def rawStringAhead.formatter : Lean.PrettyPrinter.Formatter := pure ()

/-- The parenthesizer of {name}`rawStringAhead`, which adds nothing, as the parser reads nothing. -/
@[combinator_parenthesizer rawStringAhead]
def rawStringAhead.parenthesizer : Lean.PrettyPrinter.Parenthesizer := pure ()

/-- The syntax of a documentation comment in TypeScript, a raw string literal, which reads as the
text that the translator writes into TypeScript rather than as the documentation of Lean code, and
keeps every backslash of its formulas as written. -/
syntax typeScriptComment := rawStringAhead str

/-- The syntax of a clause of a binder or a field in TypeScript, with the name that it takes there
where it is another than its own, and its documentation comment. -/
syntax typeScriptClause := "(" ident (" → " str)? (ppSpace typeScriptComment)? ")"

/-- The syntax of the word that names the role of a function that the translator derives from a
declaration, such as its constructor. -/
syntax derivedRole := &"schema" <|> &"constructor" <|> &"primitiveConstructor" <|> &"guard" <|>
  &"effectConstructor" <|> &"axioms" <|> "instance" <|> &"effect"

/-- The syntax of the documentation comment in TypeScript of a function that the translator derives
from a declaration, after the word of its role. -/
syntax derivedComment := derivedRole ppSpace typeScriptComment

/-- The syntax of a clause that holds for one target alone: the word of the target, the name that
the declaration takes in the package of the target where it is another than the name that it takes
in every other, and the roles of the functions that the target leaves out. -/
syntax targetClause := "for " ident (&" as " str)? (" omit" (ppSpace derivedRole)+)?

/-- The syntax of the export of a declaration: the declaration, the name that it takes in its
package where it is another than its own, the documentation comment that it takes in TypeScript,
left out where the declaration is a forward, whose documentation gives the comment, the clauses of its binders and fields, the comments of the functions that the translator derives
from it, and the clauses that hold for one target alone. -/
syntax (name := exportApi) "export_api " ident (&" as " str)?
  (ppSpace typeScriptComment)? (ppSpace typeScriptClause)* (ppSpace derivedComment)*
  (ppSpace targetClause)* : command

/-- Gives the declaration that a forward names, an abbreviation whose value is the declaration, and
the first paragraph of the documentation of the forward on one line, or fails where the name is no
forward or its documentation is not in the environment. -/
def forwardedOf (identifier : Lean.Ident) (forward : Lean.Name) :
    Lean.MetaM (Lean.Name × String) := do
  let some (.const declaration _) := (← Lean.getConstInfo forward).value?
    | Lean.throwErrorAt identifier m!"`{forward}` takes a comment, as it forwards no declaration."
  let some documentation ← Lean.findDocString? (← Lean.getEnv) forward
    | Lean.throwErrorAt identifier m!"`{forward}` has no documentation in this environment, which \
        a module reads by `import all`."
  return (declaration, paragraphOf documentation)

/-- Gives the text of a documentation comment in TypeScript, the contents of its raw string
literal. -/
def textOf (comment : Lean.TSyntax ``typeScriptComment) : String :=
  (⟨comment.raw[0]⟩ : Lean.StrLit).getString

/-- Gives the role that the syntax of the word of a role names, or fails where it names none. -/
def roleOf (word : Lean.TSyntax ``derivedRole) : Lean.MetaM Derived := do
  -- The syntax of a role holds its word in a node of the word alone.
  let some role := Derived.order.find? (·.word == word.raw[0][0].getAtomVal)
    | Lean.throwErrorAt word "A role is one of `schema`, `constructor`, `primitiveConstructor`, \
        `guard`, `effectConstructor`, `axioms`, `instance`, and `effect`."
  return role

/-- Gives the target that a word names, or fails where it names none. -/
def targetOf (word : Lean.Ident) : Lean.MetaM Target := do
  let words := ", ".intercalate (Target.all.map (s!"`{·.word}`"))
  let some target := Target.all.find? (·.word == word.getId.toString)
    | Lean.throwErrorAt word m!"`{word.getId}` names no target, which is one of {words}."
  return target

/-- Gives the clause of a target that the syntax of the clause states, refusing a word that names
no target, a clause with neither a name nor an omission, and a role that the clause omits twice. -/
def targetClauseOf (clause : Lean.TSyntax ``targetClause) : Lean.MetaM TargetClause := do
  let `(targetClause| for $word:ident $[as $name?]? $[omit $roles*]?) := clause
    | Lean.throwErrorAt clause "A clause of a target takes the word of the target, the name that \
        the declaration takes there, and the roles that the target leaves out."
  let target ← targetOf word
  let omitted ← (roles.getD #[]).toList.mapM roleOf
  if name?.isNone && omitted.isEmpty then
    Lean.throwErrorAt clause m!"The clause of `{target.word}` takes a name or a role that it \
      omits."
  if omitted.eraseDups.length != omitted.length then
    Lean.throwErrorAt clause m!"The clause of `{target.word}` omits a role once alone."
  return { target, name := name?.map (·.getString), omitted }

/-- The command that gives a declaration its export, refusing a name that names no declaration, a
declaration without a comment that forwards none, a declaration that the binding exports already, a name that the declaration does not bind, a clause
with neither a name nor a comment, a second clause of one binder or field, a second comment of one
role, a comment out of the order of the roles, and a second clause of one target. -/
@[command_elab exportApi]
def elaborateExport : Lean.Elab.Command.CommandElab := fun command ↦ do
  let `(export_api $identifier:ident $[as $name?]? $[$comment?:typeScriptComment]? $clauses*
      $derivedComments:derivedComment* $targetClauses:targetClause*) := command
    | Lean.Elab.throwUnsupportedSyntax
  -- The export records the name of its declaration alone, so no public declaration depends on it.
  Lean.Elab.Command.liftTermElabM <| Lean.withoutExporting do
  let named ← Lean.Elab.realizeGlobalConstNoOverloadWithInfo identifier
  -- An export records the name of its declaration alone, which `lake shake` sees in no constant.
  Lean.recordExtraModUseFromDecl named (isMeta := false)
  -- A forward exports the declaration that it names, so the export keeps the name of Mathlib.
  let (declaration, comment) ← match comment? with
    | some comment => pure (named, textOf comment)
    | none => forwardedOf identifier named
  if isExported (← Lean.getEnv) declaration then
    Lean.throwErrorAt identifier m!"`{declaration}` has an export already."
  let binders ← bindersOf declaration
  let clauses ← clauses.toList.mapM fun (clause : Lean.TSyntax ``typeScriptClause) ↦ do
    let `(typeScriptClause| ($binder:ident $[→ $name?]? $[$fieldComment?]?)) := clause
      | Lean.throwErrorAt clause "A clause in TypeScript takes a binder or a field, the name that \
          it takes there, and its comment."
    unless binders.contains binder.getId do
      Lean.throwErrorAt binder m!"`{binder.getId}` is neither a binder nor a field of \
        `{declaration}`."
    if name?.isNone && fieldComment?.isNone then
      Lean.throwErrorAt clause m!"The clause of `{binder.getId}` takes a name or a comment in \
        TypeScript."
    return ({
      binder := binder.getId
      name := (name?.map (·.getString)).getD binder.getId.toString
      comment := fieldComment?.map textOf } : Clause)
  let derived ← derivedComments.toList.mapM fun (derivedComment : Lean.TSyntax ``derivedComment) ↦ do
    let `(derivedComment| $word:derivedRole $text:typeScriptComment) := derivedComment
      | Lean.throwErrorAt derivedComment "A comment of a function that the translator derives \
          takes the word of its role and its text."
    return (word, ← roleOf word, textOf text)
  -- The comments take the order that the translator writes their functions in, so every
  -- declaration lists them alike.
  derived.zipIdx.forM fun ((word, role, _), index) ↦ do
    let earlier := (derived.take index).map (·.2.1)
    if earlier.contains role then
      Lean.throwErrorAt word m!"`{role.word}` takes one comment alone."
    let position := Derived.order.idxOf
    if let some later := earlier.find? (position · > position role) then
      Lean.throwErrorAt word m!"`{role.word}` stands before `{later.word}`, as the comments take \
        the order `schema`, `constructor`, `primitiveConstructor`, `guard`, \
        `effectConstructor`, `axioms`, `instance`, and `effect`."
  let named := clauses.map (·.binder)
  if named.eraseDups.length != named.length then
    Lean.throwError "A binder or a field takes one clause alone."
  -- A forward takes the documentation of every field that no clause names from the declaration that
  -- it names, as it takes its own comment from its documentation.
  let documented ← if comment?.isSome then pure []
    else documentedFieldsOf (← Lean.getEnv) declaration
  let clauses := clauses ++ documented.filter fun (clause : Clause) ↦ !named.contains clause.binder
  let targetClauses ← targetClauses.toList.mapM fun clause ↦ targetClauseOf clause
  let targets := targetClauses.map (·.target)
  if targets.eraseDups.length != targets.length then
    Lean.throwError "A target takes one clause alone."
  Lean.modifyEnv (exportExtension.addEntry · {
    declaration
    exportedName := name?.map (·.getString)
    comment
    clauses
    derived := derived.map fun (_, role, text) ↦ (role, text)
    targetClauses })

/-- The syntax of the name that a target gives a binder or a field. -/
syntax targetNameClause := "(" ident " → " str ")"

/-- The syntax of the names that a target gives the binders and the fields of a declaration: the
declaration, the word of the target, and a clause for every name. -/
syntax (name := nameApi) "name_api " ident " for " ident (ppSpace targetNameClause)+ : command

/-- The command that gives the binders and the fields of a declaration the names that they take in a
target, refusing a name that names no declaration, a word that names no target, a name that the
declaration does not bind, and a second name of one binder or field in one target. -/
@[command_elab nameApi]
def elaborateNames : Lean.Elab.Command.CommandElab := fun command ↦ do
  let `(name_api $identifier:ident for $word:ident $clauses:targetNameClause*) := command
    | Lean.Elab.throwUnsupportedSyntax
  Lean.Elab.Command.liftTermElabM <| Lean.withoutExporting do
  let declaration ← Lean.Elab.realizeGlobalConstNoOverloadWithInfo identifier
  -- A name records the name of its declaration alone, which `lake shake` sees in no constant.
  Lean.recordExtraModUseFromDecl declaration (isMeta := false)
  let target ← targetOf word
  let binders ← bindersOf declaration
  clauses.toList.forM fun (clause : Lean.TSyntax ``targetNameClause) ↦ do
    let `(targetNameClause| ($binder:ident → $name:str)) := clause
      | Lean.throwErrorAt clause "A name of a target takes a binder or a field and its name."
    unless binders.contains binder.getId do
      Lean.throwErrorAt binder m!"`{binder.getId}` is neither a binder nor a field of \
        `{declaration}`."
    if (targetNamesOf (← Lean.getEnv)).any fun named ↦ named.target == target &&
        named.declaration == declaration && named.binder == binder.getId then
      Lean.throwErrorAt binder m!"`{binder.getId}` of `{declaration}` has a name in \
        `{target.word}` already."
    Lean.modifyEnv (targetNameExtension.addEntry ·
      { target, declaration, binder := binder.getId, name := name.getString })

end Translator.Lean.Export.Command
