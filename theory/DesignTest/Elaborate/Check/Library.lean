module

meta import Design.Emit.Package
meta import Design.Elaborate.Check
meta import Design.Emit.Library
meta import Translator.Driver.Package
import Translation.Rules
-- The sample theory, whose module of coordinates the check of the exports reads.
import all Fixture.Coordinate
-- The boxes, which the palette names and a program brings into its environment, whole, as this
-- check runs the library in its own environment and the operation of every box reads its comment.
import all Catalog.Affine.Homothety
import all Catalog.Affine.LineMap
import all Catalog.Affine.Midpoint
import all Catalog.Affine.PointReflection
import all Catalog.Arithmetic.Abs
import all Catalog.Arithmetic.Add
import all Catalog.Arithmetic.Divide
import all Catalog.Arithmetic.Logarithm
import all Catalog.Arithmetic.Modulo
import all Catalog.Arithmetic.Multiply
import all Catalog.Arithmetic.Power
import all Catalog.Arithmetic.Root
import all Catalog.Arithmetic.Subtract
import all Catalog.Conditional.Cases
import all Catalog.Conditional.If
import all Catalog.Logic.And
import all Catalog.Logic.Difference
import all Catalog.Logic.Equivalent
import all Catalog.Logic.ExclusiveOr
import all Catalog.Logic.Implies
import all Catalog.Logic.Not
import all Catalog.Logic.Or
import all Catalog.Order.Compare
import all Catalog.Order.Maximum
import all Catalog.Order.Minimum
import all Catalog.Relation.EqualTo
import all Catalog.Relation.GreaterThan
import all Catalog.Relation.GreaterThanOrEqualTo
import all Catalog.Relation.LessThan
import all Catalog.Relation.LessThanOrEqualTo
import all Catalog.Relation.NotEqualTo

/-!
# Library

The module defines the checks of the program {lit}`elaborator` on a library, a diagram of values
whose every box a module of the library exports. Lean accepts the sample library {lit}`Length`,
and the program writes its diagnostics and a module of its source for every module that its boxes
name, each of which exports the value of every box of the module by the name and with the comment
of its export, a fraction as the fraction of Effect and the quotient of two boxes as the quotient of
Effect, and a test for every module whose values state properties, which checks the term of every
property. Lean accepts the libraries of {lit}`libraries/presentation` and of
{lit}`libraries/simulation`, which hold no box and name their packages, and the program writes every
other file of each package, that of Simulation with the subpath of its manifest, the development
dependency of its examples, and the paths that its examples import. Lean refuses a box that no
module exports, a wire between two modules, two boxes that export one name from one module, a
constant without a value, a primitive that is neither a constant nor an operation of the palette, a
property that the kernel of Lean computes to be false, a property that names a value that no box
exports, a property of no boolean, and a package that lacks a field that its files take or a module
that the boxes name, each with its kind, its box, and its message. The diagnostics of a library
give every declaration that a module of its theory exports, by the path of the module, with its
kind, its roles, and its counterpart in Effect, the names that Effect exports it by and its
signature on one line, as the module of coordinates of the sample theory shows.

## Implementation Notes

The check reads the libraries from their files, so that the libraries that the program writes the
packages of Presentation and of Simulation from and the libraries that the check reads are the
same.
-/

/--
info: Length.library.diagnostics.json, src/Length.ts, src/Length.test.ts
// Written by the elaborator from the design `Length`, so every change by hand is lost when the elaborator runs.
import { Function, Option, Rational } from 'effect';

/** The layout unit that WebKit and Chromium implement, the finest among the Baseline core browsers. Measured in rendered pixels. */
export const finestLayoutUnit = Rational.makeUnsafe(1n, 64n);

/** The layout unit that Gecko implements, the coarsest among the Baseline core browsers. Measured in CSS pixels. */
export const coarsestLayoutUnit = Rational.makeUnsafe(1n, 60n);

/**
 * The length of a CSS inch. Measured in CSS pixels.
 *
 * @see https://www.w3.org/TR/2024/WD-css-values-4-20240312/#absolute-lengths
 */
export const inch = Rational.fromBigInt(96n);

/**
 * The number of CSS points in a CSS inch.
 *
 * @see https://www.w3.org/TR/2024/WD-css-values-4-20240312/#absolute-lengths
 */
