module

public import Falkara.Copyedit.Comment

/-!
# Comment

The module defines the checks of the comments against the examples that rules C-GEN-3, C-GEN-4, and
C-GEN-5 of the copyediting rules give, every example that the rule fits and every example that it
misses.

## Implementation Notes

The checks are proved by {tactic}`decide +kernel`, as {tactic}`native_decide` proves every statement
by an axiom of its own.
-/

public section

namespace Falkara.Copyedit

/-- The comment {lit}`A point in a plane.` that rule C-GEN-3 fits opens a comment on a type. -/
theorem hasOpening_type : hasOpening .type "A point in a plane." = true := by
  decide +kernel

/-- The comment {lit}`The distance from the center.` that rule C-GEN-3 fits opens a comment on a
field. -/
theorem hasOpening_field : hasOpening .field "The distance from the center." = true := by
  decide +kernel

/-- The comment {lit}`Point in a plane.` that rule C-GEN-3 misses opens no comment on a type. -/
theorem hasOpening_typeWithoutArticle : hasOpening .type "Point in a plane." = false := by
  decide +kernel

/-- The comment {lit}`A distance from the center.` that rule C-GEN-3 misses opens no comment on a
field. -/
theorem hasOpening_fieldWithIndefiniteArticle :
    hasOpening .field "A distance from the center." = false := by
  decide +kernel

/-- The comment {lit}`Creates a point from two coordinates.` that rule C-GEN-4 fits opens a comment
on the function {lit}`make`. -/
theorem hasOpening_function :
    hasOpening (.function "make") "Creates a point from two coordinates." = true := by
  decide +kernel

/-- The comment {lit}`Makes a point.` that rule C-GEN-4 misses opens no comment on the function
{lit}`make`. -/
theorem hasOpening_functionName : hasOpening (.function "make") "Makes a point." = false := by
  decide +kernel

/-- The comment {lit}`A function that makes a point.` that rule C-GEN-4 misses opens no comment on
the function {lit}`make`. -/
theorem hasOpening_functionWithArticle :
    hasOpening (.function "make") "A function that makes a point." = false := by
  decide +kernel

/-- The comment {lit}`Create a point from two coordinates.` that rule C-GEN-4 misses opens no
comment on the function {lit}`make`. -/
theorem hasOpening_imperative :
    hasOpening (.function "make") "Create a point from two coordinates." = false := by
  decide +kernel

/-- The comment {lit}`A schema of a point in a plane.` that rule C-GEN-5 fits is the comment on the
schema of a point. -/
theorem isSchemaComment_derived :
    isSchemaComment "A schema of a point in a plane." "A point in a plane." = true := by
  decide +kernel

/-- The comment {lit}`Validates a point.` that rule C-GEN-5 misses is no comment on the schema of a
point. -/
theorem isSchemaComment_verb :
    isSchemaComment "Validates a point." "A point in a plane." = false := by
  decide +kernel

end Falkara.Copyedit
