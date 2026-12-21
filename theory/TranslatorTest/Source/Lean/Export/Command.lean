module

meta import Translator.Source.Lean.Export
import Translator.Source.Lean.Export.Command

/-!
# Command

The module defines the checks of the command {lit}`export_api`. The command marks the
declaration that takes an export and leaves every other declaration unmarked,
exports a declaration of another module, under the name that it gives after {lit}`as` or else under
none, gives the declaration the comment that the command requires, names the binder and the field that a clause names and gives the field its comment, keeps
the name of a field whose clause names none, and gives the fields of a structure through the
declaration that labels it. It refuses a name that names no declaration, a name that is neither a
binder nor a field of the declaration, a clause with neither a name nor a comment, two clauses of
one field, and a second export. The command {lit}`name_api` names a field in a target, where no
clause names it, and refuses a second name of one field, a name of no field, and a word that names no
target. The command {lit}`comment_api` gives the function of a role its comment in a target, where
the export gives none, and refuses a second comment of one role. The command {lit}`export_api`
records the comment that a function the translator derives from the declaration takes under
each of the roles {lit}`schema`, {lit}`constructor`, {lit}`primitiveConstructor`, {lit}`guard`,
{lit}`axioms`, and {lit}`instance`, and none where the command gives none, still takes a clause for
a field named as a role, and refuses a second comment of one role and a comment out of the order of
the roles. The command records the name and the omitted roles that the clause of a target gives,
the name in place of the name in every target, and refuses a word that names no target, a clause
with neither a name nor an omission, a role omitted twice, and two clauses of one target.
-/

public section

open Translator Translator.Source.Lean

/-- The declaration that the checks give a counterpart in TypeScript. -/
def markedDeclaration : Nat := 0

export_api markedDeclaration
  r"The declaration that the checks mark."

/-- The declaration that the checks leave unmarked. -/
def unmarkedDeclaration : Nat := 0

export_api Nat.succ
  r"The successor of a natural number, which another module declares."
  (n → "number")

export_api Nat.pred as "predecessor"
  r"The predecessor of a natural number, which another module declares and names otherwise."

/-- info: (true, false, true, none, some "predecessor") -/
#guard_msgs in
#eval show Lean.CoreM (Bool × Bool × Bool × Option String × Option String) from do
  let environment ← Lean.getEnv
  return (Export.isExported environment ``markedDeclaration,
    Export.isExported environment ``unmarkedDeclaration,
    Export.isExported environment ``Nat.succ,
    Export.exportedNameOf? environment .effect ``Nat.succ,
    Export.exportedNameOf? environment .effect ``Nat.pred)

/-- The structure whose fields the checks name in a target. -/
structure Drawer where
  /-- The depth of the drawer. -/
  depth : Nat
  /-- The width of the drawer. -/
  width : Nat
  /-- The height of the drawer. -/
  height : Nat

export_api Drawer
  r"A drawer of a desk."
  (width → "Breadth"
    r"The breadth of the drawer.")
  (height
    r"The height of the drawer.")

name_api Drawer for effect
  (depth → "Length")
  (width → "Span")

/--
info: [(none, some "Drawer.depth"), (some "The breadth of the drawer.", some "Breadth"),
  (some "The height of the drawer.", some "height")]
