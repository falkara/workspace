import { Array, Option } from 'effect';

import type * as Design from '#src/Design';
import type * as Diagnostics from '#src/Diagnostics';
import * as Geometry from '#src/Geometry';

// The distribution of a design on the canvas: the node of its package, which the program of the design ships as, and the node of every registry the package is published to, beside the boxes and wired from them, so that the whole program and where it goes are seen on one canvas. Lean reads the positions of the nodes and keeps none, as it does those of the boxes.

/** A node of the distribution: the package, or a registry the package is published to. */
export type Node = 'package' | Design.RegistryKind;

/** The registries a package is published to, each with the name the canvas and the dialog of the package show. */
export const registries: ReadonlyArray<{
  readonly kind: Design.RegistryKind;
  readonly title: string;
}> = [
  { kind: 'npm', title: 'npm' },
  { kind: 'jsr', title: 'JSR' },
];

/** The type of the package every registry takes, the package of TypeScript that the target Effect writes, which the output of the package gives and the input of every registry shows. */
export const target = 'TypeScript';

/** The targets whose packages the exports of a library are shown in, each with the name the dialog of the package shows. */
export const exportTargets: ReadonlyArray<{
  readonly kind: Diagnostics.Target;
  readonly title: string;
}> = [{ kind: 'effect', title: 'Effect' }];

/** The declarations every module of a library exports, by the path of the module, as the diagnostics of the library give them. */
export type Exports = Readonly<Record<string, ReadonlyArray<Diagnostics.ExportedDeclaration>>>;

/** The row of the node of the package: a module of a library by its path, or the program of an application, which the frame around the boxes sends and a wire enters; or, under the row of its module, a declaration the module exports, which no wire enters. */
export interface Row {
  /** The name the row shows: the path of a module, `program`, or the name a declaration takes in the package of the target shown. */
  readonly name: string;
  /** The module of the theory the translator writes the module from, where it writes it, which the row says in place of a wire from a box. */
  readonly theory: string | undefined;
  /** The declaration the row shows, with its counterpart in the target shown; none for the row of a module or of the program. */
  readonly exported:
    | { readonly path: string; readonly counterpart: Diagnostics.Counterpart }
    | undefined;
}

/**
 * Gives the counterpart of a declaration in the package of a target, where the diagnostics give one.
 *
 * @param declaration The declaration a module exports.
 * @param target The target whose package is shown.
 */
export const counterpartOf = (
  declaration: Diagnostics.ExportedDeclaration,
  target: Diagnostics.Target,
): Diagnostics.Counterpart | undefined =>
  declaration.counterparts.find((counterpart) => counterpart.target === target);

/** A wire of the distribution: from a box, or the frame around the boxes, to the row of the node of the package it feeds, or from the package to a registry, by its two ends on the canvas and the key that names it among the others. */
export interface Link {
  /** The name of the link among the others. */
  readonly key: string;
  /** Where the link leaves. */
  readonly from: Design.Position;
  /** Where the link enters. */
  readonly to: Design.Position;
}

/** A node of the distribution laid out on the canvas: what it is, where it lies and how large it is. */
export interface Placed {
  /** The node. */
  readonly node: Node;
  /** The rectangle of the node on the canvas. */
  readonly bounds: Geometry.Bounds;
}

/** The distribution of a design laid out on the canvas: the node of its package with its rows, the nodes of its registries, the frame around its boxes, and every link between them. */
export interface Layout {
  /** The node of the package. */
  readonly package: Placed;
  /** The rows of the node of the package, from the top, every module followed by the declarations it exports. */
  readonly rows: ReadonlyArray<Row>;
  /** The node of every registry the package is published to, in the order of the design. */
  readonly registries: ReadonlyArray<Placed>;
  /** The frame around every box, the program of an application or of a library; none for a design without boxes. */
  readonly frame: Geometry.Bounds | undefined;
  /** The links between the boxes or the frame, the package, and the registries. */
  readonly links: ReadonlyArray<Link>;
}

/** How far the frame lies outside the boxes, in CSS pixels of the canvas: a step of the grid. */
export const framePadding = Geometry.gridStep;

/** How far a node of the distribution placed by the editor lies from what it is placed beside, in CSS pixels of the canvas. */
const gap = Geometry.largeStep;

/** The height of the node of a registry, its header and its one row, the type it takes. */
const registryHeight = Geometry.boxHeight(1);

/**
 * Gives the rows of the node of a package: every module of a library by its path, each followed by a row for every declaration it exports that has a counterpart in the target shown, or the program of an application, as one row, where it has no module.
 *
 * @param chosen The package of the design.
 * @param exports The declarations every module exports, as the diagnostics of the library give them.
 * @param target The target whose package the declarations are shown in.
 */
