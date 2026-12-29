import * as stylex from '@stylexjs/stylex';
import { Option } from 'effect';

import * as Distribution from '#src/Distribution';
import {
  EditorDef,
  EditorMessage,
  type EditorModel,
  groupAt,
  selectedDeclarationOf,
  selectedModuleOf,
  toCanvas,
} from '#src/EditorDefinition';
import * as Geometry from '#src/Geometry';
import * as Glyph from '#src/Glyph';
import * as Palette from '#src/Palette';
import { styled } from '#src/Styled';
import { icon, kindColors } from '#src/ViewParts';

// Relative, as StyleX finds variables by the path of the module that defines them.
import { category } from './Category.stylex';
import { fabric } from './Fabric.stylex';
import { handle } from './Port.stylex';

/** The styles of the distribution on the canvas, in the family of the boxes: a node is drawn as a box is, in the neutral colors of the editor, as it belongs to no category, and its links are dashed, as they carry no signal but the program itself. */
const styles = stylex.create({
  // A node lies on the canvas where its position says, as a box does.
  node: (x: number, y: number, width: number, headerHeight: number) => ({
    position: 'absolute',
    insetBlockStart: 0,
    insetInlineStart: 0,
    transform: `translate(${x}px, ${y}px)`,
    width,
    borderRadius: stylex.env.space.one,
    backgroundColor: stylex.env.color.raised,
    backgroundImage: `linear-gradient(${stylex.env.color.tint}, ${stylex.env.color.tint})`,
    backgroundRepeat: 'no-repeat',
    backgroundSize: `100% ${headerHeight}px`,
    boxShadow: {
      default: `inset 0 0 0 1px ${stylex.env.color.border}, 0 1px 2px color-mix(in oklch, black 14%, transparent), 0 6px 16px color-mix(in oklch, black 14%, transparent)`,
      ':hover': `inset 0 0 0 1px ${stylex.env.color.text}, 0 2px 4px color-mix(in oklch, black 18%, transparent), 0 12px 28px color-mix(in oklch, black 22%, transparent)`,
    },
    cursor: 'pointer',
    outlineColor: stylex.env.color.accent,
    outlineOffset: 6,
    outlineStyle: { default: 'none', ':focus-visible': 'solid' },
    outlineWidth: 2,
  }),
  // A node being dragged by its header, lifted off the canvas by a deeper shadow, as a box dragged is.
  // The group that would take the declaration dragged from the palette, washed and edged in ink by a dashed line, as the canvas shows a ring while it takes a drop.
  receiving: {
    backgroundColor: stylex.env.color.wash,
    outlineColor: stylex.env.color.accent,
    outlineOffset: -2,
    outlineStyle: 'dashed',
    outlineWidth: 2,
  },
  carried: {
    boxShadow: `inset 0 0 0 2px ${stylex.env.color.accent}, 0 16px 32px color-mix(in oklch, black 30%, transparent)`,
    cursor: 'grabbing',
    zIndex: 1,
  },
  header: (height: number) => ({
    display: 'flex',
    alignItems: 'center',
    gap: stylex.env.space.one,
    boxSizing: 'border-box',
    height,
    borderBlockEndColor: `color-mix(in oklch, ${stylex.env.color.border} 50%, transparent)`,
    borderBlockEndStyle: 'solid',
    borderBlockEndWidth: 1,
    paddingInline: stylex.env.space.oneAndHalf,
    overflow: 'hidden',
    color: stylex.env.color.accent,
    fontWeight: 600,
    whiteSpace: 'nowrap',
    cursor: 'grab',
    touchAction: 'none',
    userSelect: 'none',
  }),
  title: {
    flexGrow: 1,
    minWidth: 0,
    overflow: 'hidden',
    color: stylex.env.color.text,
    textOverflow: 'ellipsis',
  },
  rows: {
    display: 'grid',
    gridTemplateColumns: 'minmax(0, 1fr) auto',
  },
  side: {
    display: 'grid',
    alignContent: 'start',
  },
  row: (height: number) => ({
    display: 'flex',
    alignItems: 'center',
    boxSizing: 'border-box',
    minWidth: 0,
    height,
    color: stylex.env.color.text,
  }),
  output: {
    flexDirection: 'row-reverse',
  },
  // The row of a declaration a module exports, indented under its module by a step of the grid and in the quieter text, as it is read alone and no wire enters it.
  exported: {
    paddingInlineStart: stylex.env.space.oneAndHalf,
    color: stylex.env.color.mutedText,
  },
  // The name of a row: the path of a module or the target a destination takes, in the mono, as they are measured or typed.
  name: {
    minWidth: 0,
    paddingInline: stylex.env.space.oneAndHalf,
    overflow: 'hidden',
    fontFamily: stylex.env.font.mono,
    fontSize: stylex.env.fontSize.small,
    textOverflow: 'ellipsis',
    whiteSpace: 'nowrap',
  },
  // The point a link ends at, drawn as the dot of a port is, filled where a link ends there.
  dot: (size: number) => ({
    flexShrink: 0,
    boxSizing: 'border-box',
    width: size,
    height: size,
    marginInline: size / -2,
    borderRadius: '50%',
    backgroundColor: handle.fill,
    boxShadow: `inset 0 0 0 2px ${handle.ring}`,
  }),
  linked: {
    [handle.fill]: stylex.env.color.text,
    [handle.ring]: stylex.env.color.text,
  },
  // The node of a package drawn as a frame, as tall as the groups of its modules, which lie over it.
  framed: (height: number) => ({
    height,
  }),
  // The targets a framed package is written in, at the end of its header, in the quieter color, as they are read alone and its output lies beside them.
  given: {
    flexShrink: 0,
    color: stylex.env.color.mutedText,
    fontFamily: stylex.env.font.mono,
    fontSize: stylex.env.fontSize.small,
    fontWeight: 400,
  },
  // The output of a framed package, on its right edge level with its header, where its links to its destinations leave.
  headerOutput: (top: number, size: number) => ({
    position: 'absolute',
    insetBlockStart: top,
    insetInlineEnd: size / -2,
    marginInline: 0,
  }),
  // The group of a module in the frame of its package: a hairline around its title and its boxes, taking no pointer, so that a press on it reaches the frame.
  group: (x: number, y: number, width: number, height: number) => ({
    position: 'absolute',
    insetBlockStart: 0,
    insetInlineStart: 0,
    transform: `translate(${x}px, ${y}px)`,
    width,
    height,
    boxSizing: 'border-box',
    borderRadius: stylex.env.space.one,
    boxShadow: `inset 0 0 0 1px ${stylex.env.color.border}`,
    pointerEvents: 'none',
  }),
  // The title of the group of a module, its path in the mono.
  groupTitle: (height: number) => ({
    display: 'flex',
    alignItems: 'center',
    boxSizing: 'border-box',
    height,
    paddingInline: stylex.env.space.oneAndHalf,
    overflow: 'hidden',
    color: stylex.env.color.text,
    fontFamily: stylex.env.font.mono,
    fontSize: stylex.env.fontSize.small,
    textOverflow: 'ellipsis',
    whiteSpace: 'nowrap',
    // The title takes the pointer that its group lets through, as the handle the group is dragged by.
    pointerEvents: 'auto',
    cursor: 'grab',
    touchAction: 'none',
    userSelect: 'none',
  }),
  // The corner of a group, a target at its bottom right that takes the pointer its group lets through, drawn as two short strokes of the quieter color along its edges, faint until the pointer comes to it.
  corner: (size: number) => ({
    position: 'absolute',
    insetBlockEnd: 0,
    insetInlineEnd: 0,
    width: size,
    height: size,
    boxSizing: 'border-box',
    borderBlockEndColor: stylex.env.color.mutedText,
    borderBlockEndStyle: 'solid',
    borderBlockEndWidth: 2,
    borderInlineEndColor: stylex.env.color.mutedText,
    borderInlineEndStyle: 'solid',
    borderInlineEndWidth: 2,
    borderEndEndRadius: stylex.env.space.one,
    opacity: { default: 0.35, ':hover': 1 },
    cursor: 'nwse-resize',
    pointerEvents: 'auto',
    touchAction: 'none',
  }),
  // The corner of a group being sized or selected, at full strength.
  cornerShown: {
    opacity: 1,
  },
  // The label of the theorems of a module, a small capital label of a group in the mono, widely tracked, in the quieter color.
  theorems: (x: number, y: number, height: number) => ({
    position: 'absolute',
    insetBlockStart: 0,
    insetInlineStart: 0,
    transform: `translate(${x}px, ${y}px)`,
    display: 'flex',
    alignItems: 'center',
    height,
    color: stylex.env.color.mutedText,
    fontFamily: stylex.env.font.mono,
    fontSize: stylex.env.fontSize.small,
    letterSpacing: '0.08em',
    textTransform: 'uppercase',
    pointerEvents: 'none',
  }),
  // The box of a declaration a module exports, on the raised surface within a hairline, its name in the mono.
  card: (x: number, y: number, width: number, height: number) => ({
    position: 'absolute',
    insetBlockStart: 0,
    insetInlineStart: 0,
    transform: `translate(${x}px, ${y}px)`,
    display: 'flex',
    alignItems: 'center',
    boxSizing: 'border-box',
    width,
    height,
    paddingInline: stylex.env.space.one,
    borderColor: stylex.env.color.border,
    borderRadius: stylex.env.space.half,
    borderStyle: 'solid',
    borderWidth: 1,
    backgroundColor: stylex.env.color.raised,
    color: stylex.env.color.text,
    fontFamily: stylex.env.font.mono,
    fontSize: stylex.env.fontSize.small,
    cursor: 'pointer',
    // A drag of the box selects no text of it.
    userSelect: 'none',
  }),
  // The box of a type or a function, of the cloth of the editor, stuffed fabric over the tint of its kind, as the heading of its card in the palette is, its glyph in the ink of the kind before its name, as color tells what a declaration is.
  kinded: {
    gap: stylex.env.space.half,
    backgroundColor: category.tint,
    backgroundImage: `${fabric.tuck}, ${fabric.swell}, ${fabric.grain}`,
    backgroundSize: '100% 100%, 100% 100%, 120px 120px',
  },
  kindGlyph: {
    flexShrink: 0,
    color: category.ink,
  },
  // The box of a theorem, dashed and in the quieter color, as the package checks it by a test rather than exports it.
  theorem: {
    borderStyle: 'dashed',
    color: stylex.env.color.mutedText,
  },
  // The box of a declaration that needs another the library exports no box of, edged in the danger, as a refused box is.
  // The box of the selected declaration, ringed in ink, as a selected box is, so that selection rests on more than a color.
  chosen: {
    boxShadow: `0 0 0 2px ${stylex.env.color.accent}`,
  },
  needs: {
    borderColor: stylex.env.color.danger,
  },
  // The drawing of the wires in the frame of a library, over its frame and under its boxes, taking no pointer.
  references: {
    position: 'absolute',
    insetBlockStart: 0,
    insetInlineStart: 0,
    overflow: 'visible',
    pointerEvents: 'none',
  },
  // A wire from the box of a declaration to the box of one that needs it first, a hairline in the quieter color, as it carries what a declaration needs rather than a signal.
  reference: {
    fill: 'none',
    stroke: stylex.env.color.mutedText,
    strokeWidth: 1,
  },
  // The box of a declaration with members, its heading over their rows.
  membered: {
    alignItems: 'stretch',
    flexDirection: 'column',
    gap: 0,
  },
  // The heading of a box with members, as high as a box without any, its name and its glyph laid as they are there.
  cardHeading: (height: number) => ({
    display: 'flex',
    flexShrink: 0,
    alignItems: 'center',
    gap: stylex.env.space.half,
    // The hairline of the box lies over the heading.
    height: height - 1,
  }),
  // The members of a declaration in its box, one under another behind a hairline at their start, as they belong to the name over them.
  members: (padding: number) => ({
    display: 'flex',
    flexDirection: 'column',
    paddingBlock: padding,
    paddingInlineStart: stylex.env.space.one,
    borderInlineStartColor: stylex.env.color.border,
    borderInlineStartStyle: 'solid',
    borderInlineStartWidth: 1,
  }),
  // The name of a member, a row high, cut with an ellipsis where the box is too narrow for it.
  member: (height: number) => ({
    overflow: 'hidden',
    height,
    lineHeight: `${height}px`,
    textOverflow: 'ellipsis',
    whiteSpace: 'nowrap',
  }),
  // The name in the box of a declaration, cut with an ellipsis where the box is too narrow for it.
  cardName: {
    minWidth: 0,
    overflow: 'hidden',
    textOverflow: 'ellipsis',
    whiteSpace: 'nowrap',
  },
  // The frame around the boxes of the program: a dashed hairline in the quieter color, taking no pointer, so that the boxes in it stay the boxes.
  frame: (x: number, y: number, width: number, height: number) => ({
    position: 'absolute',
    insetBlockStart: 0,
    insetInlineStart: 0,
    transform: `translate(${x}px, ${y}px)`,
    width,
    height,
    boxSizing: 'border-box',
    borderColor: stylex.env.color.mutedText,
    borderRadius: stylex.env.space.oneAndHalf,
    borderStyle: 'dashed',
    borderWidth: 1.5,
    pointerEvents: 'none',
  }),
  // A link at rest, dashed in the quieter color, as it carries the program rather than a signal.
  link: {
    fill: 'none',
    stroke: stylex.env.color.mutedText,
    strokeDasharray: '4 4',
    strokeWidth: 1.5,
  },
});

