module

meta import all TranslatorTest.Core.Semantics.RoundTrip
public meta import Correctness.Target.JavaScript.Effect.Implementation
meta import Correctness.Target.JavaScript.Status
public meta import Lean.Elab.Term
meta import Lean.Elab.Tactic
meta import Translator.Core.Rename
meta import Translator.Source.Lean.Body
meta import Translator.Source.Lean.Reify.Declaration
meta import Translator.Driver.Translate
import Design.Emit.Exports.Command
import Correctness.Target.JavaScript.Effect.Implementation
import Correctness.Target.JavaScript.Status
import Translation.Comments.Effect
import Translation.Descriptions
import Translation.Instances
import Translation.Names.Effect
import Translation.Rules
import all Catalog.Category.Functor
import all Catalog.System.Coalgebra
import all Falkara.Cli.Filename
import all Falkara.Presentation.Colorimetry.Chromaticity
import all Falkara.Presentation.Colorimetry.Tristimulus
import all Falkara.Simulation.Coalgebra.DeterministicAutomaton
import all Falkara.Simulation.Coalgebra.MealyMachine
import all Falkara.Simulation.Coalgebra.ResumptionCoalgebra
import all Falkara.Simulation.Coalgebra.SequenceCoalgebra
import all Falkara.Simulation.Coalgebra.StreamCoalgebra
import all Falkara.Simulation.Functor.EffectFunctor
-- The kernel decides that a term is free of capture by the names that the lowering writes, which
-- the functions of the strings of Lean build, and by the equality of the strings, which the order
-- of the strings of Lean gives, from the comparison of their bytes.
import all Init.Data.ByteArray.Lex
import all Init.Data.Nat.Bitwise.Basic
import all Init.Data.Order.Factories
import all Init.Data.Repr
import all Init.Data.String.Basic
import all Init.Data.String.Defs
import all Init.Data.String.Modify
import all Init.Data.String.Pattern.Basic
import all Init.Data.String.Pattern.Memcmp
import all Init.Data.String.Pattern.String
import all Init.Data.String.Slice
import all Init.Data.String.Slice.Pattern
import all Init.Data.String.TakeDrop
import all Init.Prelude
import all Translator.Target.JavaScript.Lowering.Block
import all Translator.Target.JavaScript.Lowering.Naming
import all Translator.Target.JavaScript.Lowering.Term
import all Translator.Target.JavaScript.Name

/-!
# Lowering

The module defines the check that the certificate of the declaration applies to the functions of
the theory that the translator writes: for every function of Falkara Presentation, Falkara Cli, and
Falkara Simulation that the reading reads, at its monad and at the identity monad, the kernel of
Lean checks the theorem that the declaration that the implementation of the function is, wherever
it is one, gives, in an environment of its module, a value that, called with a value for every
parameter, gives a value that represents the definition applied to the values of the arguments,
for every type of every type parameter and carrier and every monad where the monad is a parameter,
given the hypothesis that the host runs the models of the fiber, of the streams, and of the channels
of Effect, which proves the assumptions of the operations of a monad, of the streams, and of the
resumptions and the assumption of {lit}`Function.dual`, the assumptions that neither the hypothesis
nor the model of JavaScript proves of the other primitives that the body applies, the
representation of the declarations of the theory, of the structures, and of the bundled structures
that the body names, in the environment alone, and an environment that binds no name
{lit}`undefined`. The check lists, for every function, the form of its
declaration, the assumptions, the primitives that rest on the model of the runtime, and the
declarations that the theorem rests on, and for every function that it leaves out, the reason.

## Implementation Notes

The theorem instantiates the certificate at the body and the signature of the function, the
interpretation under which the function of its parameters that the body is means the definition
it was read from, as the round trip gives it, and the semantic types of the parameters and of the
result, and closes the conditions of the certificate that the body fixes, that the function of its
parameters lies in the covered fragment, that it binds no name that the expression of a declaration
or a constructor may read in its module, and that it means the definition, by the kernel of Lean,
which reduces them by definition, as the round trip closes the meaning of the body, or, where the
two steps of an unfold differ by the eta rule of pairs within an option, by the congruence by which
the round trip closes it. The kernel of Lean does not reduce the equality of two types of the core,
which the form of the declaration compares, so the theorem takes the form as the translator
computes it, and the semantic type of the last parameter, a stream or a sequence, where a stream
pipes into the function. The check adds the theorem to no environment, so a condition that fails is
a type error of the kernel.

The assumptions of the rules whose templates are operators or literals of JavaScript are theorems
of the certificate, so the theorem discharges them by those theorems and rests on the rest alone. A
body that applies a primitive whose assumption the certificate does not state yet, which is the
proposition that is false, is left out, as the theorem would hold of it for no reason.

The forms of the fragment that no function of the theory takes are checked on terms of their own:
the call without arguments of a declaration that takes type parameters alone, by the theorem at an
interpretation of one such declaration, the refusal of a function and a binding of the name
{lit}`undefined`, the one value of the type of one value, and a term that captures the name of a
declaration of its module and does not in another.

