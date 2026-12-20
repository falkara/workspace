module

public meta import Translator.Lean.Reify
public meta import Translator.Lean.Reify.Term
public meta import Translator.Target.JavaScript.Effect.Naming
import Binding.Simulation.Coalgebra.MealyMachine
import Binding.Simulation.Coalgebra.StreamCoalgebra
import Binding.Simulation.Functor.BinaryProductFunctor
import Binding.Simulation.Functor.EffectFunctor
import Binding.Simulation.Functor.ExponentFunctor
import Design.Emit.Exports.Command
import Translation.Names.Effect
import Translation.Rules
import all Catalog.Category.Functor
import all Catalog.System.Coalgebra
import all Falkara.Simulation.Coalgebra.MealyMachine
import all Falkara.Simulation.Coalgebra.StreamCoalgebra
import all Fixture.Point

/-!
# Term

The module defines the checks of the trees that the reading gives the terms of a theorem and of a
definition: a local by its name, a constant that a rule tells of without a lookup, a function of the
theory, and the constructor of a structure of the theory with the names of its fields, and the
explicit arguments of each, and the functions, the bindings, the pairs taken apart, and the
operations of the monad of the definitions of the map of the outputs of a stream coalgebra and of
two Mealy machines in series, whose functions of a map and of a bind keep the names of the fields
of the step that their parameters take.

## Implementation Notes

The checks compare the heads and the explicit arguments of the trees with their expected values
rather than the trees themselves, as a tree carries the expressions of Lean it was read from, by
{lit}`#guard_msgs` on {lit}`#eval`, as {lit}`#guard` emits no message on success, which the linter
{option}`linter.hashCommand` of Mathlib refuses. A tree of a definition is compared as text, a node
on every line, and a hygienic name as Lean prints it, with its macro scopes erased, as the scopes
change with the module that makes them.
-/

export_library "../../../../libraries/simulation/Simulation.library.json"

public section

open Translator Translator.Lean Translator.Target

/-- Gives the naming of every declaration of the theory in Effect, given the namespace of its
package, whose words the checks write a constructor, a bundle, and a function of the theory by. -/
meta def namingOf (packageNamespace : Lean.Name) :
    Lean.MetaM (Lean.Name → JavaScript.Effect.Naming) :=
  return JavaScript.Effect.namingOf packageNamespace (Source.declaringModuleOf (← Lean.getEnv))
    (Export.exportedNameOf? (← Lean.getEnv) .effect)

/-- Gives the lines of the text of a tree, a node on every line, indented by its depth, with the
explicit arguments of an application alone, as its other arguments are types and instances, the
body of a binding and of a pair taken apart at the depth of the node, and a constructor, a bundle,
and a function of the theory by the words of its naming. -/
meta def linesOf (namingOf : Lean.Name → JavaScript.Effect.Naming) :
    Nat → Nat → TermTree → List String
  | 0, _, _ => ["…"]
  | fuel + 1, depth, tree =>
    let indentation := "".pushn ' ' (2 * depth)
    let nameOf := fun (name : Lean.Name) ↦
      if name.hasMacroScopes then s!"{name.eraseMacroScopes}✝" else name.toString
    match tree with
    | .bound name _ =>
      [indentation ++ match name.splitOn "._@" with
        | [plain] => plain
        | hygienic :: _ => s!"{hygienic}✝"
        | [] => name]
    | .literal value _ => [s!"{indentation}{value}"]
    | .text value _ => [s!"{indentation}{value.quote}"]
    | .apply constant head arguments fields _ =>
      let written := match head with
        | .plain => ""
        | .projection field _ => s!" [projection {field}]"
        | .constructor name _ _ => s!" [constructor {"".intercalate (namingOf name).words}]"
        | .bundle name fields _ =>
          s!" [bundle {"".intercalate (namingOf name).words}: {", ".intercalate (fields.map
            fun (field : String × Bool) ↦ if field.2 then s!"{field.1} type" else field.1)}]"
        | .function name _ _ => s!" [function {"".intercalate (namingOf name).words}]"
      let named := match fields with
        | some fields => s!" \{{", ".intercalate (fields.map Prod.snd)}}"
        | none => ""
      s!"{indentation}{constant}{written}{named}" :: arguments.flatMap fun
        | .mk argument true => linesOf namingOf fuel (depth + 1) argument
        | .mk _ false => []
    | .call function arguments _ =>
      s!"{indentation}call" ::
        (function :: arguments).flatMap (linesOf namingOf fuel (depth + 1))
    | .lambda name _ used body _ _ =>
      s!"{indentation}fun {nameOf name}{if used then "" else " (unused)"}" ::
        linesOf namingOf fuel (depth + 1) body
    | .bind name value body _ =>
      s!"{indentation}have {nameOf name}" :: linesOf namingOf fuel (depth + 1) value ++
        linesOf namingOf fuel depth body
    | .destructure pair fields first second body _ =>
      let named := match fields with
        | some fields => s!" \{{", ".intercalate (fields.map Prod.snd)}}"
        | none => ""
      s!"{indentation}take apart into {nameOf first}, {nameOf second}{named}" ::
        linesOf namingOf fuel (depth + 1) pair ++ linesOf namingOf fuel depth body
    | .other _ => [s!"{indentation}other"]

