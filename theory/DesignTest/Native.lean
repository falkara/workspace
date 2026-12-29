module

import Fixture.Transfer

public meta import Design.Native
public meta import Translator.Driver.Translate
public meta import Translator.Source.Lean.Source

/-!
# Native

The module defines the checks of the packages that the compiler of Lean compiles: the files of the
sample library {lit}`Fixture.Transfer` in C and in WebAssembly, whose functions take and give a
value of every kind that crosses, and the reasons that a function that does not cross is refused by.

## Implementation Notes

The checks read the sample library from an environment of its own, as the program
{lit}`elaborator` does, since the code of the functions that the library reaches is private to
their modules.

The checks compare their values with the expected ones by {lit}`#guard_msgs` on {lit}`#eval`, as
{lit}`#guard` emits no message on success, which the linter {option}`linter.hashCommand` of Mathlib
refuses. They run no function of a package, as the build of the theory takes no compiler of C.
-/

public section

/-- The package of the sample library, which goes to npm in WebAssembly and to files in C. -/
private meta def package : Design.Package where
  name := "transfer"
  kind := "library"
  version := some "0.0.0"
  description := some ""
  license := some "UNLICENSED"
  author := some ""
  repository := some ""
  directory := some ""
  readme := some "# transfer\n"
  licenseText := some ""
  changelog := some ""
  modules := [{ path := "Accounts" }, { path := "Rules" }]
  destinations := [.registry "npm" "webassembly", .files "c"]

