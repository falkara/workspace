module

meta import Lean.Meta.Basic
meta import Translator.Target.JavaScript.Effect.Declaration
meta import Translator.Target.JavaScript.Print
meta import Translator.Target.JavaScript.Runtime.Effect

/-!
# Declaration

The module defines the checks of the declarations of Effect that the declarations of the core
take: a structure of data as a branded schema, its type, and its constructor, a refinement as the
schema of its base with the filter of its condition, a function of its module, a type alias with the
variance of its type parameter, a value of a structure of its module, a functor as a type lambda
whose instance takes no declaration of its own, and the refusal of a structure of data that holds a
type without a schema.

## Implementation Notes

The checks compare the printed declarations with the text that the translator writes by
{lit}`#guard_msgs` on {lit}`#eval`, as {lit}`#guard` emits no message on success, which the linter
{option}`linter.hashCommand` of Mathlib refuses.
-/

open Translator Translator.Target Translator.Target.JavaScript Translator.Target.JavaScript.Effect

/-- Gives the naming of a declaration that the checks name, each in the module
{lit}`Fixture.Coordinate`, whose name the structure {lit}`Coordinate` takes, and for every other
declaration its name as its one word in no module. -/
private meta def fixtureNamingOf : Lean.Name → Naming
  | `Coordinate =>
    { module := `Fixture.Coordinate, words := ["Coordinate"], takesModuleName := true,
      unchecked := true }
  | `Filename => { module := `Fixture.Coordinate, words := ["Filename"] }
  | `isFilename => { module := `Fixture.Coordinate, words := ["IsFilename"] }
  | `Shelf => { module := `Fixture.Coordinate, words := ["Shelf"] }
  | `origin => { module := `Fixture.Coordinate, words := ["Origin"] }
  | `shelfFunctor => { module := `Fixture.Coordinate, words := ["ShelfFunctor"] }
  | declaration => { module := .anonymous, words := [declaration.toString] }

/--
info: /** A schema of a coordinate. */
export const Coordinate = Schema.Struct({
/** The value of the coordinate. */
value: Schema.Rational,
}).pipe(Schema.brand('Coordinate'));

/** A coordinate. */
export type Coordinate = typeof Coordinate.Type;

/** Creates a `Coordinate` through its smart constructor. */
export const make = (fields: Brand.Brand.Unbranded<Coordinate>): Option.Option<Coordinate> => Coordinate.makeOption(fields);

/** Creates a `Coordinate` through its unsafe constructor. */
export const makeUnsafe = Brand.nominal<Coordinate>();

/** Tells whether a value is a `Coordinate`. */
export const isCoordinate = Schema.is(Coordinate);

/** A schema of a filename. */
export const Filename = Schema.String.pipe(Schema.check(Schema.makeFilter(isFilename)), Schema.brand('Filename'));

/** A filename. */
export type Filename = typeof Filename.Type;

/** Creates a `Filename` through its smart constructor. */
export const filename = (value: Brand.Brand.Unbranded<Filename>): Option.Option<Filename> => Filename.makeOption(value);

/** Creates a `Filename` through its unsafe constructor. */
export const filenameUnsafe = Brand.nominal<Filename>();

/** A shelf of items. */
export type Shelf<out Item> = Option.Option<Item>;

/** The coordinate at the origin. */
export const origin: Coordinate = makeUnsafe({ value: Rational.makeUnsafe(1n, 2n) });

/** The functor of the shelves. */
export interface ShelfFunctor extends HKT.TypeLambda {
readonly type: Option.Option<this['Target']>;
}
-/
#guard_msgs in
#eval
  let context : Context :=
    { theory := `Fixture, mainModule := `Fixture.Coordinate, namingOf := fixtureNamingOf
      parametersOf := fun _ ↦ [], channels := false, runtime := .effect }
  let coordinate : Lean.Name := `Coordinate
  let documentation := fun (text : String) ↦ ({ text, addresses := [] } : Core.Documentation)
  -- The documentation of the functions that Effect derives comes beside the core.
  let comments : DerivedComments := fun declaration role _ ↦ pure (documentation
    (if role == .schema then s!"A schema of a {declaration.toString.decapitalize}."
      else "Brands a value."))
  IO.print (JavaScript.Statement.printBlock
    (([Core.Declaration.data coordinate (documentation "A coordinate.")
        [{ name := "value", documentation := documentation "The value of the coordinate."
           type := .rational }],
      .refinement `Filename (documentation "A filename.") .string `isFilename,
      .alias `Shelf (documentation "A shelf of items.")
        [{ name := "Item", kind := .type, default := none }] (.option (.parameter "Item")),
      .value `origin (documentation "The coordinate at the origin.") (.declared coordinate [])
        (.structure coordinate [("value", .rational 1 2)]),
      .lambda `shelfFunctor (documentation "The functor of the shelves.") [] (.option .lambdaParameter),
      .instance `shelfFunctor [] none].flatMapM
      (lowerDeclaration context comments none)).toOption.getD []))

/--
error: `Signal` has no schema in TypeScript, as it holds a type that is no type of data.
-/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  let context : Context :=
    { theory := `Fixture, mainModule := `Fixture.Coordinate, namingOf := fixtureNamingOf
      parametersOf := fun _ ↦ [], channels := false, runtime := .effect }
  let documentation : Core.Documentation := { text := "A signal.", addresses := [] }
  if let .error refusal := lowerDeclaration context .empty none
      (.data `Signal documentation
        [{ name := "values", documentation, type := .stream .rational }])
  then
    Lean.throwError refusal.render
