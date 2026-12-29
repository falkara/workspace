import { Array, Option } from 'effect';

import * as Design from '#src/Design';
import type * as Diagnostics from '#src/Diagnostics';
import * as Geometry from '#src/Geometry';
import * as Palette from '#src/Palette';

// The distribution of a design on the canvas: the node of its package, which the program of the design ships as, and the node of every destination of the package, beside the boxes and wired from them, so that the whole program, the targets it is written in and where it goes are seen on one canvas. Lean reads the positions of the nodes and keeps none, as it does those of the boxes.

/** A node of the distribution: the package, or the place of a destination of the package. */
export type Node = 'package' | Design.Place;

/** The name of every place a package goes to, which the canvas and the properties of the package show. */
export const placeTitles: Readonly<Record<Design.Place, string>> = {
  npm: 'npm',
  jsr: 'JSR',
  files: 'Files',
};

/** The name of every target a package is written in, which the output of the package gives, the input of every destination shows and the properties of the package offer. */
export const targetTitles: Readonly<Record<Design.PackageTarget, string>> = {
  typescript: 'TypeScript',
  webassembly: 'WebAssembly',
  c: 'C',
};

/**
 * Gives the targets a package is written in, each once in the order of the theory, an output of the node of the package each: those of its destinations, or TypeScript where it has none.
 *
 * @param chosen The package.
 */
export const outputsOf = (chosen: Design.Package): ReadonlyArray<Design.PackageTarget> => {
  const taken = (chosen.destinations ?? []).map((destination) => destination.target);
  return taken.length === 0
    ? ['typescript']
    : Design.packageTargets.filter((target) => taken.includes(target));
};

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
  /** The declaration the row shows, by the path of its module and its name in Lean, with its counterpart in the target shown; none for the row of a module or of the program. */
  readonly exported:
    | {
        readonly path: string;
        readonly declaration: string;
        readonly counterpart: Diagnostics.Counterpart;
      }
    | undefined;
}

/** A declaration that a module of the design holds, laid out in the frame of the package as a box. */
export interface Card {
  /** The name of the declaration in Lean. */
  readonly declaration: string;
  /** The name the box shows: the first name of its counterpart in the target shown where the diagnostics give one, else the name the design gives it there, `nameOf`. */
  readonly name: string;
  /** The title of the box: the signature of its counterpart in the target shown where the diagnostics give one, else its name in Lean. */
  readonly title: string;
  /** Whether the declaration is a theorem, `isTheorem`, which the box shows in the quieter color under the label of the theorems of its module. */
  readonly theorem: boolean;
  /** The rectangle of the box on the canvas. */
  readonly bounds: Geometry.Bounds;
  /** The titles of the declarations the declaration needs first, as the palette gives them, that the library exports no box of, which the box warns of. */
  readonly missing: ReadonlyArray<string>;
  /** Whether a package can hold the declaration, as the palette gives it, which the box warns of where none can. */
  readonly translated: boolean;
  /** The members that come with the declaration, `Palette.membersOf`, but those the design states a box of, in the order of the theory, which the box lists under its name; none for most declarations. */
  readonly members: ReadonlyArray<Member>;
}

/** A member of a declaration as the box of the declaration lists it. */
export interface Member {
  /** The name of the member in Lean. */
  readonly declaration: string;
  /** The name the box shows: the first name of its counterpart in the target shown where the diagnostics give one, else the name its package gives it there, `nameOf`, or the title of the palette, its name under its item, where no package can hold it. */
  readonly name: string;
}

/** A wire in the frame of a library, from the box of a declaration to the box of a declaration that needs it first, as the palette gives it, by the key that names it among the others and the points it runs through. */
export interface Reference {
  /** The name of the wire among the others, the names in Lean of the two declarations. */
  readonly key: string;
  /** The points the wire runs through, from the right edge of the box needed to the left edge of the box that needs it. */
  readonly points: ReadonlyArray<Design.Position>;
}

/** A module of a library laid out in the frame of its package as a group: its title, the boxes of the declarations it exports, and under them the boxes of the theorems it holds. */
export interface Group {
  /** The path of the module, which titles the group. */
  readonly path: string;
  /** The module of the theory the translator writes the module from, where it writes it. */
  readonly theory: string | undefined;
  /** The rectangle of the group on the canvas. */
  readonly bounds: Geometry.Bounds;
  /** The box of every declaration the module holds, those it exports first and its theorems after. */
  readonly cards: ReadonlyArray<Card>;
  /** Where the label of the theorems of the module lies, none for a module that holds no theorem. */
  readonly theorems: Design.Position | undefined;
}

