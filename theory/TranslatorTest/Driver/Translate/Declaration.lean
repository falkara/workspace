module

public import Fixture.Coordinate

meta import Translator.Driver.Translate
import Translator.Source.Lean.Export.Command
import Translator.Source.Lean.Rule.Command
import Translation.Rules

import all Fixture.Clock
import all Fixture.Lamp
import all Mathlib.CategoryTheory.Endofunctor.Algebra
import all Mathlib.CategoryTheory.Functor.Basic

/-!
# Declaration

The module defines the checks of the declarations of TypeScript that the declarations of the theory
take: a structure takes a branded schema with its fields, the type the schema decodes, and a
constructor that brands a value, a function takes a type of its signature, and a value takes a
constant that holds the value, a rational number as an integer or a quotient and a structure as its
constructor, from the right side of its equation where the rules give it one, all named without
the namespace of their module and with their documentation comments. A bundled structure of
Mathlib, the clock of the fixture {lit}`Clock`, takes an interface with a type parameter in place of
its state space and a function in place of its transition, a constructor of the fields that a
caller writes, and a primitive constructor at every monad that passes them to the primitive
constructor of the clockwork, its root, and the chiming clock of the fixture takes its chimes as a
type parameter before the state space, which TypeScript reads as covariant, and a pair as a tuple
that TypeScript keeps read-only. The clockwork of the fixture, the coalgebra of Mathlib with its
category and its functor as parameters, takes its category as the category of types and its functor
as a type parameter constrained to a type lambda of Effect, which {lit}`HKT.Kind` applies to the
state space and which the first of the two calls of its constructor takes, and, as the root of
every clock, a brand named after the theory and the clockwork, a prototype, an interface that
extends {lit}`Pipeable` and holds the brand, a primitive constructor of the fields of any clock, and
a guard, and the functor of the chimes takes an interface that extends the type lambda, with the
pair of a chime and the object of the lambda, {lit}`this['Target']`, as its type. The curried
functor of the dials, which maps the opposite of the types, takes a type parameter for a type of
settings, which TypeScript reads as contravariant, and the gear train, a composite of two functors,
takes a type parameter for each of them, which {lit}`HKT.Kind` applies one inside the other. The
lantern of the fixture {lit}`Lamp` takes its type of lights as the type parameter and its light as
the field, with its comment, that the clauses of the command {lit}`export_api` of the lantern
give in another module, and is a root of its own. A function value takes the name of its type where
its type is a type parameter, such as {lit}`state` for {lit}`State`, and {lit}`value` otherwise. A
value of a type with no value in TypeScript, a value of a structure of another module, and a
declaration that the theory never gives a counterpart in TypeScript take none.
-/

public section

namespace Geometry

/-- The structure that the checks write. -/
structure Point where
  /-- The first coordinate of the point. -/
  x : Rat
  /-- The second coordinate of the point. -/
  y : Rat

export_api Point
  r"The structure that the checks write."
  (x
    r"The first coordinate of the point.")
  (y
    r"The second coordinate of the point.")
  schema
    r"A schema of the structure that the checks write, which decodes its two coordinates."
/-- The function that the checks write, a function of a structure. -/
def Point.sum (point : Point) : Rat :=
  point.x + point.y

export_api Point.sum
  r"The function that the checks write, a function of a structure."

/-- The function that the checks write. -/
def pointOf (coordinate : Rat) : Option Point :=
  some ⟨coordinate, coordinate⟩

export_api pointOf
  r"The function that the checks write."

/-- The rational value that the checks write. -/
def origin : Rat :=
  0

export_api origin
  r"The rational value that the checks write."

/-- The value of a structure that the checks write. -/
def corner : Point :=
  ⟨1 / 2, -3⟩

export_api corner
  r"The value of a structure that the checks write."

/-- The value that the checks write from its equation, as the kernel of Lean never reduces its
definition. -/
noncomputable def tenth : Rat :=
  Classical.choose (⟨1 / 10, rfl⟩ : ∃ value : Rat, value = 1 / 10)

export_api tenth
  r"The value that the checks write from its equation."

