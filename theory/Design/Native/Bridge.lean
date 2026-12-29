/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Design.Native.Interface
public import Lean.Meta.InferType
public import Lean.Structure
public import Translator.Source.Lean.Source

import Lean.AddDecl
import Lean.Compiler.ExportAttr

/-!
# Bridge

The module defines the bridge of a library into C: a definition of Lean for every function that the
library exports, and for every constructor, every field, and the number of the constructor of every
type that such a function takes or gives, each compiled by Lean under the name of its function of C.

## Implementation Notes

The bridge is code of Lean, so the compiler of Lean alone decides how a value lies in memory, and a
change of that layout changes the bridge with it. A definition that Lean exports into C takes over
every argument, so one rule of ownership holds of every function of the bridge.

The field of a constructor is read by cases on the value, and the cases of the other constructors
follow from {name}`False`, which the unsafe axiom {name}`lcProof` gives, so Lean compiles the field
to a bare read. A caller asks for the number of the constructor first, as Lean checks no constructor
there.

A type crosses where every value of it is one of finitely many constructors applied to values that
cross. A function, a type, and a proof do not, and neither does a value of a type that its function
leaves open. The program refuses a library that exports a function over any of these, with every
reason at once.
-/

public section

namespace Design.Native

open Translator.Core (Documentation)
open Translator.Source.Lean

/-- The state of the building of a bridge. -/
structure Bridge where
  /-- The name of the library. -/
  library : String
  /-- The exports of the library, each with the path of its module. -/
  exports : List (Export × String)
  /-- The types that the bridge defines, each with the type of Lean that it is. -/
  definitions : Array (Lean.Expr × Definition) := #[]
  /-- The functions of the library that the bridge defines. -/
  functions : Array Function := #[]
  /-- The definitions of Lean that the bridge holds. -/
  declarations : Array Lean.Name := #[]

/-- A computation that adds to a bridge. -/
abbrev BridgeM := StateRefT Bridge Lean.MetaM

/-- The types that Lean lays out by themselves, whose values no constructor of theirs makes. -/
def builtinTypes : List Lean.Name :=
  [``Float, ``Float32, ``Char, ``UInt8, ``UInt16, ``UInt32, ``UInt64, ``USize, ``Int8, ``Int16,
    ``Int32, ``Int64, ``ISize, ``Array, ``ByteArray, ``FloatArray, ``Task, ``Thunk]

/-- Tells whether a text is an identifier of C and of TypeScript alike. -/
def isIdentifier (text : String) : Bool :=
  match text.toList with
  | [] => false
  | first :: rest => (first.isAlpha || first == '_') && rest.all fun character ↦
      character.isAlphanum || character == '_'

/-- Gives the last word of a name, or refuses one that C holds no identifier for. -/
def wordOf (name : Lean.Name) : BridgeM String := do
  let .str _ word := name.eraseMacroScopes | Lean.throwError m!"`{name}` has no name in C."
  unless isIdentifier word do Lean.throwError m!"`{name}` has no name in C."
  return word

/-- Gives the function of C of the words of its name, after the name of the library. -/
def symbolOf (words : List String) : BridgeM String := do
  return "_".intercalate ((← get).library :: words)

/-- Defines a function of the bridge by its name in C and compiles it. -/
def define (symbol : String) (value : Lean.Expr) (safety : Lean.DefinitionSafety := .safe) :
    BridgeM Unit := do
  let name := `Design.Native.Bridge |>.str symbol
  if (← get).declarations.contains name then
    Lean.throwError m!"The library gives two functions of C the name `{symbol}`."
  let value ← Lean.instantiateMVars value
  Lean.addDecl (.defnDecl
    { Lean.mkDefinitionValEx name [] (← Lean.Meta.inferType value) value .opaque safety [name]
      with })
  match Lean.exportAttr.setParam (← Lean.getEnv) name (.mkSimple symbol) with
  | .ok environment => Lean.setEnv environment
  | .error reason => Lean.throwError reason
  Lean.compileDecls #[name] (logErrors := false)
  modify fun bridge ↦ { bridge with declarations := bridge.declarations.push name }

/-- Gives a function as it is and any other value as a function of the unit, as Lean compiles a value
that takes nothing to a variable of C, which holds the value once the library has started. -/
def ofUnit (value : Lean.Expr) : Lean.Expr :=
  if value.isLambda then value else .lam `unit (.const ``Unit []) value .default