/**
 * Gives the name a declaration of the design takes in the package of a target, as the design states it, or the palette where the design names the declaration alone: the name of its clause of the target, else its name in the package, else the last part of its name in Lean.
 *
 * @param declaration The declaration a module of the design exports.
 * @param target The target whose package is shown.
 */
export const nameOf = (declaration: Design.Declaration, target: Diagnostics.Target): string => {
  const stated = Palette.statedOf(declaration);
  return (
    stated.targets?.find((clause) => clause.target === target)?.name ??
    stated.name ??
    stated.declaration.slice(stated.declaration.lastIndexOf('.') + 1)
  );
};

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

/** A wire of the distribution: from a box, or the frame around the boxes, to the row of the node of the package it feeds, or from the package to a destination, by its two ends on the canvas and the key that names it among the others. */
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

/** The node of a destination of the package laid out on the canvas: its place, the target it takes, where it lies and how large it is. */
export interface PlacedDestination extends Placed {
  /** The place of the destination. */
  readonly node: Design.Place;
  /** The target the package is written in there. */
  readonly target: Design.PackageTarget;
}

/** The distribution of a design laid out on the canvas: the node of its package with its rows, the nodes of its destinations, the frame around its boxes, and every link between them. */
export interface Layout {
  /** The node of the package. */
  readonly package: Placed;
  /** The targets the package is written in, `outputsOf`, an output of its node each, from the top, or the one output of a package drawn as a frame, `isFramed`, all together. */
  readonly outputs: ReadonlyArray<Design.PackageTarget>;
  /** The rows of the node of the package, from the top, every module followed by the declarations it exports; none for a package drawn as a frame, `isFramed`. */
  readonly rows: ReadonlyArray<Row>;
  /** The group of every module in the frame of a package drawn as one, `isFramed`, in the order of the design; none for another package. */
  readonly groups: ReadonlyArray<Group>;
  /** The node of every destination of the package, in the order of the design. */
  readonly destinations: ReadonlyArray<PlacedDestination>;
  /** The frame around every box, the program of an application or of a library; none for a design without boxes. */
  readonly frame: Geometry.Bounds | undefined;
  /** The links between the boxes or the frame, the package, and its destinations. */
  readonly links: ReadonlyArray<Link>;
  /** The wire from the box of every declaration in the frame of a library to the box of every declaration that needs it first; none for another package. */
  readonly references: ReadonlyArray<Reference>;
  /** The group of every module that another pushed down out of its way, by the path of the module, with where it lies then from the top left corner of the frame, which a drag that ends keeps; none where no group collides with another. */
  readonly pushed: ReadonlyArray<{ readonly path: string; readonly position: Design.Position }>;
}

/** How far the frame lies outside the boxes, in CSS pixels of the canvas: a step of the grid. */
export const framePadding = Geometry.gridStep;

/** How far a node of the distribution placed by the editor lies from what it is placed beside, in CSS pixels of the canvas. */
const gap = Geometry.largeStep;

/** The height of the node of a destination, its header and its one row, the target it takes. */
const destinationHeight = Geometry.boxHeight(1);

/** The width of the box of a declaration in the frame of the package: ten steps of the grid, which hold a name of some twenty characters in the mono. */
const cardWidth = Geometry.gridStep * 10;

/** The height of the box of a declaration without members, and of the heading of one with members: the height of a row of a port. */
export const cardHeight = Geometry.portHeight;

/** The height of the row of a member in the box of its declaration: a step of the grid. */
export const memberHeight = Geometry.gridStep;

/**
 * Gives the height of the box of a declaration: its heading, and under it a row for every member, with half a step of the grid over the rows and under them, so that the box ends on the grid.
 *
 * @param members How many members the box lists.
 */
const cardHeightOf = (members: number): number =>
  members === 0 ? cardHeight : cardHeight + members * memberHeight + Geometry.gridStep;

/** How far two boxes of declarations lie apart: a step of the grid. */
const cardGap = Geometry.gridStep;

/** How many boxes of declarations a module lays side by side at most, before it starts the next line of them. */
const cardColumns = 3;