/--
info: [("Option.some", "plain", ["Geometry.Point.mk"]),
  ("Geometry.Point.mk", "constructor of Point with first", ["coordinate"]),
  ("Geometry.pointAt", "function pointAt", ["coordinate"])]
-/
#guard_msgs in
#eval show Lean.MetaM (List (String × String × List String)) from do
  let rules ← rulesOf
  let namingOf ← namingOf `Geometry
  Lean.Meta.forallTelescope (← Lean.getConstInfo ``Geometry.pointAt_first).type
    fun _ conclusion ↦ do
      let .app (.app (.app _ sides) left) right := conclusion | return []
      let summary := fun (tree : TermTree) ↦ match tree with
        | .apply constant head arguments _ _ =>
          let written := match head with
            | .plain => "plain"
            | .projection field _ => s!"projection {field}"
            | .constructor name fields _ =>
              s!"constructor of {"".intercalate (namingOf name).words} with {
                ", ".intercalate fields}"
            | .bundle name _ _ => s!"bundle {"".intercalate (namingOf name).words}"
            | .function name _ _ => s!"function {"".intercalate (namingOf name).words}"
          let explicit := arguments.filterMap fun
            | .mk (.apply name _ _ _ _) true => some name.toString
            | .mk (.bound name _) true => some name
            | _ => none
          [(constant.toString, written, explicit)]
        | _ => []
      let right ← reifyTerm rules (fuelOf right) (some sides) right
      let left ← reifyTerm rules (fuelOf left) (some sides) left
      let inner := match right with
        | .apply _ _ [_, .mk inner _] _ _ => summary inner
        | _ => []
      return summary right ++ inner ++ summary left

/--
info: fun Output
  fun MappedOutput
    fun m
      fun inst✝
        fun inst✝
          fun coalgebra
            fun f
              CategoryTheory.Endofunctor.Coalgebra.mk [bundle StreamCoalgebra:
CategoryTheory.Endofunctor.Coalgebra.V type, CategoryTheory.Endofunctor.Coalgebra.str]
                CategoryTheory.Endofunctor.Coalgebra.V [projection
CategoryTheory.Endofunctor.Coalgebra.V]
                  coalgebra
                TypeCat.ofHom
                  fun state
                    Functor.map
                      fun step
                        Prod.mk {output, next}
                          call
                            f
                            Prod.fst {output, next}
                              step
                          Prod.snd {output, next}
                            step
                      DFunLike.coe
                        CategoryTheory.ConcreteCategory.hom
                          CategoryTheory.Endofunctor.Coalgebra.str [projection
CategoryTheory.Endofunctor.Coalgebra.str]
                            coalgebra
                        state
-/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  let information ← Lean.getConstInfo ``Falkara.Simulation.StreamCoalgebra.mapOutput
  let some value := information.value? | return
  let tree ← reifyTerm (← rulesOf) (fuelOf value) (some information.type) value
  IO.print ("\n".intercalate (linesOf (← namingOf `Falkara.Simulation) 256 0 tree))

/--
info: fun Input
  fun Middle
    fun Output
      fun m
        fun inst✝
          fun inst✝
            fun first
              fun second
                CategoryTheory.Endofunctor.Coalgebra.mk [bundle MealyMachine:
CategoryTheory.Endofunctor.Coalgebra.V type, CategoryTheory.Endofunctor.Coalgebra.str]
                  Prod
                    CategoryTheory.Endofunctor.Coalgebra.V [projection
CategoryTheory.Endofunctor.Coalgebra.V]
                      first
                    CategoryTheory.Endofunctor.Coalgebra.V [projection
CategoryTheory.Endofunctor.Coalgebra.V]
                      second
                  TypeCat.ofHom
                    fun x✝
                      take apart into firstState, secondState
                        x✝
                      have firstStep
                        DFunLike.coe
                          CategoryTheory.ConcreteCategory.hom
                            CategoryTheory.Endofunctor.Coalgebra.str [projection
CategoryTheory.Endofunctor.Coalgebra.str]
                              first
                          firstState
                      have secondStep
                        DFunLike.coe
                          CategoryTheory.ConcreteCategory.hom
                            CategoryTheory.Endofunctor.Coalgebra.str [projection
CategoryTheory.Endofunctor.Coalgebra.str]
                              second
                          secondState
                      TypeCat.ofHom
                        fun input
                          Bind.bind
                            DFunLike.coe
                              CategoryTheory.ConcreteCategory.hom
                                firstStep
                              input
                            fun firstResult
                              Functor.map
                                fun secondResult
                                  Prod.mk {output, next}
                                    Prod.fst {output, next}
                                      secondResult
                                    Prod.mk
                                      Prod.snd {output, next}
                                        firstResult
                                      Prod.snd {output, next}
                                        secondResult
                                DFunLike.coe
                                  CategoryTheory.ConcreteCategory.hom
                                    secondStep
                                  Prod.fst {output, next}
                                    firstResult
-/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  let information ← Lean.getConstInfo ``Falkara.Simulation.MealyMachine.series
  let some value := information.value? | return
  let tree ← reifyTerm (← rulesOf) (fuelOf value) (some information.type) value
  IO.print ("\n".intercalate (linesOf (← namingOf `Falkara.Simulation) 256 0 tree))
