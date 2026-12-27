/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Correctness.Target.Python.Rule
public import Translator.Target.Python.Lowering

/-!
# Lowering

The module proves that the lowering to Python keeps the meaning of the core: of a term, of the body
of a function, and of every function of a module.

## Implementation Notes

The meaning of the core is partial, so the theorems speak of the terms and the functions that have
one alone. A function of the module means what the interpretation gives its declaration, and the
theorem of a module takes as a hypothesis that the body of the function means that value too, which
the reading of a definition proves by {tactic}`rfl`.
-/

@[expose] public section

namespace Translator.Correctness.Target.Python

open Core hiding Value Module
open Translator.Target.Python

/-- Tells whether an environment represents the values of the variables of a context, each under the
name of its variable. -/
def RepresentsContext {types : Types} (context : Context) (values : context.Denotation types)
    (environment : Environment) : Prop :=
  ∀ name type variableValue, context.lookup? types name = some ⟨type, variableValue⟩ →
    ∃ value, environment.lookup name = some value ∧
      represent? type (variableValue values) = some value

/-- Tells whether a call represents a function of Lean of a number of parameters: the call at the
values of Python that represent arguments, after the values of the arguments before them, gives the
value that represents the value of the function. -/
def RepresentsCall {types : Types} (call : List Value → Option Value) :
    ℕ → (type : SemanticType) → type.Denotation types → List Value → Prop
  | 0, type, x, arguments =>
    ∃ value, represent? type x = some value ∧ call arguments = some value
  | count + 1, .function domain codomain, function, arguments =>
    ∀ x value, represent? domain x = some value →
      RepresentsCall call count codomain (function x) (arguments ++ [value])
  | _ + 1, _, _, _ => False

/-- Tells whether the functions of a module represent the definitions that the module has written,
each the value that an interpretation gives its declaration. -/
def RepresentsDefinitions (interpretation : Interpretation) (functions : Functions)
    (definitions : Definitions) : Prop :=
  ∀ reference function, (reference, function) ∈ definitions →
    ∀ type value, interpretation.global? reference [] = some ⟨type, value⟩ →
      RepresentsCall (functions function.name) function.parameters.length type value []

variable {interpretation : Interpretation}