/** How far the boxes of a module lie inside its group, and how far the label of its theorems lies from its declarations: a step of the grid. */
const groupPadding = Geometry.gridStep;

/** How many groups of modules the frame of a package lays side by side at most, before it starts the next line of them. */
const groupColumns = 4;

/** How far two groups of modules lie apart, and how far they lie inside the frame of the package: two steps of the grid. */
const groupGap = Geometry.gridStep * 2;

/** The height of the label of the theorems of a module, over their boxes. */
const labelHeight = Geometry.portHeight;

/**
 * Gives the counterpart in the package of a target of a declaration that a module of the design holds, where the diagnostics give one.
 *
 * @param declaration The declaration, as the design states it.
 * @param checked The declarations the module exports, as the diagnostics of the library give them.
 * @param target The target whose package is shown.
 */
const counterpartIn = (
  declaration: Design.Declaration,
  checked: ReadonlyArray<Diagnostics.ExportedDeclaration>,
  target: Diagnostics.Target,
): Diagnostics.Counterpart | undefined =>
  Option.getOrUndefined(
    Option.flatMap(
      Array.findFirst(checked, (exported) => exported.declaration === declaration.declaration),
      (exported) => Option.fromNullishOr(counterpartOf(exported, target)),
    ),
  );

/**
 * Tells whether a declaration that a module of the design holds is a theorem, which the package checks by a test rather than exports: one that the diagnostics of the module give no export of, or, before any check of the module, one whose name in Lean ends in snake case, as the theory names its theorems.
 *
 * @param declaration The declaration, as the design states it.
 * @param checked The declarations the module exports, as the diagnostics of the library give them, none before any check.
 */
export const isTheorem = (
  declaration: Design.Declaration,
  checked: ReadonlyArray<Diagnostics.ExportedDeclaration> | undefined,
): boolean =>
  checked === undefined
    ? declaration.declaration.slice(declaration.declaration.lastIndexOf('.') + 1).includes('_')
    : !checked.some((exported) => exported.declaration === declaration.declaration);

/**
 * Gives the rectangles of boxes of declarations laid in lines of columns from a place, line by line, each line as high as its highest box.
 *
 * @param from Where the first box lies.
 * @param heights The height of every box.
 * @param columns How many boxes a line holds.
 */
const gridOf = (
  from: Design.Position,
  heights: ReadonlyArray<number>,
  columns: number,
): ReadonlyArray<Geometry.Bounds> =>
  heights.map((height, index) => {
    const line = Math.floor(index / columns);
    const above = gridHeightOf(heights.slice(0, line * columns), columns);
    return {
      x: from.x + (index % columns) * (cardWidth + cardGap),
      y: from.y + (line === 0 ? 0 : above + cardGap),
      width: cardWidth,
      height,
    };
  });

/**
 * Gives the height of boxes of declarations laid in lines of columns, each line as high as its highest box, none for no box.
 *
 * @param heights The height of every box.
 * @param columns How many boxes a line holds.
 */
const gridHeightOf = (heights: ReadonlyArray<number>, columns: number): number => {
  const lines = Array.chunksOf(heights, columns).map((line) => Math.max(...line));
  return lines.reduce((sum, height) => sum + height, Math.max(lines.length - 1, 0) * cardGap);
};

/**
 * Gives the group of a module in the frame of the package laid out from a place: its title, then the box of every declaration it exports, then the label and the box of every theorem it holds, each named by the first name of its counterpart in the target shown where the diagnostics give one, else by the name the design gives it there; at least as large as the person sized it, in as many columns as its width holds.
 *
 * @param module The module, as the design states it.
 * @param checked The declarations the module exports, as the diagnostics of the library give them, none before any check.
 * @param target The target whose package is shown.
 * @param at Where the top left corner of the group lies.
 * @param present The names in Lean of every declaration the library exports, whose boxes a box needs no warning of.
 */
