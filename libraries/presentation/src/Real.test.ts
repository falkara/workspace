import { describe, expect, it } from '@effect/vitest';
import { Rational, Schema } from 'effect';

import * as Decimal from '#src/Decimal';
import * as Real from '#src/Real';
import * as Triple from '#src/Triple';

const real = (written: string): Real.Real => Real.fromRational(Decimal.read(written));

const integer = (minimum: number, maximum: number) =>
  Schema.Int.check(Schema.isBetween({ minimum, maximum }));

/** A schema of a rational number between two whole numbers, as its numerator over 9973. */
const fraction = (minimum: number, maximum: number) => integer(minimum * 9973, maximum * 9973);
const rational = (numerator: number): Rational.Rational =>
  Rational.makeUnsafe(BigInt(numerator), 9973n);

/** Tells whether bounds at a precision hold a number, given exactly or as the two rational numbers that it lies between. */
const hold = (
  { lower, upper }: Real.Bounds,
  precision: number,
  least: Rational.Rational,
  greatest = least,
): boolean =>
  lower * greatest.denominator <= greatest.numerator << BigInt(precision) &&
  upper * least.denominator >= least.numerator << BigInt(precision);

/** Loosens the bounds of a number on one side, which leaves the number at the other end of them. */
const loosen =
  (value: Real.Real, by: number): Real.Real =>
  (precision) => {
    const { lower, upper } = value(precision);
    return by < 0 ? { lower: lower + BigInt(by), upper } : { lower, upper: upper + BigInt(by) };
  };

/** A schema of a fraction, as its numerator, and of the side on which its bounds are loosened. */
const operand = (minimum: number, maximum: number) =>
  Schema.Tuple([fraction(minimum, maximum), Schema.Literals([-1000, 1000])]);

/** Tells whether two real numbers may be equal, the second taken at a much higher precision. */
const mayEqual = (first: Real.Real, second: Real.Real, precision: number): boolean => {
  const { lower, upper } = first(precision);
  const fine = second(precision + 300);
  return lower << 300n <= fine.upper && upper << 300n >= fine.lower;
};

