// Written by the elaborator from `Design.Format.Schema.design`, so every change by hand is lost when the elaborator runs.
import { Schema } from 'effect';

import * as Value from '#src/Value';

/** A place on the canvas, from its origin, which has no edge, so that a place left of or above the origin is negative, measured in CSS pixels. Lean takes a position of every box and keeps none. */
export const Position = Schema.Struct({
  /** The distance right of the origin, negative to its left. */
  x: Schema.Finite,
  /** The distance below the origin, negative above it. */
  y: Schema.Finite,
});

/** A place on the canvas, from its origin, which has no edge, so that a place left of or above the origin is negative, measured in CSS pixels. Lean takes a position of every box and keeps none. */
export type Position = typeof Position.Type;

/** A size on the canvas, measured in CSS pixels. Lean takes the size of every group of a module and keeps none. */
export const Size = Schema.Struct({
  /** The width, from the left edge. */
  width: Schema.Finite,
  /** The height, from the top edge. */
  height: Schema.Finite,
});

/** A size on the canvas, measured in CSS pixels. Lean takes the size of every group of a module and keeps none. */
export type Size = typeof Size.Type;

/** A port of a box: the box by its id, and the port by the name that the primitive of the box gives it. */
export const Port = Schema.Struct({
  /** The id of the box that the port is on. */
  box: Schema.String,
  /** The name of the port among the inputs or the outputs of the primitive of the box. */
  port: Schema.String,
});

/** A port of a box: the box by its id, and the port by the name that the primitive of the box gives it. */
export type Port = typeof Port.Type;

/** An operand of a property of a library: a value, the value that a module of the library exports, or an operation of the palette applied to operands. */
export type Operand =
  | {
      readonly _tag: 'Value';
      /** The value, a rational number, an integer, a boolean or an ordering. */
      readonly value: Value.Value;
    }
  | {
      readonly _tag: 'Export';
      /** The path of the module that exports the value. */
      readonly module: string;
      /** The name that the module exports the value by. */
      readonly name: string;
    }
  | {
      readonly _tag: 'Operation';
      /** The primitive of the operation, such as `Operation.divide`. */
      readonly operation: string;
      /** The operand at every port of the operation, in the order of its ports. */
      readonly arguments: ReadonlyArray<Operand>;
    };

/** The JSON of a value of `Operand`, which its schema decodes. */
export type OperandEncoded =
  | {
      readonly _tag: 'Value';
      /** The value, a rational number, an integer, a boolean or an ordering. */
      readonly value: Value.ValueEncoded;
    }
  | {
      readonly _tag: 'Export';
      /** The path of the module that exports the value. */
      readonly module: string;
      /** The name that the module exports the value by. */
      readonly name: string;
    }
  | {
      readonly _tag: 'Operation';
      /** The primitive of the operation, such as `Operation.divide`. */
      readonly operation: string;
      /** The operand at every port of the operation, in the order of its ports. */
      readonly arguments: ReadonlyArray<OperandEncoded>;
    };

/** An operand of a property of a library: a value, the value that a module of the library exports, or an operation of the palette applied to operands. */
export const Operand: Schema.Codec<Operand, OperandEncoded> = Schema.Union([
  Schema.TaggedStruct('Value', { value: Value.Value }),
  Schema.TaggedStruct('Export', { module: Schema.String, name: Schema.String }),
  Schema.TaggedStruct('Operation', {
    operation: Schema.String,
    arguments: Schema.Array(Schema.suspend((): Schema.Codec<Operand, OperandEncoded> => Operand)),
  }),
]);

/** A property of the value of a box of a library: a statement, and the boolean operand that the statement holds of, which the kernel of Lean computes to be true and a test of the library checks. */
export const Property = Schema.Struct({
  /** What the property states of the value, a sentence after the name of the value, such as `is positive`. */
  statement: Schema.String,
  /** The operand that the property holds of, which is true. */
  holds: Operand,
});

/** A property of the value of a box of a library: a statement, and the boolean operand that the statement holds of, which the kernel of Lean computes to be true and a test of the library checks. */
export type Property = typeof Property.Type;

/** The export of the value of a box from a module of a library, which a box of a library may name. */
export const Export = Schema.Struct({
  /** The path of the module that exports the value, from the source of the library without its extension, such as `Length`. */
  module: Schema.String,
  /** The name that the module exports the value by. */
  name: Schema.String,
  /** The comment of the export, a paragraph of what the value is. */
  documentation: Schema.String,
  /** The addresses that the comment cites, in order, none while it cites none. */
  see: Schema.optionalKey(Schema.Array(Schema.String)),
  /** The properties of the value, in order, none while it states none. */
  properties: Schema.optionalKey(Schema.Array(Property)),
});

