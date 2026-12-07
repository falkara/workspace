module

meta import Lean.Meta.Basic
meta import Palette.Type

/-!
# Type

The module defines the checks of the types of the palette that the types of the core take: a
function of a state into the object of the monad of a kind of system at a product that the curried
functor of binary products presents, where the palette takes the monad at the identity, takes a
function into a record named after the functor, and a declaration of the theory with a pair, a
stream, and a sequence among its arguments takes its name with its arguments, while the object of a
type constructor that is no identity, an option, and a declaration with a type constructor among
its arguments refuse with the kind of the type.

## Implementation Notes

The checks compare the types with their expected values by {lit}`#guard_msgs` on {lit}`#eval`, as
{lit}`#guard` emits no message on success, which the linter {option}`linter.hashCommand` of
Mathlib refuses.
-/

open Translator

/-- Gives the name that a declaration of the checks takes as a type: the last word of the name of
the functor of binary products and of the walker in Pascal case, and the name of every other
declaration. -/
meta def geometryNameOf : Lean.Name → String
  | `Geometry.binaryProductFunctor => "BinaryProductFunctor"
  | `Geometry.Walker => "Walker"
  | declaration => declaration.toString

/--
info: Translator.Palette.TypeTerm.function
  [Translator.Palette.TypeTerm.variable "State"]
  (Translator.Palette.TypeTerm.record
    "BinaryProductFunctor"
    [("output", Translator.Palette.TypeTerm.variable "Output"), ("next", Translator.Palette.TypeTerm.variable "State")])
-/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  match Palette.typeOf geometryNameOf `Geometry.make ["Monad"]
      (.function [] [.mk "state" (.parameter "State")]
        (.apply (.parameter "Monad")
          (.product (some `Geometry.binaryProductFunctor)
            [.mk "output" (.parameter "Output"), .mk "next" (.parameter "State")]))) with
  | .ok type => IO.println (repr type)
  | .error refusal => Lean.throwError refusal.render

/--
info: Translator.Palette.TypeTerm.named
  "Walker"
  [Translator.Palette.TypeTerm.product (Translator.Palette.TypeTerm.rational) (Translator.Palette.TypeTerm.boolean),
   Translator.Palette.TypeTerm.stream (Translator.Palette.TypeTerm.string),
   Translator.Palette.TypeTerm.sequence (Translator.Palette.TypeTerm.unit)]
-/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  match Palette.typeOf geometryNameOf `Geometry.walk []
      (.named `Geometry.Walker
        [.type (.product none [.mk "fst" .rational, .mk "snd" .boolean]), .type (.stream .string),
          .type (.sequence .unit)]
        [[], [], []]) with
  | .ok type => IO.println (repr type)
  | .error refusal => Lean.throwError refusal.render

/-- error: `Geometry.walk` has no primitive in the palette, as the palette has no type for the object of a type constructor. -/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  if let .error refusal := Palette.typeOf geometryNameOf `Geometry.walk []
      (.apply (.parameter "Monad") .rational)
  then Lean.throwError refusal.render

/-- error: `Geometry.walk` has no primitive in the palette, as the palette has no type for an option. -/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  if let .error refusal := Palette.typeOf geometryNameOf `Geometry.walk [] (.option .rational) then
    Lean.throwError refusal.render

/-- error: `Geometry.walk` has no primitive in the palette, as the palette has no type for a type constructor as an argument. -/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  if let .error refusal := Palette.typeOf geometryNameOf `Geometry.walk []
      (.named `Geometry.Walker [.constructor .option] [[]])
  then Lean.throwError refusal.render