describe('bounds', () => {
  const [cosine, sine] = Real.cosineSine(real('1'));
  const [cosineOfMany, sineOfMany] = Real.cosineSine(real('-100'));

  it.each([
    [
      'π',
      Real.pi,
      '3.1415926535897932384626433832795028841971693993751058209749445923078164062862089986280348253421170679',
    ],
    [
      'ln 2',
      Real.ln(Decimal.read('2')),
      '0.6931471805599453094172321214581765680755001343602552541206800094933936219696947156058633269964186875',
    ],
    [
      'ln 0.1',
      Real.ln(Decimal.read('0.1')),
      '-2.3025850929940456840179914546843642076011014886287729760333279009675726096773524802359972050895982983',
    ],
    [
      'cos 1',
      cosine,
      '0.5403023058681397174009366074429766037323104206179222276700972553811003947744717645179518560871830893',
    ],
    [
      'sin 1',
      sine,
      '0.8414709848078965066525023216302989996225630607983710656727517099919104043912396689486397435430526958',
    ],
    [
      'cos −100',
      cosineOfMany,
      '0.8623188722876839341019385139508425355100840085355108292801621126927210880509266241030951056842772850',
    ],
    [
      'sin −100',
      sineOfMany,
      '0.5063656411097587936565576104597854320650327212906573234433924735943579134194766964992366645129273922',
    ],
    [
      '2^(5/12)',
      Real.power(real('2'), Rational.makeUnsafe(5n, 12n)),
      '1.3348398541700343648308318811844527749123902126251982969389708121572206678411392023714815911214693765',
    ],
  ])(
    'hold the published digits of %s at every precision, two units apart at most',
    (_, value, digits) => {
      const [known, error] = [Decimal.read(digits), Decimal.read('1e-100')];
      const [least, greatest] = [Rational.subtract(known, error), Rational.sum(known, error)];
      const failing = Array.from({ length: 301 }, (_, precision) => precision).filter(
        (precision) => {
          const bounds = value(precision);
          return !hold(bounds, precision, least, greatest) || bounds.upper - bounds.lower > 2n;
        },
      );

      expect(failing).toEqual([]);
    },
  );

  it.prop(
    'hold the exact results of rational numbers, at whichever end of their bounds these lie',
    [operand(-30, 30), operand(-30, 30), operand(1, 30), integer(10, 200)],
    ([first, second, positive, precision]) => {
      const operands = [first, second, positive] as const;
      const [a, b, c] = Triple.map(operands, ([numerator]) => rational(numerator));
      const [x, y, z] = Triple.map(operands, ([numerator, by]) =>
        loosen(Real.fromRational(rational(numerator)), by),
      );
      const cases = [
        [x, a],
        [Real.add(x, y), Rational.sum(a, b)],
        [Real.subtract(x, y), Rational.subtract(a, b)],
        [Real.multiply(x, y), Rational.multiply(a, b)],
        [Real.divide(x, z), Rational.divideUnsafe(a, c)],
        [Real.maximum(x, y), Rational.max(a, b)],
        [Real.minimum(x, y), Rational.min(a, b)],
        [Real.power(x, Rational.fromBigInt(3n)), Rational.powUnsafe(a, 3)],
      ] as const;

      for (const [index, [value, exact]] of cases.entries()) {
        expect(hold(value(precision), precision, exact), `case ${index}`).toBe(true);
      }
    },
  );

  it.prop(
    'hold a root, whose power they are compared with',
    [fraction(0, 30), Schema.Literals([2, 3, 5, 12, 32]), integer(1, 200)],
    ([numerator, degree, precision]) => {
      const value = rational(numerator);
      const { lower, upper } = Real.root(Real.fromRational(value), degree)(precision);
      const unit = 2n ** BigInt(precision);
      const raise = (bound: bigint): Rational.Rational =>
        Rational.powUnsafe(Rational.makeUnsafe(bound, unit), degree);

      expect(Rational.isLessThanOrEqualTo(raise(lower), value)).toBe(true);
      expect(Rational.isGreaterThanOrEqualTo(raise(upper), value)).toBe(true);
    },
  );

  it.prop(
    'hold the logarithm of a product, the sum of the logarithms of its factors',
    [fraction(1, 5000), fraction(1, 5000), integer(0, 200)],
    ([first, second, precision]) => {
      const [a, b] = [
        rational(first),
        Rational.divideUnsafe(rational(second), Decimal.read('700')),
      ];

      expect(
        mayEqual(Real.ln(Rational.multiply(a, b)), Real.add(Real.ln(a), Real.ln(b)), precision),
      ).toBe(true);
    },
  );

  it.prop(
    'hold the cosine and the sine of twice an angle, by the formulas of a double angle',
    [fraction(-400, 400), integer(0, 200)],
    ([numerator, precision]) => {
      const angle = rational(numerator);
      const [cosine, sine] = Real.cosineSine(Real.fromRational(angle));
      const [doubled, doubledSine] = Real.cosineSine(
        Real.fromRational(Rational.multiply(angle, Rational.fromBigInt(2n))),
      );
      const square = Real.multiply(cosine, cosine);

      expect(mayEqual(doubled, Real.subtract(Real.add(square, square), real('1')), precision)).toBe(
        true,
      );
      expect(
        mayEqual(doubledSine, Real.multiply(real('2'), Real.multiply(cosine, sine)), precision),
      ).toBe(true);
    },
  );

  it('hold a number on either side of 1/2, which is a bound itself, however close', () => {
    const rootOfE = Decimal.read('1.648721270700128146848650787814163571653776100710148011575079');
    const shareOfPi = (parts: bigint, offset: Rational.Rational): Real.Real =>
      Real.add(
        Real.multiply(Real.pi, Real.fromRational(Rational.makeUnsafe(1n, parts))),
        Real.fromRational(offset),
      );

    for (const side of [Decimal.read('1e-40'), Decimal.read('-1e-40')]) {
      const values = [
        Real.cosineSine(shareOfPi(3n, Rational.negate(side)))[0],
        Real.cosineSine(shareOfPi(6n, side))[1],
        Real.ln(Rational.sum(rootOfE, side)),
      ];
      // No bound of 64 bits lies between 1/2 and a number this close to it, so one stands for all on its side.
      const near = Rational.sum(Decimal.read('0.5'), side);

      expect(values.map((value) => hold(value(64), 64, near))).toEqual([true, true, true]);
    }
  });

  it('hold the cosine and the sine of every angle within the bounds of an angle', () => {
    const [start, end] = [real('1'), real('1.001')];
    const between = Real.cosineSine((precision) => ({
      lower: start(precision).lower,
      upper: end(precision).upper,
    }));

    for (const angle of [start, end]) {
      const [cosine, sine] = Real.cosineSine(angle);

      expect(mayEqual(between[0], cosine, 64)).toBe(true);
      expect(mayEqual(between[1], sine, 64)).toBe(true);
    }
  });

  it('hold the cosine of an angle of many turns as closely as that of its rest', () => {
    const [cosine] = Real.cosineSine(
      Real.multiply(Real.pi, Real.fromRational(Rational.makeUnsafe(6n * 10n ** 30n + 1n, 3n))),
    );
    const bounds = cosine(64);

    expect(hold(bounds, 64, Decimal.read('0.5'))).toBe(true);
    expect(bounds.upper - bounds.lower).toBeLessThanOrEqual(2n);
  });
});