export const rowsOf = (
  chosen: Design.Package,
  exports: Exports = {},
  target: Diagnostics.Target = 'effect',
): ReadonlyArray<Row> =>
  chosen.kind === 'library' && (chosen.modules ?? []).length > 0
    ? (chosen.modules ?? []).flatMap((module) => [
        { name: module.path, theory: module.theory, exported: undefined },
        ...(exports[module.path] ?? []).flatMap((declaration) =>
          Option.toArray(
            Option.flatMap(
              Option.fromNullishOr(counterpartOf(declaration, target)),
              (counterpart) =>
                Option.map(Array.head(counterpart.names), (name) => ({
                  name,
                  theory: undefined,
                  exported: { path: module.path, counterpart },
                })),
            ),
          ),
        ),
      ])
    : [{ name: 'program', theory: undefined, exported: undefined }];

/**
 * Gives where the node of the package of a design lies: where the design places it, else right of every box and level with the highest, else at the first place of a box.
 *
 * @param design The design, with a package.
 * @param bounds The rectangle of every box of the design.
 */
export const packagePositionOf = (
  design: Design.Design,
  bounds: ReadonlyArray<Geometry.Bounds>,
): Design.Position =>
  design.package?.position ??
  Option.match(Option.fromNullishOr(Geometry.union(bounds)), {
    onNone: () => ({ x: Geometry.firstBoxOffset, y: Geometry.firstBoxOffset }),
    onSome: (all) => Geometry.snap({ x: all.x + all.width + gap, y: all.y }),
  });

/**
 * Gives where the editor places the node of a registry newly published to: right of the node of the package, under the nodes of the registries already placed.
 *
 * @param at Where the node of the package lies.
 * @param placed How many registries the package is published to already.
 */
export const registryPositionOf = (at: Design.Position, placed: number): Design.Position => ({
  x: at.x + Geometry.boxWidth + gap,
  y: at.y + placed * (registryHeight + Geometry.gridStep * 2),
});

/**
 * Gives where a link enters the row of a node at an index, or the node of a registry: the middle of the row, on the left edge of the node.
 *
 * @param position Where the node lies.
 * @param index The index of the row, from the top.
 */
export const rowAnchor = (position: Design.Position, index: number): Design.Position =>
  Geometry.inputAnchor(position, index);

/**
 * Gives the distribution of a design laid out on the canvas, or none for a design that ships as no package.
 *
 * @param design The design.
 * @param bounds The rectangle of every box of the design, by its id, which `boundsOfBox` gives.
 * @param exports The declarations every module of a library exports, as its diagnostics give them, which the node of the package lists under their modules.
 * @param target The target whose package the declarations are shown in.
 */
export const layoutOf = (
  design: Design.Design,
  bounds: ReadonlyMap<string, Geometry.Bounds>,
  exports: Exports = {},
  target: Diagnostics.Target = 'effect',
): Layout | undefined => {
  const chosen = design.package;
  if (chosen === undefined) return undefined;
  const rows = rowsOf(chosen, exports, target);
  const at = packagePositionOf(design, [...bounds.values()]);
  const placed: Placed = {
    node: 'package',
    bounds: { ...at, width: Geometry.boxWidth, height: Geometry.boxHeight(rows.length) },
  };
  const nodes = (chosen.registries ?? []).map((registry) => ({
    node: registry.registry,
    bounds: { ...registry.position, width: Geometry.boxWidth, height: registryHeight },
  }));
  // The frame lies around every box, the program, of an application and of a library alike.
  const all = Geometry.union([...bounds.values()]);
  const frame =
    all !== undefined
      ? {
          x: all.x - framePadding,
          y: all.y - framePadding,
          width: all.width + framePadding * 2,
          height: all.height + framePadding * 2,
        }
      : undefined;
  // Every box a module of the library exports the value of sends it from the end of its header to the row of the module.
  const exported = design.boxes.flatMap((box) =>
    Option.toArray(
      Option.flatMap(Option.fromNullishOr(box.export), (named) =>
        Option.map(
          Array.findFirstIndex(
            rows,
            (row) => row.exported === undefined && row.name === named.module,
          ),
          (index) => ({
            key: `export:${box.id}`,
            from: {
              x: box.position.x + Geometry.boxWidth,
              y: box.position.y + Geometry.headerHeight / 2,
            },
            to: rowAnchor(at, index),
          }),
        ),
      ),
    ),
  );
  // The frame of an application sends its whole program to its one row; a library sends none, as each of its boxes sends its value to its module.
  const program =
    frame === undefined || rows[0]?.name !== 'program'
      ? []
      : [
          {
            key: 'program',
            from: { x: frame.x + frame.width, y: frame.y + frame.height / 2 },
            to: rowAnchor(at, 0),
          },
        ];
  // The package sends its package of TypeScript from its one output to every registry it is published to.
  const published = nodes.map((registry) => ({
    key: `registry:${registry.node}`,
    from: Geometry.outputAnchor(at, 0),
    to: rowAnchor(registry.bounds, 0),
  }));
  return {
    package: placed,
    rows,
    registries: nodes,
    frame,
    links: [...exported, ...program, ...published],
  };
};