const groupOf = (
  module: Design.Module,
  checked: ReadonlyArray<Diagnostics.ExportedDeclaration> | undefined,
  target: Diagnostics.Target,
  at: Design.Position,
  present: ReadonlySet<string>,
): Group => {
  const declarations = (module.declarations ?? []).map((declaration) => ({
    declaration,
    counterpart: counterpartIn(declaration, checked ?? [], target),
    theorem: isTheorem(declaration, checked),
    // The members that come with the declaration, but those the design states a box of itself.
    members: Palette.membersOf(declaration.declaration).flatMap((member) =>
      present.has(member.declaration)
        ? []
        : [
            {
              declaration: member.declaration,
              name:
                counterpartIn(member.design, checked ?? [], target)?.names[0] ??
                (member.translated ? nameOf(member.design, target) : member.title),
            },
          ],
    ),
  }));
  const exported = declarations.filter((each) => !each.theorem);
  const theorems = declarations.filter((each) => each.theorem);
  const heightsOf = (placed: typeof declarations) =>
    placed.map((each) => cardHeightOf(each.members.length));
  // A group the person sized lays as many boxes in a line as its width holds, and any other as many as it has, three at most.
  const columns =
    module.size === undefined
      ? Math.min(cardColumns, Math.max(exported.length, theorems.length, 1))
      : Math.max(
          1,
          Math.floor((module.size.width - groupPadding * 2 + cardGap) / (cardWidth + cardGap)),
        );
  const top = at.y + Geometry.headerHeight;
  const exportedHeight = gridHeightOf(heightsOf(exported), columns);
  const label =
    theorems.length === 0
      ? undefined
      : {
          x: at.x + groupPadding,
          y: top + exportedHeight + (exported.length > 0 ? groupPadding : 0),
        };
  const bottom =
    label === undefined
      ? top + exportedHeight
      : label.y + labelHeight + gridHeightOf(heightsOf(theorems), columns);
  // The boxes of declarations laid in lines from a place, in the order of the design, every box the person placed where the design places it in the group, its place in the lines left free.
  const cardsOf = (placed: typeof declarations, from: Design.Position): ReadonlyArray<Card> =>
    Array.zipWith(placed, gridOf(from, heightsOf(placed), columns), (each, slot) => ({
      declaration: each.declaration.declaration,
      members: each.members,
      name: each.counterpart?.names[0] ?? nameOf(each.declaration, target),
      title: each.counterpart?.signature ?? each.declaration.declaration,
      theorem: each.theorem,
      bounds:
        each.declaration.position === undefined
          ? slot
          : {
              ...slot,
              x: at.x + each.declaration.position.x,
              y: at.y + each.declaration.position.y,
            },
      // A declaration the palette lacks is the checker's alone to refuse.
      translated: Option.match(Palette.findDeclaration(each.declaration.declaration), {
        onNone: () => true,
        onSome: (offered) => offered.translated,
      }),
      missing: Option.match(Palette.findDeclaration(each.declaration.declaration), {
        onNone: () => [],
        onSome: (offered) =>
          offered.references.flatMap((reference) =>
            present.has(reference)
              ? []
              : [
                  Option.match(Palette.findDeclaration(reference), {
                    onNone: () => reference,
                    onSome: (needed) => needed.title,
                  }),
                ],
          ),
      }),
    }));
  const cards = [
    ...cardsOf(exported, { x: at.x + groupPadding, y: top }),
    ...(label === undefined ? [] : cardsOf(theorems, { x: label.x, y: label.y + labelHeight })),
  ];
  // The group holds its lines and every box placed beyond them.
  return {
    path: module.path,
    theory: module.theory,
    bounds: {
      ...at,
      width: Math.max(
        groupPadding * 2 + columns * cardWidth + (columns - 1) * cardGap,
        ...cards.map((card) => card.bounds.x + card.bounds.width + groupPadding - at.x),
        module.size?.width ?? 0,
      ),
      height: Math.max(
        bottom - at.y + groupPadding,
        ...cards.map((card) => card.bounds.y + card.bounds.height + groupPadding - at.y),
        module.size?.height ?? 0,
      ),
    },
    cards,
    theorems: label,
  };
};

/**
 * Gives where the box of a declaration may lie in the group of its module, from the top left corner of the group: anywhere under the title of the group and inside its left padding, so that a box dragged never covers the title or leaves the group to the left or above.
 *
 * @param position Where the box would lie, from the top left corner of the group.
 */
export const withinGroup = (position: Design.Position): Design.Position => ({
  x: Math.max(position.x, groupPadding),
  y: Math.max(position.y, Geometry.headerHeight),
});

/**
 * Gives the groups of the modules of a package laid out in its frame from the place of the package, in lines of groups under its header, every group the person placed where the design places it in the frame, its place in the lines left free, every group that would collide with another pushed down out of its way, the groups pushed with where they lie then, and the size of the frame that holds them all.
 *
 * @param modules The modules of the package, as the design states them.
 * @param exports The declarations every module exports, as the diagnostics of the library give them.
 * @param target The target whose package is shown.
 * @param at Where the top left corner of the frame of the package lies.
 * @param leading The path of the module whose group is being dragged, which keeps its place and pushes the groups it would collide with, if one is.
 */
