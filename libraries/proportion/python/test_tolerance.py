# Written by the translator from `Falkara.Proportion.Tolerance`, so every change by hand is lost when the translator runs.

import fractions
import unittest

import tolerance


class Tests(unittest.TestCase):
    """Checks every function at values that the kernel of Lean computes."""

    def check(self, actual: object, expected: object) -> None:
        """Checks that two values are equal and of one type."""
        self.assertIs(type(actual), type(expected))
        self.assertEqual(actual, expected)

    def test_is_within_at_lower(self) -> None:
        """Checks the value that the kernel of Lean computes for whether a value at the lower bound is within the bounds."""
        self.check(tolerance.is_within(fractions.Fraction(77, 5), fractions.Fraction(77, 5), fractions.Fraction(199, 10)), True)

    def test_is_within_at_upper(self) -> None:
        """Checks the value that the kernel of Lean computes for whether a value at the upper bound is within the bounds."""
        self.check(tolerance.is_within(fractions.Fraction(199, 10), fractions.Fraction(77, 5), fractions.Fraction(199, 10)), True)

    def test_is_within_below_lower(self) -> None:
        """Checks the value that the kernel of Lean computes for whether a value below the lower bound is within the bounds."""
        self.check(tolerance.is_within(fractions.Fraction(15), fractions.Fraction(77, 5), fractions.Fraction(199, 10)), False)

    def test_is_within_above_upper(self) -> None:
        """Checks the value that the kernel of Lean computes for whether a value above the upper bound is within the bounds."""
        self.check(tolerance.is_within(fractions.Fraction(20), fractions.Fraction(77, 5), fractions.Fraction(199, 10)), False)

    def test_is_within_tolerance_at_lower(self) -> None:
        """Checks the value that the kernel of Lean computes for whether a value below a target by the tolerance is within the tolerance."""
        self.check(tolerance.is_within_tolerance(fractions.Fraction(87, 5), fractions.Fraction(35, 2), fractions.Fraction(1, 10)), True)

    def test_is_within_tolerance_at_upper(self) -> None:
        """Checks the value that the kernel of Lean computes for whether a value above a target by the tolerance is within the tolerance."""
        self.check(tolerance.is_within_tolerance(fractions.Fraction(88, 5), fractions.Fraction(35, 2), fractions.Fraction(1, 10)), True)

    def test_is_within_tolerance_below_lower(self) -> None:
        """Checks the value that the kernel of Lean computes for whether a value below a target by more than the tolerance is within the tolerance."""
        self.check(tolerance.is_within_tolerance(fractions.Fraction(173, 10), fractions.Fraction(35, 2), fractions.Fraction(1, 10)), False)

    def test_is_within_tolerance_above_upper(self) -> None:
        """Checks the value that the kernel of Lean computes for whether a value above a target by more than the tolerance is within the tolerance."""
        self.check(tolerance.is_within_tolerance(fractions.Fraction(177, 10), fractions.Fraction(35, 2), fractions.Fraction(1, 10)), False)

    def test_is_within_negative_tolerance(self) -> None:
        """Checks the value that the kernel of Lean computes for whether a target is within a negative tolerance of itself."""
        self.check(tolerance.is_within_tolerance(fractions.Fraction(35, 2), fractions.Fraction(35, 2), -fractions.Fraction(1) / fractions.Fraction(10)), False)


if __name__ == "__main__":
    unittest.main()