-/
#guard_msgs in
#eval show Lean.CoreM (List (Option String × Option String)) from do
  let environment ← Lean.getEnv
  return [`depth, `width, `height].map fun field ↦
    ((Export.fieldClauseOf? environment ``Drawer field).bind (·.comment),
      Export.fieldNameOf? environment ``Drawer field)

-- A target puts its name in place of the full name of the theory that the core holds, after the name
-- of a parameter as well, and leaves every other name as it stands.
/-- info: ["Length", "FirstLength", "Breadth", "height"] -/
#guard_msgs in
#eval show Lean.CoreM (List String) from do
  return ["Drawer.depth", "FirstDrawer.depth", "Breadth", "height"].map
    (Export.targetNameOf (← Lean.getEnv) .effect)

/-- info: [("depth", "Length"), ("width", "Breadth"), ("height", "height")] -/
#guard_msgs in
#eval show Lean.CoreM (List (String × String)) from do
  let environment ← Lean.getEnv
  return ((Export.exportsOf environment).filter (·.declaration == ``Drawer)).flatMap fun exported ↦
    (Export.namedClausesOf environment exported).map fun clause ↦
      (clause.binder.toString, clause.name)

/-- error: `depth` of `Drawer` has a name in `effect` already. -/
#guard_msgs in
name_api Drawer for effect (depth → "Reach")

/-- error: `weight` is neither a binder nor a field of `Drawer`. -/
#guard_msgs in
name_api Drawer for effect (weight → "Mass")

/-- error: `rust` names no target, which is one of `effect`. -/
#guard_msgs in
name_api Drawer for rust (height → "tallness")

comment_api Drawer for effect
  constructor
    r"Creates a drawer."

/-- info: (some "Creates a drawer.", none) -/
#guard_msgs in
#eval show Lean.CoreM (Option String × Option String) from do
  let environment ← Lean.getEnv
  return (Export.derivedCommentOf? environment ``Drawer .constructor,
    Export.derivedCommentOf? environment ``Drawer .schema)

/-- error: `constructor` of `Drawer` has a comment in `effect` already. -/
#guard_msgs in
comment_api Drawer for effect
  constructor
    r"Creates another drawer."

/-- error: `markedDeclaration` has an export already. -/
#guard_msgs in
export_api markedDeclaration
  r"The declaration that the checks mark again."

/-- error: Unknown constant `missingDeclaration` -/
#guard_msgs in
export_api missingDeclaration
  r"The declaration that no module declares."

/-- The structure whose field of items the checks name and comment. -/
structure Shelf where
  /-- The type of the items on the shelf. -/
  Item : Type
  /-- The type of the labels of the shelf. -/
  Label : Type

export_api Shelf
  r"A shelf of books."
  (Item → "Book"
    r"The type of the books on the shelf.")

/-- The declaration that labels the shelf and names its field of labels. -/
abbrev Cabinet := Shelf

export_api Cabinet
  r"The declaration that labels the shelf and names its field of labels."
  (Label → "Tag")

/-- The structure whose binder of the type of its slots the checks name. -/
structure Rack (S : Type) where
  /-- The slot that the rack holds. -/
  slot : S

export_api Rack
  r"The structure whose binder of the type of its slots the checks name."
  (S → "Slot")

/-- The structure whose field keeps its name in TypeScript. -/
structure Crate where
  /-- The content of the crate. -/
  content : Nat

export_api Crate
  r"The structure whose field keeps its name in TypeScript."
  (content
    r"The content of the crate.")

/--
info: (some "A shelf of books.", some "Book", some "The type of the books on the shelf.", some "Tag", none, some "Slot",
  some "content")
-/
#guard_msgs in
#eval show Lean.CoreM (Option String × Option String × Option String × Option String ×
    Option String × Option String × Option String) from do
  let environment ← Lean.getEnv
  return (Export.commentOf? environment ``Shelf,
    (Export.fieldClauseOf? environment ``Shelf `Item).map (·.name),
    (Export.fieldClauseOf? environment ``Shelf `Item).bind (·.comment),
    (Export.fieldClauseOf? environment ``Shelf `Label).map (·.name),
    (Export.fieldClauseOf? environment ``Shelf `Label).bind (·.comment),
    Export.nameOf? environment ``Rack `S,
    (Export.fieldClauseOf? environment ``Crate `content).map (·.name))

/-- error: `Item` is neither a binder nor a field of `unmarkedDeclaration`. -/
#guard_msgs in
export_api unmarkedDeclaration
  r"The declaration that the checks leave unmarked."
  (Item → "Mark")

/-- The structure whose clauses the checks refuse. -/
structure Single where
  /-- The value of the structure. -/
  value : Nat

/-- error: The clause of `value` takes a name or a comment in TypeScript. -/
#guard_msgs in
export_api Single
  r"The structure whose clauses the checks refuse."
  (value)

/-- error: A binder or a field takes one clause alone. -/
#guard_msgs in
export_api Single
  r"The structure whose clauses the checks refuse."
  (value → "first")
  (value → "second")

/-- The structure that the checks give a counterpart in TypeScript. -/
structure Point where
  /-- The coordinate of the point. -/
  coordinate : Nat

export_api Point
  r"A point by its coordinate $\bar{c}$, which keeps every backslash as written."
  (coordinate
    r"The coordinate of the point.")

/--
info: (some "A point by its coordinate $\\bar{c}$, which keeps every backslash as written.",
  some "The coordinate of the point.")
-/
#guard_msgs in
#eval show Lean.CoreM (Option String × Option String) from do
  let environment ← Lean.getEnv
  return (Export.commentOf? environment ``Point,
    (Export.fieldClauseOf? environment ``Point `coordinate).bind (·.comment))

