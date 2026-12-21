module

public meta import Translator.Source.Lean.Rule
public meta import Translator.Source.Lean.Print

/-!
# Print

The module defines the checks of the text of Lean that the types and the values of the core take: a
computation by the reader of a result that may fail, the object of a functor that is a parameter by
the object of a functor, the object of a type constructor that is a parameter by its application, a
function type by its binders, and a value by its rational numbers and pairs, while a type that
applies a declaration of the theory gives the reason why it has no text, and the text of Lean of a
term with the one value of the type of one value and the call of a function without parameters.

## Implementation Notes

The checks compare the texts with their expected values by {lit}`#guard_msgs` on {lit}`#eval`, as
{lit}`#guard` emits no message on success, which the linter {option}`linter.hashCommand` of
Mathlib refuses.
-/

public section

open Translator

/-- The context that the checks print in, with the formers and the object of a functor. -/
meta def printContext : Translator.Source.Lean.Context := {
  rules := [{ constant := `Rat, arity := 0, domain := .every, action := .type .rational },
    { constant := `ReaderT, arity := 3, domain := .every, action := .type .reader },
    { constant := `Except, arity := 2, domain := .every, action := .type .except },
    { constant := `Prod, arity := 2, domain := .every, action := .type .product },
    { constant := `CategoryTheory.Functor.obj, arity := 6, domain := .every,
      action := .structural .functorObject }]
  functors := ["F"]
  lambdaParameter := "target" }

/--
info: [Except.ok "(ReaderT R (Except E) target)",
 Except.ok "(CategoryTheory.Functor.obj F (m target))",
 Except.ok "((state : State) → (Prod Rat target))",
 Except.error "a declaration of the theory takes its arguments without its instances",
 Except.ok "(((1 : Rat) / 2), ((-3 : Rat) / 1))"]
-/
#guard_msgs in
#eval [Translator.Source.Lean.TypeTerm.toLean printContext
    (.computation .lambdaParameter (.parameter "E") (.parameter "R")),
  Translator.Source.Lean.TypeTerm.toLean printContext
    (.object (.parameter "F") (.object (.parameter "m") .lambdaParameter)),
  Translator.Source.Lean.TypeTerm.toLean printContext
    (.function [] [.mk "state" (.parameter "State")]
      (.product .rational .lambdaParameter)),
  Translator.Source.Lean.TypeTerm.toLean printContext
    (.declared `Shelf []),
  Translator.Source.Lean.Value.toLean printContext (.pair (.rational 1 2) (.rational (-3) 1))]

/-- info: Except.ok "(PUnit.unit, ((Shelf.empty)))" -/
#guard_msgs in
#eval
  let unit : Translator.Source.Lean.Rule :=
    { constant := `PUnit.unit, arity := 0, domain := .every, action := .structural .unitValue }
  Translator.Source.Lean.Term.toLean
    { printContext with rules := unit :: printContext.rules, fields := [] } 8
    (.pair none .unit (.call (.global `Shelf.empty [] []) []))