/-- Functions represent the definitions that other functions represent, given that both call every
function of the definitions alike. -/
theorem RepresentsDefinitions.congr {functions functions' : Functions} {definitions : Definitions}
    (represented : RepresentsDefinitions interpretation functions definitions)
    (alike : ∀ reference function, (reference, function) ∈ definitions →
      functions' function.name = functions function.name) :
    RepresentsDefinitions interpretation functions' definitions :=
  fun reference function member type value interpreted ↦
    alike reference function member ▸ represented reference function member type value interpreted

/-- An environment extended by the value that represents a value represents the context extended by
the variable of the value. -/
theorem RepresentsContext.extend {types : Types} {context : Context}
    {values : context.Denotation types} {environment : Environment} {type : SemanticType}
    {x : type.Denotation types} {value : Value}
    (represented : RepresentsContext context values environment)
    (representedValue : represent? type x = some value) (name : String) :
    RepresentsContext (types := types) ((name, type) :: context) (x, values)
      ((name, value) :: environment) := by
  intro found foundType variableValue lookup
  by_cases same : name = found
  · subst same
    simp only [Context.lookup?, ↓reduceIte, Option.some.injEq] at lookup
    cases lookup
    exact ⟨value, by simp, representedValue⟩
  · simp only [Context.lookup?, same, ↓reduceIte, Option.map_eq_some_iff] at lookup
    obtain ⟨⟨_, outer⟩, lookup, equal⟩ := lookup
    cases equal
    obtain ⟨value, lookedUp, representedOuter⟩ := represented _ _ _ lookup
    refine ⟨value, ?_, representedOuter⟩
    rw [List.lookup_cons, beq_false_of_ne (Ne.symm same)]
    exact lookedUp

section Term

variable {functions : Functions} {environment : Environment} {context : Context}
  {values : context.Denotation interpretation.types} {definitions : Definitions}

/-- A call that represents a function gives the value that represents the value of the function at
the arguments of a term, given that the expressions of the arguments keep their meanings. -/
theorem call_of_denoteArguments {call : List Value → Option Value} {terms : List Term}
    {written : List Expression}
    (arguments : List.Forall₂ (Writes functions environment context values) terms written) :
    ∀ {functionType type : SemanticType}
      {function : context.Denotation interpretation.types →
        functionType.Denotation interpretation.types}
      {meaning : context.Denotation interpretation.types → type.Denotation interpretation.types}
      {earlier : List Value},
      Term.denoteArguments interpretation context terms functionType type function = some meaning →
      RepresentsCall call written.length functionType (function values) earlier →
      ∃ value later, Expression.evaluateAll? functions environment written = some later ∧
        represent? type (meaning values) = some value ∧ call (earlier ++ later) = some value := by
  induction arguments with
  | nil =>
    intro functionType type function meaning earlier denoted represented
    simp only [Term.denoteArguments] at denoted
    split at denoted
    · rename_i equal
      subst equal
      cases denoted
      obtain ⟨value, representedValue, called⟩ := represented
      exact ⟨value, [], rfl, representedValue, by simpa using called⟩
    · cases denoted
  | cons first _ hypothesis =>
    intro functionType type function meaning earlier denoted represented
    cases functionType <;> try cases denoted
    simp only [Term.denoteArguments] at denoted
    obtain ⟨argument, argumentDenoted, denoted⟩ := Option.bind_eq_some_iff.mp denoted
    obtain ⟨argumentValue, argumentRepresented, evaluated⟩ := first.1 _ _ argumentDenoted
    obtain ⟨value, later, laterEvaluated, representedValue, called⟩ :=
      hypothesis denoted (represented _ _ argumentRepresented)
    refine ⟨value, argumentValue :: later, ?_, representedValue, by simpa using called⟩
    simp [Expression.evaluateAll?, evaluated, laterEvaluated]

mutual

/-- The expression that the lowering gives a term keeps the meaning of the term. -/
theorem writes_of_lowerTerm (representedContext : RepresentsContext context values environment)
    (representedDefinitions : RepresentsDefinitions interpretation functions definitions) :
    (term : Term) → {expression : Expression} →
    lowerTerm definitions term = .ok expression →
      Writes functions environment context values term expression
  | .bound name, _, lowered => by
    cases lowered
    refine ⟨fun type meaning denoted ↦ ?_, fun _ equal ↦ nomatch equal⟩
    obtain ⟨⟨found, variableValue⟩, lookup, denoted⟩ := Option.bind_eq_some_iff.mp denoted
    obtain ⟨value, lookedUp, represented⟩ := representedContext _ _ _ lookup
    dsimp only at denoted
    split at denoted
    · rename_i equal
      subst equal
      cases denoted
      exact ⟨value, represented, lookedUp⟩
    · cases found <;> first | cases denoted | cases represented
  | .natural value, _, lowered => by
    cases lowered
    refine ⟨fun type meaning denoted ↦ ?_, fun _ equal ↦ by cases equal; rfl⟩
    cases type <;> cases denoted
  | .number value, _, lowered => by
    cases lowered
    refine ⟨fun type meaning denoted ↦ ?_, fun _ equal ↦ nomatch equal⟩
    cases type <;> cases denoted
    exact ⟨_, rfl, rfl⟩
  | .global reference instantiation arguments, _, lowered => by
    refine ⟨fun type meaning denoted ↦ ?_, fun _ equal ↦ nomatch equal⟩
    cases instantiation with
    | cons => cases lowered
    | nil =>
      simp only [lowerTerm] at lowered
      split at lowered
      · cases lowered
      rename_i written loweredArguments
      split at lowered
      · cases lowered
      rename_i function defined
      have member : (reference, function) ∈ definitions := by
        obtain ⟨_, _, equal, -⟩ := List.lookup_eq_some_iff.mp defined
        simp [equal]
      split at lowered
      · rename_i count
        cases lowered
        obtain ⟨⟨functionType, functionValue⟩, interpreted, denoted⟩ :=
          Option.bind_eq_some_iff.mp denoted
        have represented := representedDefinitions _ _ member _ _ interpreted
        rw [count] at represented
        obtain ⟨value, later, evaluated, representedValue, called⟩ :=
          call_of_denoteArguments
            (writes_of_lowerTerms representedContext representedDefinitions arguments
              loweredArguments)
            denoted represented
        exact ⟨value, representedValue, by simpa [Expression.evaluate?, evaluated] using called⟩
      · cases lowered
  | .primitive primitive arguments, _, lowered => by
    refine ⟨?_, fun _ equal ↦ nomatch equal⟩
    simp only [lowerTerm] at lowered
    split at lowered
    · cases lowered
    rename_i written loweredArguments
    split at lowered
    · cases lowered
    rename_i rule
    cases lowered
    exact keeps_of_write?
      (writes_of_lowerTerms representedContext representedDefinitions arguments loweredArguments)
      rule
  | .sample .., _, lowered | .character .., _, lowered | .text .., _, lowered
  | .unit, _, lowered | .array .., _, lowered | .element .., _, lowered | .field .., _, lowered
  | .pair .., _, lowered | .apply .., _, lowered | .call .., _, lowered
  | .morphism .., _, lowered | .applyMorphism .., _, lowered | .lambda .., _, lowered
  | .bind .., _, lowered | .construct .., _, lowered | .functorMap .., _, lowered => by
    cases lowered

/-- The expressions that the lowering gives terms keep the meanings of the terms. -/
theorem writes_of_lowerTerms (representedContext : RepresentsContext context values environment)
    (representedDefinitions : RepresentsDefinitions interpretation functions definitions) :
    (terms : List Term) → {written : List Expression} →
    lowerTerms definitions terms = .ok written →
      List.Forall₂ (Writes functions environment context values) terms written
  | [], _, lowered => by
    cases lowered
    exact .nil
  | term :: rest, _, lowered => by
    simp only [lowerTerms] at lowered
    split at lowered
    · rename_i first others
      cases lowered
      exact .cons (writes_of_lowerTerm representedContext representedDefinitions term first)
        (writes_of_lowerTerms representedContext representedDefinitions rest others)
    all_goals cases lowered

end

end Term

variable {functions : Functions} {definitions : Definitions}

/-- The assignments and the returned expression that the lowering gives the term of a body evaluate
to the value that represents the meaning of the term. -/
theorem evaluateBody?_of_lowerBody
    (representedDefinitions : RepresentsDefinitions interpretation functions definitions) :
    ∀ {term : Term} {assignments : List (String × Expression)} {returned : Expression}
      {context : Context} {values : context.Denotation interpretation.types}
      {environment : Environment},
      lowerBody definitions term = .ok (assignments, returned) →
      RepresentsContext context values environment →
      ∀ type meaning, Term.denote interpretation context term type = some meaning →
        ∃ value, represent? type (meaning values) = some value ∧
          evaluateBody? functions returned environment assignments = some value := by
  intro term
  fun_induction lowerBody definitions term <;>
    intro _ _ context values environment lowered represented type meaning denoted <;> cases lowered
  · rename_i name value body assigned assignments returned loweredBody loweredValue hypothesis
    obtain ⟨valueType, -, denoted⟩ := Option.bind_eq_some_iff.mp denoted
    obtain ⟨valueMeaning, valueDenoted, denoted⟩ := Option.bind_eq_some_iff.mp denoted
    obtain ⟨bodyMeaning, bodyDenoted, denoted⟩ := Option.bind_eq_some_iff.mp denoted
    cases denoted
    obtain ⟨assignedValue, representedValue, evaluated⟩ :=
      (writes_of_lowerTerm represented representedDefinitions value loweredValue).1 _ _
        valueDenoted
    obtain ⟨result, representedResult, returns⟩ :=
      hypothesis loweredBody (represented.extend representedValue name) _ _ bodyDenoted
    exact ⟨result, representedResult, by simpa [evaluateBody?, evaluated] using returns⟩
  · rename_i term _ returned loweredTerm
    exact (writes_of_lowerTerm represented representedDefinitions term loweredTerm).1 _ _ denoted

/-- A call that binds parameters after the arguments before them, and then evaluates the body that
the lowering gives a term, represents the function of the parameters that the term means. -/
theorem representsCall_of_lowerBody
    (representedDefinitions : RepresentsDefinitions interpretation functions definitions)
    {term : Term} {assignments : List (String × Expression)} {returned : Expression}
    (lowered : lowerBody definitions term = .ok (assignments, returned))
    (call : List Value → Option Value) :
    ∀ (parameters : List String) {context : Context}
      {values : context.Denotation interpretation.types} {environment : Environment}
      {earlier : List Value} {type : SemanticType}
      {meaning : context.Denotation interpretation.types → type.Denotation interpretation.types},
      RepresentsContext context values environment →
      (∀ later, call (earlier ++ later) =
        (bindParameters? environment parameters later).bind fun bound ↦
          evaluateBody? functions returned bound assignments) →
      Term.denote interpretation context
        (parameters.foldr (fun parameter term ↦ Term.lambda ⟨.name parameter, none⟩ term) term)
        type = some meaning →
      RepresentsCall call parameters.length type (meaning values) earlier
  | [], context, values, environment, earlier, type, meaning, represented, called, denoted => by
    obtain ⟨value, representedValue, evaluated⟩ :=
      evaluateBody?_of_lowerBody representedDefinitions lowered represented _ _ denoted
    exact ⟨value, representedValue, by simpa [bindParameters?, evaluated] using called []⟩
  | parameter :: rest, context, values, environment, earlier, type, meaning, represented, called,
      denoted => by
    cases type <;> try cases denoted
    obtain ⟨bodyMeaning, bodyDenoted, denoted⟩ := Option.bind_eq_some_iff.mp denoted
    cases denoted
    intro x value representedValue
    refine representsCall_of_lowerBody representedDefinitions lowered call rest
      (represented.extend representedValue parameter) (fun later ↦ ?_) bodyDenoted
    simpa [bindParameters?] using called (value :: later)

/-- A function that Python defines as it stands takes names of bindings alone, no two parameters by
one name, and no name of a function that the module defines before it. -/
theorem of_checked {declaration : Lean.Name} {function : Function}
    {definition : Lean.Name × Function}
    (accepted : checked definitions declaration function = .ok definition) :
    definition = (declaration, function) ∧ (function.name :: function.locals).all isBindable ∧
      function.parameterNames.Nodup ∧
        ∀ name ∈ function.name :: function.locals, name ∉ definitions.map (·.2.name) := by
  unfold checked at accepted
  split at accepted
  · cases accepted
  rename_i bindable
  split at accepted
  · rename_i distinct
    split at accepted
    · cases accepted
    rename_i undefined
    cases accepted
    refine ⟨rfl, ?_, distinct, fun name member ↦ ?_⟩
    · simpa [List.find?_eq_none] using bindable
    · simpa using List.find?_eq_none.mp undefined name member
  · cases accepted

/-- Tells whether the body of every function that declarations hold means the value that an
interpretation gives the function. -/
def Interprets (interpretation : Interpretation)
    (declarations : List (Declaration TypeTerm Argument)) : Prop :=
  ∀ reference documentation signature body,
    .function reference documentation [] [] none signature (some body) ∈ declarations →
      ∀ type value, interpretation.global? reference [] = some ⟨type, value⟩ →
        body.denote interpretation type = some value

/-- The functions of a module represent its definitions after the function that the lowering gives a
declaration, given that they represent the definitions before it. -/
theorem representsDefinitions_cons {nameOf : Lean.Name → String}
    {declaration : Declaration TypeTerm Argument} {definition : Lean.Name × Function}
    (interprets : Interprets interpretation [declaration])
    (represented : RepresentsDefinitions interpretation (functionsOf (definitions.map (·.2)))
      definitions)
    (lowered : lowerDeclaration nameOf definitions declaration = .ok definition) :
    RepresentsDefinitions interpretation (functionsOf ((definition :: definitions).map (·.2)))
      (definition :: definitions) := by
  unfold lowerDeclaration at lowered
  split at lowered
  · rename_i reference documentation parameters result body
    split at lowered
    · rename_i types resultType _ _
      split at lowered
      · rename_i count
        split at lowered
        · cases lowered
        rename_i assignments returned loweredBody
        obtain ⟨rfl, bindable, distinct, undefined⟩ := of_checked lowered
        have names : body.parameters = (body.parameters.zip types).map (·.1) :=
          (List.map_fst_zip count.ge).symm
        intro found definition member type value interpreted
        rcases List.mem_cons.mp member with equal | member
        · cases equal
          obtain ⟨meaning, denoted, rfl⟩ := Option.map_eq_some_iff.mp
            (interprets reference _ _ _ List.mem_cons_self _ _ interpreted)
          -- A name of the function hides no function that the module defines before it.
          have visible := represented.congr (functions' := fun name values ↦
            if name ∈ Function.locals ⟨documentation.text, documentation.addresses,
              nameOf reference, body.parameters.zip types, resultType, assignments, returned⟩
            then none else functionsOf (definitions.map (·.2)) name values)
            fun reference function member ↦ by
              have fresh : function.name ∉ _ := fun hidden ↦
                undefined _ (List.mem_cons_of_mem _ hidden) (List.mem_map_of_mem member)
              simp [fresh]
          have length : (body.parameters.zip types).length = body.parameters.length := by
            simp [count]
          rw [length]
          refine representsCall_of_lowerBody visible loweredBody _ body.parameters
            (context := []) (environment := []) (fun _ _ _ lookup ↦ nomatch lookup)
            (fun later ↦ ?_) denoted
          simp only [List.map_cons, functionsOf, ↓reduceIte, Function.call?, List.nil_append]
          rw [ite_eq_left ⟨bindable, distinct⟩]
          simp only [Function.parameterNames, ← names]
        · refine represented.congr (fun reference function member ↦ ?_) _ _ member _ _ interpreted
          have other : nameOf _ ≠ function.name := fun equal ↦
            undefined _ List.mem_cons_self (equal ▸ List.mem_map_of_mem member)
          funext arguments
          simp only [List.map_cons, functionsOf, ite_eq_right other]
      · cases lowered
    · cases lowered
  · cases lowered

/-- The functions that the lowering gives declarations represent the definitions of the module, and
the module holds the definitions before the declarations and a function for every declaration. -/
theorem representsDefinitions_of_lowerDeclarations {nameOf : Lean.Name → String} :
    ∀ {declarations : List (Declaration TypeTerm Argument)} {definitions result : Definitions},
      Interprets interpretation declarations →
      RepresentsDefinitions interpretation (functionsOf (definitions.map (·.2))) definitions →
      lowerDeclarations nameOf definitions declarations = .ok result →
      RepresentsDefinitions interpretation (functionsOf (result.map (·.2))) result ∧
        (∀ definition ∈ definitions, definition ∈ result) ∧
        ∀ declaration ∈ declarations, ∃ earlier, ∃ definition ∈ result,
          lowerDeclaration nameOf earlier declaration = .ok definition
  | [], _, _, _, represented, lowered => by
    cases lowered
    exact ⟨represented, fun _ member ↦ member, by simp⟩
  | declaration :: rest, definitions, result, interprets, represented, lowered => by
    simp only [lowerDeclarations] at lowered
    split at lowered
    · cases lowered
    rename_i definition loweredDeclaration
    obtain ⟨representedResult, kept, written⟩ :=
      representsDefinitions_of_lowerDeclarations (declarations := rest)
        (fun _ _ _ _ member ↦ interprets _ _ _ _ (List.mem_cons_of_mem _ member))
        (representsDefinitions_cons
          (fun _ _ _ _ member ↦ interprets _ _ _ _
            (List.mem_cons.mpr (.inl (List.mem_singleton.mp member))))
          represented loweredDeclaration)
        lowered
    refine ⟨representedResult, fun _ member ↦ kept _ (List.mem_cons_of_mem _ member), ?_⟩
    intro found member
    rcases List.mem_cons.mp member with rfl | member
    · exact ⟨_, _, kept _ List.mem_cons_self, loweredDeclaration⟩
    · exact written _ member

/-- Every function of the module of Python that the lowering gives a module of the core represents
the value of Lean that an interpretation gives the function, given that the body of every function
of the module means its value: a call of the function at the values of Python that represent
arguments gives the value that represents the value of the function at the arguments. -/
theorem representsCall_of_lowerModule {nameOf : Lean.Name → String} {header : String}
    {module : Core.Module TypeTerm Argument} {written : Module}
    (interprets : Interprets interpretation module.declarations)
    (lowered : lowerModule nameOf header module = .ok written)
    {reference : Lean.Name} {documentation : Documentation} {signature : TypeTerm} {body : Body}
    (member : .function reference documentation [] [] none signature (some body) ∈
      module.declarations)
    {type : SemanticType} {value : type.Denotation interpretation.types}
    (interpreted : interpretation.global? reference [] = some ⟨type, value⟩) :
    RepresentsCall (written.call? (nameOf reference)) body.parameters.length type value [] := by
  unfold lowerModule at lowered
  split at lowered
  · cases lowered
  rename_i definitions loweredDeclarations
  cases lowered
  obtain ⟨represented, -, functions⟩ := representsDefinitions_of_lowerDeclarations interprets
    (by simp [RepresentsDefinitions]) loweredDeclarations
  obtain ⟨earlier, ⟨declared, function⟩, defined, loweredDeclaration⟩ := functions _ member
  have shape : declared = reference ∧ function.name = nameOf reference ∧
      function.parameters.length = body.parameters.length := by
    unfold lowerDeclaration at loweredDeclaration
    split at loweredDeclaration
    · rename_i equal
      cases equal
      split at loweredDeclaration
      · split at loweredDeclaration
        · rename_i count
          split at loweredDeclaration
          · cases loweredDeclaration
          · cases (of_checked loweredDeclaration).1
            exact ⟨rfl, rfl, by simp [count]⟩
        · cases loweredDeclaration
      · cases loweredDeclaration
    · cases loweredDeclaration
  obtain ⟨rfl, name, length⟩ := shape
  have call := represented _ _ defined _ _ interpreted
  rw [name, length] at call
  simpa [Module.call?] using call

end Translator.Correctness.Target.Python