/-- The value that the checks write is a tenth. -/
theorem tenth_eq : tenth = 1 / 10 :=
  Classical.choose_spec (⟨1 / 10, rfl⟩ : ∃ value : Rat, value = 1 / 10)

/-- The value that the checks refuse, as an option has no value in TypeScript. -/
def missingCoordinate : Option Rat :=
  none

export_api missingCoordinate
  r"The value that the checks refuse, as an option has no value in TypeScript."

/-- The value that the checks refuse, as its structure lies in another module. -/
def unitCoordinate : Coordinate :=
  ⟨1⟩

export_api unitCoordinate
  r"The value that the checks refuse, as its structure lies in another module."

/-- The function that the checks leave unmarked. -/
def unmarkedFunction (coordinate : Rat) : Rat :=
  coordinate

end Geometry

translation_value Geometry.tenth Geometry.tenth_eq

/--
info: /** A schema of the structure that the checks write, which decodes its two coordinates. */
export const Point = Schema.Struct({
/** The first coordinate of the point. */
x: Schema.Rational,
/** The second coordinate of the point. */
y: Schema.Rational,
}).pipe(Schema.brand('Point'));

/** The structure that the checks write. */
export type Point = typeof Point.Type;

/** Creates a `Point` through its smart constructor. */
export const point = (fields: Brand.Brand.Unbranded<Point>): Option.Option<Point> => Point.makeOption(fields);

/** Creates a `Point` through its unsafe constructor. */
export const pointUnsafe = Brand.nominal<Point>();

/** Tells whether a value is a `Point`. */
export const isPoint = Schema.is(Point);
-/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  IO.print (← Translator.Driver.declarationOf `Geometry ``Geometry.Point)

/--
info: /** The function that the checks write, a function of a structure. */
export type PointSum = (point: Point) => Rational.Rational;
-/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  IO.print (← Translator.Driver.declarationOf `Geometry ``Geometry.Point.sum)

/--
info: /** The function that the checks write. */
export type PointOf = (coordinate: Rational.Rational) => Option.Option<Point>;
-/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  IO.print (← Translator.Driver.declarationOf `Geometry ``Geometry.pointOf)

/--
info: /** The rational value that the checks write. */
export const origin: Rational.Rational = Rational.fromBigInt(0n);
-/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  IO.print (← Translator.Driver.declarationOf `Geometry ``Geometry.origin)

/--
info: /** The value of a structure that the checks write. */
export const corner: Point = pointUnsafe({ x: Rational.makeUnsafe(1n, 2n), y: Rational.fromBigInt(-3n) });
-/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  IO.print (← Translator.Driver.declarationOf `Geometry ``Geometry.corner)

/--
info: /** The value that the checks write from its equation. */
export const tenth: Rational.Rational = Rational.makeUnsafe(1n, 10n);
-/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  IO.print (← Translator.Driver.declarationOf `Geometry ``Geometry.tenth)

/-- error: `Geometry.missingCoordinate` has no value in TypeScript, as `Option Rat` has none. -/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  IO.print (← Translator.Driver.declarationOf `Geometry ``Geometry.missingCoordinate)

/-- error: `Geometry.unitCoordinate` has no value in TypeScript, as `Geometry.Coordinate` lies in another module, whose constructor the file never imports. -/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  IO.print (← Translator.Driver.declarationOf `Geometry ``Geometry.unitCoordinate)

/-- error: `Geometry.unmarkedFunction` has no declaration in TypeScript, as the theory never gives it a counterpart in TypeScript. -/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  IO.print (← Translator.Driver.declarationOf `Geometry ``Geometry.unmarkedFunction)

/--
info: /** A clock that ticks from every state to its next state. */
export interface Clock<in out V> {
/** structure morphism of the coalgebra */
readonly str: (v: V) => V;
}

/** Creates a `Clock` through its smart constructor. */
export const make = <V>(fields: {
/** structure morphism of the coalgebra */
readonly str: (v: V) => V;
}): Clock<V> => of(fields);

/** Creates a `Clock` through its data constructor. */
export const of = <V>(fields: {
/** structure morphism of the coalgebra */
readonly str: (v: V) => V;
}): Clock<V> => Clock.clockworkOf(fields);

/** The type that `Clock` takes as its `V`. */
export type V<T> = T extends Clock<infer _V> ? _V : never;
-/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  IO.print (← Translator.Driver.declarationOf `Geometry ``Geometry.Clock)

