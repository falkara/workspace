module

meta import all TranslatorTest.Core.Semantics.RoundTrip
meta import Correctness.Target.JavaScript.Effect.Lowering
meta import Correctness.Target.JavaScript.Status
meta import Design.Elaborate.Check
meta import Design.Elaborate.Wiring
meta import Design.Wiring.Derived
meta import Lean.Elab.Term
meta import Translator.Core.Carrier
import Design.Emit.Exports.Command
public import Correctness.Target.JavaScript.Effect.Lowering
import Correctness.Target.JavaScript.Status
import Translation.Comments.Effect
import Translation.Descriptions
import Translation.Names.Effect
import Translation.Rules
import all Falkara.Simulation.Functor.EffectFunctor
import all Falkara.Simulation.Coalgebra.MealyMachine
-- The boxes, which the palette names and a program brings into its environment, whole, as this
-- check elaborates the diagrams in its own environment and the operation of every box reads its
-- comment.
import all Catalog.Affine.Homothety
import all Catalog.Affine.LineMap
import all Catalog.Affine.Midpoint
import all Catalog.Affine.PointReflection
import all Catalog.Arithmetic.Abs
import all Catalog.Arithmetic.Add
import all Catalog.Arithmetic.Divide
import all Catalog.Arithmetic.Logarithm
import all Catalog.Arithmetic.Modulo
import all Catalog.Arithmetic.Multiply
import all Catalog.Arithmetic.Power
import all Catalog.Arithmetic.Root
import all Catalog.Arithmetic.Subtract
import all Catalog.Category.Functor
import all Catalog.Conditional.Cases
import all Catalog.Conditional.If
import all Catalog.Logic.And
import all Catalog.Logic.Difference
import all Catalog.Logic.Equivalent
import all Catalog.Logic.ExclusiveOr
import all Catalog.Logic.Implies
import all Catalog.Logic.Not
import all Catalog.Logic.Or
import all Catalog.Order.Compare
import all Catalog.Order.Maximum
import all Catalog.Order.Minimum
import all Catalog.Relation.EqualTo
import all Catalog.Relation.GreaterThan
import all Catalog.Relation.GreaterThanOrEqualTo
import all Catalog.Relation.LessThan
import all Catalog.Relation.LessThanOrEqualTo
import all Catalog.Relation.NotEqualTo
import all Catalog.System.Coalgebra

/-!
# Design

The module defines the check that the certificate of the lowering applies to the program of every
sample diagram of signals in {lit}`applications/editor/designs`, {lit}`Twice`, {lit}`Accumulator`,
and {lit}`Threshold`: for every binding of the program, the term of a leaf box, the machine, the
state, the inputs, and the outputs, the kernel of Lean checks the theorem that the expression that
the lowering gives the term of the binding evaluates, in an environment that represents the
bindings that the term names, to a value that represents the term of Lean that the program
{lit}`elaborator` checks, given the hypothesis of the runtime of the lowering, the assumptions that
the model of JavaScript does not prove of the other primitives that the term applies, the
representation of the declarations of the theory that the term names at the types that it takes
them at, of the structures, and of the bundled structures, in the environment alone, and an
environment that binds no name {lit}`undefined`. The check lists, for every binding, the
assumptions, the primitives that rest on the model of the runtime, and the declarations that the
theorem rests on.

## Implementation Notes

The interpretation gives every combinator of the theory that a term calls at every instantiation
that it calls it at, the instance that the term of Lean applies, so a combinator that a diagram
takes at several types, such as two machines in series, means its value at each of them. A binding
that takes a bundled structure, such as a machine, means the record of its value fields at the
carrier that the definitions of the theory give it, as the meaning of the core gives a bundled
structure, and the term of Lean of a binding is read as a function of the bindings that it names,
each the structure of its carrier and of its record.

The term of a binding is written in no module of the theory, so no name that it binds captures a
declaration, and the theorem takes a lowering in no module. The theorem states a binding in the
environment of the bindings before it, so the program, a constant of every binding in order, rests
on each in turn.