export const pointsPerInch = Rational.fromBigInt(72n);

/** The length of a CSS point, the inch shared by the points in it. Measured in CSS pixels. */
export const point = Option.getOrElse(Rational.divide(inch, pointsPerInch), Function.constant(Rational.fromBigInt(0n)));
// Written by the elaborator from the design `Length`, so every change by hand is lost when the elaborator runs.
import { describe, expect, it } from '@effect/vitest';
import { Rational } from 'effect';

import { coarsestLayoutUnit, finestLayoutUnit, point } from '#src/Length';

describe('finestLayoutUnit', () => {
it('is 1/64 rendered pixels', () => {
expect(Rational.equals(finestLayoutUnit, Rational.makeUnsafe(1n, 64n))).toBe(true);
});
});
describe('coarsestLayoutUnit', () => {
it('is at least the finest layout unit', () => {
expect(Rational.isLessThanOrEqualTo(finestLayoutUnit, coarsestLayoutUnit)).toBe(true);
});
});
describe('point', () => {
it('is positive', () => {
expect(Rational.isLessThan(Rational.fromBigInt(0n), point)).toBe(true);
});
it('is 4/3 CSS pixels', () => {
expect(Rational.equals(point, Rational.makeUnsafe(4n, 3n))).toBe(true);
});
});
-/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  let files ← Design.Elaborate.libraryFilesOf none "Length" (include_str "../Length.library.json")
  IO.println (", ".intercalate (files.map (·.1)))
  if let some (_, length) := files.find? (·.1 == "src/Length.ts") then IO.print length
  if let some (_, test) := files.find? (·.1 == "src/Length.test.ts") then IO.print test

/--
info: Presentation.library.diagnostics.json, package.json, jsr.json, src/Entrypoint.ts, provenance.test.ts, vite.config.ts, package.test.ts, tsconfig.json, tsconfig.app.json, tsconfig.node.json, tsconfig.test.json, README.md, LICENSE, CHANGELOG.md
-/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  let files ← Design.Elaborate.libraryFilesOf none "Presentation"
    (include_str "../../../../libraries/presentation/Presentation.library.json")
  IO.println (", ".intercalate (files.map (·.1)))

/--
info: Library.library.diagnostics.json, src/Module.ts, package.json, src/Entrypoint.ts, provenance.test.ts, vite.config.ts, package.test.ts, tsconfig.json, tsconfig.app.json, tsconfig.node.json, tsconfig.test.json, README.md, LICENSE, CHANGELOG.md
// Written by the elaborator from the design `Library`, so every change by hand is lost when the elaborator runs.
export {};
// Written by the elaborator from the design `Library`, so every change by hand is lost when the elaborator runs.
export * as Hand from '#src/Hand';
export * as Module from '#src/Module';
-/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  -- A library as the editor starts it, every field of publishing a placeholder, with a module that
  -- exports nothing yet, which the elaborator writes empty, and one that a person writes, which it
  -- leaves unwritten.
  let files ← Design.Elaborate.libraryFilesOf none "Library" "{\"boxes\":[],\"wires\":[],\
    \"package\":{\"name\":\"library\",\"kind\":\"library\",\"version\":\"0.0.0\",\
    \"description\":\"\",\"license\":\"UNLICENSED\",\"author\":\"\",\"repository\":\"\",\
    \"directory\":\"\",\"readme\":\"# library\\n\",\"licenseText\":\"\",\"changelog\":\"\",\
    \"modules\":[{\"path\":\"Hand\"},{\"path\":\"Module\",\"declarations\":[]}]}}"
  IO.println (", ".intercalate (files.map (·.1)))
  ["src/Module.ts", "src/Entrypoint.ts"].forM fun path ↦ do
    if let some (_, text) := files.find? (·.1 == path) then IO.print text

