import { Array, Option } from 'effect';

import type * as Design from '#src/Design';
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

/** The row of the node of the package that a wire enters: a module of a library by its path, or the program of an application, which the frame around the boxes sends. */
export interface Row {
  /** The name the row shows: the path of a module, or `program`. */
  readonly name: string;
  /** The module of the theory the translator writes the module from, where it writes it, which the row says in place of a wire from a box. */
  readonly theory: string | undefined;
}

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

/** The distribution of a design laid out on the canvas: the node of its package with its rows, the nodes of its registries, the frame around the boxes of an application, and every link between them. */
export interface Layout {
  /** The node of the package. */
  readonly package: Placed;
  /** The rows of the node of the package, from the top. */
  readonly rows: ReadonlyArray<Row>;
  /** The node of every registry the package is published to, in the order of the design. */
  readonly registries: ReadonlyArray<Placed>;
  /** The frame around every box of an application, which sends its program to the package; none for a library, whose boxes each send their value to their module, or for a design without boxes. */
  readonly frame: Geometry.Bounds | undefined;
  /** The links between the boxes or the frame, the package, and the registries. */
  readonly links: ReadonlyArray<Link>;
}

/** How far the frame of an application lies outside its boxes, in CSS pixels of the canvas: a step of the grid. */
export const framePadding = Geometry.gridStep;

/** How far a node of the distribution placed by the editor lies from what it is placed beside, in CSS pixels of the canvas. */
const gap = Geometry.largeStep;

/** The height of the node of a registry, its header and its one row, the type it takes. */
const registryHeight = Geometry.boxHeight(1);

/**
 * Gives the rows of the node of a package: every module of a library by its path, or the program of an application, as one row, where it has no module.
 *
 * @param chosen The package of the design.
 */
export const rowsOf = (chosen: Design.Package): ReadonlyArray<Row> =>
  chosen.kind === 'library' && (chosen.modules ?? []).length > 0
    ? (chosen.modules ?? []).map((module) => ({ name: module.path, theory: module.theory }))
    : [{ name: 'program', theory: undefined }];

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
 */
export const layoutOf = (
  design: Design.Design,
  bounds: ReadonlyMap<string, Geometry.Bounds>,
): Layout | undefined => {
  const chosen = design.package;
  if (chosen === undefined) return undefined;
  const rows = rowsOf(chosen);
  const at = packagePositionOf(design, [...bounds.values()]);
  const placed: Placed = {
    node: 'package',
    bounds: { ...at, width: Geometry.boxWidth, height: Geometry.boxHeight(rows.length) },
  };
  const nodes = (chosen.registries ?? []).map((registry) => ({
    node: registry.registry,
    bounds: { ...registry.position, width: Geometry.boxWidth, height: registryHeight },
  }));
  // The frame of an application lies around every box, and that of a library around none, as each of its boxes sends its value to its module.
  const all = Geometry.union([...bounds.values()]);
  const frame =
    rows[0]?.name === 'program' && all !== undefined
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
          Array.findFirstIndex(rows, (row) => row.name === named.module),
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
  const program =
    frame === undefined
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