/** The export of the value of a box from a module of a library, which a box of a library may name. */
export type Export = typeof Export.Type;

/** A box: a primitive of the theory placed in a design. */
export const Box = Schema.Struct({
  /** The name that the box goes by in the design, which no other box of the design shares. */
  id: Schema.String,
  /** The name of the primitive that the box is, as the palette lists it. */
  primitive: Schema.String,
  /** The name that the person gave the box, which the canvas and the inspector show in place of the title of its primitive and its number, none while the person gave it none. Lean reads no name, as it names a box by its id. */
  name: Schema.optionalKey(Schema.String),
  /** Where the top left corner of the box lies on the canvas. */
  position: Position,
  /** The text of every parameter of the box as it is written in Lean, by the name of the parameter. A text that is not blank is what Lean elaborates in place of the value of the parameter, which only the program `elaborator` does. */
  parameters: Schema.Record(Schema.String, Schema.String),
  /** The value of every parameter of the box that takes one in place of a text, written in the fields of its type rather than in Lean, by the name of the parameter, none while no parameter of the box was given a value. */
  values: Schema.optionalKey(Schema.Record(Schema.String, Value.Value)),
  /** The export of the value of the box from a module of a library, none for a box that no module exports. */
  export: Schema.optionalKey(Export),
});

/** A box: a primitive of the theory placed in a design. */
export type Box = typeof Box.Type;

/** A wire, from an output port of a box to an input port of another. */
export const Wire = Schema.Struct({
  /** The output port that the wire leaves. */
  from: Port,
  /** The input port that the wire enters. */
  to: Port,
});

/** A wire, from an output port of a box to an input port of another. */
export type Wire = typeof Wire.Type;

/** The ways that the package of a design ships: as a library that other packages import, or as an application that npm installs as a command. A package that no registry takes is never published. */
export const packageKinds = ['library', 'application'] as const;

/** The registries that the package of a design is published to: npm and JSR. */
export const registryKinds = ['npm', 'jsr'] as const;

/** The targets of a package that a registry takes, each a package that a program in JavaScript imports: TypeScript, which the translator writes by the target Effect, and WebAssembly, which Emscripten builds from the C that the compiler of Lean writes. */
export const registryTargets = ['typescript', 'webassembly'] as const;

/** The targets that the package of a design is written in, all of which files take: those that a registry takes, and C, which the compiler of Lean writes and no program in JavaScript imports. */
export const packageTargets = ['typescript', 'webassembly', 'c'] as const;

/** A destination of the package of a design, a node on the canvas wired from the package: where the package goes, a registry that it is published to or files that nothing publishes, and the target that it is written in there. Lean takes its position and keeps none. */
export type Destination =
  | {
      readonly _tag: 'Registry';
      /** The registry that the package is published to. */
      readonly registry: (typeof registryKinds)[number];
      /** The target that the package is written in there. */
      readonly target: (typeof registryTargets)[number];
      /** Where the top left corner of the node of the registry lies on the canvas. */
      readonly position: Position;
    }
  | {
      readonly _tag: 'Files';
      /** The target that the files are written in. */
      readonly target: (typeof packageTargets)[number];
      /** Where the top left corner of the node of the files lies on the canvas. */
      readonly position: Position;
    };

/** A destination of the package of a design, a node on the canvas wired from the package: where the package goes, a registry that it is published to or files that nothing publishes, and the target that it is written in there. Lean takes its position and keeps none. */
export const Destination: Schema.Codec<Destination> = Schema.Union([
  Schema.TaggedStruct('Registry', {
    registry: Schema.Literals(registryKinds),
    target: Schema.Literals(registryTargets),
    position: Position,
  }),
  Schema.TaggedStruct('Files', { target: Schema.Literals(packageTargets), position: Position }),
]);

/** The words of every target that the translator writes a package in. */
export const targets = ['effect'] as const;

/** The words of every role of a function that the translator derives from a declaration, such as its constructor. */
export const roles = [
  'schema',
  'constructor',
  'primitiveConstructor',
  'guard',
  'effectConstructor',
  'axioms',
  'instance',
  'effect',
] as const;

