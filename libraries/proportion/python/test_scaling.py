# Written by the translator from `Falkara.Proportion.Scaling`, so every change by hand is lost when the translator runs.

import fractions
import unittest

import scaling


class Tests(unittest.TestCase):
    """Checks every function at values that the kernel of Lean computes."""

    def check(self, actual: object, expected: object) -> None:
        """Checks that two values are equal and of one type."""
        self.assertIs(type(actual), type(expected))
        self.assertEqual(actual, expected)

    def test_transfer(self) -> None:
        """Checks the value that the kernel of Lean computes for the transfer of a size of a study to an accepted size of 17.5."""
        self.check(scaling.transfer(fractions.Fraction(35, 2), fractions.Fraction(6509, 400), fractions.Fraction(12887, 400)), fractions.Fraction(451045, 13018))

    def test_transfer_of_reference(self) -> None:
        """Checks the value that the kernel of Lean computes for the transfer of the reference of a study, which gives the accepted size."""
        self.check(scaling.transfer(fractions.Fraction(35, 2), fractions.Fraction(6509, 400), fractions.Fraction(6509, 400)), fractions.Fraction(35, 2))

    def test_transfer_from_zero(self) -> None:
        """Checks the value that the kernel of Lean computes for the transfer from a study whose reference is 0, which gives 0."""
        self.check(scaling.transfer(fractions.Fraction(35, 2), fractions.Fraction(0), fractions.Fraction(12887, 400)), fractions.Fraction(0))

    def test_length_factor_at_first(self) -> None:
        """Checks the value that the kernel of Lean computes for the factor of the length at the first point of the slider, 0."""
        self.check(scaling.interpolate(fractions.Fraction(0), fractions.Fraction(8391, 10000), fractions.Fraction(1, 3), fractions.Fraction(954, 1000), fractions.Fraction(0)), fractions.Fraction(8391, 10000))

    def test_length_factor_at_second(self) -> None:
        """Checks the value that the kernel of Lean computes for the factor of the length at the second point of the slider, 1/3."""
        self.check(scaling.interpolate(fractions.Fraction(0), fractions.Fraction(8391, 10000), fractions.Fraction(1, 3), fractions.Fraction(954, 1000), fractions.Fraction(1, 3)), fractions.Fraction(477, 500))

    def test_length_factor_at_third(self) -> None:
        """Checks the value that the kernel of Lean computes for the factor of the length at the third point of the slider, 1/2."""
        self.check(scaling.interpolate(fractions.Fraction(1, 3), fractions.Fraction(954, 1000), fractions.Fraction(1, 2), fractions.Fraction(1), fractions.Fraction(1, 2)), fractions.Fraction(1))

    def test_length_factor_at_fourth(self) -> None:
        """Checks the value that the kernel of Lean computes for the factor of the length at the fourth point of the slider, 2/3."""
        self.check(scaling.interpolate(fractions.Fraction(1, 2), fractions.Fraction(1), fractions.Fraction(2, 3), fractions.Fraction(1046, 1000), fractions.Fraction(2, 3)), fractions.Fraction(523, 500))

    def test_length_factor_at_fifth(self) -> None:
        """Checks the value that the kernel of Lean computes for the factor of the length at the fifth point of the slider, 1."""
        self.check(scaling.interpolate(fractions.Fraction(2, 3), fractions.Fraction(1046, 1000), fractions.Fraction(1), fractions.Fraction(1162, 1000), fractions.Fraction(1)), fractions.Fraction(581, 500))

    def test_width_factor_at_first(self) -> None:
        """Checks the value that the kernel of Lean computes for the factor of the width at the first point of the slider, 0."""
        self.check(scaling.interpolate(fractions.Fraction(0), fractions.Fraction(8405, 10000), fractions.Fraction(1, 3), fractions.Fraction(942, 1000), fractions.Fraction(0)), fractions.Fraction(1681, 2000))

    def test_width_factor_at_second(self) -> None:
        """Checks the value that the kernel of Lean computes for the factor of the width at the second point of the slider, 1/3."""
        self.check(scaling.interpolate(fractions.Fraction(0), fractions.Fraction(8405, 10000), fractions.Fraction(1, 3), fractions.Fraction(942, 1000), fractions.Fraction(1, 3)), fractions.Fraction(471, 500))

    def test_width_factor_at_third(self) -> None:
        """Checks the value that the kernel of Lean computes for the factor of the width at the third point of the slider, 1/2."""
        self.check(scaling.interpolate(fractions.Fraction(1, 3), fractions.Fraction(942, 1000), fractions.Fraction(1, 2), fractions.Fraction(1), fractions.Fraction(1, 2)), fractions.Fraction(1))

    def test_width_factor_at_fourth(self) -> None:
        """Checks the value that the kernel of Lean computes for the factor of the width at the fourth point of the slider, 2/3."""
        self.check(scaling.interpolate(fractions.Fraction(1, 2), fractions.Fraction(1), fractions.Fraction(2, 3), fractions.Fraction(1058, 1000), fractions.Fraction(2, 3)), fractions.Fraction(529, 500))

    def test_width_factor_at_fifth(self) -> None:
        """Checks the value that the kernel of Lean computes for the factor of the width at the fifth point of the slider, 1."""
        self.check(scaling.interpolate(fractions.Fraction(2, 3), fractions.Fraction(1058, 1000), fractions.Fraction(1), fractions.Fraction(11722, 10000), fractions.Fraction(1)), fractions.Fraction(5861, 5000))

    def test_length_factor_within_first(self) -> None:
        """Checks the value that the kernel of Lean computes for the factor of the length at 1/6, within the first segment of the slider."""
        self.check(scaling.interpolate(fractions.Fraction(0), fractions.Fraction(8391, 10000), fractions.Fraction(1, 3), fractions.Fraction(954, 1000), fractions.Fraction(1, 6)), fractions.Fraction(17931, 20000))

    def test_length_factor_within_second(self) -> None:
        """Checks the value that the kernel of Lean computes for the factor of the length at 2/5, within the second segment of the slider."""
        self.check(scaling.interpolate(fractions.Fraction(1, 3), fractions.Fraction(954, 1000), fractions.Fraction(1, 2), fractions.Fraction(1), fractions.Fraction(2, 5)), fractions.Fraction(2431, 2500))

    def test_length_factor_within_third(self) -> None:
        """Checks the value that the kernel of Lean computes for the factor of the length at 3/5, within the third segment of the slider."""
        self.check(scaling.interpolate(fractions.Fraction(1, 2), fractions.Fraction(1), fractions.Fraction(2, 3), fractions.Fraction(1046, 1000), fractions.Fraction(3, 5)), fractions.Fraction(2569, 2500))

    def test_length_factor_within_fourth(self) -> None:
        """Checks the value that the kernel of Lean computes for the factor of the length at 3/4, within the fourth segment of the slider."""
        self.check(scaling.interpolate(fractions.Fraction(2, 3), fractions.Fraction(1046, 1000), fractions.Fraction(1), fractions.Fraction(1162, 1000), fractions.Fraction(3, 4)), fractions.Fraction(43, 40))

    def test_length_factor_below_slider(self) -> None:
        """Checks the value that the kernel of Lean computes for the factor of the length below the slider, which stays that of the first point."""
        self.check(scaling.interpolate(fractions.Fraction(0), fractions.Fraction(8391, 10000), fractions.Fraction(1, 3), fractions.Fraction(954, 1000), -fractions.Fraction(1)), fractions.Fraction(8391, 10000))

    def test_length_factor_above_slider(self) -> None:
        """Checks the value that the kernel of Lean computes for the factor of the length above the slider, which stays that of the fifth point."""
        self.check(scaling.interpolate(fractions.Fraction(2, 3), fractions.Fraction(1046, 1000), fractions.Fraction(1), fractions.Fraction(1162, 1000), fractions.Fraction(2)), fractions.Fraction(581, 500))

    def test_interpolate_at_one_position(self) -> None:
        """Checks the value that the kernel of Lean computes for the value between two points at one position, which is the lower value."""
        self.check(scaling.interpolate(fractions.Fraction(1, 2), fractions.Fraction(954, 1000), fractions.Fraction(1, 2), fractions.Fraction(1), fractions.Fraction(2, 3)), fractions.Fraction(477, 500))


if __name__ == "__main__":
    unittest.main()
