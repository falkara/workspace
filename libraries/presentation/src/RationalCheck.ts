import { Rational, Schema } from 'effect';

const rational = { order: Rational.Order, formatter: Rational.format };

/** Creates a check that a rational number is above a limit. */
export const isGreaterThan = Schema.makeIsGreaterThan(rational);

/** Creates a check that a rational number is at least a limit. */
export const isGreaterThanOrEqualTo = Schema.makeIsGreaterThanOrEqualTo(rational);

/** Creates a check that a rational number is at most a limit. */
export const isLessThanOrEqualTo = Schema.makeIsLessThanOrEqualTo(rational);

/** Creates a check that a rational number lies between two limits or on one of them. */
export const isBetween = Schema.makeIsBetween(rational);