/-- The structure whose field takes the name of a role and whose derived functions the checks
comment under every role. -/
structure Form where
  /-- The schema of the form. -/
  schema : Nat

export_api Form
  r"A form by its schema."
  (schema
    r"The schema that the form follows.")
  schema
    r"A schema of a form, which decodes the schema that the form follows."
  constructor
    r"Creates a form from its schema $\bar{s}$, which keeps every backslash as written."
  primitiveConstructor
    r"Creates a form of any kind from its fields."
  guard
    r"Tells whether a value is a form."
  axioms
    r"Gives the axioms of a form as predicates."
  instance
    r"Gives the instance of a form."

/--
info: (some "The schema that the form follows.", some "A schema of a form, which decodes the schema that the form follows.",
  some "Creates a form from its schema $\\bar{s}$, which keeps every backslash as written.",
  some "Creates a form of any kind from its fields.", some "Tells whether a value is a form.",
  some "Gives the axioms of a form as predicates.", some "Gives the instance of a form.", none)
-/
#guard_msgs in
#eval show Lean.CoreM (Option String × Option String × Option String × Option String ×
    Option String × Option String × Option String × Option String) from do
  let environment ← Lean.getEnv
  return ((Export.fieldClauseOf? environment ``Form `schema).bind (·.comment),
    Export.derivedCommentOf? environment ``Form .schema,
    Export.derivedCommentOf? environment ``Form .constructor,
    Export.derivedCommentOf? environment ``Form .primitiveConstructor,
    Export.derivedCommentOf? environment ``Form .guard,
    Export.derivedCommentOf? environment ``Form .axioms,
    Export.derivedCommentOf? environment ``Form .instance,
    Export.derivedCommentOf? environment ``Point .constructor)

/-- error: `constructor` takes one comment alone. -/
#guard_msgs in
export_api unmarkedDeclaration
  r"The declaration that the checks leave unmarked."
  constructor
    r"Creates the declaration."
  constructor
    r"Creates the declaration once more."

/-- error: `schema` stands before `constructor`, as the comments take the order `schema`, `constructor`, `primitiveConstructor`, `guard`, `effectConstructor`, `axioms`, `instance`, and `effect`. -/
#guard_msgs in
export_api unmarkedDeclaration
  r"The declaration that the checks leave unmarked."
  constructor
    r"Creates the declaration."
  schema
    r"A schema of the declaration."

export_api Nat.add as "sum"
  r"The sum of two natural numbers, which takes another name in Effect."
  for effect as "plus" omit instance

export_api Nat.mul
  r"The product of two natural numbers, whose clause of Effect omits a role alone."
  for effect omit schema constructor

/-- info: (some "plus", ["instance"], none, ["schema", "constructor"], []) -/
#guard_msgs in
#eval show Lean.CoreM (Option String × List String × Option String × List String × List String)
    from do
  let environment ← Lean.getEnv
  return (Export.exportedNameOf? environment .effect ``Nat.add,
    (Export.omittedOf environment .effect ``Nat.add).map (·.word),
    Export.exportedNameOf? environment .effect ``Nat.mul,
    (Export.omittedOf environment .effect ``Nat.mul).map (·.word),
    (Export.omittedOf environment .effect ``Nat.succ).map (·.word))

/-- error: `rust` names no target, which is one of `effect`. -/
#guard_msgs in
export_api unmarkedDeclaration
  r"The declaration that the checks leave unmarked."
  for rust omit constructor

/-- error: The clause of `effect` takes a name or a role that it omits. -/
#guard_msgs in
export_api unmarkedDeclaration
  r"The declaration that the checks leave unmarked."
  for effect

/-- error: The clause of `effect` omits a role once alone. -/
#guard_msgs in
export_api unmarkedDeclaration
  r"The declaration that the checks leave unmarked."
  for effect omit constructor constructor

/-- error: A target takes one clause alone. -/
#guard_msgs in
export_api unmarkedDeclaration
  r"The declaration that the checks leave unmarked."
  for effect as "first"
  for effect as "second"