/-- Gives the files of a package of the sample library in a target, given its exports, each by the
path of its module and its name in the sample library. -/
meta def transferFilesOf (target : String) (package : Design.Package)
    (exports : List (String × Lean.Name)) : IO Design.Native.Files := do
  let environment ← Lean.importModules #[{ module := `Fixture.Transfer }] {}
  Translator.Driver.runIn environment do
    let exports ← exports.mapM fun (path, name) ↦ do
      let declaration := `Fixture.Transfer ++ name
      let comment :=
        (← Translator.Source.Lean.Source.textWithoutSourcesOf? declaration).getD ""
      return ({ declaration, comment, clauses := [], derived := [] }, path)
    Design.Native.filesOfPackage target "Transfer" package exports

/-- The declarations of the sample library that cross, and a theorem, which leaves nothing to
run. -/
private meta def crossing : List (String × Lean.Name) :=
  [("Accounts", `Currency), ("Accounts", `Account), ("Accounts", `Limit), ("Rules", `Refusal),
    ("Rules", `Decision), ("Rules", `decide), ("Accounts", `find), ("Accounts", `split),
    ("Accounts", `double), ("Accounts", `exchange), ("Rules", `difference), ("Rules", `share),
    ("Rules", `defaultLimit), ("Rules", `total_eq_of_accepted)]

/--
info: Transfer.c, Transfer.h, Makefile, lean-toolchain; licenses of []
starts a module: false
/** A currency. */
typedef uint8_t Transfer_Currency;
/** A limit, which holds a single field, so Lean stores it as that field. */
typedef lean_object* Transfer_Limit;
Transfer_Refusal Transfer_Refusal_closed(Transfer_String id);
Transfer_String Transfer_Refusal_closed_id(Transfer_Refusal value);
Transfer_Decision Transfer_Rules_decide(Transfer_Account source, Transfer_Account target, Transfer_Natural amount);
Transfer_Option_Account Transfer_Accounts_find(Transfer_List_Account accounts, Transfer_String id);
Transfer_Prod_List_Account_Natural Transfer_Accounts_split(Transfer_List_Account accounts, Transfer_Limit limit);
/** The limit of one transfer where nobody states another. The function takes `lean_box(0)`. */
Transfer_Limit Transfer_Rules_defaultLimit(lean_object* unit);
-/
#guard_msgs in
#eval show IO Unit from do
  let written ← transferFilesOf "c" package crossing
  IO.println s!"{", ".intercalate (written.files.map (·.1))}; licenses of {written.packages}"
  let textOf := fun (path : String) ↦ ((written.files.lookup path).getD "")
  -- The file starts the runtime of Lean alone, and no module of the theory or of Mathlib.
  IO.println s!"starts a module: {
    decide (((textOf "Transfer.c").splitOn "= initialize_").length > 1)}"
  let shown := ["A currency. ", "Transfer_Currency;", "single field", "Transfer_Limit;",
    "Transfer_Refusal_closed", "Rules_decide(", "Accounts_find(", "Accounts_split(",
    "nobody states", "defaultLimit("]
  for line in (textOf "Transfer.h").splitOn "\n" do
    if shown.any fun word ↦ (line.splitOn word).length > 1 then IO.println line

/--
info: package.json, src/Accounts.ts, src/Rules.ts, src/Entrypoint.ts, src/Layouts.ts, src/Transfer.ts, src/Runtime.ts, src/Values.ts, src/Engine.d.mts, src/Engine.d.wasm.ts, package.test.ts, vite.config.ts, tsconfig.json, tsconfig.app.json, tsconfig.node.json, tsconfig.test.json, native/Transfer.c, native/values.c, native/exports.json, Makefile, .gitignore, README.md, LICENSE, CHANGELOG.md
import * as Accounts from '#src/Accounts';
import * as Runtime from '#src/Runtime';
export const Refusal = Schema.TaggedUnion({
export type Refusal = typeof Refusal.Type;
export const Decision = Schema.TaggedUnion({
export type Decision = typeof Decision.Type;
export const decide = (source: Accounts.Account, target: Accounts.Account, amount: bigint): Effect.Effect<Decision, Schema.SchemaError, Runtime.Engine> => callDecide([source, target, amount]);
export const difference = (before: bigint, after: bigint): Effect.Effect<bigint, Schema.SchemaError, Runtime.Engine> => callDifference([before, after]);
export const share = (amount: bigint, balance: bigint): Effect.Effect<Rational.Rational, Schema.SchemaError, Runtime.Engine> => callShare([amount, balance]);
export const defaultLimit: Effect.Effect<Accounts.Limit, Schema.SchemaError, Runtime.Engine> = callDefaultLimit([]);
-/
#guard_msgs in
#eval show IO Unit from do
  let written ← transferFilesOf "webassembly" package crossing
  IO.println (", ".intercalate (written.files.map (·.1)))
  for line in ((written.files.lookup "src/Rules.ts").getD "").splitOn "\n" do
    if line.startsWith "export " || line.startsWith "import * " then IO.println line

/--
error: Lean compiles no library `Transfer` for C.
`Fixture.Transfer.Positive`: The type `Fixture.Transfer.Positive` holds the proof `positive`, which no value from beside Lean gives.
`Fixture.Transfer.apply`: A function does not cross into C.
`Fixture.Transfer.amountOf`: The type `Fixture.Transfer.Positive` holds the proof `positive`, which no value from beside Lean gives.
`Fixture.Transfer.same`: A type does not cross into C.
`Fixture.Transfer.exchange`: No module of the library exports the type `Fixture.Transfer.Currency`.
-/
#guard_msgs in
#eval show IO Unit from do
  discard <| transferFilesOf "c" package
    (["Positive", "apply", "amountOf", "same", "exchange"].map (("Accounts", .mkSimple ·)))

/--
error: The module `Transfer` of the library takes the path of a module that every package of WebAssembly holds.
-/
#guard_msgs in
#eval show IO Unit from do
  discard <| transferFilesOf "webassembly" { package with modules := [{ path := "Transfer" }] }
    [("Transfer", `difference)]

/-- info: The package `transfer` goes to no destination in the target `c`. -/
#guard_msgs in
#eval show IO Unit from do
  match Design.Native.packageIn "c" "Transfer" "{\"boxes\": [], \"wires\": [], \"package\": \
      {\"name\": \"transfer\", \"kind\": \"library\"}}" with
  | .ok _ => IO.println "written"
  | .error reason => IO.println reason