/** A clause of a binder or a field of an exported declaration: the name that it takes in the package of every target and its documentation comment there, as the command `export_api` states them. */
export const Clause = Schema.Struct({
  /** The binder or the field as the theory names it, such as `V`. */
  binder: Schema.String,
  /** The name that the binder or the field takes in the package, such as `State`, none where it keeps the name that the theory gives it. */
  name: Schema.optionalKey(Schema.String),
  /** The documentation comment of the field in the package, none where the field takes none. */
  documentation: Schema.optionalKey(Schema.String),
});

/** A clause of a binder or a field of an exported declaration: the name that it takes in the package of every target and its documentation comment there, as the command `export_api` states them. */
export type Clause = typeof Clause.Type;

/** A function that the translator derives from an exported declaration, by its role, with its documentation comment in the package. */
export const DerivedFunction = Schema.Struct({
  /** The role of the function. */
  role: Schema.Literals(roles),
  /** The documentation comment of the function in the package. */
  documentation: Schema.String,
});

/** A function that the translator derives from an exported declaration, by its role, with its documentation comment in the package. */
export type DerivedFunction = typeof DerivedFunction.Type;

/** A clause of an exported declaration that holds for one target alone. */
export const TargetClause = Schema.Struct({
  /** The target that the clause holds for. */
  target: Schema.Literals(targets),
  /** The name that the declaration takes in the package of the target in place of the name that it takes in every other, none where the clause gives none. */
  name: Schema.optionalKey(Schema.String),
  /** The roles of the functions that the target leaves out, none where it leaves out none. */
  omitted: Schema.optionalKey(Schema.Array(Schema.Literals(roles))),
});

/** A clause of an exported declaration that holds for one target alone. */
export type TargetClause = typeof TargetClause.Type;

/** A declaration of the theory that a module of a library exports, placed in the module as a box, which the translator writes in every target, as the command `export_api` states it. Lean takes its position and keeps none. */
export const Declaration = Schema.Struct({
  /** The name of the declaration in Lean, such as `CategoryTheory.Endofunctor.Coalgebra`. */
  declaration: Schema.String,
  /** Where the top left corner of the box lies in the group of its module in the frame of the package, from the top left corner of the group, none while the person has not placed it, which the editor lays it out in the lines of the group then. */
  position: Schema.optionalKey(Position),
  /** The name that the declaration takes in the package in place of its own, none where it keeps its own. */
  name: Schema.optionalKey(Schema.String),
  /** The documentation comment that the declaration takes in the package, none while the person has written none. */
  documentation: Schema.optionalKey(Schema.String),
  /** The clauses of the binders and the fields of the declaration, in order, none while it states none. */
  clauses: Schema.optionalKey(Schema.Array(Clause)),
  /** The functions that the translator derives from the declaration, in the order of their roles, none while it documents none. */
  derived: Schema.optionalKey(Schema.Array(DerivedFunction)),
  /** The clauses of the declaration that hold for one target alone, one for a target at most, none while it states none. */
  targets: Schema.optionalKey(Schema.Array(TargetClause)),
});

/** A declaration of the theory that a module of a library exports, placed in the module as a box, which the translator writes in every target, as the command `export_api` states it. Lean takes its position and keeps none. */
export type Declaration = typeof Declaration.Type;

/** A module of the package of a library: its path from the source of the library, the module that declares what the translator writes it from, where it writes it, and the declarations of the theory that it exports, each a box. */
export const Module = Schema.Struct({
  /** The path of the module from the source of the library without its extension, such as `Colorimetry/Chromaticity`. */
  path: Schema.String,
  /** The module that declares what the translator writes the module from: a module of the theory, of Mathlib for a declaration that the library publishes as Mathlib states it, such as `Mathlib.CategoryTheory.Endofunctor.Algebra`, none for a module that the boxes of the library or a person write. */
  theory: Schema.optionalKey(Schema.String),
  /** The declarations of the theory that the module exports, each a box, in order, none for a module that the boxes of the library or a person write, and empty for one that exports nothing yet, which the elaborator writes as an empty module. */
  declarations: Schema.optionalKey(Schema.Array(Declaration)),
  /** Where the top left corner of the group of the module lies in the frame of the package, from the top left corner of the frame, none while the person has not placed it, which the editor lays it out in the lines of the frame then. Lean takes it and keeps none. */
  position: Schema.optionalKey(Position),
  /** How large the person made the group of the module, which the group is at least as large as its boxes need beside, none while the person has not sized it. Lean takes it and keeps none. */
  size: Schema.optionalKey(Size),
});

/** A module of the package of a library: its path from the source of the library, the module that declares what the translator writes it from, where it writes it, and the declarations of the theory that it exports, each a box. */
export type Module = typeof Module.Type;