The check compares the result with its expected value by {lit}`#guard_msgs` on {lit}`#eval`, as
{lit}`#guard` emits no message on success, which the linter {option}`linter.hashCommand` of
Mathlib refuses.
-/

export_library "../../../../../libraries/simulation/Simulation.library.json"

open Translator Translator.Driver Translator.Source.Lean Translator.Target

/-- A term written in no module of the theory binds no name that a declaration reads there. -/
public theorem captureFree_none (interpretation : Core.Interpretation)
    (namingOf : Lean.Name → JavaScript.Naming) (runtime : JavaScript.Runtime) (term : Core.Term) :
    term.captureFree interpretation namingOf runtime none = true := by
  simp [Core.Term.captureFree, Core.Term.readNames]

meta section

/-- Gives every call of a function of a package that takes type parameters in a value, at every
instance that the value calls it at, with the arguments before its explicit parameters and the
carrier of every bundled argument by the index of the argument and of the field, reduced as the
reading of the theory reduces it. -/
def instancesOf (package : Lean.Name) (value : Lean.Expr) :
    Lean.MetaM (List (Lean.Name × Array Lean.Expr × List (Nat × Nat × Lean.Expr))) := do
  let environment ← Lean.getEnv
  let candidates := (value.foldConsts [] fun constant found ↦
    if package.isPrefixOf constant then constant :: found else found)
  candidates.eraseDups.flatMapM fun callee ↦ do
    unless Export.isExported environment callee do return []
    unless (← kindOf callee) matches .function do return []
    let information ← Lean.getConstInfo callee
    let leadingCount ← Lean.Meta.forallTelescope information.type fun binders _ ↦
      binders.foldlM (init := 0) fun count binder ↦ do
        return if (← binder.fvarId!.getBinderInfo).isExplicit then count else count + 1
    if leadingCount == 0 then return []
    let applications := applicationsOf callee (fuelOf value) value
    -- Every application at an instance of its own, the first that takes it.
    let distinct := applications.foldl (init := []) fun (kept : List Lean.Expr) application ↦
      if kept.any fun other ↦ other.getAppArgs.extract 0 leadingCount ==
          application.getAppArgs.extract 0 leadingCount then kept
      else kept ++ [application]
    distinct.mapM fun application ↦ do
      let explicitArguments := application.getAppArgs.extract leadingCount
      let carriers ← explicitArguments.toList.zipIdx.flatMapM fun (argument, index) ↦ do
        let argumentType ← Lean.Meta.whnfR (← Lean.Meta.inferType argument)
        let some structureName ← bundledOf argumentType | return []
        (Lean.getStructureFields environment structureName).toList.zipIdx.filterMapM
          fun (field, fieldIndex) ↦ do
            let projection ← Lean.Meta.mkProjection argument field
            unless (← Lean.Meta.whnfR (← Lean.Meta.inferType projection)).isSort do return none
            return some (index, fieldIndex, Core.reducedCarrierOf environment
              (fuelOf argument + unfoldingDepth) (.proj structureName fieldIndex argument))
      return (callee, application.getAppArgs.extract 0 leadingCount, carriers)

/-- Gives the semantic type of the result of a function of a semantic type applied to a number of
arguments, or none where it takes fewer. -/
def resultTypeOf : Nat → Core.SemanticType → Option Core.SemanticType
  | 0, type => some type
  | count + 1, .function _ codomain => resultTypeOf count codomain
  | _ + 1, _ => none