/-- Gives the cases on a value of an inductive type at one type of results, given what the
constructor of each number makes of its fields. -/
def casesOf (info : Lean.InductiveVal) (levels : List Lean.Level) (parameters : Array Lean.Expr)
    (value result : Lean.Expr) (case : Nat → Array Lean.Expr → Lean.MetaM Lean.Expr) :
    Lean.MetaM Lean.Expr := do
  let motive := .lam `value (← Lean.Meta.inferType value) result .default
  let minors ← info.ctors.toArray.mapIdxM fun index constructor ↦ do
    let type ← Lean.Meta.instantiateForall
      ((← Lean.getConstInfo constructor).instantiateTypeLevelParams levels) parameters
    Lean.Meta.forallTelescope type fun fields _ ↦ do
      Lean.Meta.mkLambdaFVars fields (← case index fields)
  return Lean.mkAppN (.const (Lean.mkCasesOnName info.name)
    ((← Lean.Meta.getLevel result) :: levels)) (parameters ++ #[motive, value] ++ minors)

mutual

/-- Gives the type of the interface that a type of Lean crosses as, which the bridge defines where
it does not yet, or refuses with the reason. -/
partial def crossingOf (type : Lean.Expr) : BridgeM Crossing := do
  let type ← Lean.Meta.whnf type
  if type.isForall then Lean.throwError "A function does not cross into C."
  if type.isSort then Lean.throwError "A type does not cross into C."
  if ← Lean.Meta.isProp type then Lean.throwError "A proof does not cross into C."
  let .const name levels := type.getAppFn
    | Lean.throwError m!"A value of the type `{type}`, which the function leaves open, does not \
        cross into C."
  match name with
  | ``Nat => return .natural
  | ``Int => return .integer
  | ``Bool => return .boolean
  | ``String => return .string
  | _ =>
    if let some (_, definition) := (← get).definitions.find? (·.1 == type) then
      return .defined definition.name
    if name == ``Rat then rationalOf type
    else definedOf type name levels type.getAppArgs

/-- Defines the rational numbers, each made of a numerator and a denominator, which Lean reduces. -/
partial def rationalOf (type : Lean.Expr) : BridgeM Crossing := do
  let name := "Rational"
  let make ← symbolOf [name, "make"]
  define make (.const ``mkRat [])
  let fields ← [("numerator", ``Rat.num, "The numerator, whose sign is that of the number.",
      Crossing.integer),
    ("denominator", ``Rat.den, "The denominator, which is not 0.", .natural)].mapM
      fun (field, read, documentation, crossing) ↦ do
    let symbol ← symbolOf [name, field]
    define symbol (.const read [])
    return { name := field, documentation := some (.ofText documentation []), type := crossing
             symbol : Field }
  add type {
    name, form := .rational, module? := none
    documentation := .ofText "A rational number in lowest terms." []
    constructors := [{ name := "make", documentation := none, fields, symbol := make }]
    tag? := none }

/-- Defines an inductive type at its parameters, or refuses it with the reason. -/
partial def definedOf (type : Lean.Expr) (name : Lean.Name) (levels : List Lean.Level)
    (parameters : Array Lean.Expr) : BridgeM Crossing := do
  let environment ← Lean.getEnv
  let .inductInfo info ← Lean.getConstInfo name
    | Lean.throwError m!"The type `{type}` does not cross into C."
  if builtinTypes.contains name || Lean.isClass environment name || info.numIndices > 0 then
    Lean.throwError m!"The type `{type}` does not cross into C."
  let isStructure := Lean.isStructure environment name
  let form : Form := match name with
    | ``List => .list
    | ``Option => .option
    | ``Prod => .pair
    | _ => if isStructure then .record else .union
  let isExported := form matches .record | .union
  let exported := (← get).exports.find? (·.1.declaration == name)
  if isExported then
    if exported.isNone then
      Lean.throwError m!"No module of the library exports the type `{type}`."
    if info.isRec || !parameters.isEmpty then
      Lean.throwError m!"The type `{type}`, which is recursive or takes a type, does not cross \
        into C."
  -- An application of a type constructor takes the names of its arguments after its own.
  let arguments ← parameters.toList.mapM fun parameter ↦ return (← crossingOf parameter).name
  let word ← match exported.bind (·.1.exportedName) with
    | some given => pure given
    | none => wordOf name
  let word := "_".intercalate (word :: arguments)
  if (← get).definitions.any (·.2.name == word) then
    Lean.throwError m!"The library gives two types the name `{word}`."
  let documentation := match exported with
    | some (exported, _) => Source.documentationOf environment exported.comment name
    | none => .ofText (match form with
      | .list => s!"A list of values of the type `{arguments.headD ""}`."
      | .option => s!"A value of the type `{arguments.headD ""}`, or none."
      | _ => s!"A pair of values of the types `{"` and `".intercalate arguments}`.") []
  let definition : Definition := {
    name := word, form, module? := exported.map (·.2), documentation, constructors := []
    tag? := ← if info.ctors.length > 1 then some <$> symbolOf [word, "tag"] else pure none }
  -- A list stands in the bridge before its fields, as its rest is a list, and every other type after
  -- the types of its fields.
  if form matches .list then discard <| add type definition
  if let some tag := definition.tag? then
    if info.ctors.length > 256 then
      Lean.throwError m!"The type `{type}` has more than 256 constructors."
    define tag (← Lean.Meta.withLocalDeclD `value type fun value ↦ do
      Lean.Meta.mkLambdaFVars #[value] (← casesOf info levels parameters value (.const ``UInt8 [])
        fun index _ ↦ return .app (.const ``UInt8.ofNat []) (Lean.mkRawNatLit index)))
  let constructors ← info.ctors.mapIdxM fun index constructor ↦
    constructorOf type info levels parameters word isStructure index constructor
  modify fun bridge ↦ { bridge with
    definitions := bridge.definitions.filter (·.2.name != word) }
  add type { definition with constructors }