/--
info: /** A clock that chimes and ticks from every state to its next state. */
export interface ChimingClock<out B, in out V> {
/** structure morphism of the coalgebra */
readonly str: (v: V) => readonly [B, V];
}

/** Creates a `ChimingClock` through its smart constructor. */
export const chimingClock = <B, V>(fields: {
/** structure morphism of the coalgebra */
readonly str: (v: V) => readonly [B, V];
}): ChimingClock<B, V> => chimingClockOf(fields);

/** Creates a `ChimingClock` through its data constructor. */
export const chimingClockOf = <B, V>(fields: {
/** structure morphism of the coalgebra */
readonly str: (v: V) => readonly [B, V];
}): ChimingClock<B, V> => Clock.clockworkOf(fields);

/** The type that `ChimingClock` takes as its `B`. */
export type ChimingClockB<T> = T extends ChimingClock<infer _B, infer _V> ? _B : never;

/** The type that `ChimingClock` takes as its `V`. */
export type ChimingClockV<T> = T extends ChimingClock<infer _B, infer _V> ? _V : never;
-/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  IO.print (← Translator.Driver.declarationOf `Geometry ``Geometry.ChimingClock)

/--
info: const ClockworkTypeId = '~@geometry/Clockwork';
const ClockworkPrototype: Pipeable.Pipeable & Inspectable.Inspectable & { readonly [ClockworkTypeId]: typeof ClockworkTypeId } = { ...Pipeable.Prototype, ...Inspectable.BaseProto, [ClockworkTypeId]: ClockworkTypeId, toJSON() { return { _id: 'Clockwork', ...this }; } };

/** A clockwork that moves every state by a functor. */
export interface Clockwork<out F extends HKT.TypeLambda, in out V> extends Pipeable.Pipeable {
readonly [ClockworkTypeId]: typeof ClockworkTypeId;
/** structure morphism of the coalgebra */
readonly str: (v: V) => HKT.Kind<F, never, never, never, V>;
}

/** Creates a `Clockwork` through its smart constructor. */
export const clockwork = <F extends HKT.TypeLambda>(_f: Clock.Gear<F>) => <V>(fields: {
/** structure morphism of the coalgebra */
readonly str: (v: V) => HKT.Kind<F, never, never, never, V>;
}): Clockwork<F, V> => clockworkOf(fields);

/** Creates a `Clockwork` through its data constructor. */
export const clockworkOf = <Fields extends { readonly str: (v: never) => unknown }>(fields: Fields): Fields & typeof ClockworkPrototype => Object.assign(Object.create(ClockworkPrototype), fields);

/** Tells whether a value is a `Clockwork`. */
export const isClockwork = (u: unknown): u is Clockwork<HKT.TypeLambda, unknown> => Predicate.hasProperty(u, ClockworkTypeId);

/** The type that `Clockwork` takes as its `F`. */
export type ClockworkF<T> = T extends Clockwork<infer _F, infer _V> ? _F : never;

/** The type that `Clockwork` takes as its `V`. */
export type ClockworkV<T> = T extends Clockwork<infer _F, infer _V> ? _V : never;
-/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  IO.print (← Translator.Driver.declarationOf `Geometry ``Geometry.Clockwork)

/--
info: /** The functor of the chimes, which gives a chime and the next state. */
export interface ChimeFunctor<out B> extends HKT.TypeLambda {
readonly type: readonly [B, this['Target']];
}
-/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  IO.print (← Translator.Driver.declarationOf `Geometry ``Geometry.ChimeFunctor)

/--
info: /** The curried functor of the chimes, which maps every type of chimes to the functor of the chimes. */
export interface ChimesFunctor<out X> extends HKT.TypeLambda {
readonly type: readonly [X, this['Target']];
}
-/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  IO.print (← Translator.Driver.declarationOf `Geometry ``Geometry.chimesFunctor)

