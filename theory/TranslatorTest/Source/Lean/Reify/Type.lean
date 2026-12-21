module

meta import Lean.Elab.Term
meta import Translator.Source.Lean.Reify.Type
import Translator.Source.Lean.Export.Command
import Translation.Rules

/-!
# Type

The module defines the checks of the trees that the reading gives the types of the theory: an
option of a rational number as constants without a counterpart, a product as the constant of its
type, a function type with its named parameter, and a declaration that the theory gives a
counterpart with its argument, which takes no default value.

## Implementation Notes

The checks compare the trees with their expected values by {lit}`#guard_msgs` on {lit}`#eval`, as
{lit}`#guard` emits no message on success, which the linter {option}`linter.hashCommand` of Mathlib
refuses.
-/

public section

/-- The structure with a type parameter that the checks read. -/
structure Shelf (Item : Type) where
  /-- The item on the shelf. -/
  item : Item

export_api Shelf
  r"The structure with a type parameter that the checks read."
  (item
    r"The item on the shelf.")
/-- The function whose type the checks read, which tells whether a wavelength is positive. -/
def isVisible (wavelength : Rat) : Bool :=
  decide (0 < wavelength)

/--
info: Translator.Source.Lean.Tree.constant
  `Option
  [Translator.Source.Lean.Tree.constant `Rat [] (Lean.Expr.const `Rat [])]
  (Lean.Expr.app (Lean.Expr.const `Option [Lean.Level.zero]) (Lean.Expr.const `Rat []))
-/
#guard_msgs in
#eval show Lean.Elab.TermElabM Translator.Source.Lean.Tree from do
  let type ← Lean.instantiateMVars (← Lean.Elab.Term.elabType (← `(Option Rat)))
  Translator.Source.Lean.reify
    { rules := ← Translator.Source.Lean.rulesOf, lambdaParameter := none }
    (Translator.Source.Lean.fuelOf type) type

/--
info: Translator.Source.Lean.Tree.constant
  `Prod
  [Translator.Source.Lean.Tree.constant `Rat [] (Lean.Expr.const `Rat []),
   Translator.Source.Lean.Tree.constant `String [] (Lean.Expr.const `String [])]
  (Lean.Expr.app
    (Lean.Expr.app (Lean.Expr.const `Prod [Lean.Level.zero, Lean.Level.zero]) (Lean.Expr.const `Rat []))
    (Lean.Expr.const `String []))
-/
#guard_msgs in
#eval show Lean.Elab.TermElabM Translator.Source.Lean.Tree from do
  let type ← Lean.instantiateMVars (← Lean.Elab.Term.elabType (← `(Rat × String)))
  Translator.Source.Lean.reify
    { rules := ← Translator.Source.Lean.rulesOf, lambdaParameter := none }
    (Translator.Source.Lean.fuelOf type) type

/--
info: Translator.Source.Lean.Tree.function
  [Translator.Source.Lean.FunctionParameter.mk
     `wavelength
     (Translator.Source.Lean.Tree.constant `Rat [] (Lean.Expr.const `Rat []))
     (Lean.Expr.forallE `wavelength (Lean.Expr.const `Rat []) (Lean.Expr.const `Bool []) (Lean.BinderInfo.default))]
  (Translator.Source.Lean.Tree.constant `Bool [] (Lean.Expr.const `Bool []))
  (Lean.Expr.forallE `wavelength (Lean.Expr.const `Rat []) (Lean.Expr.const `Bool []) (Lean.BinderInfo.default))
-/
#guard_msgs in
#eval show Lean.MetaM Translator.Source.Lean.Tree from do
  let type := (← Lean.getConstInfo ``isVisible).type
  Translator.Source.Lean.reify
    { rules := ← Translator.Source.Lean.rulesOf, lambdaParameter := none }
    (Translator.Source.Lean.fuelOf type) type

/--
info: Translator.Source.Lean.Tree.declared
  `Shelf
  false
  [Translator.Source.Lean.DeclaredArgument.mk
     (Translator.Source.Lean.Tree.constant `Rat [] (Lean.Expr.const `Rat []))
     false]
  (Lean.Expr.app (Lean.Expr.const `Shelf []) (Lean.Expr.const `Rat []))
-/
#guard_msgs in
#eval show Lean.Elab.TermElabM Translator.Source.Lean.Tree from do
  let type ← Lean.instantiateMVars (← Lean.Elab.Term.elabType (← `(Shelf Rat)))
  Translator.Source.Lean.reify
    { rules := ← Translator.Source.Lean.rulesOf, lambdaParameter := none }
    (Translator.Source.Lean.fuelOf type) type
