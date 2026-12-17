import { Array, BigInt, Option, type Ordering, Predicate, Rational, Record } from 'effect';

import type * as Palette from '#src/Palette';
import type * as Theory from '#src/Value.theory';

/**
 * A schema of a value of a parameter of a box, or of an output of a diagram of signals, as the design file and the diagnostics write it, `{ "numerator": "-3", "denominator": "2" }`, `{ "integer": "-3" }`, `true` or `false`, `-1`, `0` or `1`, `{ "first": …, "second": … }` and `{ "opening": [ … ], "rest": … }`, with its type: a rational number, an integer, a boolean, an ordering, a pair of two values, or a stream, which opens with values and goes on with one value forever. A stream is only ever the inputs of a diagram of signals, so no value holds one.
 *
 * The theory states the form once, in `theory/Design/Format/Schema.lean`, against which the checker reads and writes it in `theory/Design/Format/Value.lean`, and the program `elaborator` writes its schema into `Value.theory.ts`, `lake exe elaborator schemas ../applications/editor/src` from `theory`. A rational number is read as Effect keeps one, in lowest terms with its sign on the numerator, and written in that form, so that a fraction written otherwise is written back reduced, as Lean reads it alike. Its numerator is an integer and its denominator a positive integer, each in decimal digits alone.
 */
export { Value, type ValueEncoded } from '#src/Value.theory';

/** Whether a value is a pair of two values. */
export const isPair = (
  value: Theory.Value,
): value is Extract<Theory.Value, { readonly first: Theory.Value }> =>
  Predicate.hasProperty(value, 'first');

/** Whether a value is a stream, which opens with values and goes on with one value forever. */
export const isStream = (
  value: Theory.Value,
): value is Extract<Theory.Value, { readonly rest: Theory.Value }> =>
  Predicate.hasProperty(value, 'opening');

/** Tells whether a parameter of a type takes a value that a person writes in fields of their own, as the checker reads it: a rational number, an integer, a boolean, a pair of two such values, or a stream of them, which only a parameter is. */
export const isValueType = (type: Palette.Type): boolean =>
  type._tag === 'Stream' ? isComponentType(type.element) : isComponentType(type);

/** Tells whether a type is one of a value that a stream or a pair holds: a rational number, an integer, a boolean, or a pair of two such values. */
const isComponentType = (type: Palette.Type): boolean =>
  type._tag === 'Rational' ||
  type._tag === 'Integer' ||
  type._tag === 'Boolean' ||
  type._tag === 'Ordering' ||
  (type._tag === 'Product' && isComponentType(type.first) && isComponentType(type.second));

/** The value a parameter of a type starts from as a person writes a part of it: zero, false, the ordering equal to, a pair of the values its components start from, and a stream of no opening that goes on with the value its elements start from; or none for a type that takes no value. */
export const initialOf = (type: Palette.Type): Option.Option<Theory.Value> =>
  type._tag === 'Rational'
    ? Option.some(Rational.fromBigInt(0n))
    : type._tag === 'Integer'
      ? Option.some(0n)
      : type._tag === 'Boolean'
        ? Option.some(false)
        : type._tag === 'Ordering'
          ? Option.some(0)
          : type._tag === 'Product'
            ? Option.map(
                Option.all([initialOf(type.first), initialOf(type.second)]),
                ([first, second]) => ({
                  first,
                  second,
                }),
              )
            : type._tag === 'Stream'
              ? Option.map(initialOf(type.element), (rest) => ({ opening: [], rest }))
              : Option.none();

/** The ordering that every sign a person writes one by stands for. */
const orderings: { readonly [sign: string]: Ordering.Ordering } = { '<': -1, '=': 0, '>': 1 };

/**
 * The value with the part at a path written anew from a text, the path the names of the parts down to a numerator or a denominator, as `["opening", "0", "first", "numerator"]`, or down to a boolean itself, as `["opening", "0"]`; or none where the path leads to no such part, or the text is no integer, or no positive integer for a denominator, or neither `true` nor `false` for a boolean, or none of `<`, `=` and `>` for an ordering.
 *
 * The rational number takes the text as its numerator or its denominator and keeps the other, in lowest terms, as Effect keeps every rational number; the integer takes the text whole, at the part `integer`; the ordering takes the sign that the text holds, at the part `ordering`; the boolean takes the text as JSON writes a boolean.
 */
export const write = (
  value: Theory.Value,
  path: ReadonlyArray<string>,
  text: string,
): Option.Option<Theory.Value> => {
  const [part, ...rest] = path;
  return Rational.isRational(value)
    ? rest.length !== 0
      ? Option.none()
      : part === 'numerator'
        ? Option.flatMap(BigInt.fromString(text.trim()), (numerator) =>
            Rational.make(numerator, value.denominator),
          )
        : part === 'denominator'
          ? Option.flatMap(
              Option.filter(BigInt.fromString(text.trim()), (denominator) => denominator > 0n),
              (denominator) => Rational.make(value.numerator, denominator),
            )
          : Option.none()
    : Predicate.isBigInt(value)
      ? part === 'integer' && rest.length === 0
        ? BigInt.fromString(text.trim())
        : Option.none()
      : Predicate.isNumber(value)
        ? part === 'ordering' && rest.length === 0
          ? Record.get(orderings, text.trim())
          : Option.none()
        : Predicate.isBoolean(value)
          ? path.length === 0 && (text === 'true' || text === 'false')
            ? Option.some(text === 'true')
            : Option.none()
          : isPair(value)
            ? part === 'first'
              ? Option.map(write(value.first, rest, text), (first) => ({
                  first,
                  second: value.second,
                }))
              : part === 'second'
                ? Option.map(write(value.second, rest, text), (second) => ({
                    first: value.first,
                    second,
                  }))
                : Option.none()
            : part === 'rest'
              ? Option.map(write(value.rest, rest, text), (written) => ({
                  opening: value.opening,
                  rest: written,
                }))
              : part === 'opening'
                ? Option.flatMap(
                    Option.filter(
                      Option.map(Option.fromNullishOr(rest[0]), Number),
                      Number.isSafeInteger,
                    ),
                    (at) =>
                      Option.flatMap(Array.get(value.opening, at), (element) =>
                        Option.flatMap(write(element, rest.slice(1), text), (written) =>
                          Option.map(Array.replace(value.opening, at, written), (opening) => ({
                            opening,
                            rest: value.rest,
                          })),
                        ),
                      ),
                  )
                : Option.none();
};