-- The statement and the proof name the variables that the check binds by their names.
set_option hygiene false in
/-- Gives how the certificate of the lowering applies to the term of a binding of a design, whose
term means a meaning at a semantic type in a context, under an interpretation: the assumptions and
the declarations that the theorem rests on, where the kernel of Lean accepts the theorem, or the
reason why it does not apply. -/
def certifyBinding (interpretation : Lean.Expr) (term : Core.Term) (context : Core.Context)
    (type : Core.SemanticType) (meaning : Lean.Expr) :
    Lean.Elab.TermElabM (Except String String) := do
  unless term.covered do return .error "the term lies outside the covered fragment"
  if term.primitives.any
      (Correctness.Target.JavaScript.Certificate.effect.status · == .unstated) then
    return .error "the term applies a primitive whose assumption the certificate does not state"
  let typesOf := Lean.mkApp (Lean.mkConst ``Core.Interpretation.types) interpretation
  let values := Lean.mkApp2 (Lean.mkConst ``Core.Context.Denotation) typesOf (Lean.toExpr context)
  let meaningType := Lean.mkForall `values .default values
    (Lean.mkApp2 (Lean.mkConst ``Core.SemanticType.Denotation) typesOf (Lean.toExpr type))
  let denotation := Lean.mkApp4 (Lean.mkConst ``Core.Term.denote) interpretation
    (Lean.toExpr context) (Lean.toExpr term) (Lean.toExpr type)
  let denotedType ← Lean.Meta.mkEq denotation (← Lean.Meta.mkSome meaningType meaning)
  let reflexivity ← Lean.Meta.mkEqRefl denotation
  let accepted ←
    Lean.Meta.withLetDecl `interpretation (Lean.mkConst ``Core.Interpretation) interpretation
      fun interpretationVariable ↦
    Lean.Meta.withLetDecl `term (Lean.mkConst ``Core.Term) (Lean.toExpr term) fun termVariable ↦
    Lean.Meta.withLetDecl `context (Lean.mkConst ``Core.Context) (Lean.toExpr context)
      fun contextVariable ↦
    Lean.Meta.withLetDecl `type (Lean.mkConst ``Core.SemanticType) (Lean.toExpr type)
      fun typeVariable ↦
    Lean.Meta.withLetDecl `meaning meaningType meaning fun meaningVariable ↦
    Lean.Meta.withLetDecl `denoted denotedType reflexivity
      fun denotedVariable ↦ do
      let statement ← `(∀ (host : JavaScript.Host)
          (representation : Correctness.Target.JavaScript.Representation interpretation)
          (lowering : JavaScript.TermContext) (body : JavaScript.Body)
          (environment : JavaScript.Environment)
          (values : Core.Context.Denotation interpretation.types context)
          (certificate : Correctness.Target.JavaScript.Certificate lowering.runtime),
        lowering.readers = [] → lowering.module = none →
        JavaScript.lowerBody lowering term = .ok body →
        certificate.Hypothesis host representation →
        (∀ primitive ∈ term.primitives, certificate.status primitive ≠ .proved →
          certificate.status primitive ≠ .conditional →
          Correctness.Target.JavaScript.Assumption lowering.runtime host representation primitive) →
        (∀ global ∈ term.globals, Correctness.Target.JavaScript.Effect.Global host representation
          lowering environment global) →
        (∀ reference interpreted, interpretation.structure? reference = some interpreted →
          Correctness.Target.JavaScript.Effect.Structure host representation lowering environment
            reference interpreted) →
        (∀ reference ∈ interpretation.bundles, Correctness.Target.JavaScript.Effect.Bundle host
          lowering environment reference) →
        Correctness.Target.JavaScript.RepresentsContext host representation environment context
          values →
        environment.lookup "undefined" = none →
        Correctness.Target.JavaScript.Computes host representation environment
          (JavaScript.expressionOf body) type (meaning values))
      let proof ← `(fun host representation lowering body environment values certificate readers
          inModule lowered hypothesis assumed named structured bundled represented unbound ↦
        Correctness.Target.JavaScript.Effect.computes_of_lowerBody host representation readers rfl
          (by rw [inModule]; exact captureFree_none _ _ _ _) lowered
          (fun primitive member ↦
            if isProved : certificate.status primitive = .proved then
              certificate.proved host representation isProved
            else if isConditional : certificate.status primitive = .conditional then
              certificate.conditional host representation hypothesis isConditional
            else assumed primitive member isProved isConditional)
          named structured bundled represented unbound denoted)
      let statementExpression ← Lean.Elab.Term.elabType statement
      let proofExpression ← Lean.Elab.Term.elabTermEnsuringType proof (some statementExpression)
      Lean.Elab.Term.synthesizeSyntheticMVarsNoPostponing
      let fixed := #[interpretationVariable, termVariable, contextVariable, typeVariable,
        meaningVariable, denotedVariable]
      let declaration := Lean.Declaration.thmDecl {
        name := `certificate, levelParams := []
        type := ← Lean.instantiateMVars (← Lean.Meta.mkLetFVars fixed statementExpression)
        value := ← Lean.instantiateMVars (← Lean.Meta.mkLetFVars fixed proofExpression) }
      let options := Lean.maxHeartbeats.set (← Lean.getOptions) 0
      return (← Lean.getEnv).addDeclCore (Lean.Core.getMaxHeartbeats options).toUSize
        (Lean.maxRecDepth.get options).toUSize declaration none matches .ok _
  unless accepted do
    -- The reason names the step that the kernel stops at: the meaning of the term or the theorem.
    let .ok reduced := Lean.Kernel.whnf (← Lean.getEnv) (← Lean.getLCtx) denotation
      | return .error "the meaning of the term does not reduce"
    unless reduced.isAppOfArity ``Option.some 2 do
      return .error "the term means no value at its type"
    return .error "the kernel refuses the certificate"
  let statusOf := Correctness.Target.JavaScript.Certificate.effect.status
  let assumed := (term.primitives.eraseDups.filter (statusOf · == .assumed)).map (·.word)
  let modeled := (term.primitives.eraseDups.filter (statusOf · == .conditional)).map (·.word)
  let named := (term.globals.map fun (reference, _, arity) ↦ (reference, arity)).eraseDups.map
    fun
      | (reference, none) => s!"{reference}/0"
      | (reference, some 0) => s!"{reference}()"
      | (reference, some arity) => s!"{reference}/{arity}"
  if modeled.isEmpty then
    return .ok s!"certified by the assumptions {assumed} and the declarations {named}"
  return .ok s!"certified by the assumptions {assumed}, the model of the runtime for {modeled}, \
    and the declarations {named}"