export const groupsOf = (
  modules: ReadonlyArray<Design.Module>,
  exports: Exports,
  target: Diagnostics.Target,
  at: Design.Position,
  leading?: string,
): {
  readonly groups: ReadonlyArray<Group>;
  readonly pushed: ReadonlyArray<{ readonly path: string; readonly position: Design.Position }>;
  readonly width: number;
  readonly height: number;
} => {
  const lines = Array.chunksOf(modules, groupColumns);
  const present = new Set(
    modules.flatMap((module) => (module.declarations ?? []).map((each) => each.declaration)),
  );
  const groupAt = (module: Design.Module, place: Design.Position) =>
    groupOf(module, exports[module.path], target, place, present);
  // Every group where it would lie alone: where the design places it, else in its slot in the lines.
  const wanted: Array<{ readonly module: Design.Module; readonly group: Group }> = [];
  let top = at.y + Geometry.headerHeight + groupGap;
  for (const line of lines) {
    let left = at.x + groupGap;
    let bottom = top;
    for (const module of line) {
      const slot = groupAt(module, { x: left, y: top });
      wanted.push({
        module,
        group:
          module.position === undefined
            ? slot
            : groupAt(module, { x: at.x + module.position.x, y: at.y + module.position.y }),
      });
      left += slot.bounds.width + groupGap;
      bottom = Math.max(bottom, slot.bounds.y + slot.bounds.height);
    }
    top = bottom + groupGap;
  }
  // Whether two groups lie closer than the gap between groups.
  const collide = (one: Geometry.Bounds, other: Geometry.Bounds) =>
    one.x < other.x + other.width + groupGap &&
    other.x < one.x + one.width + groupGap &&
    one.y < other.y + other.height + groupGap &&
    other.y < one.y + one.height + groupGap;
  // The groups settle one after another, the group being dragged first, then every group the person placed, then the rest, each pushed down under every settled group it would collide with, so that no two groups overlap and the one dragged pushes the others.
  const rank = (entry: (typeof wanted)[number]) =>
    entry.module.path === leading ? 0 : entry.module.position === undefined ? 2 : 1;
  const order = [...wanted].sort((one, other) => rank(one) - rank(other));
  const settled = new Map<string, Group>();
  for (const { module, group } of order) {
    let y = group.bounds.y;
    for (let step = 0; step <= settled.size; step += 1) {
      const blocking = [...settled.values()].find((other) =>
        collide({ ...group.bounds, y }, other.bounds),
      );
      if (blocking === undefined) break;
      y = blocking.bounds.y + blocking.bounds.height + groupGap;
    }
    settled.set(
      module.path,
      y === group.bounds.y ? group : groupAt(module, { x: group.bounds.x, y }),
    );
  }
  const placed = wanted.map(({ module, group }) => settled.get(module.path) ?? group);
  // The frame holds every group, those placed beyond the lines too.
  const right = Math.max(
    at.x,
    ...placed.map((group) => group.bounds.x + group.bounds.width + groupGap),
  );
  const bottom = Math.max(
    top,
    ...placed.map((group) => group.bounds.y + group.bounds.height + groupGap),
  );
  return {
    groups: placed,
    pushed: wanted.flatMap(({ module, group }) => {
      const moved = settled.get(module.path);
      return moved === undefined || moved.bounds.y === group.bounds.y
        ? []
        : [{ path: module.path, position: { x: moved.bounds.x - at.x, y: moved.bounds.y - at.y } }];
    }),
    width: right - at.x,
    height: bottom - at.y,
  };
};

/**
 * Gives where the group of a module may lie in the frame of its package, from the top left corner of the frame: anywhere under the header of the frame and inside its margin, so that a group dragged never covers the header or leaves the frame to the left or above.
 *
 * @param position Where the group would lie, from the top left corner of the frame.
 */
export const withinFrame = (position: Design.Position): Design.Position => ({
  x: Math.max(position.x, groupGap),
  y: Math.max(position.y, Geometry.headerHeight + groupGap),
});