describe('sign', () => {
  it('is decided without a width however close the number is to 0', () => {
    const digits = '3.14159265358979323846264338327950288419716939937510';

    expect(Real.sign(Real.subtract(Real.pi, real(digits)))).toBe(1);
    expect(Real.sign(Real.subtract(real(digits), Real.pi))).toBe(-1);
  });

  it('is 0 for a number that a width cannot tell from 0', () => {
    const width = Rational.makeUnsafe(1n, 2n ** 20n);

    expect(Real.sign(Real.subtract(Real.pi, Real.pi), width)).toBe(0);
    expect(Real.sign(real('1e-9'), width)).toBe(0);
    expect(Real.sign(real('1e-6'), width)).toBe(1);
    expect(Real.sign(real('-1e-6'), width)).toBe(-1);
  });
});

describe('round', () => {
  it('takes a number to the nearest step, and one that a width cannot tell from halfway toward +∞', () => {
    const width = Decimal.read('1e-9');

    expect(Real.round(Real.pi, 100_000n)).toBe(314_159n);
    expect(Real.round(real('0.000014999999999999999999999999'), 100_000n)).toBe(1n);
    expect(Real.round(real('0.000014999999999999999999999999'), 100_000n, width)).toBe(2n);
    expect(Real.round(real('0.000015'), 100_000n, width)).toBe(2n);
    expect(Real.round(real('-0.000015'), 100_000n, width)).toBe(-1n);
    expect(Real.round(real('0.0000149'), 100_000n, width)).toBe(1n);
  });
});

describe('nearestNumber', () => {
  it.prop(
    'is the number of JavaScript on the nearer side of the middle of two',
    [integer(2 ** 52, 2 ** 53 - 2), integer(0, 4)],
    ([mantissa, exponent]) => {
      const at = (hundredths: bigint): number =>
        Real.nearestNumber(
          loosen(
            Real.fromRational(
              Rational.makeUnsafe(
                (BigInt(mantissa) * 100n + hundredths) * 2n ** BigInt(exponent),
                100n * 2n ** 52n,
              ),
            ),
            -1000,
          ),
        );
      const scale = 2 ** (exponent - 52);

      expect([at(0n), at(49n), at(51n)]).toEqual([
        mantissa * scale,
        mantissa * scale,
        (mantissa + 1) * scale,
      ]);
    },
  );
});