/** The package of npm that the program of a design ships as, with what a library publishes beside its modules, which the program `elaborator` writes the files of the package from. */
export const Package = Schema.Struct({
  /** The name of the package on npm, with its scope where it has one. */
  name: Schema.String,
  /** How the package ships. */
  kind: Schema.Literals(packageKinds),
  /** The version of the package, which Changesets moves. */
  version: Schema.optionalKey(Schema.String),
  /** What the package is, in a sentence. */
  description: Schema.optionalKey(Schema.String),
  /** The words that npm finds the package by. */
  keywords: Schema.optionalKey(Schema.Array(Schema.String)),
  /** The license of the package, as an identifier of SPDX. */
  license: Schema.optionalKey(Schema.String),
  /** The author of the package. */
  author: Schema.optionalKey(Schema.String),
  /** The repository of GitHub that holds the package, its owner and its name, such as `falkara/workspace`. */
  repository: Schema.optionalKey(Schema.String),
  /** The directory of the package in the repository. */
  directory: Schema.optionalKey(Schema.String),
  /** The modules of the package, which it exports by their paths, in order. */
  modules: Schema.optionalKey(Schema.Array(Module)),
  /** The range of every package that the package takes from its consumer, by its name. */
  peerDependencies: Schema.optionalKey(Schema.Record(Schema.String, Schema.String)),
  /** The packages that the package checks and tests itself with beside those of every library, by their names, at the versions of the repository. */
  developmentDependencies: Schema.optionalKey(Schema.Array(Schema.String)),
  /** Whether the package gives its manifest of npm as the subpath `./package.json`, which a package reads the version of this one from. */
  manifestExported: Schema.optionalKey(Schema.Boolean),
  /** Whether the package holds examples in its directory `examples`, which its tests check and which import its public paths, resolved to its source. */
  examplesIncluded: Schema.optionalKey(Schema.Boolean),
  /** The text of the readme of the package, in Markdown. */
  readme: Schema.optionalKey(Schema.String),
  /** The text of the license of the package. */
  licenseText: Schema.optionalKey(Schema.String),
  /** The changes of every version of the package, in Markdown, the newest first, as Changesets writes them below the title of the changelog. */
  changelog: Schema.optionalKey(Schema.String),
  /** Where the top left corner of the node of the package lies on the canvas, none while the canvas has not placed it. Lean takes it and keeps none. */
  position: Schema.optionalKey(Position),
  /** How large the person made the frame of a library, which the frame is at least as large as its groups need beside, none while the person has not sized it. Lean takes it and keeps none. */
  size: Schema.optionalKey(Size),
  /** The destinations of the package, each wired from the package on the canvas, in order, no two of them one place, none for a package that goes nowhere. */
  destinations: Schema.optionalKey(Schema.Array(Destination)),
});

/** The package of npm that the program of a design ships as, with what a library publishes beside its modules, which the program `elaborator` writes the files of the package from. */
export type Package = typeof Package.Type;

/** A design: the boxes of an application and the wires between them, which the name of its file names. */
export const Design = Schema.Struct({
  /** The boxes, in the order that the design places them. */
  boxes: Schema.Array(Box),
  /** The wires, in the order that the design draws them. */
  wires: Schema.Array(Wire),
  /** The package of npm that the program of the design ships as, none while the person chose none. */
  package: Schema.optionalKey(Package),
}).pipe(
  Schema.check(
    Schema.makeFilter((value) =>
      value.boxes.every(
        (element, index) => value.boxes.findIndex((other) => other.id === element.id) === index,
      )
        ? true
        : { path: ['boxes'], issue: 'Two boxes share an id, while a wire names its boxes by id' },
    ),
    Schema.makeFilter((value) =>
      value.wires.every(
        (element) =>
          value.boxes.some((other) => other.id === element.from.box) &&
          value.boxes.some((other) => other.id === element.to.box),
      )
        ? true
        : { path: ['wires'], issue: 'A wire joins a box that the design lacks' },
    ),
    Schema.makeFilter((value) =>
      value.wires.every(
        (element, index) =>
          value.wires.findIndex(
            (other) => other.to.box === element.to.box && other.to.port === element.to.port,
          ) === index,
      )
        ? true
        : {
            path: ['wires'],
            issue: 'Two wires enter one input port, while an input takes one value',
          },
    ),
  ),
);

/** A design: the boxes of an application and the wires between them, which the name of its file names. */
export type Design = typeof Design.Type;
