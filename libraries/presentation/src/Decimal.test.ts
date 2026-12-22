import { describe, expect, it } from '@effect/vitest';
import { Rational } from 'effect';

import * as Decimal from '#src/Decimal';

describe('write', () => {
  it.each([
    ['1/2', 5, '0.5'],
    ['3/1', 5, '3'],
    ['2/3', 5, '0.66667'],
    ['3/200000', 5, '0.00002'],
    ['-3/200000', 5, '-0.00001'],
    ['-25/2', 0, '-12'],
    ['-1/250000', 5, '0'],
  ])('writes %s to %i decimal places, from halfway toward +∞', (value, places, written) => {
    expect(Decimal.write(Rational.fromStringUnsafe(value), places)).toBe(written);
  });
});

describe('writeExactly', () => {
  it.each([
    ['7/40', '0.175'],
    ['-3/64', '-0.046875'],
    ['120/1', '120'],
    ['1/100000000000000000', '1e-17'],
  ])('writes %s with as many decimal places as it takes', (value, written) => {
    expect(Decimal.writeExactly(Rational.fromStringUnsafe(value))).toBe(written);
  });
});

describe('isFinite', () => {
  it('tells a decimal expansion that ends from one that goes on', () => {
    expect(['1/8', '3/1', '-7/250'].map(Rational.fromStringUnsafe).every(Decimal.isFinite)).toBe(
      true,
    );
    expect(['1/3', '1/70'].map(Rational.fromStringUnsafe).some(Decimal.isFinite)).toBe(false);
  });
});