The check compares the result with its expected value by {lit}`#guard_msgs` on {lit}`#eval`, as
{lit}`#guard` emits no message on success, which the linter {option}`linter.hashCommand` of
Mathlib refuses.
-/

export_library "../../../../../libraries/presentation/Presentation.library.json"
export_library "../../../../../libraries/simulation/Simulation.library.json"
export_library "../../../../../libraries/cli/Cli.library.json"

open Translator Translator.Driver Translator.Source.Lean Translator.Target

public meta section

/-- Gives the naming of Effect of the declarations of a list, as an expression of Lean: the
function that gives every declaration of the list the naming that a function gives it, decided by
the equality of names that the kernel reduces, and every other declaration the naming without
words of no module. -/
def namingExpressionOf (namingOf : Lean.Name → JavaScript.Naming)
    (declarations : List Lean.Name) : Lean.MetaM Lean.Expr := do
  let namingType := Lean.mkConst ``JavaScript.Naming
  let expressionOf := fun (naming : JavaScript.Naming) ↦
    Lean.mkApp4 (Lean.mkConst ``JavaScript.Naming.mk) (Lean.toExpr naming.module)
      (Lean.toExpr naming.words) (Lean.toExpr naming.takesModuleName)
      (Lean.toExpr naming.unchecked)
  Lean.Meta.withLocalDeclD `declaration (Lean.mkConst ``Lean.Name) fun bound ↦ do
    let naming ← declarations.eraseDups.foldrM
      (init := expressionOf { module := .anonymous, words := [] }) fun declaration rest ↦ do
        return Lean.mkApp5 (Lean.mkConst ``ite [.one]) namingType
          (← Lean.Meta.mkEq bound (Lean.toExpr declaration))
          (Lean.mkApp2 (Lean.mkConst ``Core.nameDecEq) bound (Lean.toExpr declaration))
          (expressionOf (namingOf declaration)) rest
    Lean.Meta.mkLambdaFVars #[bound] naming

end

meta section

-- The statement and the proof name the variables that the check binds by their names.
set_option hygiene false in
/-- Gives how the certificate of the declaration applies to a function with a body and a signature,
whose parameters take semantic types and whose result takes a semantic type, against a meaning,
under an interpretation, for every value of the variables of a list, written in a module by a
context that gives every declaration the naming that an expression of Lean gives it: the form of
the declaration, and the assumptions and the declarations of the theory that it rests on, where the
kernel of Lean accepts the theorem that instantiates it, with the proof that the function of its
parameters that the body is means the meaning by definition, or else, where a declaration is given,
by the congruence of the unfold that the term and the declaration both apply, or the reason why it
does not apply. -/
def certify (quantified : Array Lean.Expr) (interpretation : Lean.Expr) (body : Core.Body)
    (signature : Core.TypeTerm) (types : List Core.SemanticType) (result : Core.SemanticType)
    (meaning : Lean.Expr) (module : Lean.Name) (naming : Lean.Expr)
    (declaration : Option Lean.Name := none) :
    Lean.Elab.TermElabM (Except String String) := do
  if body.lambda.primitives.any
      (Correctness.Target.JavaScript.Certificate.effect.status · == .unstated) then
    return .error "the body applies a primitive whose assumption the certificate does not state"
  let written := JavaScript.parametersAndResultOf signature
  let form := JavaScript.formOf written.1 written.2
  -- Whether the last parameter takes a stream, or else a sequence, where it takes either.
  let streamed : Option Bool := match types.getLast? with
    | some (.stream _) => some true
    | some (.sequence _) => some false
    | _ => none
  if form == .pipeable && streamed.isNone then
    return .error "a stream pipes into the function at a parameter of another semantic type"
  let typesOf := Lean.mkApp (Lean.mkConst ``Core.Interpretation.types) interpretation
  let values := Lean.mkApp2 (Lean.mkConst ``Core.Context.Denotation) typesOf
    (Lean.toExpr ([] : Core.Context))
  let term := Lean.mkApp (Lean.mkConst ``Core.Body.lambda) (Lean.toExpr body)
  let semantic := Lean.mkConst ``Core.SemanticType
  let semantics := Lean.mkApp (Lean.mkConst ``List [0]) semantic
  let type := types.foldr .function result
  let meaningType := Lean.mkForall `values .default values
    (Lean.mkApp2 (Lean.mkConst ``Core.SemanticType.Denotation) typesOf (Lean.toExpr type))
  let covered := Lean.mkApp3 (Lean.mkConst ``Eq [1]) (Lean.mkConst ``Bool)
    (Lean.mkApp (Lean.mkConst ``Core.Term.covered) term) (Lean.mkConst ``Bool.true)
  let namingType := Lean.mkForall `declaration .default (Lean.mkConst ``Lean.Name)
    (Lean.mkConst ``JavaScript.Naming)
  -- The freedom of capture of the term at the naming of a variable.
  let captureFreeAt := fun (namingVariable : Lean.Expr) ↦
    Lean.mkApp5 (Lean.mkConst ``Core.Term.captureFree) interpretation namingVariable
      (Lean.mkConst ``JavaScript.Runtime.effect) (Lean.toExpr (some module)) term
  let freeAt := fun (namingVariable : Lean.Expr) ↦
    Lean.mkApp3 (Lean.mkConst ``Eq [1]) (Lean.mkConst ``Bool) (captureFreeAt namingVariable)
      (Lean.mkConst ``Bool.true)
  let denotation := Lean.mkApp4 (Lean.mkConst ``Core.Term.denote) interpretation
    (Lean.toExpr ([] : Core.Context)) term (Lean.toExpr type)
  let denotedType ← Lean.Meta.mkEq denotation (← Lean.Meta.mkSome meaningType meaning)
  -- The form of the declaration, which the kernel of Lean does not compute, as it does not reduce
  -- the equality of two types of the core, so the theorem takes it as the translator computes it.
  let formName ← match form with
    | .plain => `(JavaScript.FunctionForm.plain)
    | .dual => `(JavaScript.FunctionForm.dual)
    | .pipeable => `(JavaScript.FunctionForm.pipeable)
  -- The model of `Function.dual` where the declaration calls it, and every other form ruled out by
  -- the form of the declaration.
  let conclusion ← `(∃ value, JavaScript.Declares host environment statement value ∧
    Correctness.Target.JavaScript.RepresentsCall host representation value []
      body.parameters.length type (meaning ()))
  let dual ← if form == .dual then
      `(fun _ ↦ Correctness.Target.JavaScript.Runtime.Effect.Hypothesis.dual hypothesis)
    else `(fun isDual ↦ absurd (formed.symm.trans (ranIn ▸ isDual)) (by decide))
  let streams ← match form, streamed with
    | .pipeable, some true => `(fun _ ↦ ⟨_, .inl rfl⟩)
    | .pipeable, _ => `(fun _ ↦ ⟨_, .inr rfl⟩)
    | _, _ => `(fun isPipeable ↦ absurd (formed.symm.trans (ranIn ▸ isPipeable)) (by decide))
  -- Whether the kernel accepts the theorem, given the proof that the term means the meaning.
  let accepts := fun (denotedValue : Lean.Expr) ↦
  Lean.Meta.withLetDecl `interpretation (Lean.mkConst ``Core.Interpretation) interpretation
      fun interpretationVariable ↦
    Lean.Meta.withLetDecl `body (Lean.mkConst ``Core.Body) (Lean.toExpr body) fun bodyVariable ↦
    Lean.Meta.withLetDecl `signature (Lean.mkConst ``Core.TypeTerm) (Lean.toExpr signature)
      fun signatureVariable ↦
    Lean.Meta.withLetDecl `term (Lean.mkConst ``Core.Term)
      (Lean.mkApp (Lean.mkConst ``Core.Body.lambda) bodyVariable) fun termVariable ↦
    Lean.Meta.withLetDecl `types semantics (Lean.toExpr types) fun typesVariable ↦
    Lean.Meta.withLetDecl `result semantic (Lean.toExpr result) fun resultVariable ↦
    Lean.Meta.withLetDecl `type semantic (Lean.toExpr type) fun typeVariable ↦
    Lean.Meta.withLetDecl `meaning meaningType meaning fun meaningVariable ↦
    Lean.Meta.withLetDecl `covered covered
      (Lean.mkApp2 (Lean.mkConst ``Eq.refl [1]) (Lean.mkConst ``Bool)
        (Lean.mkApp (Lean.mkConst ``Core.Term.covered) term)) fun coveredVariable ↦
    Lean.Meta.withLetDecl `written (Lean.mkConst ``Lean.Name) (Lean.toExpr module)
      fun writtenVariable ↦
    Lean.Meta.withLetDecl `naming namingType naming fun namingVariable ↦
    Lean.Meta.withLetDecl `free (freeAt namingVariable)
      (Lean.mkApp2 (Lean.mkConst ``Eq.refl [1]) (Lean.mkConst ``Bool)
        (captureFreeAt namingVariable))
      fun freeVariable ↦
    Lean.Meta.withLetDecl `denoted denotedType denotedValue fun denotedVariable ↦ do
      let statement ← `(∀ (host : JavaScript.Host)
          (representation : Correctness.Target.JavaScript.Representation interpretation)
          (context : JavaScript.Context) (bundles : List Lean.Name)
          (functions : List (Lean.Name × String)) (reference : Lean.Name)
          (documentation : Core.Documentation) (typeParameters : List String)
          (monad : Option Core.FunctionMonad) (statement : JavaScript.Statement),
        context.runtime = .effect →
        JavaScript.formIn .effect (JavaScript.parametersAndResultOf signature).1
            (JavaScript.parametersAndResultOf signature).2 = $formName →
        JavaScript.implementationOf context bundles functions reference documentation
          typeParameters monad signature body = .ok statement →
        context.mainModule = written →
        context.namingOf = naming →
        ∀ (environment : JavaScript.Environment),
        Correctness.Target.JavaScript.Certificate.effect.Hypothesis host representation →
        (∀ primitive ∈ term.primitives,
          Correctness.Target.JavaScript.Certificate.effect.status primitive ≠ .proved →
          Correctness.Target.JavaScript.Certificate.effect.status primitive ≠ .conditional →
          Correctness.Target.JavaScript.Assumption .effect host representation primitive) →
        (∀ global ∈ term.globals, Correctness.Target.JavaScript.Effect.Global host representation
          { theory := context.theory, namingOf := context.namingOf,
            parametersOf := context.parametersOf, readers := [],
            module := some context.mainModule, bundles, functions, monad,
            runtime := context.runtime } environment global) →
        (∀ reference interpreted, interpretation.structure? reference = some interpreted →
          Correctness.Target.JavaScript.Effect.Structure host representation
            { theory := context.theory, namingOf := context.namingOf,
              parametersOf := context.parametersOf, readers := [],
              module := some context.mainModule, bundles, functions, monad,
              runtime := context.runtime }
            environment reference interpreted) →
        (∀ reference ∈ interpretation.bundles, Correctness.Target.JavaScript.Effect.Bundle host
          { theory := context.theory, namingOf := context.namingOf,
            parametersOf := context.parametersOf, readers := [],
            module := some context.mainModule, bundles, functions, monad,
            runtime := context.runtime }
          environment reference) →
        environment.lookup "undefined" = none → $conclusion)
      let certificate ← `(Correctness.Target.JavaScript.Effect.represents_of_implementationOf host
            representation (types := types) (result := result) implemented covered
            (by rw [writtenIn, namedIn, ranIn]; exact free)
            (fun primitive member ↦ ranIn ▸
              if isProved :
                  Correctness.Target.JavaScript.Certificate.effect.status primitive = .proved then
                Correctness.Target.JavaScript.Certificate.effect.proved host representation isProved
              else if isConditional :
                  Correctness.Target.JavaScript.Certificate.effect.status primitive = .conditional
              then
                Correctness.Target.JavaScript.Certificate.effect.conditional host representation
                  hypothesis isConditional
              else assumed primitive member isProved isConditional)
            named structured bundled unbound $dual $streams rfl denoted)
      let proof ← `(fun host representation _ _ _ _ _ _ _ _ ranIn formed implemented writtenIn
        namedIn _ hypothesis assumed named structured bundled unbound ↦ $certificate)
      let statementExpression ← Lean.Elab.Term.elabType statement
      let proofExpression ← Lean.Elab.Term.elabTermEnsuringType proof (some statementExpression)
      Lean.Elab.Term.synthesizeSyntheticMVarsNoPostponing
      let fixed := #[interpretationVariable, bodyVariable, signatureVariable, termVariable,
        typesVariable, resultVariable, typeVariable, meaningVariable, coveredVariable,
        writtenVariable, namingVariable, freeVariable, denotedVariable]
      let type ← Lean.instantiateMVars (← Lean.Meta.mkForallFVars quantified
        (← Lean.Meta.mkLetFVars fixed statementExpression))
      let value ← Lean.instantiateMVars (← Lean.Meta.mkLambdaFVars quantified
        (← Lean.Meta.mkLetFVars fixed proofExpression))
      let declaration := Lean.Declaration.thmDecl
        { name := `certificate, levelParams := [], type, value }
      let options := Lean.maxHeartbeats.set (← Lean.getOptions) 0
      return (← Lean.getEnv).addDeclCore (Lean.Core.getMaxHeartbeats options).toUSize
        (Lean.maxRecDepth.get options).toUSize declaration none matches .ok _
  let statusOf := Correctness.Target.JavaScript.Certificate.effect.status
  let assumed := (body.lambda.primitives.eraseDups.filter (statusOf · == .assumed)).map (·.word)
  let modeled := (if form == .dual then ["Function.dual"] else []) ++
    (body.lambda.primitives.eraseDups.filter (statusOf · == .conditional)).map (·.word)
  -- A declaration by its number of arguments, `0` where the term names it without a call, and
  -- `()` where it calls it with none.
  let calls := body.lambda.globals.map fun (reference, _, arity) ↦ (reference, arity)
  let named := calls.eraseDups.map fun
    | (reference, none) => s!"{reference}/0"
    | (reference, some 0) => s!"{reference}()"
    | (reference, some arity) => s!"{reference}/{arity}"
  let declared := match form with
    | .plain => "an arrow function"
    | .dual => "the function that Function.dual gives"
    | .pipeable => "a function that a stream pipes into"
  let certified := if modeled.isEmpty then
      s!"certified as {declared} by the assumptions {assumed} and the declarations {named}"
    else
      s!"certified as {declared} by the assumptions {assumed}, the model of the runtime for \
        {modeled}, and the declarations {named}"
  if ← accepts (← Lean.Meta.mkEqRefl denotation) then return .ok certified
  -- The term means the definition by the congruence of the unfold that both apply, at steps that
  -- differ by the eta rule of pairs within an option, as the round trip closes it, stated of the
  -- meaning that the kernel reduces the denotation to.
  let some declaration := declaration | return .error "the kernel refuses the certificate"
  let .ok reduced := Lean.Kernel.whnf (← Lean.getEnv) (← Lean.getLCtx) denotation
    | return .error "the kernel refuses the certificate"
  let goal ← Lean.Meta.mkFreshExprMVar
    (← Lean.Meta.mkEq reduced (← Lean.Meta.mkSome meaningType meaning))
  let .ok tactic := Lean.Parser.runParserCategory (← Lean.getEnv) `tactic
      s!"(apply congrArg some; funext; simp only [Translator.Core.Primitive.denote]; \
        delta {declaration}; congr 1; funext current; exact Option.map_id')"
    | return .error "the tactic does not parse"
  let remaining ← try Lean.Elab.Tactic.run goal.mvarId! (Lean.Elab.Tactic.evalTactic tactic)
    catch _ => pure [goal.mvarId!]
  unless remaining.isEmpty do return .error "the kernel refuses the certificate"
  if ← accepts (← Lean.instantiateMVars goal) then
    return .ok s!"{certified}, its meaning by a congruence"
  return .error "the kernel refuses the certificate"

/-- Gives how the certificate of the declaration applies to a function of a package with a body, at
the monad of the function or at the identity monad, against the definition as the round trip states
it, written in the module of the function by a context that gives every declaration of the modules
of the package, every declaration of the package that the definition uses, and every declaration
that the body names the naming that the translator gives it, or the reason why it does not
apply. The lowering takes the body by the names of Effect, so the certificate does as well. -/
def declarationCertificateOf (package name : Lean.Name) (body : Core.Body) (atIdentity : Bool) :
    Lean.Elab.TermElabM (Except String String) := do
  let names ← targetNamesOf
  let body := body.rename names
  let bundles ← bundlesOf package names
  let environment ← Lean.getEnv
  let namingOf ← Translator.Driver.namingOf package
  let declared := (environment.header.moduleNames.toList.filter package.isPrefixOf).flatMap
    fun module ↦ (Source.moduleOf environment module).declarations
  let used := ((← Lean.getConstInfo name).value?.map (·.getUsedConstants.toList)).getD []
    |>.filter package.isPrefixOf
  let naming ← namingExpressionOf namingOf
    (declared ++ used ++ body.lambda.globals.map (·.1) ++ bundles.map (·.1))
  let some signature := (← declarationsOf name).findSome? fun declaration ↦
      match declaration.rename names with
      | .function _ _ _ _ monad signature _ =>
        if (monad == some .identity) == atIdentity then some signature else none
      | _ => none
    | return .error "the function has no declaration at the monad"
  withStatement bundles package name body atIdentity (names := names)
      fun quantified interpretation type meaning ↦ do
    -- The semantic types of the parameters and of the result, as the type of the function of the
    -- parameters is the function of the first to the function of the rest.
    let (types, result) := (List.range body.parameters.length).foldl (init := ([], type))
      fun (types, rest) _ ↦ match rest with
        | .function domain codomain => (types ++ [domain], codomain)
        | rest => (types, rest)
    let typesOf := Lean.mkApp (Lean.mkConst ``Core.Interpretation.types) interpretation
    let values := Lean.mkApp2 (Lean.mkConst ``Core.Context.Denotation) typesOf
      (Lean.toExpr ([] : Core.Context))
    certify quantified interpretation body signature types result
      (Lean.mkLambda `values .default values meaning) (namingOf name).module naming (some name)

end

/--
info: [("Falkara.Presentation.Tristimulus.add",
    "certified as the function that Function.dual gives by the assumptions [rationalAdd], the model of the runtime for [Function.dual], and the declarations []"),
  ("Falkara.Presentation.Tristimulus.scale",
    "certified as the function that Function.dual gives by the assumptions [rationalMultiply], the model of the runtime for [Function.dual], and the declarations []"),
  ("Falkara.Presentation.Chromaticity.z",
    "certified as an arrow function by the assumptions [rationalSubtract, rationalLiteral] and the declarations []"),
  ("Falkara.Presentation.Chromaticity.ofTristimulus",
    "certified as an arrow function by the assumptions [optionMap₂, rationalDivide, rationalAdd] and the declarations []"),
  ("Falkara.Cli.isPortableFilenameCharacter",
    "certified as an arrow function by the assumptions [arrayContains] and the declarations [Falkara.Cli.portableFilenameCharacters/0]"),
  ("Falkara.Cli.isPortableFilename",
    "certified as an arrow function by the assumptions [stringCharacters, arrayLength, arrayEvery] and the declarations [Falkara.Cli.maximumFilenameLength/0, Falkara.Cli.isPortableFilenameCharacter/1]"),
  ("Falkara.Cli.hasLeadingHyphenMinus",
    "certified as an arrow function by the assumptions [optionAny, arrayHead, stringCharacters] and the declarations []"),
  ("Falkara.Cli.hasTrailingPeriod",
    "certified as an arrow function by the assumptions [optionAny, arrayLast, stringCharacters] and the declarations []"),
  ("Falkara.Cli.isReservedName",
    "certified as an arrow function by the assumptions [arrayContains, stringOfCharacters, arrayMap, characterToUpper, arrayTakeWhile, stringCharacters] and the declarations [Falkara.Cli.reservedNames/0]"),
  ("Falkara.Cli.isFilename",
    "certified as an arrow function by the assumptions [] and the declarations [Falkara.Cli.isPortableFilename/1, Falkara.Cli.hasLeadingHyphenMinus/1, Falkara.Cli.hasTrailingPeriod/1, Falkara.Cli.isReservedName/1]")]
-/
#guard_msgs in
#eval show Lean.Elab.TermElabM (List (String × String)) from do
  let rules ← rulesOf
  let environment ← Lean.getEnv
  let declarations := [`Falkara.Presentation, `Falkara.Cli].flatMap fun package ↦
    (environment.header.moduleNames.toList.filter package.isPrefixOf).flatMap fun module ↦
      (Source.moduleOf environment module).declarations.map (package, ·)
  let names ← declarations.filterM fun (_, name) ↦ return (← kindOf name) matches .function
  let context : ToCore.TermContext :=
    { rules, streams := [], unavailable := JavaScript.unavailableOf JavaScript.Effect.rule }
  names.mapM fun (package, name) ↦ do
    match ← bodyOf context name with
    | .error _ => return (name.toString, "the body has no term of the core")
    | .ok body =>
      let certificate := declarationCertificateOf package name body false
      return (name.toString, match ← Lean.withoutModifyingEnv certificate with
        | .ok result | .error result => result)

/--
info: [("Falkara.Simulation.MealyMachine.behavior",
    "certified as a function that a stream pipes into by the assumptions [], the model of the runtime for [streamMapAccum], and the declarations []"),
  ("Falkara.Simulation.MealyMachine.steps",
    "certified as a function that a stream pipes into by the assumptions [], the model of the runtime for [streamMapAccum], and the declarations []"),
  ("Falkara.Simulation.MealyMachine.mapOutput",
    "certified as the function that Function.dual gives by the assumptions [], the model of the runtime for [Function.dual, monadMap], and the declarations []"),
  ("Falkara.Simulation.MealyMachine.mapOutput at the identity monad",
    "certified as the function that Function.dual gives by the assumptions [], the model of the runtime for [Function.dual], and the declarations []"),
  ("Falkara.Simulation.MealyMachine.mapInput",
    "certified as the function that Function.dual gives by the assumptions [], the model of the runtime for [Function.dual], and the declarations []"),
  ("Falkara.Simulation.MealyMachine.series",
    "certified as the function that Function.dual gives by the assumptions [], the model of the runtime for [Function.dual, monadBind, monadMap], and the declarations []"),
  ("Falkara.Simulation.MealyMachine.series at the identity monad",
    "certified as the function that Function.dual gives by the assumptions [], the model of the runtime for [Function.dual], and the declarations []"),
  ("Falkara.Simulation.MealyMachine.parallel",
    "certified as the function that Function.dual gives by the assumptions [], the model of the runtime for [Function.dual, monadMap₂], and the declarations []"),
  ("Falkara.Simulation.MealyMachine.parallel at the identity monad",
    "certified as the function that Function.dual gives by the assumptions [], the model of the runtime for [Function.dual], and the declarations []"),
  ("Falkara.Simulation.MealyMachine.ofFunction",
    "certified as an arrow function by the assumptions [], the model of the runtime for [monadPure], and the declarations []"),
  ("Falkara.Simulation.MealyMachine.ofFunction at the identity monad",
    "certified as an arrow function by the assumptions [] and the declarations []"),
  ("Falkara.Simulation.MealyMachine.identity",
    "certified as an arrow function by the assumptions [] and the declarations [Falkara.Simulation.MealyMachine.ofFunction/1]"),
  ("Falkara.Simulation.MealyMachine.identity at the identity monad",
    "certified as an arrow function by the assumptions [] and the declarations [Falkara.Simulation.MealyMachine.ofFunction/1]"),
  ("Falkara.Simulation.MealyMachine.feedback",
    "certified as an arrow function by the assumptions [], the model of the runtime for [monadMap], and the declarations []"),
  ("Falkara.Simulation.MealyMachine.feedback at the identity monad",
    "certified as an arrow function by the assumptions [] and the declarations []"),
  ("Falkara.Simulation.MealyMachine.behaviorM",
    "certified as a function that a stream pipes into by the assumptions [], the model of the runtime for [monadicStreamMapAccum, monadMap], and the declarations []"),
  ("Falkara.Simulation.MealyMachine.stepsM",
    "certified as a function that a stream pipes into by the assumptions [], the model of the runtime for [monadicStreamMapAccum, monadMap], and the declarations []"),
  ("Falkara.Simulation.DeterministicAutomaton.behavior",
    "certified as a function that a stream pipes into by the assumptions [], the model of the runtime for [streamMap, streamScan], and the declarations []"),
  ("Falkara.Simulation.DeterministicAutomaton.mapOutput",
    "certified as the function that Function.dual gives by the assumptions [], the model of the runtime for [Function.dual], and the declarations []"),
  ("Falkara.Simulation.DeterministicAutomaton.mapInput",
    "certified as the function that Function.dual gives by the assumptions [], the model of the runtime for [Function.dual], and the declarations []"),
  ("Falkara.Simulation.DeterministicAutomaton.toMealyMachine",
    "certified as an arrow function by the assumptions [], the model of the runtime for [monadMap], and the declarations []"),
  ("Falkara.Simulation.DeterministicAutomaton.toMealyMachine at the identity monad",
    "certified as an arrow function by the assumptions [] and the declarations []"),
  ("Falkara.Simulation.DeterministicAutomaton.behaviorM",
    "certified as a function that a stream pipes into by the assumptions [], the model of the runtime for [monadicStreamMap, monadicStreamScan], and the declarations []"),
  ("Falkara.Simulation.SequenceCoalgebra.behavior",
    "certified as an arrow function by the assumptions [], the model of the runtime for [sequenceUnfold, optionMap], and the declarations [], its meaning by a congruence"),
  ("Falkara.Simulation.SequenceCoalgebra.steps",
    "certified as an arrow function by the assumptions [], the model of the runtime for [sequenceUnfold, optionMap], and the declarations []"),
  ("Falkara.Simulation.SequenceCoalgebra.mapOutput",
    "certified as the function that Function.dual gives by the assumptions [], the model of the runtime for [Function.dual, monadMap, optionMap], and the declarations []"),
  ("Falkara.Simulation.SequenceCoalgebra.mapOutput at the identity monad",
    "certified as the function that Function.dual gives by the assumptions [], the model of the runtime for [Function.dual, optionMap], and the declarations []"),
  ("Falkara.Simulation.SequenceCoalgebra.behaviorM",
    "certified as an arrow function by the assumptions [], the model of the runtime for [monadicStreamUnfoldOption, monadMap, optionMap], and the declarations []"),
  ("Falkara.Simulation.SequenceCoalgebra.stepsM",
    "certified as an arrow function by the assumptions [], the model of the runtime for [monadicStreamUnfoldOption, monadMap, optionMap], and the declarations []"),
  ("Falkara.Simulation.ResumptionCoalgebra.toSequenceCoalgebra",
    "certified as an arrow function by the assumptions [], the model of the runtime for [monadMap, sumGetRight], and the declarations []"),
  ("Falkara.Simulation.ResumptionCoalgebra.toSequenceCoalgebra at the identity monad",
    "certified as an arrow function by the assumptions [], the model of the runtime for [sumGetRight], and the declarations []"),
  ("Falkara.Simulation.ResumptionCoalgebra.behavior",
    "certified as an arrow function by the assumptions [] and the declarations [Falkara.Simulation.SequenceCoalgebra.behavior/2, Falkara.Simulation.ResumptionCoalgebra.toSequenceCoalgebra/1]"),
  ("Falkara.Simulation.ResumptionCoalgebra.steps",
    "certified as an arrow function by the assumptions [] and the declarations [Falkara.Simulation.SequenceCoalgebra.steps/2, Falkara.Simulation.ResumptionCoalgebra.toSequenceCoalgebra/1]"),
  ("Falkara.Simulation.ResumptionCoalgebra.behaviorM",
    "certified as an arrow function by the assumptions [] and the declarations [Falkara.Simulation.SequenceCoalgebra.behaviorM/2, Falkara.Simulation.ResumptionCoalgebra.toSequenceCoalgebra/1]"),
  ("Falkara.Simulation.ResumptionCoalgebra.stepsM",
    "certified as an arrow function by the assumptions [] and the declarations [Falkara.Simulation.SequenceCoalgebra.stepsM/2, Falkara.Simulation.ResumptionCoalgebra.toSequenceCoalgebra/1]"),
  ("Falkara.Simulation.ResumptionCoalgebra.channel",
    "certified as an arrow function by the assumptions [], the model of the runtime for [resumptionUnfold, sumMap], and the declarations []"),
  ("Falkara.Simulation.ResumptionCoalgebra.channelM",
    "certified as an arrow function by the assumptions [], the model of the runtime for [monadicResumptionUnfold, monadMap, sumMap], and the declarations []"),
  ("Falkara.Simulation.StreamCoalgebra.behavior",
    "certified as an arrow function by the assumptions [], the model of the runtime for [streamUnfold], and the declarations []"),
  ("Falkara.Simulation.StreamCoalgebra.steps",
    "certified as an arrow function by the assumptions [], the model of the runtime for [streamUnfold], and the declarations []"),
  ("Falkara.Simulation.StreamCoalgebra.mapOutput",
    "certified as the function that Function.dual gives by the assumptions [], the model of the runtime for [Function.dual, monadMap], and the declarations []"),
  ("Falkara.Simulation.StreamCoalgebra.mapOutput at the identity monad",
    "certified as the function that Function.dual gives by the assumptions [], the model of the runtime for [Function.dual], and the declarations []"),
  ("Falkara.Simulation.StreamCoalgebra.toMealyMachine",
    "certified as an arrow function by the assumptions [] and the declarations []"),
  ("Falkara.Simulation.StreamCoalgebra.behaviorM",
    "certified as an arrow function by the assumptions [], the model of the runtime for [monadicStreamUnfold, monadMap], and the declarations []"),
  ("Falkara.Simulation.StreamCoalgebra.stepsM",
    "certified as an arrow function by the assumptions [], the model of the runtime for [monadicStreamUnfold, monadMap], and the declarations []")]
-/
#guard_msgs in
#eval show Lean.Elab.TermElabM (List (String × String)) from do
  let rules ← rulesOf
  let environment ← Lean.getEnv
  let names := (environment.header.moduleNames.toList.filter (`Falkara.Simulation).isPrefixOf)
    |>.flatMap fun module ↦ (Source.moduleOf environment module).declarations
  let context : ToCore.TermContext :=
    { rules, streams := [], unavailable := JavaScript.unavailableOf JavaScript.Effect.rule }
  -- Every function takes the heartbeats of a command of its own.
  names.flatMapM fun name ↦ Lean.withCurrHeartbeats do
    unless (← kindOf name) matches .function do return []
    let .ok body ← bodyOf context name
      | return [(name.toString, "the body has no term of the core")]
    let certifyAt := fun (atIdentity : Bool) (term : Core.Term) ↦ do
      match ← Lean.withoutModifyingEnv (declarationCertificateOf `Falkara.Simulation name
          { body with term } atIdentity) with
      | .ok result | .error result => return result
    let generic ← certifyAt false body.term
    match ← functionMonadsOf rules (← Lean.getConstInfo name) with
    | some readings =>
      match readings.find? (·.2 == .identity), Core.Term.atIdentity name 4096 body.term with
      | some _, .ok erased =>
        return [(name.toString, generic),
          (s!"{name} at the identity monad", ← certifyAt true erased)]
      | _, _ => return [(name.toString, generic)]
    | none => return [(name.toString, generic)]

/-- The name of the declaration that {lit}`calledInterpretation` interprets. -/
def calledReference : Lean.Name :=
  `Called.called

/-- Gives the naming of a declaration of the checks: the word {lit}`called` in a module
{lit}`Called` for {lit}`calledReference`, as the module declares it, and the name of the
declaration in no module for every other declaration. -/
def calledNamingOf : Lean.Name → JavaScript.Naming
  | `Called.called => { module := `Called, words := ["called"] }
  | declaration => { module := .anonymous, words := [declaration.toString] }

