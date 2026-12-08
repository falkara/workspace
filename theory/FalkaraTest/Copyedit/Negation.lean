module

public import Falkara.Copyedit.Negation

/-!
# Negation

The module defines the checks of the negations against the examples that rule L-SEM-3 of the
copyediting rules gives, every example that the rule fits and every example that it misses but the
one whose second negation is a prefix, which the count leaves out.

## Implementation Notes

The checks are proved by {tactic}`decide +kernel`, as {tactic}`native_decide` proves every statement
by an axiom of its own.
-/

public section

namespace Falkara.Copyedit

/-- The sentences that the rule fits carry one negating word at most. -/
theorem hasSingleNegations_fits :
    hasSingleNegations "The cache is often full. The step runs only with a cache." = true := by
  decide +kernel

/-- The sentence {lit}`The step never runs without a cache.` that the rule misses carries two
negating words. -/
theorem hasSingleNegations_without :
    hasSingleNegations "The step never runs without a cache." = false := by
  decide +kernel

/-- The sentence {lit}`The cache is not infrequently full.` that the rule misses carries one
negating word, as the count leaves its negating prefix out. -/
theorem hasSingleNegations_prefix :
    hasSingleNegations "The cache is not infrequently full." = true := by
  decide +kernel

/-- A sentence with a contraction with not and a negator carries two negating words. -/
theorem hasSingleNegations_contraction :
    hasSingleNegations "The step doesn't run with no cache." = false := by
  decide +kernel

end Falkara.Copyedit
