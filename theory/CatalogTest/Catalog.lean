module

import Catalog

meta import Audit.Catalog
meta import Lean.CoreM

/-!
# Catalog

The module defines the check of the rules of the catalog: every module of {module}`Catalog` holds
one definition, under the name of the module, with its source, and imports no other item, and has a
check at its own path in this library, as {lit}`Audit/Catalog` gives the violations.

The check of an item states what the catalog decides and nothing that its source proves: the
declaration that the item forwards, or one value of an item that has a definition of its own.

## Implementation Notes

The check imports the catalog whole into an environment of its own, as the environment of this
module holds no documentation of the items. The plain import of the catalog builds it first.
-/

/-- info: [] -/
#guard_msgs in
#eval show IO (List String) from do
  let environment ← Lean.importModules #[{ module := `Catalog }] {}
  return (← Audit.catalogViolationsOf environment) ++ (← Audit.uncheckedItemsOf environment)
