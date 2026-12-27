/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Lean.Meta.WHNF
public import Translator.Source.Lean.Reify.Declaration.Basic

/-!
# Function

The module defines the reading of a function of the theory into the declarations of the core: its
signature after its type parameters, at every monad that it is written at where its type takes a
monad as a type parameter.

## Implementation Notes

A function in a monad is read at every monad that it is written at, each under the name of the
function and with its documentation, as every target names and documents a function at a monad by
conventions of its own.
-/

public section

namespace Translator.Source.Lean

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
      let name := (if several then s!"{binderName.capitalize}{fieldName}" else fieldName).toName
      let fieldType ← monadLift (do
        Lean.Meta.inferType (← Lean.Meta.mkProjection binder field) : Lean.MetaM Lean.Expr)
      Lean.Meta.withLocalDeclD name fieldType fun parameter ↦
        withFields binders body several rest
          (parameters ++ [(binder, structureName ++ field, parameter)])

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
def functionMonadsOf (rules : List Translator.Source.Lean.Rule) (information : Lean.ConstantInfo)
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

/-- Gives the declaration of the core that a function takes at a monad, given its documentation,
its type parameters, the rest of its type, and its value: its signature with a type parameter for
every field whose value is a type of a bundled structure among its parameters, such as
{lit}`State` of a coalgebra. Its body is read apart, where a target takes the function from the
theory. -/
def functionOf (subject : Subject) (documentation : Core.Documentation)
    (typeParameters : List (Core.TypeParameter Tree)) (monad : Option Core.FunctionMonad)
    (rest : Lean.Expr) (value? : Option Lean.Expr) :
    Lean.MetaM (List (Core.Declaration Tree Tree)) :=
  unbundledOf rest value? fun bundledParameters unbundled ↦ do
    let unbundled ← normalizedOf subject.rules unbundled
    return [Core.Declaration.function subject.name documentation
      (typeParameters.map (·.name)) (← bundledParameters.mapM binderNameOf) monad
      (← reify subject.context (fuelOf unbundled) unbundled) none]

/-- Gives the declarations of the core that a function takes, one at every monad that it is written
at, or refuses with the reason where it has none. -/
def readFunction (subject : Subject) : Lean.MetaM (List (Core.Declaration Tree Tree)) := do
  if let some readings ← functionMonadsOf subject.rules (← Lean.getConstInfo subject.name)
      subject.identityAlone then
    return ← readings.flatMapM fun (information, monad) ↦
      parametersOf subject.rules information fun parameters rest value? ↦ do
        let typeParameters ← parameters.toList.mapM (typeParameterOf subject.context)
        functionOf subject (← subject.comment) typeParameters (some monad) rest value?
  subject.withParameters fun _ typeParameters rest value? ↦ do
    functionOf subject (← subject.comment) typeParameters none rest value?

end Translator.Source.Lean