/-- Defines the functions that make a value of a constructor and read its fields. -/
partial def constructorOf (type : Lean.Expr) (info : Lean.InductiveVal) (levels : List Lean.Level)
    (parameters : Array Lean.Expr) (word : String) (isStructure : Bool) (index : Nat)
    (constructor : Lean.Name) : BridgeM Constructor := do
  let environment ← Lean.getEnv
  let applied := Lean.mkAppN (.const constructor levels) parameters
  -- A structure has a single constructor, whose name says nothing beside that of the structure.
  let name ← if isStructure then pure "make" else wordOf constructor
  let symbol ← symbolOf [word, name]
  let fields ← Lean.Meta.forallTelescope (← Lean.Meta.inferType applied) fun fields _ ↦ do
    fields.toList.mapIdxM fun position field ↦ do
      let declaration ← field.fvarId!.getDecl
      let fieldType := declaration.type
      if ← Lean.Meta.isProp fieldType then
        Lean.throwError m!"The type `{type}` holds the proof `{declaration.userName}`, which no \
          value from beside Lean gives."
      if fieldType.hasAnyFVar fun fvar ↦ fields.any (·.fvarId! == fvar) then
        Lean.throwError m!"The type of the field `{declaration.userName}` of `{type}` depends on \
          another field."
      let clause := Export.fieldClauseOf? environment info.name declaration.userName
      let fieldName ← match clause with
        | some clause => pure clause.name
        | none => wordOf declaration.userName
      let crossing ← crossingOf fieldType
      let symbol ← symbolOf (word :: (if isStructure then [] else [name]) ++ [fieldName])
      -- The comment of the design, or else that of the theory.
      let documentation ← match Source.fieldCommentOf environment info.name declaration.userName with
        | .ok documentation => pure (some documentation)
        | .error _ => pure ((← Source.textWithoutSourcesOf?
          (info.name ++ declaration.userName)).map (Documentation.ofText · []))
      let read ← Lean.Meta.withLocalDeclD `value type fun value ↦ do
        Lean.Meta.mkLambdaFVars #[value] (← casesOf info levels parameters value fieldType
          fun other others ↦ do
            if other == index then return others[position]!
            return Lean.mkApp2 (.const ``False.elim [← Lean.Meta.getLevel fieldType]) fieldType
              (.app (.const ``lcProof []) (.const ``False [])))
      return ({ name := fieldName, documentation, type := crossing, symbol : Field }, read)
  define symbol (← ofUnit <$> Lean.Meta.forallTelescope (← Lean.Meta.inferType applied)
    fun fields _ ↦ Lean.Meta.mkLambdaFVars fields (Lean.mkAppN applied fields))
  -- The case of another constructor is unreachable, which Lean holds as an unsafe value.
  for (field, read) in fields do
    define field.symbol read (if info.ctors.length > 1 then .unsafe else .safe)
  return {
    name, symbol, fields := fields.map (·.1)
    documentation := (← Source.textWithoutSourcesOf? constructor).map (.ofText · []) }

/-- Adds a type to the bridge and gives it as a type of the interface. -/
partial def add (type : Lean.Expr) (definition : Definition) : BridgeM Crossing := do
  modify fun bridge ↦ { bridge with
    definitions := bridge.definitions.push (type, definition) }
  return .defined definition.name

end

/-- Defines the function of an export, a function of Lean or a value, which takes the unit. -/
def functionOf (exported : Export) (module : String) (info : Lean.ConstantInfo) :
    BridgeM Function := do
  let constant := Lean.Expr.const info.name (info.levelParams.map fun _ ↦ .zero)
  let name ← match exported.exportedName with
    | some given => pure given
    | none => wordOf info.name
  let symbol ← symbolOf ((module.splitOn "/") ++ [name])
  let (parameters, result, value) ← Lean.Meta.forallTelescopeReducing
      (← Lean.Meta.inferType constant) fun arguments result ↦ do
    let parameters ← arguments.toList.mapIdxM fun index argument ↦ do
      let declaration ← argument.fvarId!.getDecl
      let binder := declaration.userName.eraseMacroScopes
      let word := ((exported.clauses.find? (·.binder == binder)).map (·.name)).getD
        (binder.toString (escape := false))
      return (if isIdentifier word then word else s!"argument{index + 1}",
        ← crossingOf declaration.type)
    return (parameters, ← crossingOf result,
      ofUnit (← Lean.Meta.mkLambdaFVars arguments (Lean.mkAppN constant arguments)))
  define symbol value
  let environment ← Lean.getEnv
  return {
    module, name, parameters, result, symbol
    documentation := Source.documentationOf environment exported.comment info.name }

/-- Adds an export of the library to the bridge: a type, a function, or a value, and nothing for a
theorem, as a theorem leaves nothing to run. -/
def addExport (exported : Export) (module : String) : BridgeM Unit := do
  let info ← Lean.getConstInfo exported.declaration
  if Lean.wasOriginallyTheorem (← Lean.getEnv) info.name || (← Lean.Meta.isProp info.type) then
    return
  if info matches .inductInfo _ then
    discard <| crossingOf (.const info.name (info.levelParams.map fun _ ↦ .zero))
  else
    let function ← functionOf exported module info
    modify fun bridge ↦ { bridge with functions := bridge.functions.push function }

/-- Builds the bridge of a library, given its name and its exports, each with the path of its
module, and gives the interface of the library with the definitions of Lean that the bridge holds,
which the environment holds as well. It fails with the reason of every export that does not cross. -/
def bridgeOf (library : String) (exports : List (Export × String)) :
    Lean.MetaM (Interface × Array Lean.Name) := do
  let build : BridgeM (List Lean.MessageData) := exports.filterMapM fun (exported, module) ↦ do
    try
      addExport exported module
      return none
    catch error => return some m!"`{exported.declaration}`: {error.toMessageData}"
  let (refusals, bridge) ← build.run { library, exports }
  unless refusals.isEmpty do
    Lean.throwError m!"Lean compiles no library `{library}` for C.\n\
      {Lean.MessageData.joinSep refusals "\n"}"
  return ({ library, definitions := bridge.definitions.toList.map (·.2)
            functions := bridge.functions.toList }, bridge.declarations)

end Design.Native
