module

public import Falkara.Copyedit.Apostrophe

/-!
# Apostrophe

The module defines the checks of the contractions and the possessives against the examples that
rules L-ORT-2 and L-SYN-1 of the copyediting rules give, every example that the rule fits and every
example that it misses.

## Implementation Notes

The checks are proved by {tactic}`decide +kernel`, as {tactic}`native_decide` proves every statement
by an axiom of its own.
-/

public section

namespace Falkara.Copyedit

/-- The words {lit}`does not, it is` that rule L-ORT-2 fits hold no contraction. -/
theorem hasNoContraction_writtenOut : hasNoContraction "does not, it is" = true := by
  decide +kernel

/-- The word {lit}`doesn't` that rule L-ORT-2 misses is a contraction. -/
theorem hasNoContraction_not : hasNoContraction "doesn't" = false := by
  decide +kernel

/-- The word {lit}`it's` that rule L-ORT-2 misses is a contraction. -/
theorem hasNoContraction_is : hasNoContraction "it's" = false := by
  decide +kernel

/-- The word {lit}`It’s` with the right single quotation mark is a contraction. -/
theorem hasNoContraction_quotationMark : hasNoContraction "It’s" = false := by
  decide +kernel

/-- The phrases that rule L-SYN-1 fits hold no possessive but the name that a field gives. -/
theorem hasNoPossessive_prepositions : hasNoPossessive ["Newton's method"]
    "the state of a machine; the model by Codd; the request from the user; the work of a day; \
      Newton's method" = true := by
  decide +kernel

/-- The phrase {lit}`a machine's state` that rule L-SYN-1 misses holds a possessive. -/
theorem hasNoPossessive_machine : hasNoPossessive [] "a machine's state" = false := by
  decide +kernel

/-- The phrase {lit}`Codd's model` that rule L-SYN-1 misses holds a possessive. -/
theorem hasNoPossessive_name : hasNoPossessive [] "Codd's model" = false := by
  decide +kernel

/-- The phrase {lit}`the user's request` that rule L-SYN-1 misses holds a possessive. -/
theorem hasNoPossessive_user : hasNoPossessive [] "the user's request" = false := by
  decide +kernel

/-- The phrase {lit}`a day's work` that rule L-SYN-1 misses holds a possessive. -/
theorem hasNoPossessive_day : hasNoPossessive [] "a day's work" = false := by
  decide +kernel

/-- A plural possessive holds a possessive. -/
theorem hasNoPossessive_plural :
    hasNoPossessive [] "the requests of the users' sessions" = false := by
  decide +kernel

end Falkara.Copyedit