/-- Gives how the certificate of the lowering applies to every binding of the program of a diagram
of signals of a name whose file holds a text, by the name of the binding, or the reason why the
elaboration refuses the diagram. -/
def designCertificatesOf (name text : String) :
    Lean.Elab.TermElabM (Except String (List (String × String))) := do
  let package := `Falkara.Simulation
  let .ok design := (Design.read name text).map Design.Diagram.unfold
    | return .error "the design does not read"
  let sources := [(`Falkara.Simulation.Coalgebra.MealyMachine,
    include_str "../../../../Falkara/Simulation/Coalgebra/MealyMachine.lean")]
  let behaviorName := "MealyMachine.behavior"
  let primitives ← Design.Elaborate.designPrimitivesOf package sources
    (design.boxes.map (·.primitive) ++ [behaviorName])
  let behavior := match primitives.lookup behaviorName with
    | some (.ok primitive) => some primitive.declaration
    | _ => none
  let context ← contextOf
  -- The names of the package read and print after its namespace, as the elaborator reads them.
  withTheReader Lean.Core.Context (fun core ↦ { core with currNamespace := package }) do
  let .ok (checked, _) ←
      (Design.Elaborate.Wiring.bindingsOf context.rules primitives behavior design).run
    | return .error "the elaboration refuses the design"
  let outcome ← Design.Elaborate.outcomeOf context
    (JavaScript.unavailableOf JavaScript.Effect.rule) design.name [] checked
  unless outcome.refusals.isEmpty do return .error "a binding has no term of the core"
  let some outputs := checked.find? (·.box == "outputs") | return .error "the design has no outputs"
  -- The lowering takes the design by the names of Effect, so the statement does as well.
  let names ← targetNamesOf
  let bundles ← bundlesOf package names
  let instances ← instancesOf package outputs.value
  let interpretation ← interpretationOf package outputs.value [] (Lean.mkConst ``Id [0])
    (bundles.map (·.1)) fun types ↦ instances.mapM fun (callee, leading, carriers) ↦
      calleeEntryOf bundles [] types callee leading carriers names
  let entries ← instances.mapM fun (callee, leading, carriers) ↦
    calleeEntryOf bundles [] (Lean.mkApp (Lean.mkConst ``Core.Interpretation.types)
      interpretation) callee leading carriers names
  let types := Lean.mkApp (Lean.mkConst ``Core.Interpretation.types) interpretation
  -- Every binding in order, with the semantic type of each binding before it.
  let (_, certificates) ← outcome.design.bindings.foldlM (init := ([], []))
      fun ((typed : List (String × Core.SemanticType × Design.Elaborate.Checked)),
        certificates) binding ↦ do
    let some boxChecked := checked.find? (·.name == binding.name)
      | return (typed, certificates ++ [(binding.name, "the binding has no term of Lean")])
    -- The semantic type of the binding: the result of the combinator that it calls, as the
    -- interpretation gives it, and the type of Lean of its term otherwise.
    let type? ← match binding.term with
      | .global reference instantiation arguments | .call (.global reference instantiation
          arguments) [] => do
        let key := (reference, (Core.instantiationOf? instantiation).getD [])
        pure ((entries.find? (·.1 == key)).bind fun (_, entryType, _) ↦
          resultTypeOf arguments.length entryType)
      | _ => do
        if let some type ← semanticOfExpression [] (fuelOf boxChecked.type) boxChecked.type then
          pure (some type)
        else pure ((← coreTypeOf context boxChecked.type).bind (·.semantic? {}))
    let some type := type?
      | return (typed, certificates ++ [(binding.name, "the binding has no semantic type")])
    -- The bindings that the term names, the context of the term, the binding bound last first.
    let wired := boxChecked.arguments.filterMap fun
      | .wire box => (typed.find? fun (_, _, other) ↦ other.box == box)
      | .term _ => none
    let bindingContext : Core.Context := wired.reverse.map fun (wiredName, wiredType, _) ↦
      (wiredName, wiredType)
    -- The term of Lean as a function of the bindings that it names, in the order of the context.
    let ordered := wired.reverse
    let environment ← Lean.getEnv
    let valuesType := Lean.mkApp2 (Lean.mkConst ``Core.Context.Denotation) types
      (Lean.toExpr bindingContext)
    let meaning ← Lean.Meta.withLocalDeclD `values valuesType fun valuesVariable ↦ do
      -- The value of every binding that the term names, the first component of the rest of the
      -- values before it, and the structure of its carrier and of its record where it is a
      -- bundled structure, at the carrier that the definitions of the theory give the binding.
      let (stood, _) ← ordered.foldlM (init := ([], valuesVariable))
        fun (stood, rest) (_, _, other) ↦ do
          let value := Lean.mkProj ``Prod 0 rest
          let otherType ← Lean.Meta.whnfR other.type
          let standing ← match ← bundledOf otherType with
            | none => pure value
            | some structureName => do
              let fields := Lean.getStructureFields environment structureName
              let (arguments, _) ← fields.zipIdx.foldlM (init := (#[], value))
                fun (arguments, record) (field, fieldIndex) ↦ do
                  let projection ← Lean.Meta.mkProjection other.value field
                  if (← Lean.Meta.whnfR (← Lean.Meta.inferType projection)).isSort then
                    return (arguments.push (Core.reducedCarrierOf environment
                      (fuelOf other.value + unfoldingDepth)
                      (.proj structureName fieldIndex other.value)), record)
                  return (arguments.push (Lean.mkProj ``Prod 0 record),
                    Lean.mkProj ``Prod 1 record)
              let constructor := Lean.getStructureCtor environment structureName
              pure (Lean.mkAppN (Lean.mkConst constructor.name otherType.getAppFn.constLevels!)
                (otherType.getAppArgs ++ arguments))
          return (stood ++ [(other.box, standing)], Lean.mkProj ``Prod 1 rest)
      let arguments := boxChecked.arguments.filterMap fun
        | .wire box => stood.lookup box
        | .term argument => some argument
      let applied := (Lean.mkAppN boxChecked.function arguments.toArray).headBeta
      -- The record of the value fields of the result, where it is a bundled structure.
      let result ← recordFunctionOf types applied [] fun _ _ ↦ none
      Lean.Meta.mkLambdaFVars #[valuesVariable] result
    let certificate ← certifyBinding interpretation binding.term bindingContext type meaning
    let certificate := match certificate with
      | .ok text => text
      | .error reason => reason
    return (typed ++ [(binding.name, type, boxChecked)],
      certificates ++ [(binding.name, certificate)])
  return .ok certificates

end

/--
info: Except.ok [("box3",
  "certified by the assumptions [rationalAdd] and the declarations [Falkara.Simulation.MealyMachine.ofFunction/1]"),
 ("box5",
  "certified by the assumptions [rationalAdd] and the declarations [Falkara.Simulation.MealyMachine.ofFunction/1]"),
 ("box6",
  "certified by the assumptions [rationalMultiply] and the declarations [Falkara.Simulation.MealyMachine.ofFunction/1]"),
 ("machine",
  "certified by the assumptions [rationalLiteral] and the declarations [Falkara.Simulation.MealyMachine.feedback/1, Falkara.Simulation.MealyMachine.series/2, Falkara.Simulation.MealyMachine.ofFunction/1, Falkara.Simulation.MealyMachine.parallel/2, Falkara.Simulation.MealyMachine.identity()]"),
 ("state", "certified by the assumptions [rationalLiteral] and the declarations []"),
 ("inputs", "certified by the assumptions [streamCons, rationalLiteral, streamConst] and the declarations []"),
 ("outputs", "certified by the assumptions [] and the declarations [Falkara.Simulation.MealyMachine.behavior/3]")]
-/
#guard_msgs in
#eval designCertificatesOf "Twice"
  (include_str "../../../../../applications/editor/designs/Twice.wiring.json")

/--
info: Except.ok [("box3",
  "certified by the assumptions [rationalAdd] and the declarations [Falkara.Simulation.MealyMachine.ofFunction/1]"),
 ("machine",
  "certified by the assumptions [] and the declarations [Falkara.Simulation.MealyMachine.feedback/1, Falkara.Simulation.MealyMachine.series/2, Falkara.Simulation.MealyMachine.ofFunction/1]"),
 ("state", "certified by the assumptions [rationalLiteral] and the declarations []"),
 ("inputs", "certified by the assumptions [streamCons, rationalLiteral, streamConst] and the declarations []"),
 ("outputs", "certified by the assumptions [] and the declarations [Falkara.Simulation.MealyMachine.behavior/3]")]
-/
#guard_msgs in
#eval designCertificatesOf "Accumulator"
  (include_str "../../../../../applications/editor/designs/Accumulator.wiring.json")

/--
info: Except.ok [("box3",
  "certified by the assumptions [rationalAdd] and the declarations [Falkara.Simulation.MealyMachine.ofFunction/1]"),
 ("box5",
  "certified by the assumptions [rationalLessThan] and the declarations [Falkara.Simulation.MealyMachine.ofFunction/1]"),
 ("box7", "certified by the assumptions [] and the declarations [Falkara.Simulation.MealyMachine.ofFunction/1]"),
 ("machine",
  "certified by the assumptions [rationalLiteral] and the declarations [Falkara.Simulation.MealyMachine.feedback/1, Falkara.Simulation.MealyMachine.series/2, Falkara.Simulation.MealyMachine.ofFunction/1, Falkara.Simulation.MealyMachine.parallel/2, Falkara.Simulation.MealyMachine.identity()]"),
 ("state", "certified by the assumptions [rationalLiteral] and the declarations []"),
 ("inputs", "certified by the assumptions [streamCons, rationalLiteral, streamConst] and the declarations []"),
 ("outputs", "certified by the assumptions [] and the declarations [Falkara.Simulation.MealyMachine.behavior/3]")]
-/
#guard_msgs in
#eval designCertificatesOf "Threshold"
  (include_str "../../../../../applications/editor/designs/Threshold.wiring.json")
