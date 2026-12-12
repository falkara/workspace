import * as stylex from '@stylexjs/stylex';

import * as Distribution from '#src/Distribution';
import { EditorDef, EditorMessage, type EditorModel } from '#src/EditorDefinition';
import * as Geometry from '#src/Geometry';
import * as Glyph from '#src/Glyph';
import { styled } from '#src/Styled';
import { icon } from '#src/ViewParts';

// Relative, as StyleX finds variables by the path of the module that defines them.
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
  // The name of a row: the path of a module or the type a registry takes, in the mono, as they are measured or typed.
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
            ...layout.registries.map((registry) => registry.bounds),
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
 * The frame around the boxes of the program and the nodes of the distribution of the design: the node of its package, named by the package and listing its modules, and the node of every registry it is published to. A press on the header of a node drags it, and a click on a node, or Enter, opens the dialog of the package.
 *
 * @param model What the editor holds.
 * @param layout The distribution laid out on the canvas.
 */
export const nodes = EditorDef.fragment((h, model: EditorModel, layout: Distribution.Layout) => {
  const chosen = model.design.package;
  if (chosen === undefined) return [];
  const ends = new Set(layout.links.map((link) => `${link.to.x}:${link.to.y}`));
  const isLinked = (at: { x: number; y: number }) => ends.has(`${at.x}:${at.y}`);
  // A node without its rows, which the node of the package and that of a registry each give it, by its header, its title and its label for assistive technology.
  const node = (
    placed: Distribution.Placed,
    glyph: ReadonlyArray<string>,
    title: string,
    label: string,
  ) => {
    const header = styled(h.div, styles.header(Geometry.headerHeight))
      .on(
        'pointerdown',
        (press) =>
          press.button === 0
            ? EditorMessage.PressedNode({ node: placed.node, x: press.x, y: press.y })
            : undefined,
        { capturePointer: true },
      )
      .children(icon(h, glyph), styled(h.span.attr('title', title), styles.title).children(title));
    const shell = styled(
      h.div.key(`node:${placed.node}`).attrs({
        role: 'button',
        tabindex: '0',
        'aria-label': label,
        title: 'Click to edit the package',
      }),
      styles.node(placed.bounds.x, placed.bounds.y, placed.bounds.width, Geometry.headerHeight),
      model.carrying?.node === placed.node && styles.carried,
    )
      // A press on the node, where its header is not, drags no marquee and pans nothing, so that its click reaches it.
      .on('pointerdown', () => undefined)
      .on('click', EditorMessage.ClickedNode())
      .on('dblclick', () => undefined)
      .on('keydown', ({ key }) => (key === 'Enter' ? EditorMessage.ClickedNode() : undefined), {
        preventDefault: true,
      });
    return {
      shell,
      // The moves and the end of a press are heard only while this node is dragged, as the header holds the pointer from the press on.
      header:
        model.carrying?.node === placed.node
          ? header
              .on('pointermove', ({ x, y }) => EditorMessage.MovedNode({ x, y }))
              .on('pointerup', EditorMessage.ReleasedNode())
              .on('pointercancel', EditorMessage.CancelledNode())
          : header,
    };
  };
  const at = layout.package.bounds;
  const published = layout.registries.map((registry) => registry.node);
  const titleOf = (registry: Distribution.Node) =>
    Distribution.registries.find((found) => found.kind === registry)?.title ?? registry;
  const packageNode = node(
    layout.package,
    Glyph.controls.package,
    chosen.name,
    `Package ${chosen.name}, ${chosen.kind === 'application' ? 'an application' : 'a library'}${
      published.length === 0
        ? ', published to no registry'
        : `, published to ${published.map(titleOf).join(' and ')}`
    }`,
  );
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
                  h.div.key(`export:${row.exported.path}:${row.name}`),
                  styles.row(Geometry.portHeight),
                  styles.exported,
                )
                  .attr('title', row.exported.counterpart.signature)
                  .children(styled(h.span, styles.name).children(row.name)),
          ),
        ),
        styled(h.div, styles.side).children(
          styled(h.div.key('target'), styles.row(Geometry.portHeight), styles.output).children(
            dot(h, published.length > 0),
            styled(h.span, styles.name).children(Distribution.target),
          ),
        ),
      ),
    ),
    ...layout.registries.map((registry) => {
      const registryNode = node(
        registry,
        Glyph.controls.registry,
        titleOf(registry.node),
        `Registry ${titleOf(registry.node)}, which takes the package of ${Distribution.target}`,
      );
      return registryNode.shell.children(
        registryNode.header,
        styled(h.div, styles.rows).children(
          styled(h.div, styles.side).children(
            styled(h.div.key('target'), styles.row(Geometry.portHeight)).children(
              dot(h, true),
              styled(h.span, styles.name).children(Distribution.target),
            ),
          ),
        ),
      );
    }),
  ];
});
