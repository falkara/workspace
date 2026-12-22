import { Rational } from 'effect';

/** A vector of three numbers, or a matrix as its three rows. */
export type Triple<A> = readonly [A, A, A];

/** Applies a function to every number of a vector. */
export const map = <A, B>([a, b, c]: Triple<A>, apply: (value: A) => B): Triple<B> => [
  apply(a),
  apply(b),
  apply(c),
];

/** Joins two vectors number by number. */
export const zipWith = <A, B, C>(
  [a, b, c]: Triple<A>,
  [x, y, z]: Triple<B>,
  join: (first: A, second: B) => C,
): Triple<C> => [join(a, x), join(b, y), join(c, z)];

/** Gives the products of linear algebra over the numbers that two functions multiply and add. */
export const over = <A>(
  multiply: (first: A, second: A) => A,
  add: (first: A, second: A) => A,
): {
  readonly dot: (first: Triple<A>, second: Triple<A>) => A;
  readonly transform: (matrix: Triple<Triple<A>>, vector: Triple<A>) => Triple<A>;
} => {
  const dot = (first: Triple<A>, second: Triple<A>): A => {
    const [a, b, c] = zipWith(first, second, multiply);
    return add(add(a, b), c);
  };
  return { dot, transform: (matrix, vector) => map(matrix, (row) => dot(row, vector)) };
};

/** The products over the rational numbers. */
export const { dot, transform } = over<Rational.Rational>(Rational.multiply, Rational.sum);

/** Multiplies a vector by a factor. */
export const scale = (
  vector: Triple<Rational.Rational>,
  factor: Rational.Rational,
): Triple<Rational.Rational> => map(vector, (value) => Rational.multiply(value, factor));

/** Gives the cross product of two vectors, which is 0 for parallel ones. */
export const cross = (
  [a, b, c]: Triple<Rational.Rational>,
  [x, y, z]: Triple<Rational.Rational>,
): Triple<Rational.Rational> => {
  const minor = (
    p: Rational.Rational,
    q: Rational.Rational,
    r: Rational.Rational,
    s: Rational.Rational,
  ): Rational.Rational => Rational.subtract(Rational.multiply(p, s), Rational.multiply(q, r));
  return [minor(b, c, y, z), minor(c, a, z, x), minor(a, b, x, y)];
};

/** Turns the rows of a matrix into its columns. */
export const transpose = <A>([[a, b, c], [d, e, f], [g, h, i]]: Triple<Triple<A>>): Triple<
  Triple<A>
> => [
  [a, d, g],
  [b, e, h],
  [c, f, i],
];

/** Inverts a matrix whose determinant is other than 0. */
export const inverse = ([first, second, third]: Triple<Triple<Rational.Rational>>): Triple<
  Triple<Rational.Rational>
> => {
  const columns: Triple<Triple<Rational.Rational>> = [
    cross(second, third),
    cross(third, first),
    cross(first, second),
  ];
  const determinant = dot(first, columns[0]);
  return transpose(
    map(columns, (column) => map(column, (value) => Rational.divideUnsafe(value, determinant))),
  );
};