/-- An interpretation of one declaration of the theory, the natural number 3 at the natural numbers
for its type parameter {lit}`α`, which takes type parameters alone and which a term calls with no
arguments. -/
def calledInterpretation : Core.Interpretation :=
  { types := { declared := fun _ ↦ Unit, parameters := fun _ ↦ Unit, monad := Id },
    monadInstance := inferInstanceAs (Monad Id), structures := [], bundles := [],
    globals := [((calledReference, [("α", .natural)]), ⟨.natural, (3 : ℕ)⟩)] }

/-- The call without arguments of a declaration that takes type parameters alone lowers to an
expression that represents its value, given its representation as a call without arguments, which
the kernel of Lean checks with the covered fragment, the freedom of capture, and the meaning of the
term by definition. -/
example (host : JavaScript.Host)
    (representation : Correctness.Target.JavaScript.Representation calledInterpretation)
    (lowering : JavaScript.TermContext) (readers : lowering.readers = [])
    (body : JavaScript.Body) (lowered : JavaScript.lowerBody lowering
      (.call (.global calledReference [("α", .natural)] []) []) = .ok body)
    (environment : JavaScript.Environment)
    (named : Correctness.Target.JavaScript.Effect.Global host representation lowering environment
      (calledReference, [("α", .natural)], some 0))
    (unbound : environment.lookup "undefined" = none) :
    Correctness.Target.JavaScript.Computes host representation environment
      (JavaScript.expressionOf body) .natural (3 : ℕ) :=
  Correctness.Target.JavaScript.Effect.computes_of_lowerBody (context := []) (type := .natural)
    (meaning := fun _ ↦ (3 : ℕ)) host representation readers rfl rfl lowered
    (fun _ member ↦ nomatch member)
    (fun global member ↦ by
      simp only [Core.Term.globals, List.mem_singleton] at member
      exact member ▸ named)
    (fun _ _ found ↦ nomatch found) (fun _ member ↦ nomatch member)
    (Correctness.Target.JavaScript.Effect.representsContext_nil host representation) unbound rfl