/**
 * Gives the size the frame of a package may take, at least as wide as one box of a declaration and as high as its header, inside its margins, as the frame is at least as large as its groups need beside.
 *
 * @param size The size the frame would take, its width as `x` and its height as `y`, as a drag gives it.
 */
export const frameSizeOf = (size: Design.Position): { width: number; height: number } => ({
  width: Math.max(size.x, cardWidth + groupGap * 2),
  height: Math.max(size.y, Geometry.headerHeight + groupGap * 2),
});

/**
 * Gives the size a group of a module may take, at least as wide as one box of a declaration and as high as its title and one line of boxes, so that a group sized never hides its title or its first box.
 *
 * @param size The size the group would take, its width as `x` and its height as `y`, as a drag gives it.
 */
export const groupSizeOf = (size: Design.Position): { width: number; height: number } => ({
  width: Math.max(size.x, groupPadding * 2 + cardWidth),
  height: Math.max(size.y, Geometry.headerHeight + cardHeight + groupPadding),
});

/**
 * Gives the points of a wire from the right edge of a box to the left edge of another: out of the first by half the gap between two boxes and into the second by as much, so that its runs across lie in the gaps between the columns of boxes, through the middle of the two ends where the second lies far enough to the right, else around through the middle of their heights.
 *
 * @param from Where the wire leaves the first box.
 * @param to Where the wire enters the second box.
 */
const elbowOf = (from: Design.Position, to: Design.Position): ReadonlyArray<Design.Position> => {
  const lead = cardGap / 2;
  // A wire between two boxes level with each other runs straight across.
  if (from.y === to.y && to.x > from.x) return [from, to];
  if (to.x - from.x >= lead * 2) {
    const middle = (from.x + to.x) / 2;
    return [from, { x: middle, y: from.y }, { x: middle, y: to.y }, to];
  }
  // Around, through the middle of the two heights, or half a box under them where the boxes are level, so that no run of the wire has no length.
  const across = from.y === to.y ? from.y + cardHeight / 2 + cardGap / 2 : (from.y + to.y) / 2;
  return [
    from,
    { x: from.x + lead, y: from.y },
    { x: from.x + lead, y: across },
    { x: to.x - lead, y: across },
    { x: to.x - lead, y: to.y },
    to,
  ];
};

/**
 * Gives the wire from the box of every declaration in the frame of a library to the box of every declaration that needs it first, as the palette gives it, where both have boxes.
 *
 * @param groups The groups of the modules of the library, with their boxes.
 */
export const referencesOf = (groups: ReadonlyArray<Group>): ReadonlyArray<Reference> => {
  const cards = new Map(
    groups.flatMap((group) => group.cards.map((card) => [card.declaration, card] as const)),
  );
  return [...cards.values()].flatMap((card) =>
    Option.match(Palette.findDeclaration(card.declaration), {
      onNone: () => [],
      onSome: (offered) =>
        offered.references.flatMap((reference) =>
          Option.match(Option.fromNullishOr(cards.get(reference)), {
            onNone: () => [],
            onSome: (needed) => [
              {
                key: `${reference}>${card.declaration}`,
                points: elbowOf(
                  {
                    x: needed.bounds.x + needed.bounds.width,
                    // The middle of the heading, as a box with members is higher than its name.
                    y: needed.bounds.y + cardHeight / 2,
                  },
                  { x: card.bounds.x, y: card.bounds.y + cardHeight / 2 },
                ),
              },
            ],
          }),
        ),
    }),
  );
};

/**
 * Gives the rows of the node of a package: every module of a library by its path, each followed by a row for every declaration the diagnostics say it exports that has a counterpart in the target shown; or the program of an application, as one row, where it has no module.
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
        ...(exports[module.path] ?? []).flatMap((exported) =>
          Option.toArray(
            Option.flatMap(Option.fromNullishOr(counterpartOf(exported, target)), (counterpart) =>
              Option.map(Array.head(counterpart.names), (name) => ({
                name,
                theory: undefined,
                exported: { path: module.path, declaration: exported.declaration, counterpart },
              })),
            ),
          ),
        ),
      ])
    : [{ name: 'program', theory: undefined, exported: undefined }];

/**
 * Tells whether the package of a design is drawn as a frame that holds its modules, which it is where it is a library and a module of it states its declarations, none as for a module just added: a library whose modules state none keeps the node of rows.
 *
 * @param chosen The package of the design.
 */
