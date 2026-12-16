/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Lean.Meta.WHNF
public import Translator.Lean.Reify

import Translator.Core.Carrier
import Translator.Lean.Reify.Kind

/-!
# Basic

The module defines what the reading of a declaration of every kind shares: the type parameters of a
declaration with their defaults, the object of a curried functor, the fields of the type of the
functors, the laws of a class of functors, the signature of a function at every monad that it is
written at, the tree of a functor, and the subject of a reading, the declaration with the
documentation that the records of the theory give it.

## Implementation Notes

A category that is a parameter takes the category of types, as a target has no category but its
types and its functions, so the theory names a declaration of Mathlib as it stands and the reading
fixes the category.
-/

public section

namespace Translator.Lean

/-- Runs a computation on the object of a curried functor at a type parameter, the functor on types
that the curried functor gives, with the parameter named as the command {lit}`export_api` of
the declaration names it or else as the definition of the curried functor names its object, and
with the parameter taken by {lit}`Opposite.op` where the curried functor maps the opposite of the
types, given the declaration and the type of the curried functor, or refuses where the definition
names no object. -/
def curriedObjectOf {m : Type → Type} [Monad m] [MonadControlT Lean.MetaM m]
    [MonadLiftT Lean.MetaM m] {α : Type} (rules : List Translator.Lean.Rule) (declaration : Lean.Name)
    (functor functorType : Lean.Expr) (computation : Lean.Expr → Lean.Expr → m α) : m α := do
  let (.const _ levels, some source) := (functorType.getAppFn, functorType.getAppArgs[0]?)
    | monadLift (Lean.throwError (Refusal.render (.noFunctorType functorType)) : Lean.MetaM α)
  let objectConstant ← monadLift (structuralConstantOf rules .functorObject)
  let object := Lean.mkAppN (.const objectConstant levels) (functorType.getAppArgs ++ #[functor])
  -- The definition gives the object as a function, whose binder names the object.
  let .lam binder .. ← monadLift (Lean.Meta.whnfD object : Lean.MetaM Lean.Expr)
    | monadLift (Lean.throwError (Refusal.render (.noObject functor)) : Lean.MetaM α)
  let environment ← monadLift (Lean.getEnv : Lean.MetaM Lean.Environment)
  let name := match Export.nameOf? environment declaration binder with
    | some parameter => .mkSimple parameter
    | none => binder
  -- An object of the opposite of the types is a type, which the object of the opposite that it
  -- gives takes into the opposite.
  match source with
  | .app (.const opposite oppositeLevels) type =>
    if Rule.isStructural rules .opposite opposite then
      let toOpposite ← monadLift (structuralConstantOf rules .toOpposite)
      Lean.Meta.withLocalDeclD name type fun parameter ↦
        computation parameter
          (Lean.mkApp object (Lean.mkApp2 (.const toOpposite oppositeLevels) type parameter))
    else
      Lean.Meta.withLocalDeclD name source fun parameter ↦
        computation parameter (Lean.mkApp object parameter)
  | _ =>
    Lean.Meta.withLocalDeclD name source fun parameter ↦
      computation parameter (Lean.mkApp object parameter)

/-- Runs a computation on the fields of the type of the functors on types, with a local functor in
place of the action of the functor on types, named as the command {lit}`export_api` names
the field {lit}`obj` or else as the field, and the type of every other field that is no proof, as
{name}`normalizedOf` reads it, and the statement of every field that is an axiom, given the type of
the functors. -/
def functorFieldsOf {m : Type → Type} [Monad m] [MonadControlT Lean.MetaM m]
    [MonadLiftT Lean.MetaM m] {α : Type} (rules : List Translator.Lean.Rule) (functorType : Lean.Expr)
    (computation : Lean.Expr → List (Lean.Name × Lean.Expr) → List (Lean.Name × Lean.Expr) →
      m α) : m α := do
  let .const structureName _ := functorType.getAppFn
    | monadLift (Lean.throwError (Refusal.render (.noFunctorType functorType)) : Lean.MetaM α)
  -- The type lambda stands for the action of the functor on types, the field `obj`.
  let name := Lean.Name.mkSimple (← monadLift (fieldNameOf structureName `obj : Lean.MetaM String))
  Lean.Meta.withLocalDeclD name functorType fun functor ↦ do
    let (fields, axioms) ← monadLift (do
      let names := Lean.getStructureFieldsFlattened (← Lean.getEnv) structureName
        (includeSubobjectFields := false)
      let typed ← names.toList.mapM fun field ↦ do
        return (field, ← Lean.Meta.inferType (← Lean.Meta.mkProjection functor field))
      -- An axiom has no value in a target, and the action on types is the functor itself.
      let axioms ← typed.filterM fun (_, fieldType) ↦ Lean.Meta.isProp fieldType
      let fields ← typed.filterMapM fun (field, fieldType) ↦ do
        if ← Lean.Meta.isProp fieldType then return none
        if let .forallE _ (.sort _) (.sort _) _ := fieldType then return none
        return some (field, ← normalizedOf rules fieldType)
      return (fields, axioms) :
        Lean.MetaM (List (Lean.Name × Lean.Expr) × List (Lean.Name × Lean.Expr)))
    computation functor fields axioms

/-- Gives the declaration that labels a structure, other than a given declaration, where the theory
gives one a counterpart, such as {lit}`CategoryTheory.Endofunctor.Coalgebra` itself, which the
binding exports. -/
def labelOf? (name structureName : Lean.Name) : Lean.MetaM (Option Lean.Name) := do
  let environment ← Lean.getEnv
  return ((Export.exportsOf environment).map (·.declaration)).find? fun declaration ↦
    declaration != name && Export.labels environment declaration structureName

/-- Gives the root of a bundled structure, whose primitive constructor builds every value of it: the
declaration that labels the structure that its value applies, other than the bundled structure
itself, such as {lit}`CategoryTheory.Endofunctor.Coalgebra` for a Mealy machine, and the bundled
structure itself where no
other declaration labels the structure. -/
def rootOf (name : Lean.Name) : Lean.MetaM Lean.Name := do
  parametersOf (← rulesOf) (← Lean.getConstInfo name) fun _ _ value ↦ do
    let some value := value | return name
    let some structureName ← bundledOf value | return name
    return (← labelOf? name structureName).getD name

/-- Gives the class of functors, the declaration whose value is the type of the functors on types,
where the theory gives one a counterpart. -/
def functorClassOf : Lean.MetaM (Option Lean.Name) := do
  let declarations := (Export.exportsOf (← Lean.getEnv)).map (·.declaration)
  declarations.findM? fun name ↦ return (← kindOf name) matches .type .functorClass

/-- Gives the arguments of an application at the type parameters of its function, the binders over
a type or over a functor on types, leaving out every category and its instance, such as {lit}`F`
and {lit}`G` of {lit}`Functor.comp (Type u) _ (Type u) _ (Type u) _ F G`. -/
def typeArgumentsOf (rules : List Translator.Lean.Rule) (function : Lean.Expr)
    (arguments : List Lean.Expr) : Lean.MetaM (List Lean.Expr) := do
  loop (← Lean.Meta.inferType function) arguments
where
  /-- Takes the binders of the type of the function and the arguments one at a time. -/
  loop (type : Lean.Expr) : List Lean.Expr → Lean.MetaM (List Lean.Expr)
    | [] => return []
    | argument :: rest => do
      let .forallE _ domain body binderInfo ← Lean.Meta.whnf type | return []
      let next := body.instantiate1 argument
      -- A category is a binder over a type that the next binder, an instance of the class of the
      -- categories, takes.
      let isCategory := domain.isSort && match next with
        | .forallE _ (.app (.const categoryClass _) category) _ .instImplicit =>
          Rule.isStructural rules .category categoryClass && category == argument
        | _ => false
      let kept ← loop next rest
      return if !isCategory && binderInfo != .instImplicit && isParameterType rules domain then
          argument :: kept
        else kept

/-- Gives where an application of a function of the theory holds every type that the function
takes, by the name that the declaration of the function gives it: the argument at every type
parameter over a type, named as the command {lit}`export_api` names the parameter or else as
its binder, and the carrier of the argument at every bundled parameter, the field of the structure
whose value is a type, named as {lit}`unbundledOf` names the type parameter of the field. A type
parameter over a functor or over a type constructor takes no type, as the monad of the
computations stands for it, and neither does a category nor an instance of a class. -/
def instantiationSchemeOf (rules : List Translator.Lean.Rule) (declaration : Lean.Name) :
    Lean.MetaM (List (String × Core.InstantiationSource)) := do
  let environment ← Lean.getEnv
  Lean.Meta.forallTelescope (← Lean.getConstInfo declaration).type fun binders _ ↦ do
    let indexed := binders.toList.zipIdx
    let typeParameters ← indexed.filterMapM fun (binder, index) ↦ do
      let binderDeclaration ← binder.fvarId!.getDecl
      let domain := binderDeclaration.type
      -- A category is a binder over a type that the next binder, an instance of the class of the
      -- categories, takes.
      let isCategory ← match binders[index + 1]? with
        | some next => do
          let nextLocal ← next.fvarId!.getDecl
          pure (domain.isSort && nextLocal.binderInfo == .instImplicit &&
            match nextLocal.type with
            | .app (.const categoryClass _) category =>
              Rule.isStructural rules .category categoryClass && category == binder
            | _ => false)
        | none => pure false
      return if !isCategory && binderDeclaration.binderInfo != .instImplicit && domain.isSort &&
          isParameterType rules domain then
          some ((Export.nameOf? environment declaration binderDeclaration.userName).getD
            binderDeclaration.userName.toString, Core.InstantiationSource.argument index)
        else none
    let bundled ← indexed.filterMapM fun (binder, index) ↦ do
      -- A kind of system names the structure through its abbreviation, which the check unfolds.
      let some structureName ← bundledOf (← Lean.Meta.whnfR (← Lean.Meta.inferType binder))
        | return none
      let fields ← (Lean.getStructureFields environment structureName).toList.zipIdx.filterM
        fun (field, _) ↦ do
          return (← Lean.Meta.whnfR (← Lean.Meta.inferType
            (← Lean.Meta.mkProjection binder field))).isSort
      return some (binder, index, structureName, fields)
    let several := bundled.length > 1
    let carriers ← bundled.flatMapM fun (binder, index, structureName, fields) ↦ do
      let binderName ← binderNameOf binder
      fields.mapM fun (field, fieldIndex) ↦ do
        let fieldName ← fieldNameOf structureName field
        let name := if several then s!"{binderName.capitalize}{fieldName}" else fieldName
        return (name, Core.InstantiationSource.carrier index structureName fieldIndex)
    return typeParameters ++ carriers

/-- Gives the type that an application holds where a source names it: the argument at its index,
or the carrier of the argument at its index as {name}`Core.reducedCarrierOf` reduces it, such as
{lit}`first.V × second.V` for the carrier of two machines in series, or none where the application
takes no argument at the index. -/
def instantiationTypeAt (arguments : List Lean.Expr) :
    Core.InstantiationSource → Lean.MetaM (Option Lean.Expr)
  | .argument index => return arguments[index]?
  | .carrier index structureName field => do
    let some argument := arguments[index]? | return none
    -- A local that a binding binds stands for its value, which the definitions build.
    let argument ← Lean.Meta.zetaReduce argument
    return some (Core.reducedCarrierOf (← Lean.getEnv) (fuelOf argument + unfoldingDepth)
      (.proj structureName field argument))

/-- Gives the types that an application of a function of the theory takes, by the names that the
declaration of the function gives them, as {name}`instantiationSchemeOf` places them. -/
def instantiationOf (rules : List Translator.Lean.Rule) (function : Lean.Expr)
    (arguments : List Lean.Expr) : Lean.MetaM (List (String × Lean.Expr)) := do
  (← instantiationSchemeOf rules function.getAppFn.constName).filterMapM fun (name, source) ↦ do
    return (← instantiationTypeAt arguments source).map (name, ·)

/-- Runs a computation on a function type of the theory whose parameters include bundled
structures, with a type parameter in place of every field whose value is a type of every such
parameter, named as the command {lit}`export_api` names the field, and after its binder as
well where several parameters bundle types, such as {lit}`FirstState`, and the function type with
the type of every such parameter applied to its type parameters, as a target writes it, and every
projection of such a field replaced by its type parameter, such as
{lit}`(coalgebra : StreamCoalgebra Output) → (state : State) → Stream' Output` with the type
parameter {lit}`State` for
{lit}`(coalgebra : StreamCoalgebra Output) → (state : coalgebra.V) → Stream' Output`. -/
def unbundledOf {m : Type → Type} [Monad m] [MonadControlT Lean.MetaM m]
    [MonadLiftT Lean.MetaM m] {α : Type} (type : Lean.Expr) (value : Option Lean.Expr)
    (computation : List Lean.Expr → Lean.Expr → m α) : m α :=
  Lean.Meta.forallTelescope type fun binders body ↦ do
    let bundled ← monadLift (binders.toList.filterMapM fun binder ↦ do
      -- A kind of system names the structure through its abbreviation, which the check unfolds.
      let some structureName ← bundledOf (← Lean.Meta.whnfR (← Lean.Meta.inferType binder))
        | return none
      let fields ← (Lean.getStructureFields (← Lean.getEnv) structureName).toList.filterM
        fun field ↦ do
          return (← Lean.Meta.whnfR (← Lean.Meta.inferType
            (← Lean.Meta.mkProjection binder field))).isSort
      return some (binder, structureName, fields) :
        Lean.MetaM (List (Lean.Expr × Lean.Name × List Lean.Name)))
    withFields binders body (bundled.length > 1) (bundled.flatMap
      fun (binder, structureName, fields) ↦ fields.map fun field ↦ (binder, structureName, field))
      []
where
  /-- Takes the fields whose values are types one at a time, each with a type parameter, named
  after its binder as well where several parameters bundle types, such as {lit}`FirstState` and
  {lit}`SecondState`, and then rebuilds the function type with the type parameters in place of
  their projections, and with the result applied to the types that its definition gives its fields
  whose values are types, where the result is a bundled structure, such as
  {lit}`[FirstState, SecondState]` for two machines in series. -/
  withFields (binders : Array Lean.Expr) (body : Lean.Expr) (several : Bool) :
      List (Lean.Expr × Lean.Name × Lean.Name) → List (Lean.Expr × Lean.Name × Lean.Expr) → m α
    | [], parameters => do
      let environment ← monadLift (Lean.getEnv : Lean.MetaM Lean.Environment)
      -- A projection takes the form of an application of its function or, once reduced, of a
      -- projection by index.
      let replaced := fun (expression : Lean.Expr) ↦ expression.replace fun part ↦
        parameters.findSome? fun (binder, projection, parameter) ↦
          match part with
          | .proj structureName index projected =>
            if projected == binder &&
                (Lean.getStructureFields environment structureName)[index]?.map
                  (structureName ++ ·) == some projection then some parameter
            else none
          | _ =>
            if part.isAppOf projection && part.getAppArgs.back? == some binder then some parameter
            else none
      -- A result that is a bundled structure takes the types that the definition gives its fields
      -- whose values are types, such as the state space of a machine it maps.
      -- The field is taken out of the structure that the definition builds and reduced no
      -- further, so that a type the definition names, such as a board, keeps its name.
      let carriers ← monadLift (do
        let some value := value | return #[]
        let some structureName ← bundledOf (← Lean.Meta.whnfR body) | return #[]
        let result := Lean.mkAppN value binders
        let fields := Lean.getStructureFields (← Lean.getEnv) structureName
        (fields.zipIdx).filterMapM fun (field, index) ↦ do
          let projection ← Lean.Meta.mkProjection result field
          unless (← Lean.Meta.whnfR (← Lean.Meta.inferType projection)).isSort do return none
          return some (← Lean.Meta.whnfCore (.proj structureName index result.headBeta)) :
          Lean.MetaM (Array Lean.Expr))
      let rebuilt ← monadLift (binders.foldrM
        (init := Lean.mkAppN (replaced body) (carriers.map replaced)) fun binder rest ↦ do
          let .fvar binderId := binder | Lean.throwError (Refusal.render (.noBinder binder))
          let declaration ← binderId.getDecl
          let applied := (parameters.filter (·.1 == binder)).map (·.2.2)
          return .forallE declaration.userName
            (Lean.mkAppN (replaced declaration.type) applied.toArray) (rest.abstract #[binder])
            declaration.binderInfo : Lean.MetaM Lean.Expr)
      computation (parameters.map (·.2.2)) rebuilt
    | (binder, structureName, field) :: rest, parameters => do
      let fieldName ← monadLift (fieldNameOf structureName field : Lean.MetaM String)
      let binderName ← monadLift (binderNameOf binder)
      let name := Lean.Name.mkSimple
        (if several then s!"{binderName.capitalize}{fieldName}" else fieldName)
      let fieldType ← monadLift (do
        Lean.Meta.inferType (← Lean.Meta.mkProjection binder field) : Lean.MetaM Lean.Expr)
      Lean.Meta.withLocalDeclD name fieldType fun parameter ↦
        withFields binders body several rest
          (parameters ++ [(binder, structureName ++ field, parameter)])

/-- Gives the tree of the type parameter that a binder binds, by its name, its kind, and the tree of
its default value, where it takes one. -/
def typeParameterOf (context : Reify.Context) (parameter : Lean.Expr) :
    Lean.MetaM (Core.TypeParameter Tree) := do
  let type ← Lean.Meta.inferType parameter
  let default ← (← defaultOf? parameter).mapM fun default ↦ reify context (fuelOf default) default
  return {
    name := ← binderNameOf parameter
    kind := if isFunctorType context.rules type.cleanupAnnotations then .functor
      else if isTypeConstructorType type then .typeConstructor
      else .type
    default }

/-- Gives the tree of every type parameter of a declaration that the theory gives a counterpart,
in the order of the arguments that a type that names the declaration takes, each with the
polarities at which the declaration takes it, which a target that declares the variance of a type
parameter reads beside the type. -/
def declaredParametersOf (context : Reify.Context) (name : Lean.Name) :
    Lean.MetaM (List (Core.TypeParameter Tree × List Bool)) := do
  let variances ← variancesOf context.rules unfoldingDepth name
  parametersOf context.rules (← Lean.getConstInfo name) fun parameters _ _ ↦ do
    let typeParameters ← parameters.toList.mapM (typeParameterOf context)
    return typeParameters.zipIdx.map fun (parameter, index) ↦
      (parameter, variances[index]?.getD [])

/-- Gives the tree of a functor on types at the position of a type lambda: a functor that is a
parameter, an object of a curried functor that the theory gives a counterpart, the functor of a type
constructor as the type constructor, and an application of a functor that the theory gives a
counterpart to its type arguments, or refuses where the fuel runs out. -/
def reifyFunctor (context : Reify.Context) : Nat → Lean.Expr → Lean.MetaM Tree
  | 0, functor => Lean.throwError (Refusal.render (.fuel functor))
  | fuel + 1, functor => do
    let environment ← Lean.getEnv
    let rules := context.rules
    match functor.getAppFn, functor.getAppArgs with
    | .fvar _, #[] => reify context fuel functor
    | .const name _, arguments =>
      if let #[_, _, _, _, curried, object] := arguments then
        if Rule.isStructural rules .functorObject name then
          let .const curriedName _ := curried.getAppFn | return .other functor
          unless Export.isExported environment curriedName do
            return .constant curriedName [] functor
          -- An object of the opposite of the types is a type that the object of the opposite
          -- takes into the opposite.
          let object := match object with
            | .app (.app (.const toOpposite _) _) inner =>
              if Rule.isStructural rules .toOpposite toOpposite then inner else object
            | object => object
          return .declared curriedName false
            [.mk (← reify context fuel object) false] functor
      if Rule.isStructural rules .typeFunctor name then
        -- The functor of a type constructor takes the type lambda of the type constructor.
        let some constructor := arguments[0]? | return .other functor
        return ← reify context fuel constructor
      unless Export.isExported environment name do
        return .constant name [] functor
      let typed ← (← typeArgumentsOf rules functor.getAppFn arguments.toList).mapM
        fun argument ↦ do
          let argumentType ← Lean.Meta.inferType argument
          if isFunctorType rules argumentType then
            return DeclaredArgument.mk (← reifyFunctor context fuel argument) true
          return .mk (← reify context fuel argument) (isTypeConstructorType argumentType)
      return .declared name false typed functor
    | _, _ => return .other functor

/-- Gives the tree of a morphism of an axiom of a functor: a variable by its name, an identity, a
composite, and the action of the functor on a morphism, or refuses with the reason where the
morphism has none or the fuel runs out. -/
def morphismOf (context : Reify.Context) (functor : Lean.Expr) :
    Nat → Lean.Expr → Lean.MetaM (Core.Morphism Tree)
  | 0, morphism => Lean.throwError (Refusal.render (.fuel morphism))
  | fuel + 1, morphism => do
    let rules := context.rules
    match morphism.getAppFn, morphism.getAppArgs with
    | .fvar parameter, #[] => return .parameter (← parameter.getUserName).toString
    | .const name _, #[_, _, object] =>
      unless Rule.isStructural rules .identityMorphism name do
        Lean.throwError (Refusal.render (.noMorphism morphism))
      return .identity (← reify context (fuelOf object) (← normalizedOf rules object))
    | .const name _, #[_, _, _, _, _, first, second] =>
      unless Rule.isStructural rules .composition name do
        Lean.throwError (Refusal.render (.noMorphism morphism))
      return .compose (← morphismOf context functor fuel first)
        (← morphismOf context functor fuel second)
    | .const name _, #[_, _, _, _, mapped, domain, codomain, inner] =>
      unless Rule.isStructural rules .functorMap name && mapped == functor do
        Lean.throwError (Refusal.render (.noMorphism morphism))
      return .map (← reify context (fuelOf domain) domain)
        (← reify context (fuelOf codomain) codomain) (← morphismOf context functor fuel inner)
    | _, _ => Lean.throwError (Refusal.render (.noMorphism morphism))

/-- Gives the tree of a law of a class of functors from the statement of an axiom, an equality of
two morphisms under its variables, the types as type variables and every other variable as a
parameter, with the object of the functor at which the law compares two values, or refuses with
the reason where the statement is no such equality. -/
def lawOf (context : Reify.Context) (structureName : Lean.Name) (functor : Lean.Expr)
    (field : Lean.Name) (statement : Lean.Expr) : Lean.MetaM (Core.Law Tree) := do
  let environment ← Lean.getEnv
  let documentation ← match Source.fieldCommentOf environment structureName field with
    | .ok documentation => pure documentation
    | .error refusal => Lean.throwError refusal.render
  let name ← fieldNameOf structureName field
  loop documentation name statement.getForallArity statement [] []
where
  /-- Takes the variables of the axiom one at a time, with at most as many steps as the axiom has
  variables. -/
  loop (documentation : Core.Documentation) (name : String) (remaining : Nat)
      (statement : Lean.Expr) (typeParameters : List String)
      (parameters : List (String × Tree)) : Lean.MetaM (Core.Law Tree) := do
    match remaining, statement with
    | remaining + 1, .forallE binder domain body binderInfo =>
      Lean.Meta.withLocalDecl binder binderInfo domain fun bound ↦ do
        if domain.isSort then
          loop documentation name remaining (body.instantiate1 bound)
            (typeParameters ++ [binder.toString]) parameters
        else
          let normalized ← normalizedOf context.rules domain
          loop documentation name remaining (body.instantiate1 bound) typeParameters
            (parameters ++ [(binder.toString, ← reify context (fuelOf normalized) normalized)])
    | _, _ =>
      let .app (.app (.app (.const ``Eq _) morphismType) left) right := statement
        | Lean.throwError (Refusal.render (.noEquality statement))
      let #[_, _, source, target] := morphismType.getAppArgs
        | Lean.throwError (Refusal.render (.noMorphismEquality statement))
      -- Two morphisms are equal where they give one value at every value of their source.
      let equivalence ←
        match ← parameterObjectOf context.rules (← normalizedOf context.rules target) with
        | some (_, object) => some <$> reify context (fuelOf object) object
        | none => pure none
      let normalizedSource ← normalizedOf context.rules source
      return {
        name
        documentation
        typeParameters
        parameters
        domain := ← reify context (fuelOf normalizedSource) normalizedSource
        equivalence
        left := ← morphismOf context functor unfoldingDepth left
        right := ← morphismOf context functor unfoldingDepth right }

/-- Gives the documentation that a reading of the records gives, or refuses with its reason. -/
def documentationOf (reading : Except Refusal Core.Documentation) :
    Lean.MetaM Core.Documentation := do
  match reading with
  | .ok documentation => return documentation
  | .error refusal => Lean.throwError refusal.render

/-- Gives the record of the structure that the object of a curried functor gives, where the
declaration of the functor names its fields and the command {lit}`export_api` gives the
structure a clause, with the name of the clause, its documentation, a type parameter for every
argument of the structure, named after the field whose type it is, its fields, and the trees of its
arguments, or refuses with the reason where a field takes no argument of the structure as its type
or a comment is missing. -/
def curriedRecordOf (context : Reify.Context) (name : Lean.Name) (object : Lean.Expr) :
    Lean.MetaM (Option (Core.Record Tree)) := do
  let environment ← Lean.getEnv
  let some record ← recordOf? context.rules object | return none
  let structureName := record.structureName
  let declaration := record.declaration
  let some clause := Export.clauseOf? environment declaration structureName
    | return none
  -- Every argument of the structure takes the name of the field whose type it is.
  let parameterNames := record.arguments.toList.map fun argument ↦
    (record.fields.find? (·.2.2 == argument)).map (·.2.1.capitalize)
  unless parameterNames.all Option.isSome do
    Lean.throwError (Refusal.render (.unnamedFieldType name structureName))
  let fields ← record.fields.mapM fun (field, fieldName, fieldType) ↦ do
    let some comment := (Export.clauseOf? environment declaration field).bind (·.comment)
      | Lean.throwError (Refusal.render (.noClauseFieldComment field structureName declaration))
    let documentation := Source.documentationOf environment comment (structureName ++ field)
    let parameter := (record.arguments.toList.zip parameterNames).findSome? fun
      (argument, parameterName) ↦ if argument == fieldType then parameterName else none
    return (fieldName, documentation, parameter.getD "")
  let some comment := clause.comment
    | Lean.throwError (Refusal.render (.noClauseComment structureName declaration))
  let documentation := Source.documentationOf environment comment structureName
  let arguments ← record.arguments.toList.mapM fun argument ↦
    reify context (fuelOf argument) argument
  return some {
    name := clause.name
    documentation
    parameters := parameterNames.filterMap id
    fields
    arguments }

/-- Gives the readings of a function of the theory whose type takes a monad as a type parameter, a
binder over type constructors that an instance of a class constrains, such as {lit}`[Monad m]`,
each a declaration and the monad that it is written at: the function itself at the monad as a type
parameter, by the name that the parameter takes, where its value applies no operation of the monad,
neither itself nor through a function of the theory that it applies at the monad, as far as the
fuel reaches, and otherwise the function at the identity monad and at the monad of Effect, with the
type parameters {lit}`E` and {lit}`R` of the failures and the requirements of Effect as its leading
binders, each with every instance on the monad that Lean synthesizes at it, or the function at the
identity monad alone, where the reading takes the identity monad alone, as the palette of the
editor does. A run of a system in a monad, a function that gives a stream or a resumption in the
monad, is read at the monad of Effect alone, and not at all where the reading takes the identity
monad alone. Gives none where the function takes no monad, and refuses where Lean synthesizes no
instance or the theory gives the monad of Effect no counterpart. -/
def functionMonadsOf (rules : List Translator.Lean.Rule) (information : Lean.ConstantInfo)
    (identityAlone : Bool := false) (fuel : Nat := unfoldingDepth) :
    Lean.MetaM (Option (List (Lean.ConstantInfo × Core.FunctionMonad))) := do
  let .defnInfo definition := information | return none
  Lean.Meta.forallTelescope definition.type fun binders body ↦ do
    -- The monad is a binder over type constructors that a later instance constrains.
    let constrainedOf := fun (binder : Lean.Expr) ↦ binders.filterM fun other ↦ do
      return (← other.fvarId!.getBinderInfo) == .instImplicit &&
        binder.occurs (← Lean.Meta.inferType other)
    let some monad ← binders.findM? fun binder ↦ do
        return isTypeConstructorType (← Lean.Meta.inferType binder) &&
          !(← constrainedOf binder).isEmpty
      | return none
    let constraints ← constrainedOf monad
    let .forallE _ (.sort (.succ level)) _ _ := (← Lean.Meta.inferType monad).cleanupAnnotations
      | return none
    let value := definition.value.beta binders
    -- An operation of the monad applies a constant whose rule holds at a parameter to the monad.
    let applies := (value.find? fun expression ↦
      match expression.getAppFn, expression.getAppArgs[0]? with
      | .const constant _, some first =>
        first == monad && (Rule.ruleOf? rules constant expression.getAppNumArgs
          .parameter).any (·.domain == .parameter)
      | _, _ => false).isSome
    -- A function of the theory that the value applies at the monad applies an operation of the
    -- monad where a target writes it at the identity monad, such as the machine of a function for
    -- the identity machine.
    let applies ← match applies, fuel with
      | false, fuel + 1 =>
        (value.getUsedConstants.toList.filter (· != information.name)).anyM fun constant ↦ do
          unless (value.find? fun expression ↦
              expression.isAppOf constant && expression.getAppArgs.contains monad).isSome do
            return false
          let some callee := (← Lean.getEnv).find? constant | return false
          return (← functionMonadsOf rules callee false fuel).any
            (·.any (·.2 matches .identity))
      | applies, _ => pure applies
    -- A run of a system in a monad gives a stream or a resumption in the monad, which a target
    -- writes at the monad of Effect alone, as the identity monad runs a system by its behavior or
    -- its channel.
    let run := (body.find? fun expression ↦ match expression.getAppFn with
      | .const constant _ =>
        Rule.formerOf? rules constant == some .monadicStream ||
          Rule.formerOf? rules constant == some .monadicResumption
      | _ => false).isSome
    if !applies && !run && !identityAlone then
      let binderName ← binderNameOf monad
      let name := (Export.nameOf? (← Lean.getEnv) information.name
        (.mkSimple binderName)).getD binderName
      return some [(information, .parameter name)]
    let kept := binders.filter fun binder ↦ binder != monad && !constraints.contains binder
    -- The declaration at a monad, every instance on the monad synthesized at it, before the
    -- channels that it takes as its leading binders.
    let atMonad := fun (monadValue : Lean.Expr) (channels : Array Lean.Expr) ↦ do
      let instances ← constraints.foldlM (init := #[]) fun instances constraint ↦ do
        let constraintType := (← Lean.Meta.inferType constraint).replaceFVars
          (#[monad] ++ constraints.take instances.size) (#[monadValue] ++ instances)
        let some found ← Lean.Meta.synthInstance? constraintType
          | Lean.throwError (Refusal.render (.noMonadInstance information.name constraintType))
        return instances.push found
      let replace := fun (expression : Lean.Expr) ↦
        expression.replaceFVars (#[monad] ++ constraints) (#[monadValue] ++ instances)
      let type ← Lean.Meta.mkForallFVars channels
        (replace (← Lean.Meta.mkForallFVars kept body))
      let atValue ← Lean.Meta.mkLambdaFVars channels
        (replace (← Lean.Meta.mkLambdaFVars kept value))
      return Lean.ConstantInfo.defnInfo
        { definition with
          type := ← Lean.instantiateMVars type, value := ← Lean.instantiateMVars atValue }
    let some identity := (Rule.constantsOf rules (.type .identity)).head?
      | Lean.throwError (Refusal.render (.missingRule "identity"))
    let identityReading ← atMonad (Lean.mkConst identity [level]) #[]
    if identityAlone then return some (if run then [] else [(identityReading, .identity)])
    let some effect ← effectLabelOf? rules
      | Lean.throwError (Refusal.render (.noEffectMonad information.name))
    let effectReading ← Lean.Meta.withLocalDecl `E .implicit (.sort (.succ level)) fun failure ↦
      Lean.Meta.withLocalDecl `R .implicit (.sort (.succ level)) fun requirements ↦
        atMonad (Lean.mkApp2 (Lean.mkConst effect [level]) failure requirements)
          #[failure, requirements]
    if run then return some [(effectReading, .computation "E" "R")]
    return some [(identityReading, .identity), (effectReading, .computation "E" "R")]

/-- The subject of a reading: a declaration of the theory with what the reading of every kind reads
it by. -/
structure Subject where
  /-- The declaration of the theory. -/
  name : Lean.Name
  /-- The environment that holds the declaration. -/
  environment : Lean.Environment
  /-- The rules of the translator. -/
  rules : List Translator.Lean.Rule
  /-- The context that the types of the declaration are read in. -/
  context : Reify.Context
  /-- Whether the reading takes every function in a monad at the identity monad alone. -/
  identityAlone : Bool

namespace Subject

/-- Gives the documentation of the declaration, or refuses with its reason. -/
def comment (subject : Subject) : Lean.MetaM Core.Documentation :=
  documentationOf (Source.commentOf subject.environment subject.name)

/-- Gives the documentation of what the declaration derives in a role, or refuses with its
reason. -/
def derived (subject : Subject) (role : Export.Derived) : Lean.MetaM Core.Documentation :=
  documentationOf (Source.derivedCommentOf subject.environment subject.name role)

/-- Gives the documentation of the constructor of a declaration whose constructor is not the smart
one, by the word of the constructor, or refuses with its reason. -/
def constructorBy (subject : Subject) (constructor : String) : Lean.MetaM Core.Documentation :=
  documentationOf
    (Source.derivedCommentOf subject.environment subject.name .constructor constructor)

/-- Gives the instance of the class of functors that a functor takes, given its type parameters, or
refuses where the theory gives no class of functors. -/
def instanceOf (subject : Subject) (typeParameters : List (Core.TypeParameter Tree)) :
    Lean.MetaM (Core.Declaration Tree Tree) := do
  if (← functorClassOf).isNone then
    Lean.throwError (Refusal.render (.noInstanceClass subject.name))
  return Core.Declaration.instance subject.name (← subject.derived .instance) typeParameters none

/-- Gives the fields of the core that the fields of a structure take, each by its name, its
documentation, and the tree of its type. -/
def fieldsOf (subject : Subject) (structureName : Lean.Name)
    (fields : List (Lean.Name × Lean.Expr)) : Lean.MetaM (List (Core.Field Tree)) :=
  fields.mapM fun (field, fieldType) ↦ do
    return {
      name := ← fieldNameOf structureName field
      documentation := ← documentationOf
        (Source.fieldCommentOf subject.environment structureName field)
      type := ← reify subject.context (fuelOf fieldType) fieldType : Core.Field Tree }

/-- Runs a computation on the parameters of the declaration, the trees of its type parameters, the
rest of its type, and its value, where it has one. -/
def withParameters {α : Type} (subject : Subject)
    (computation : Array Lean.Expr → List (Core.TypeParameter Tree) → Lean.Expr →
      Option Lean.Expr → Lean.MetaM α) : Lean.MetaM α := do
  parametersOf subject.rules (← Lean.getConstInfo subject.name) fun parameters rest value? ↦ do
    computation parameters (← parameters.toList.mapM (typeParameterOf subject.context)) rest value?

end Subject

end Translator.Lean
