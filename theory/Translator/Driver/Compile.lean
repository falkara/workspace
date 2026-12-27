/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Lean.Meta.Basic
public import Translator.Driver.Compiled
public import Translator.Driver.Refusal

import Lean.DocString
import Translator.Source.Lean.Body
import Translator.Source.Lean.Reify.Theorem
import Translator.Source.Lean.ToCore.Theorem
import Translator.Target.JavaScript.Runtime.Effect
import Translator.Driver.Translate

/-!
# Compile

The module defines the compilation of the theory: the compiled declaration of every declaration
that the theory offers, with its core, the body of every function and instance, the specification of
every theorem, the laws of every instance, and the vectors of every function, as
{lit}`Translator.Driver.Link` links a library from them.

## Implementation Notes

The compilation is the one step that reads the theory, and it asks nothing of the library, so a
declaration compiles to the same whatever a design chooses beside it.

Every declaration that the theory offers takes its place in the compiled theory, as the core of one
declaration names others by what the compiled theory says of them, while the core itself is read of
the declarations that the caller asks for alone, as its reading takes the time.
-/

public section

namespace Translator.Driver

open Translator.Source.Lean Translator.Target

/-- Gives a refusal for every comment that the command {lit}`export_api` gives a declaration
of the theory under a role whose function the translator never derives from the declaration, such
as a constructor of a function, and for every role that the clause of a target omits: one whose
function the translator never derives, and else one whose function the packages of the target
cannot leave out, as the target Effect writes every function that the translator derives. -/
def surplusOf (name : Lean.Name) : Lean.MetaM (List Refusal) := do
  let environment ← Lean.getEnv
  let derived ← derivedRolesOf name
  -- A comment is surplus as well under a role whose comment the translator writes itself.
  let comments := (Source.Lean.Export.Derived.order.filter fun role ↦
    (!derived.contains role || (role.writtenComment? "").isSome) &&
      (Source.Lean.Export.derivedCommentOf? environment name role).isSome).map
      (.surplusComment name)
  let omissions := Source.Lean.Export.Target.all.flatMap fun target ↦
    (Source.Lean.Export.omittedOf environment target name).map fun role ↦
      if derived.contains role then .unsupportedOmission name target role
      else .surplusOmission name target role
  return comments ++ omissions

/-- Gives the declarations of the core that a declaration of the theory takes, with the body of
every function and instance, or fails with the reason of the first declaration or body without a
counterpart. -/
def implementedOf (name : Lean.Name) :
    Lean.MetaM (List (Core.Declaration Core.TypeTerm Core.Argument)) := do
  let termContext : ToCore.TermContext :=
    { rules := (← contextOf).rules, streams := [],
      unavailable := JavaScript.unavailableOf JavaScript.Effect.rule }
  (← declarationsOf name).mapM fun
    | .function name documentation typeParameters bundledParameters monad signature none => do
      let body ← match ← bodyOf termContext name with
        | .ok body => pure body
        | .error refusal => Lean.throwError refusal.render
      -- A function at the identity monad takes the body whose operations of the monad the
      -- identity erases.
      let body ← match monad with
        | some .identity =>
          match Core.Term.atIdentity name (unfoldingDepth * 16) body.term with
          | .ok term => pure { body with term }
          | .error refusal => Lean.throwError refusal.render
        | _ => pure body
      return .function name documentation typeParameters bundledParameters monad signature
        (some body)
    -- An instance takes the action of its functor from the equation that the rules give the
    -- functor.
    | .instance name typeParameters none => do
      match ← instanceBodyOf termContext name with
      | .ok body => return .instance name typeParameters (some body)
      | .error refusal => Lean.throwError refusal.render
    | declaration => return declaration

/-- Gives the specification of the core that a theorem of the theory takes, the test that a target
writes it as, where the theory gives it a counterpart, under its full name, or fails with the reason
where the theorem has none. -/
def specificationOf (name : Lean.Name) : Lean.MetaM Core.Specification := do
  let rules ← rulesOf
  reifyTheorem name fun tree ↦ do
    -- Every type that a call of the theorem takes reads with the variables of the theorem, the
    -- carrier of a system that the test draws as the type parameter that a function names it by.
    let context ← contextOf
    let carriers ← carriersOf (← Lean.getLCtx).getFVars.toList
    let trees := tree.left :: tree.right :: tree.haves.map (·.2) ++
      tree.hypotheses.flatMap fun (_, left, right) ↦ [left, right]
    let types ← trees.foldlM (init := []) fun types term ↦ do
      return types ++ (← instantiationTypesOf context carriers types term)
    return tree.toSpecification
      { rules, streams := [], unavailable := JavaScript.unavailableOf JavaScript.Effect.rule, types }