export const isFramed = (chosen: Design.Package): boolean =>
  chosen.kind === 'library' &&
  (chosen.modules ?? []).some((module) => module.declarations !== undefined);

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
 * Gives where the editor places the node of a destination newly chosen: right of the node of the package, under the nodes of the destinations already placed.
 *
 * @param at Where the node of the package lies.
 * @param placed How many destinations the package has already.
 * @param width How wide the node of the package is, wider than a box where it is drawn as a frame.
 */
export const destinationPositionOf = (
  at: Design.Position,
  placed: number,
  width: number = Geometry.boxWidth,
): Design.Position => ({
  x: at.x + width + gap,
  y: at.y + placed * (destinationHeight + Geometry.gridStep * 2),
});

/**
 * Gives where the package sends what it is written in from: the end of the output row of the target, or the end of its header where it is drawn as a frame, which holds no row.
 *
 * @param bounds The rectangle of the node of the package.
 * @param framed Whether the package is drawn as a frame, `isFramed`.
 * @param index The index of the output row, from the top.
 */
export const outputOf = (
  bounds: Geometry.Bounds,
  framed: boolean,
  index: number,
): Design.Position =>
  framed
    ? { x: bounds.x + bounds.width, y: bounds.y + Geometry.headerHeight / 2 }
    : Geometry.outputAnchor(bounds, index);

/**
 * Gives where a link enters the row of a node at an index, or the node of a destination: the middle of the row, on the left edge of the node.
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
 * @param leading The path of the module whose group is being dragged, which keeps its place and pushes the groups it would collide with, if one is.
 */
export const layoutOf = (
  design: Design.Design,
  bounds: ReadonlyMap<string, Geometry.Bounds>,
  exports: Exports = {},
  target: Diagnostics.Target = 'effect',
  leading?: string,
): Layout | undefined => {
  const chosen = design.package;
  if (chosen === undefined) return undefined;
  const framed = isFramed(chosen);
  const rows = framed ? [] : rowsOf(chosen, exports, target);
  const outputs = outputsOf(chosen);
  const at = packagePositionOf(design, [...bounds.values()]);
  const held = framed ? groupsOf(chosen.modules ?? [], exports, target, at, leading) : undefined;
  // A frame the person sized is at least as large as they made it, and as large as its groups need beside.
  const placed: Placed = {
    node: 'package',
    bounds: {
      ...at,
      width: held === undefined ? Geometry.boxWidth : Math.max(held.width, chosen.size?.width ?? 0),
      height:
        held === undefined
          ? Geometry.boxHeight(Math.max(rows.length, outputs.length))
          : Math.max(held.height, chosen.size?.height ?? 0),
    },
  };
  const groups = held?.groups ?? [];
  const destinations = (chosen.destinations ?? []).map((destination) => ({
    node: Design.placeOf(destination),
    target: destination.target,
    bounds: { ...destination.position, width: Geometry.boxWidth, height: destinationHeight },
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
  // Every box a module of the library exports the value of sends it from the end of its header to the row of the module, or to the title of its group in a frame.
  const moduleAnchorOf = (path: string): Option.Option<Design.Position> =>
    framed
      ? Option.map(
          Array.findFirst(groups, (group) => group.path === path),
          (group) => ({ x: group.bounds.x, y: group.bounds.y + Geometry.headerHeight / 2 }),
        )
      : Option.map(
          Array.findFirstIndex(rows, (row) => row.exported === undefined && row.name === path),
          (index) => rowAnchor(at, index),
        );
  const exported = design.boxes.flatMap((box) =>
    Option.toArray(
      Option.flatMap(Option.fromNullishOr(box.export), (named) =>
        Option.map(moduleAnchorOf(named.module), (to) => ({
          key: `export:${box.id}`,
          from: {
            x: box.position.x + Geometry.boxWidth,
            y: box.position.y + Geometry.headerHeight / 2,
          },
          to,
        })),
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
  // The package sends what it is written in to every destination, from the output of the target the destination takes.
  const sent = destinations.map((destination) => ({
    key: `destination:${destination.node}`,
    from: outputOf(placed.bounds, framed, outputs.indexOf(destination.target)),
    to: rowAnchor(destination.bounds, 0),
  }));
  return {
    package: placed,
    outputs,
    rows,
    groups,
    destinations,
    frame,
    links: [...exported, ...program, ...sent],
    references: referencesOf(groups),
    pushed: held?.pushed ?? [],
  };
};