/-- info: some true -/
#guard_msgs in
#eval show Lean.MetaM (Option Bool) from do
  -- A library that states no declaration takes the same files from a compiled theory as from the
  -- elaboration.
  let text := "{\"boxes\":[],\"wires\":[],\
    \"package\":{\"name\":\"library\",\"kind\":\"library\",\"version\":\"0.0.0\",\
    \"description\":\"\",\"license\":\"UNLICENSED\",\"author\":\"\",\"repository\":\"\",\
    \"directory\":\"\",\"readme\":\"# library\\n\",\"licenseText\":\"\",\"changelog\":\"\",\
    \"modules\":[{\"path\":\"Module\",\"declarations\":[]}]}}"
  let elaborated ← Design.Elaborate.libraryFilesOf none "Library" text
  let noTheory : Translator.Driver.Compiled :=
    { declarations := [], modules := [], names := [], functorClass := none }
  return (Design.linkedLibraryOf noTheory "Library" text).toOption.map fun files ↦
    files.package == elaborated && files.package.length > 1 && files.sources.isEmpty

/--
info: Simulation.library.diagnostics.json, package.json, jsr.json, src/Entrypoint.ts, provenance.test.ts, vite.config.ts, package.test.ts, tsconfig.json, tsconfig.app.json, tsconfig.node.json, tsconfig.test.json, README.md, LICENSE, CHANGELOG.md
    "./package.json": "./package.json"
    "@effect/platform-node": "4.2.1",
  resolve: { tsconfigPaths: true },
    "paths": {
-/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  let files ← Design.Elaborate.libraryFilesOf none "Simulation"
    (include_str "../../../../libraries/simulation/Simulation.library.json")
  IO.println (", ".intercalate (files.map (·.1)))
  -- The lines that the choices of the design add to the files of the package.
  let chosen := ["\"@effect/platform-node\"", "\"./package.json\": ", "\"paths\"", "tsconfigPaths"]
  files.forM fun (path, text) ↦ do
    if ["package.json", "tsconfig.test.json", "vite.config.ts"].contains path then
      (text.splitOn "\n").forM fun line ↦ do
        if chosen.any fun word ↦ (line.splitOn word).length > 1 then IO.println line

/--
info: quiet-harbor: true
@falkara/simulation: true
My Simulation: false
@falkara/: false
_hidden: false
a/b/c: false
The package `My Simulation` publishes no library by its name, which npm takes for no package: lowercase letters, digits, `-`, `.`, `_`, and `~`, under a scope `@scope/` where it has one.
The package `quiet-harbor` goes to `npm` in the target `webassembly`, which no program writes yet.
-/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  -- A design names its package in any words, and a library is published by a name of npm alone.
  ["quiet-harbor", "@falkara/simulation", "My Simulation", "@falkara/", "_hidden", "a/b/c"].forM
    fun name ↦ IO.println s!"{name}: {Design.Package.isName name}"
  [ "{\"name\": \"My Simulation\", \"kind\": \"library\"}",
    "{\"name\": \"quiet-harbor\", \"kind\": \"library\", \"modules\": [{\"path\": \"Length\"}], \
      \"destinations\": [{\"_tag\": \"Registry\", \"registry\": \"npm\", \
        \"target\": \"webassembly\", \"position\": {\"x\": 0, \"y\": 0}}]}"].forM fun text ↦ do
    let package ← IO.ofExcept (Design.packageOf (← IO.ofExcept (Lean.Json.parse text)))
    match Design.Package.Published.of package with
    | .ok _ => IO.println "published"
    | .error reason => IO.println reason

/--
info: npm: package.json, src/Entrypoint.ts; private: false; imports JSR: false; tests JSR: false
files: package.json, src/Entrypoint.ts; private: true; imports JSR: false; tests JSR: false
none: package.json, src/Entrypoint.ts; private: true; imports JSR: false; tests JSR: false
-/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  let design ← IO.ofExcept (Lean.Json.parse
    (include_str "../../../../libraries/presentation/Presentation.library.json"))
  let package ← IO.ofExcept (design.getObjVal? "package")
  -- The library published to npm alone, written to files alone, and sent to no destination.
  [ ("npm", "[{\"_tag\": \"Registry\", \"registry\": \"npm\", \"target\": \"typescript\", \
      \"position\": {\"x\": 0, \"y\": 0}}]"),
    ("files", "[{\"_tag\": \"Files\", \"target\": \"typescript\", \
      \"position\": {\"x\": 0, \"y\": 0}}]"),
    ("none", "[]")].forM
    fun (label, destinations) ↦ do
      let destinations ← IO.ofExcept (Lean.Json.parse destinations)
      let files ← Design.Elaborate.libraryFilesOf none "Presentation"
        (design.setObjVal! "package" (package.setObjVal! "destinations" destinations)).compress
      let textOf := fun (path : String) ↦ ((files.find? (·.1 == path)).map (·.2)).getD ""
      let shown := files.map (·.1) |>.filter fun path ↦
        path == "jsr.json" || path == "package.json" || path == "src/Entrypoint.ts"
      IO.println s!"{label}: {", ".intercalate shown}; \
        private: {(textOf "package.json").contains "\"private\": true"}; \
        imports JSR: {decide (((textOf "package.json").splitOn "#jsr.json").length > 1)}; \
        tests JSR: {decide (((textOf "package.test.ts").splitOn "jsrJson").length > 1)}"

