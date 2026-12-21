# Written by the translator from `Falkara.Proportion.Scaling`, so every change by hand is lost when the translator runs.

import fractions


def transfer(accepted: fractions.Fraction, study_reference: fractions.Fraction, study_target: fractions.Fraction) -> fractions.Fraction:
    """Gives the size that stands to an accepted size as a size of a study stands to the reference of the study, such as the length of a bone from the lengths that a study measured of it and of a reference. The accepted size and the reference are not 0, as the result has no proportion to keep otherwise. Euclid states the fourth proportional of three straight lines, which the definition states of three rational numbers.

    See https://mathcs.clarku.edu/~djoyce/java/elements/bookVI/propVI12.html
    """
    return study_target * (fractions.Fraction(0) if study_reference == fractions.Fraction(0) else accepted / study_reference)


def interpolate(lower_position: fractions.Fraction, lower_value: fractions.Fraction, upper_position: fractions.Fraction, upper_value: fractions.Fraction, position: fractions.Fraction) -> fractions.Fraction:
    """Gives the value at a position between a lower and an upper point, each a position with a value: the lower value at the lower position and below, the upper value at the upper position and above, and a value linear in the position between the two. The lower position is less than the upper position. Where the two are equal, the result is the lower value at every position.

    See https://leanprover-community.github.io/mathlib4_docs/find/#doc/AffineMap.lineMap
    """
    weight = max(fractions.Fraction(0), min(fractions.Fraction(1), fractions.Fraction(0) if upper_position - lower_position == fractions.Fraction(0) else (position - lower_position) / (upper_position - lower_position)))
    return (fractions.Fraction(1) - weight) * lower_value + weight * upper_value