/-- Gives every vector of a function of the theory in the core, each named after the last word of
its declaration, with a comment that names the value it checks by the comment of its declaration,
and computing in the monad of the computations where its declaration is a computation, a stream, or a
resumption in the model of Effect, or fails with the reason where a vector has no term or no
value. -/
def functionVectorsOf (function : Lean.Name) :
    Lean.MetaM (List Core.FunctionVector) := do
  let environment ← Lean.getEnv
  let rules ← rulesOf
  (Translator.Source.Lean.Rule.functionVectorsOf environment function).mapM fun vector ↦ do
    let (term, expected) ← vectorTermOf vector.declaration
    let documentation := Source.Lean.Source.documentationOf environment
      s!"Checks the value that the kernel of Lean computes for {
        ((← Lean.findDocString? environment vector.declaration).getD "").decapitalize}" none
    let computation := match (← Lean.getConstInfo vector.declaration).type.getAppFn with
      | .const former _ =>
        [some Core.Former.reader, some .monadicStream, some .monadicResumption].contains
          (Translator.Source.Lean.Rule.formerOf? rules former)
      | _ => false
    return {
      name := match vector.declaration with
        | .str _ last => last
        | declaration => declaration.toString
      documentation
      term
      expected
      computation }

/-- Gives the compiled declaration of an export of the theory without its core, what the core of
another declaration asks of it. -/
def interfaceOf (exported : Source.Lean.Export) : Lean.MetaM CompiledDeclaration := do
  let environment ← Lean.getEnv
  let name := exported.declaration
  let isTheorem := environment.find? name matches some (.thmInfo _)
  let interface : CompiledDeclaration := {
    declaration := name
    owner := exported.owner?
    module := ((environment.getModuleIdxFor? name).bind fun index ↦
      environment.header.moduleNames[index.toNat]?).getD environment.mainModule
    line := ((Lean.declRangeExt.find? environment name).map (·.range.pos.line)).getD 0
    isTheorem
    exportedName := exported.exportedName
    effectName := Source.Lean.Export.exportedNameOf? environment .effect name
    derived := Source.Lean.Export.Derived.order.filterMap fun role ↦
      (Source.Lean.Export.derivedCommentOf? environment name role).map (role, ·)
    addresses := Source.Lean.Source.addressesOf environment name
    kind := if isTheorem then "theorem" else ""
    roles := [], parameters := [], core := [], specification := none, laws := [], vectors := []
    refusal := some s!"The compiled theory holds no core of `{name}`."
    testRefusal := none }
  if isTheorem then return interface
  try
    return { interface with
      kind := (← kindOf name).word
      roles := ← derivedRolesOf name
      parameters := ← declaredParametersIn (← contextOf) name }
  catch error => return { interface with refusal := some (← error.toMessageData.toString) }

/-- Gives a compiled declaration with its core, its specification, its laws, and its vectors, or
with the reason why it or its tests have no counterpart. -/
def implementationOf (interface : CompiledDeclaration) : Lean.MetaM CompiledDeclaration := do
  let name := interface.declaration
  let implemented ← try
    let surplus ← surplusOf name
    unless surplus.isEmpty do
      Lean.throwError (Lean.MessageData.joinSep (surplus.map (·.render)) "\n\n")
    let core ← if interface.isTheorem then pure [] else implementedOf name
    pure { interface with core, refusal := none }
  catch error => return { interface with refusal := some (← error.toMessageData.toString) }
  try
    if interface.isTheorem then
      return { implemented with specification := some (← specificationOf name) }
    let laws ← implemented.core.flatMapM fun
      | .instance name typeParameters (some _) =>
        instanceLawsOf name
          (typeParameters.map fun parameter ↦ (parameter.name, parameter.kind))
      | _ => return []
    return { implemented with laws, vectors := ← functionVectorsOf name }
  catch error => return { implemented with testRefusal := some (← error.toMessageData.toString) }

/-- Gives the compiled theory of the environment: every declaration that the theory offers, with the
core of those that a condition holds of, every one where none is given, in the order of the exports
that the caller gives, as a library takes the members of an item of the catalog in the order of the
item, or in the order of the theory where the caller gives none. -/
def compiledOf (implements : Lean.Name → Bool := fun _ ↦ true)
    (offered : List Source.Lean.Export := []) : Lean.MetaM Compiled := do
  let environment ← Lean.getEnv
  let ranks : Std.HashMap Lean.Name Nat := offered.zipIdx.foldr (init := {})
    fun (exported, rank) ranks ↦ ranks.insert exported.declaration rank
  let rankOf := fun (exported : Source.Lean.Export) ↦
    ranks.getD exported.declaration offered.length
  let described := (Source.Lean.Export.describedOf environment).mergeSort
    fun first second ↦ rankOf first ≤ rankOf second
  let declarations ← described.mapM fun exported ↦ do
    let interface ← interfaceOf exported
    if implements exported.declaration then implementationOf interface else return interface
  return {
    declarations
    modules := environment.header.moduleNames.toList
    names := Source.Lean.Export.nameTableOf environment .effect
    functorClass := ← functorClassOf }

end Translator.Driver