/--
info: /** The curried functor of the dials, which maps every type of settings to the functor that turns a setting into the next state. */
export interface DialsFunctor<in Setting> extends HKT.TypeLambda {
readonly type: (setting: Setting) => this['Target'];
}
-/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  IO.print (← Translator.Driver.declarationOf `Geometry ``Geometry.dialsFunctor)

/--
info: /** A gear, a functor that a clockwork moves its states by. */
export interface Gear<in out Motion extends HKT.TypeLambda> extends HKT.TypeClass<Motion> {
/** The action of a functor on morphisms. */
readonly map: <X, Y>(f: (x: X) => Y) => (value: HKT.Kind<Motion, never, never, never, X>) => HKT.Kind<Motion, never, never, never, Y>;
}

/** Creates a `Gear` through its data constructor. */
export const gear = <Motion extends HKT.TypeLambda>(fields: Gear<Motion>) => fields;

/** Gives the predicates that tell whether an instance preserves identity morphisms and composition, comparing the values of its endofunctor by the given equivalence. */
export const gearAxioms = <Motion extends HKT.TypeLambda>(
instance: Gear<Motion>,
equivalence: <X>(self: HKT.Kind<Motion, never, never, never, X>, that: HKT.Kind<Motion, never, never, never, X>) => boolean,
) => ({
/** A functor preserves identity morphisms. */
map_id: <X>(value: HKT.Kind<Motion, never, never, never, X>): boolean => equivalence<X>((instance.map<X, X>(Function.identity<X>))(value), (Function.identity<HKT.Kind<Motion, never, never, never, X>>)(value)),
/** A functor preserves composition. */
map_comp: <X, Y, Z>(f: (x: X) => Y, g: (y: Y) => Z, value: HKT.Kind<Motion, never, never, never, X>): boolean => equivalence<Z>((instance.map<X, Z>(Function.flow(f, g)))(value), (Function.flow(instance.map<X, Y>(f), instance.map<Y, Z>(g)))(value)),
});
-/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  IO.print (← Translator.Driver.declarationOf `Geometry ``Geometry.Gear)

/--
info: /** A gear train, which moves every state by one gear and then by another. */
export interface GearTrain<in out Driver extends HKT.TypeLambda, out Follower extends HKT.TypeLambda> extends HKT.TypeLambda {
readonly type: HKT.Kind<Follower, never, never, never, HKT.Kind<Driver, never, never, never, this['Target']>>;
}
-/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  IO.print (← Translator.Driver.declarationOf `Geometry ``Geometry.GearTrain)

/--
info: const LanternTypeId = '~@geometry/Lantern';
const LanternPrototype: Pipeable.Pipeable & Inspectable.Inspectable & { readonly [LanternTypeId]: typeof LanternTypeId } = { ...Pipeable.Prototype, ...Inspectable.BaseProto, [LanternTypeId]: LanternTypeId, toJSON() { return { _id: 'Lantern', ...this }; } };

/** A lantern, a lamp that shows a light. */
export interface Lantern<out Shade> extends Pipeable.Pipeable {
readonly [LanternTypeId]: typeof LanternTypeId;
/** The beam that the lamp casts. */
readonly beam: Shade;
}

/** Creates a `Lantern` through its smart constructor. */
export const lantern = <Shade>(fields: {
/** The beam that the lamp casts. */
readonly beam: Shade;
}): Lantern<Shade> => lanternOf(fields);

/** Creates a `Lantern` through its data constructor. */
export const lanternOf = <Fields extends { readonly beam: unknown }>(fields: Fields): Fields & typeof LanternPrototype => Object.assign(Object.create(LanternPrototype), fields);

/** Tells whether a value is a `Lantern`. */
export const isLantern = (u: unknown): u is Lantern<unknown> => Predicate.hasProperty(u, LanternTypeId);

/** The type that `Lantern` takes as its `Shade`. */
export type LanternShade<T> = T extends Lantern<infer _Shade> ? _Shade : never;
-/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  IO.print (← Translator.Driver.declarationOf `Geometry ``Geometry.Lantern)