/**
 * The links of the distribution, drawn in the drawing of the wires around every box and node, for the eye alone: the nodes and the dialog of the package say the same in words.
 *
 * @param layout The distribution laid out on the canvas.
 * @param obstacles The rectangle of every box, which a link goes around.
 */
export const links = EditorDef.fragment(
  (h, layout: Distribution.Layout, obstacles: ReadonlyArray<Geometry.Bounds>) =>
    layout.links.map((link) =>
      styled(h.path.key(`link:${link.key}`), styles.link).attr(
        'd',
        Geometry.wirePath(
          Geometry.wireRoute(link.from, link.to, [
            ...obstacles,
            layout.package.bounds,
            ...layout.destinations.map((destination) => destination.bounds),
          ]),
        ),
      ),
    ),
);

/** The point a link ends at on a row of a node, filled where one ends there. */
const dot = EditorDef.fragment((h, linked: boolean) =>
  styled(
    h.span.attr('aria-hidden', 'true'),
    styles.dot(Geometry.handleSize),
    linked && styles.linked,
  ),
);

/**
 * The frame around the boxes of the program and the nodes of the distribution of the design: the node of its package, named by the package and listing its modules, and the node of every destination of it. A press on the header of a node drags it, and a click on a node, or Enter, opens the dialog of the package.
 *
 * @param model What the editor holds.
 * @param layout The distribution laid out on the canvas.
 */
