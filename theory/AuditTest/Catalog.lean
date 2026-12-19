module

import Fixture

meta import Audit.Catalog
meta import Lean.CoreM

/-!
# Catalog

The module defines the check of the audit of the catalog at the sample catalog of
{module}`Fixture`: the audit names the module whose item takes another name, the module of two items
that imports a third, and the item without a source, and names neither of the two items that keep
the rules, a type and a function with a theorem beside it. It names an item of the sample catalog as
one without a check, as the sample catalog has none.
-/

/--
info: ["`Fixture.Catalog.Misnamed` holds `Fixture.Catalog.Text`, which takes another name",
  "`Fixture.Catalog.Pair` holds `Fixture.Catalog.Numbers`, which is no member of `Fixture.Catalog.Pair`",
  "`Fixture.Catalog.Pair` imports the item `Fixture.Catalog.Number`", "`Fixture.Catalog.Unsourced` names no source"]
-/
#guard_msgs in
#eval show IO (List String) from do
  return ((← Audit.catalogViolationsOf
    (← Lean.importModules #[{ module := `Fixture }] {}) `Fixture.Catalog).toArray.qsort
      (· < ·)).toList

/-- info: ["`Fixture.Catalog.Number` has no check `FixtureTest.Catalog.Number`"] -/
#guard_msgs in
#eval show IO (List String) from do
  Audit.uncheckedItemsOf
    (← Lean.importModules #[{ module := `Fixture.Catalog.Number }] {}) `Fixture.Catalog