/--
info: 1 files
untranslatable `half`: The term of `half` has no program: No module of the library exports the value of `half`.
1 files
untranslatable `sum`: The term of `sum` has no program: The wire into the port `first` of `sum` leaves a box of another module.
1 files
untranslatable `other`: The term of `other` has no program: Another box exports `half` from `Length`.
1 files
missingParameter `empty`: The parameter `value` of `empty` has no text.
1 files
unknownPrimitive `machine`: The primitive `MealyMachine.make` of `machine` is no primitive of the theory.
1 files
falseProperty `half`: The kernel of Lean computes the property of `half` that it is more than 1 to be false.
untranslatable `half`: The term of `half` has no program: A property of `half` names `whole` of `Length`, which no checked box exports.
untranslatable `half`: The term of `half` has no program: The property of `half` that it is a rational number holds of no boolean.
1 files
untranslatable `Refused`: The term of `Refused` has no program: The package `@falkara/refused` publishes no library without its `version`.
1 files
untranslatable `Refused`: The term of `Refused` has no program: The package `@falkara/refused` exports no module `Length` that the boxes name.
-/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  let boxOf := fun (id primitive : String) (exported : Option (String × String)) ↦
    s!"\{\"id\": \"{id}\", \"primitive\": \"{primitive}\", \"position\": \{\"x\": 0, \"y\": 0}, \
      \"parameters\": \{}, \"values\": \{\"value\": \{\"numerator\": \"1\", \
      \"denominator\": \"2\"}}" ++
      (match exported with
        | some (module, name) => s!", \"export\": \{\"module\": \"{module}\", \
            \"name\": \"{name}\", \"documentation\": \"A value.\"}"
        | none => "") ++ "}"
  let libraryOf := fun (boxes : List String) (wires : List (String × String × String)) ↦
    s!"\{\"boxes\": [{", ".intercalate boxes}], \"wires\": [{", ".intercalate (wires.map
      fun (source, target, port) ↦ s!"\{\"from\": \{\"box\": \"{source}\", \"port\": \"output\"}, \
        \"to\": \{\"box\": \"{target}\", \"port\": \"{port}\"}}")}]}"
  let libraries := [
    libraryOf [boxOf "half" "Wiring.constant" none] [],
    libraryOf [boxOf "half" "Wiring.constant" (some ("Length", "half")),
      boxOf "sum" "Operation.add" (some ("Viewport", "sum"))]
      [("half", "sum", "first"), ("half", "sum", "second")],
    libraryOf [boxOf "half" "Wiring.constant" (some ("Length", "half")),
      boxOf "other" "Wiring.constant" (some ("Length", "half"))] [],
    libraryOf ["{\"id\": \"empty\", \"primitive\": \"Wiring.constant\", \"position\": \
      {\"x\": 0, \"y\": 0}, \"parameters\": {}, \"export\": {\"module\": \"Length\", \
      \"name\": \"empty\", \"documentation\": \"A value.\"}}"] [],
    libraryOf [boxOf "machine" "MealyMachine.make" (some ("Length", "machine"))] [],
    libraryOf ["{\"id\": \"half\", \"primitive\": \"Wiring.constant\", \"position\": \
      {\"x\": 0, \"y\": 0}, \"parameters\": {}, \"values\": {\"value\": {\"numerator\": \"1\", \
      \"denominator\": \"2\"}}, \"export\": {\"module\": \"Length\", \"name\": \"half\", \
      \"documentation\": \"A value.\", \"properties\": [{\"statement\": \"is more than 1\", \
      \"holds\": {\"_tag\": \"Operation\", \"operation\": \"Operation.lessThan\", \
      \"arguments\": [{\"_tag\": \"Value\", \"value\": {\"numerator\": \"1\", \
      \"denominator\": \"1\"}}, {\"_tag\": \"Export\", \"module\": \"Length\", \
      \"name\": \"half\"}]}}, {\"statement\": \"is less than a whole\", \"holds\": \
      {\"_tag\": \"Operation\", \"operation\": \"Operation.lessThan\", \"arguments\": \
      [{\"_tag\": \"Export\", \"module\": \"Length\", \"name\": \"half\"}, {\"_tag\": \
      \"Export\", \"module\": \"Length\", \"name\": \"whole\"}]}}, {\"statement\": \"is a \
      rational number\", \"holds\": {\"_tag\": \"Export\", \"module\": \"Length\", \
      \"name\": \"half\"}}]}}"] [],
    s!"\{\"boxes\": [{boxOf "half" "Wiring.constant" (some ("Length", "half"))}], \
      \"wires\": [], \"package\": \{\"name\": \"@falkara/refused\", \"kind\": \"library\", \
        \"modules\": [\{\"path\": \"Length\"}]}}",
    s!"\{\"boxes\": [{boxOf "half" "Wiring.constant" (some ("Length", "half"))}], \
      \"wires\": [], \"package\": \{\"name\": \"@falkara/refused\", \"kind\": \"library\", \
        \"version\": \"0.0.0\", \"description\": \"A package.\", \"license\": \"MIT\", \
        \"author\": \"A person\", \"repository\": \"falkara/workspace\", \
        \"directory\": \"libraries/refused\", \"modules\": [\{\"path\": \"Viewport\"}], \
        \"readme\": \"\", \"licenseText\": \"\", \"changelog\": \"\"}}"]
  for library in libraries do
    let files ← Design.Elaborate.libraryFilesOf none "Refused" library
    -- The diagnostics alone, and every refusal by its kind, its box, and its message.
    let refusals := (files.head?.map (·.2)).bind fun text ↦
      (Lean.Json.parse text >>= (·.getObjVal? "refusals") >>= Lean.Json.getArr?).toOption
    IO.println s!"{files.length} files"
    for refusal in (refusals.getD #[]).toList do
      let field := fun (name : String) ↦ (refusal.getObjValAs? String name).toOption.getD ""
      IO.println s!"{field "kind"} `{field "box"}`: {field "message"}"

/--
info: {
  "design": "Geometry",
  "accepted": true,
  "refusals": [],
  "types": {},
  "terms": {},
  "modules": {
    "Fixture/Coordinate": [
      {
        "declaration": "Geometry.Coordinate",
        "kind": "dataStructure",
        "roles": [
          "schema",
          "constructor"
        ],
        "counterparts": [
          {
            "target": "effect",
            "names": [
              "Coordinate",
              "make",
              "makeUnsafe",
              "isCoordinate"
            ],
            "signature": "export const Coordinate = Schema.Struct({ value: Schema.Rational, }).pipe(Schema.brand('Coordinate'));"
          }
        ]
      },
      {
        "declaration": "Geometry.unit",
        "kind": "value",
        "roles": [],
        "counterparts": [
          {
            "target": "effect",
            "names": [
              "unit"
            ],
            "signature": "export const unit: Coordinate = makeUnsafe({ value: Rational.fromBigInt(1n) });"
          }
        ]
      },
      {
        "declaration": "Geometry.Coordinate.shift",
        "kind": "function",
        "roles": [],
        "counterparts": [
          {
            "target": "effect",
            "names": [
              "shift"
            ],
            "signature": "shift: { (coordinate: Coordinate, offset: Rational.Rational): Coordinate; (offset: Rational.Rational): (coordinate: Coordinate) => Coordinate }"
          }
        ]
      }
    ]
  }
}
-/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  let linking ← Translator.Driver.linkingOf `Geometry `Geometry [`Fixture.Coordinate]
  let modules ← Translator.Driver.linkedOrFail
    (Design.libraryExportsOf linking [`Fixture.Coordinate])
  let diagnostics : Design.Diagnostics :=
    { design := "Geometry", refusals := [], types := [], terms := [], modules := some modules }
  IO.print diagnostics.render
