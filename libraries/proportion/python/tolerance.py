# Written by the translator from `Falkara.Proportion.Tolerance`, so every change by hand is lost when the translator runs.

import fractions


def is_within(value: fractions.Fraction, lower: fractions.Fraction, upper: fractions.Fraction) -> bool:
    """Tells whether a value lies between a lower and an upper bound, either bound included.

    See https://leanprover-community.github.io/mathlib4_docs/find/#doc/Set.Icc
    """
    return lower <= value and value <= upper


def is_within_tolerance(value: fractions.Fraction, target: fractions.Fraction, tolerance: fractions.Fraction) -> bool:
    """Tells whether a value differs from a target by at most a tolerance. No value is within a negative tolerance.

    See https://leanprover-community.github.io/mathlib4_docs/find/#doc/abs
    """
    return is_within(value, target - tolerance, target + tolerance)
