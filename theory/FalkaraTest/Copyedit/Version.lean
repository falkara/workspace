module

public import Falkara.Copyedit.Version

/-!
# Version

The module defines the checks of the versions against the examples that rule L-ORT-7 of the
copyediting rules gives, every example that the rule fits and every example that it misses.

## Implementation Notes

The checks are proved by {tactic}`decide +kernel`, as {tactic}`native_decide` proves every statement
by an axiom of its own.
-/

public section

namespace Falkara.Copyedit

/-- The version {lit}`1.2.3` that the rule fits is a version. -/
theorem isVersion_release : isVersion "1.2.3" = true := by
  decide +kernel

/-- The version {lit}`2.0.0-beta.1` that the rule fits is a version. -/
theorem isVersion_preRelease : isVersion "2.0.0-beta.1" = true := by
  decide +kernel

/-- The version {lit}`v1.2` that the rule misses is no version. -/
theorem isVersion_prefix : isVersion "v1.2" = false := by
  decide +kernel

/-- The version {lit}`1.2` that the rule misses is no version. -/
theorem isVersion_twoNumbers : isVersion "1.2" = false := by
  decide +kernel

/-- The version {lit}`version 3` that the rule misses is no version. -/
theorem isVersion_word : isVersion "version 3" = false := by
  decide +kernel

/-- A version with a pre-release and build metadata, {lit}`1.0.0-alpha+001`, is a version. -/
theorem isVersion_buildMetadata : isVersion "1.0.0-alpha+001" = true := by
  decide +kernel

/-- A version whose major version carries a leading zero, {lit}`01.2.3`, is no version. -/
theorem isVersion_leadingZero : isVersion "01.2.3" = false := by
  decide +kernel

/-- A version whose numeric pre-release identifier carries a leading zero, {lit}`1.2.3-01`, is no
version. -/
theorem isVersion_numericIdentifier : isVersion "1.2.3-01" = false := by
  decide +kernel

/-- A version with an empty pre-release identifier, {lit}`1.2.3-a..b`, is no version. -/
theorem isVersion_emptyIdentifier : isVersion "1.2.3-a..b" = false := by
  decide +kernel

end Falkara.Copyedit