export const nodes = EditorDef.fragment((h, model: EditorModel, layout: Distribution.Layout) => {
  const chosen = model.design.package;
  if (chosen === undefined) return [];
  const ends = new Set(layout.links.map((link) => `${link.to.x}:${link.to.y}`));
  const isLinked = (at: { x: number; y: number }) => ends.has(`${at.x}:${at.y}`);
  const isSent = layout.destinations.length > 0;
  const targets = layout.outputs.map((target) => Distribution.targetTitles[target]);
  // A node without its rows, which the node of the package and that of a destination each give it, by its header, its title, its label for assistive technology, and whether its header holds the output of a framed package after its title, the targets it is written in and the dot its links to its destinations leave.
  const node = (
    placed: Distribution.Placed,
    glyph: ReadonlyArray<string>,
    title: string,
    label: string,
    framedOutput = false,
  ) => {
    const trailing = framedOutput
      ? [
          // One target by its name, and several by their number, which leaves room for the name of the package, as every destination names its own.
          styled(h.span.attr('title', targets.join(', ')), styles.given).children(
            targets.length === 1 ? targets.join('') : `${targets.length} targets`,
          ),
          styled(
            h.span.attr('aria-hidden', 'true'),
            styles.dot(Geometry.handleSize),
            isSent && styles.linked,
            styles.headerOutput(
              (Geometry.headerHeight - Geometry.handleSize) / 2,
              Geometry.handleSize,
            ),
          ),
        ]
      : [];
    const header = styled(h.div, styles.header(Geometry.headerHeight))
      .on(
        'pointerdown',
        (press) =>
          press.button === 0
            ? EditorMessage.PressedNode({ node: placed.node, x: press.x, y: press.y })
            : undefined,
        { capturePointer: true },
      )
      .children(
        icon(h, glyph),
        styled(h.span.attr('title', title), styles.title).children(title),
        ...trailing,
      );
    // The frame of a library opens the dialog of the package by its header alone, as a click elsewhere in it selects nothing, as one on the canvas does; every other node opens it by a click anywhere.
    const opening = framedOutput
      ? header.attr('title', 'Click to edit the package').on('click', EditorMessage.ClickedNode())
      : header;
    const shell = styled(
      h.div.key(`node:${placed.node}`).attrs({
        role: 'button',
        tabindex: '0',
        'aria-label': label,
        title: framedOutput ? undefined : 'Click to edit the package',
      }),
      styles.node(placed.bounds.x, placed.bounds.y, placed.bounds.width, Geometry.headerHeight),
      framedOutput && styles.framed(placed.bounds.height),
      model.carrying?.node === placed.node && styles.carried,
    )
      // A press on the node, where its header is not, drags no marquee and pans nothing, so that its click reaches it.
      .on('pointerdown', () => undefined)
      .on('click', framedOutput ? EditorMessage.ClickedFrame() : EditorMessage.ClickedNode())
      .on('dblclick', () => undefined)
      .on('keydown', ({ key }) => (key === 'Enter' ? EditorMessage.ClickedNode() : undefined), {
        preventDefault: true,
      });
    return {
      shell,
      // The moves and the end of a press are heard only while this node is dragged, as the header holds the pointer from the press on.
      header:
        model.carrying?.node === placed.node
          ? opening
              .on('pointermove', ({ x, y }) => EditorMessage.MovedNode({ x, y }))
              .on('pointerup', EditorMessage.ReleasedNode())
              .on('pointercancel', EditorMessage.CancelledNode())
          : opening,
    };
  };
  const at = layout.package.bounds;
  // The node of every destination of the package, with its one row, the target it takes.
  const destinationNodes = layout.destinations.map((destination) => {
    const title = Distribution.placeTitles[destination.node];
    const target = Distribution.targetTitles[destination.target];
    const destinationNode = node(
      destination,
      destination.node === 'files' ? Glyph.controls.folder : Glyph.controls.registry,
      title,
      destination.node === 'files'
        ? `Files, which take the package of ${target}`
        : `Registry ${title}, which takes the package of ${target}`,
    );
    return destinationNode.shell.children(
      destinationNode.header,
      styled(h.div, styles.rows).children(
        styled(h.div, styles.side).children(
          styled(h.div.key('target'), styles.row(Geometry.portHeight)).children(
            dot(h, true),
            styled(h.span, styles.name).children(target),
          ),
        ),
      ),
    );
  });
  // The registries the package is published to, and whether it is written to files, as the label of its node says.
  const published = layout.destinations.flatMap((destination) =>
    destination.node === 'files' ? [] : [Distribution.placeTitles[destination.node]],
  );
  const isWritten = layout.destinations.some((destination) => destination.node === 'files');
  const framed = layout.groups.length > 0;
  const packageNode = node(
    layout.package,
    Glyph.controls.package,
    chosen.name,
    `Package ${chosen.name}, ${chosen.kind === 'application' ? 'an application' : 'a library'}${
      published.length === 0
        ? ', published to no registry'
        : `, published to ${published.join(' and ')}`
    }${isWritten ? ', written to files' : ''}`,
    framed,
  );
  // The corner of the frame of a library, at its bottom right, faint until the pointer comes to it or the package is selected, which sizes the frame as it is dragged, as the corner of a group sizes the group; the frame is never smaller than its groups need.
  const sizingFrame =
    typeof model.carrying?.node === 'object' && 'sizedPackage' in model.carrying.node;
  const cornerOfFrame = styled(
    h.div
      .key('frame-corner')
      .attrs({ title: 'Drag to size the package' })
      .on(
        'pointerdown',
        (press) =>
          press.button === 0
            ? EditorMessage.PressedNode({
                node: { sizedPackage: true },
                x: press.x,
                y: press.y,
              })
            : undefined,
        { capturePointer: true },
      )
      .on('click', EditorMessage.ClickedFrame()),
    styles.corner(Geometry.handleSize),
    (sizingFrame || model.selectedPackage) && styles.cornerShown,
  );
  const frameCorner = sizingFrame
    ? cornerOfFrame
        .on('pointermove', ({ x, y }) => EditorMessage.MovedNode({ x, y }))
        .on('pointerup', EditorMessage.ReleasedNode())
        .on('pointercancel', EditorMessage.CancelledNode())
    : cornerOfFrame;
  // The module whose group would take the declaration dragged from the palette, the one under the pointer, if one is.
  const receiving =
    model.placingDeclaration !== null && model.dragged
      ? groupAt(model, toCanvas(model, model.placingDeclaration.pointer))?.path
      : undefined;
  // Whether the group of a module is being dragged by its title.
  const moduleCarried = (path: string) =>
    typeof model.carrying?.node === 'object' &&
    'module' in model.carrying.node &&
    model.carrying.node.module === path;
  // The title of the group of a module, its path, which a press drags the group by in the frame, as the header of a box drags the box; its click selects the module, which rings the group in ink.
  const groupTitle = (group: Distribution.Group) => {
    const title = styled(
      h.div
        .attr(
          'title',
          group.theory === undefined ? group.path : `${group.path} from ${group.theory}`,
        )
        .on(
          'pointerdown',
          (press) =>
            press.button === 0
              ? EditorMessage.PressedNode({ node: { module: group.path }, x: press.x, y: press.y })
              : undefined,
          { capturePointer: true },
        )
        .on('click', EditorMessage.ClickedModule({ module: group.path })),
      styles.groupTitle(Geometry.headerHeight),
    ).children(group.path);
    // The moves and the end of a press are heard only while this group is dragged, as its title holds the pointer from the press on.
    return moduleCarried(group.path)
      ? title
          .on('pointermove', ({ x, y }) => EditorMessage.MovedNode({ x, y }))
          .on('pointerup', EditorMessage.ReleasedNode())
          .on('pointercancel', EditorMessage.CancelledNode())
      : title;
  };
  // The corner of the group of a module, at its bottom right, which a press sizes the group by, its boxes laid in as many columns as its width holds; seen under the pointer and while the group is selected.
  const groupCorner = (group: Distribution.Group) => {
    const sizing =
      typeof model.carrying?.node === 'object' &&
      'sized' in model.carrying.node &&
      model.carrying.node.sized === group.path;
    const corner = styled(
      h.div
        .attrs({ title: 'Drag to size the module' })
        .on(
          'pointerdown',
          (press) =>
            press.button === 0
              ? EditorMessage.PressedNode({ node: { sized: group.path }, x: press.x, y: press.y })
              : undefined,
          { capturePointer: true },
        )
        .on('click', EditorMessage.ClickedFrame()),
      styles.corner(Geometry.handleSize),
      (sizing || selectedModuleOf(model) === group.path) && styles.cornerShown,
    );
    return sizing
      ? corner
          .on('pointermove', ({ x, y }) => EditorMessage.MovedNode({ x, y }))
          .on('pointerup', EditorMessage.ReleasedNode())
          .on('pointercancel', EditorMessage.CancelledNode())
      : corner;
  };
  // The groups of the modules of a framed package, over its frame: each a hairline with its title, the label of its theorems, and the box of every declaration it holds, whose title is its signature once a check gives it.
  const groups = layout.groups.flatMap((group) => [
    styled(
      h.div.key(`group:${group.path}`).attr('aria-hidden', 'true'),
      styles.group(group.bounds.x, group.bounds.y, group.bounds.width, group.bounds.height),
      selectedModuleOf(model) === group.path && styles.chosen,
      moduleCarried(group.path) && styles.carried,
      receiving === group.path && styles.receiving,
    ).children(groupTitle(group), groupCorner(group)),
    ...(group.theorems === undefined
      ? []
      : [
          styled(
            h.div.key(`theorems:${group.path}`).attr('aria-hidden', 'true'),
            styles.theorems(group.theorems.x, group.theorems.y, Geometry.portHeight),
          ).children('Theorems'),
        ]),
    ...group.cards.map((card) => {
      const carried =
        typeof model.carrying?.node === 'object' &&
        'declaration' in model.carrying.node &&
        model.carrying.node.declaration === card.declaration;
      // What the declaration is, by the kind the palette gives it, which colors its box; a theorem, or a declaration the palette offers not, takes no hue.
      const kind = card.theorem
        ? undefined
        : Option.getOrUndefined(Palette.findDeclaration(card.declaration))?.kind;
      const kinded = kind === 'type' || kind === 'function' ? kind : undefined;
      const heading = [
        kinded === undefined ? null : icon(h, Glyph.kinds[kinded], styles.kindGlyph),
        styled(h.span, styles.cardName).children(card.name),
      ];
      // A press on the box drags it in the group of its module, as a press on the header of a box drags the box, and its click selects it, which rings it in ink.
      const box = styled(
        h.div
          .key(`declaration:${card.declaration}`)
          .attr(
            'title',
            [
              card.title,
              ...(card.missing.length === 0
                ? []
                : [`Needs ${card.missing.join(', ')}, which the library exports no box of.`]),
              ...(card.translated ? [] : [Palette.untranslatedText]),
            ].join('\n'),
          ),
        styles.card(card.bounds.x, card.bounds.y, card.bounds.width, card.bounds.height),
        kinded !== undefined && [kindColors[kinded], styles.kinded],
        card.members.length > 0 && styles.membered,
        card.theorem && styles.theorem,
        (card.missing.length > 0 || !card.translated) && styles.needs,
        selectedDeclarationOf(model) === card.declaration && styles.chosen,
        carried && styles.carried,
      )
        .on(
          'pointerdown',
          (press) =>
            press.button === 0
              ? EditorMessage.PressedNode({
                  node: { declaration: card.declaration },
                  x: press.x,
                  y: press.y,
                })
              : undefined,
          { capturePointer: true },
        )
        .on('click', EditorMessage.ClickedDeclaration({ declaration: card.declaration }))
        .children(
          card.members.length === 0
            ? heading
            : [
                styled(h.div.key('heading'), styles.cardHeading(Distribution.cardHeight)).children(
                  heading,
                ),
                styled(h.div.key('members'), styles.members(Geometry.gridStep / 2)).children(
                  card.members.map((member) =>
                    styled(
                      h.div.key(`member:${member.declaration}`).attr('title', member.declaration),
                      styles.member(Distribution.memberHeight),
                    ).children(member.name),
                  ),
                ),
              ],
        );
      // The moves and the end of a press are heard only while this box is dragged, as it holds the pointer from the press on.
      return carried
        ? box
            .on('pointermove', ({ x, y }) => EditorMessage.MovedNode({ x, y }))
            .on('pointerup', EditorMessage.ReleasedNode())
            .on('pointercancel', EditorMessage.CancelledNode())
        : box;
    }),
  ]);
  if (framed)
    return [
      ...(layout.frame === undefined
        ? []
        : [
            styled(
              h.div.key('frame').attr('aria-hidden', 'true'),
              styles.frame(layout.frame.x, layout.frame.y, layout.frame.width, layout.frame.height),
            ),
          ]),
      packageNode.shell.children(packageNode.header, frameCorner),
      // The wires from every box to the boxes that need it, over the frame and under the boxes.
      styled(
        h.svg.key('references').attrs({ width: '1', height: '1', 'aria-hidden': 'true' }),
        styles.references,
      ).children(
        layout.references.map((reference) =>
          styled(h.path.key(`reference:${reference.key}`), styles.reference).attr(
            'd',
            Geometry.wirePath(reference.points),
          ),
        ),
      ),
      ...groups,
      ...destinationNodes,
    ];
  return [
    ...(layout.frame === undefined
      ? []
      : [
          styled(
            h.div.key('frame').attr('aria-hidden', 'true'),
            styles.frame(layout.frame.x, layout.frame.y, layout.frame.width, layout.frame.height),
          ),
        ]),
    packageNode.shell.children(
      packageNode.header,
      styled(h.div, styles.rows).children(
        styled(h.div, styles.side).children(
          layout.rows.map((row, index) =>
            row.exported === undefined
              ? styled(h.div.key(`row:${row.name}`), styles.row(Geometry.portHeight))
                  .attr(
                    'title',
                    row.theory === undefined ? row.name : `${row.name} from ${row.theory}`,
                  )
                  .children(
                    dot(h, isLinked(Distribution.rowAnchor(at, index))),
                    styled(h.span, styles.name).children(row.name),
                  )
              : // A declaration a module exports, which no wire enters, so it takes no dot and lies indented under its module, in the quieter color.
                styled(
                  h.div.key(`export:${row.exported.declaration}`),
                  styles.row(Geometry.portHeight),
                  styles.exported,
                )
                  .attr('title', row.exported.counterpart.signature)
                  .children(styled(h.span, styles.name).children(row.name)),
          ),
        ),
        styled(h.div, styles.side).children(
          layout.outputs.map((target) =>
            styled(
              h.div.key(`target:${target}`),
              styles.row(Geometry.portHeight),
              styles.output,
            ).children(
              dot(h, isSent),
              styled(h.span, styles.name).children(Distribution.targetTitles[target]),
            ),
          ),
        ),
      ),
    ),
    ...destinationNodes,
  ];
});