/-- info: [true, true, false, true, true] -/
#guard_msgs in
#eval
  -- A function and a binding of the name `undefined` refuse, as the name is the one value of the
  -- type of one value, which the lowering writes for `Term.unit` and the fragment covers.
  let lowering : JavaScript.TermContext :=
    { theory := `Called, namingOf := calledNamingOf, parametersOf := fun _ ↦ [],
      readers := [], runtime := .effect }
  [JavaScript.lowerBody lowering (.lambda ⟨.name "undefined", none⟩ (.bound "undefined"))
      matches .error .undefinedBinder,
    JavaScript.lowerBody lowering (.bind "undefined" (.number 1) .unit)
      matches .error .undefinedBinder,
    -- A term that binds the name that a declaration of its module takes there captures it, and
    -- the same term written in another module captures nothing.
    Core.Term.captureFree calledInterpretation calledNamingOf .effect (some `Called)
      (.lambda ⟨.name "called", none⟩ (.global calledReference [] [])),
    Core.Term.captureFree calledInterpretation calledNamingOf .effect (some `Other)
      (.lambda ⟨.name "called", none⟩ (.global calledReference [] [])),
    Core.Term.covered .unit && JavaScript.lowerBody lowering .unit matches
      .ok (.expression (.identifier "undefined"))]
