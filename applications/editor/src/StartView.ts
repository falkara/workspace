import * as stylex from '@stylexjs/stylex';
import { Option } from 'effect';
import { Html } from 'effect/ui/html';
import { Button } from 'effect/ui/kit';

import { Backdrop } from '#src/Backdrop';
import { EditorDef, EditorMessage, type EditorModel } from '#src/EditorDefinition';
import * as Examples from '#src/Examples';
import * as Geometry from '#src/Geometry';
import * as Glyph from '#src/Glyph';
import { schemes } from '#src/Scheme';
import { type Tool, gitOf } from '#src/Setup';
import { type Labels, onboardingBar, sources } from '#src/SourceView';
import * as Stars from '#src/Stars';
import { styled } from '#src/Styled';
import { cardStyles, common, icon, kindColors } from '#src/ViewParts';

// Relative, as StyleX finds variables by the path of the module that defines them.
import { cardMarker, repositoryMarker } from './Card.stylex';
import { category } from './Category.stylex';

/** A text of the start screen as it arrives: faint at first and 8 pixels lower. */
const arrive = stylex.keyframes({
  from: { opacity: 0, transform: 'translateY(8px)' },
});

/** A card of the start screen as it arrives: 8 pixels lower at first and solid throughout, so that no frame shows the grid through it. */
const riseIn = stylex.keyframes({
  from: { transform: 'translateY(8px)' },
});

/** The first count of the stars of a visit as it arrives: faint at first. */
const fadeIn = stylex.keyframes({
  from: { opacity: 0 },
});

/** A new count of the stars as it rolls in: below the line at first. */
const rollIn = stylex.keyframes({
  from: { opacity: 0, transform: 'translateY(100%)' },
});

/** The count of the stars before a new one as it rolls out: above the line at last. */
const rollOut = stylex.keyframes({
  to: { opacity: 0, transform: 'translateY(-100%)' },
});

/** The star beside the count as a new count rolls in: full ink for a moment and back. */
const pulse = stylex.keyframes({
  '50%': { color: stylex.env.color.text },
});

/** The flow of a signal along a wire of a diagram, as on the canvas: its dashes move by one dash and one gap toward the input it enters. */
const flow = stylex.keyframes({
  from: { strokeDashoffset: 9 },
  to: { strokeDashoffset: 0 },
});

/** The dashes of the ghost of a box on the card Blank, marching around it by one dash and one gap. */
const march = stylex.keyframes({
  from: { strokeDashoffset: 10 },
  to: { strokeDashoffset: 0 },
});

/** An output of a run line coming out: quiet at first, then in ink. */
const light = stylex.keyframes({
  from: { color: stylex.env.color.mutedText },
  to: { color: stylex.env.color.text },
});

/** One unit of the start screen, in CSS pixels: a step of the grid of the canvas, `Geometry.gridStep`, written out as StyleX reads its value from this module alone, which `src/Editor.open.test.ts` holds to the step. The start screen is laid out on the grid, every edge of what floats on it on a line of dots, so every length of its layout below is a whole count of units. */
export const unit = 16;

/** The column of the start screen: its width in units, which never grows with the window, the space it keeps from the sides and the bottom of the window, and the least room the top row keeps above it, in CSS pixels. */
const column = { units: 82, margin: 32, room: 64 };

/** The space between the parts of the column: from the row of the cards to the bar of the sources, in units, close, so that the bar belongs to the row; and the space wished for between the question and the row, in CSS pixels, which the baseline of the question on a row of dots rounds. */
const space = { sources: 2, question: 56 };

/** How the column is centred in the height of the window, as the eye sees it: the space under the bar of the sources a tenth larger than the space over the question, `below`, each measured to what is seen rather than to the box, as the capitals of the question start about `capTop` of its size under the top of its line, and the bar, a surface, ends at its box, `inkBottom` pixels over it. */
const centring = { below: 1.1, capTop: 0.22, inkBottom: 0 };

/** Where the baseline of the question lies in its line, in ems from its top, as STIX Two Text sets a line of 1.05; measured in the browser, as CSS gives no length for a baseline. */
const baselineAt = 0.78125;

/** The size of the question, fluid with the window: 4.5 percent of its width, between 44 and 72 pixels, its line 1.05 times that. */
const question = { share: 0.045, least: 44, most: 72, line: 1.05 };

/** The size of the question in CSS, as `questionOf` works it out. */
const questionSize = `clamp(${question.least}px, ${question.share * 100}vw, ${question.most}px)`;

/** The height of the line of the question in a window of a width, in CSS pixels. */
const questionOf = (width: number): number =>
  Math.min(Math.max(width * question.share, question.least), question.most) * question.line;

/** The cards of the row, in units: the widest they are, though the full column holds six of twelve; the space between them, even so that a row of an even count of cards is symmetrical about the axis with every edge on a line of dots; their height at full size; their padding; the height of the window of a card at full size and at the least it shrinks to; the narrowest the column is before they become rows; and, as rows, the height of a row, the space between rows, and the window of a row. */
const card = {
  width: 15,
  // A card of the onboarding stands alone, so it is wider.
  toolWidth: 20,
  gap: 2,
  height: 15,
  padding: 1,
  window: 8,
  smallest: 4,
  narrowest: 52,
  row: 6,
  rowGap: 1,
  rowWindow: { width: 4, height: 2 },
};

/** The text of a card under its window, in CSS pixels: the line of its title, the line of plain words and the run line under it, each of one height and on one line, so that every line lies at the same height across the row, and the space between the lines; its height with the three lines and with its title alone; and the space between its window and its text. */
const text = { title: 24, line: 20, between: 2, lines: 24 + 2 + 20 + 2 + 20, gap: 12 };

/** The milliseconds between the outputs of a run line as they light up one after another, in step with the flow of the wires. */
const lightStep = 300;

/** The bar of the sources under the row, in units: its width, even so that it is symmetrical about the axis, its width on a window too narrow for that, and its height. */
const bar = { width: 32, compactWidth: 18, height: 3 };

/** The height of the bar of the sources, in CSS pixels. */
const sourcesHeight = bar.height * unit;

/** The space between the question and the row of the cards in a window of a width, in CSS pixels: about `space.question`, so that the baseline of the question, `baselineAt` into its line, lies a whole count of units above the top of the row, on a row of dots. */
const questionGapOf = (width: number): number => {
  const size = Math.min(Math.max(width * question.share, question.least), question.most);
  const under = (question.line - baselineAt) * size;
  return Math.round((under + space.question) / unit) * unit - under;
};

/** The space between the question and the row of the cards in CSS, as `questionGapOf` works it out. */
const questionUnder = `${questionSize} * ${question.line - baselineAt}`;
const questionGap = `calc(round(nearest, ${questionUnder} + ${space.question}px, ${unit}px) - ${questionUnder})`;

/** The height of the column at full size beside the question and the space under it, in CSS pixels. */
const full = (card.height + space.sources) * unit + sourcesHeight;

/**
 * Where the column starts, on a whole unit: where the space over the capitals of the question and the space under the words of the sources look equal, the one under a tenth larger, `centring`, and never closer to the top than the room of the top row. With the free height F the column leaves and the size S of the question, the space over the capitals is the start T and `capTop` S, and the space under the words is F, less T, and `inkBottom`; their ratio `below` gives T as (F + `inkBottom` - `below` `capTop` S) / (1 + `below`).
 */
const top = `max(${column.room}px, round(nearest, calc((100dvh - ${full + space.question - centring.inkBottom}px - ${questionSize} * ${question.line + centring.below * centring.capTop}) / ${1 + centring.below}), ${unit}px))`;

/** The top of the row of the cards, on which a row of dots of the grid of the start screen runs: under the top of the column, the line of the question and the space under it. Each part is a custom property of the start screen, `start`, as the expression written out whole is deeper than the build of the styles survives. */
const gridTop = `calc(var(--top) + var(--question-size) * ${question.line} + var(--question-gap))`;

/** The middle of the line of the question, which the living background and the grid centre their light on. */
const questionMiddle = `calc(var(--top) + var(--question-size) * ${question.line / 2})`;

/**
 * How the column is laid out in a window, every size of a surface in whole units. The cards are as wide as the column allows, up to `card.width`, a row of an odd count of them of even widths, so that the row is symmetrical about the axis; on a column narrower than `card.narrowest`, they are rows as wide as an even count of units allows. As the height runs out, the windows of the cards shrink first, a unit at a time to `card.smallest`, and only then the two lines of every example go, what it computes and its run, so that a card is never its name alone while the window holds its smallest window.
 *
 * @param width The width of the window.
 * @param height The height of the window.
 * @param count The number of cards in the row.
 * @param widest The widest a card is, in units.
 */
const layoutOf = (width: number, height: number, count: number, widest: number): Layout => {
  const room = Math.floor((width - column.margin * 2) / unit);
  const narrow = room < card.narrowest;
  const fitting = Math.min(
    widest,
    Math.floor((Math.min(room, column.units) - (count - 1) * card.gap) / count),
  );
  const cardWidth = narrow
    ? Math.floor(room / 2) * 2
    : count % 2 === 1 && fitting % 2 === 1
      ? fitting - 1
      : fitting;
  const line = questionOf(width);
  const size = line / question.line;
  const start = Math.max(
    column.room,
    Math.round(
      (height -
        full -
        space.question -
        line +
        centring.inkBottom -
        centring.below * centring.capTop * size) /
        (1 + centring.below) /
        unit,
    ) * unit,
  );
  // Before the browser has told the size of the window, all of the column shows at full size.
  const rowRoom = !Number.isFinite(height)
    ? Number.POSITIVE_INFINITY
    : height -
      column.margin -
      start -
      line -
      questionGapOf(width) -
      space.sources * unit -
      sourcesHeight;
  const heightOf = (window: number, lines: boolean) =>
    Math.ceil(
      (card.padding * 2 * unit + window * unit + text.gap + (lines ? text.lines : text.title)) /
        unit,
    );
  const sizes = [true, false].flatMap((lines) =>
    Array.from({ length: card.window - card.smallest + 1 }, (_, step) => ({
      lines,
      window: card.window - step,
    })),
  );
  const fitted = sizes.find(({ window, lines }) => heightOf(window, lines) * unit <= rowRoom) ?? {
    lines: false,
    window: card.smallest,
  };
  return {
    narrow,
    lines: narrow || fitted.lines,
    cardWidth,
    window: narrow ? card.rowWindow.height : fitted.window,
    cardHeight: narrow ? card.row : heightOf(fitted.window, fitted.lines),
    barWidth:
      room >= bar.width
        ? bar.width
        : room >= bar.compactWidth
          ? bar.compactWidth
          : Math.floor(room / 2) * 2,
    labels: room >= bar.width ? 'full' : room >= bar.compactWidth ? 'short' : 'glyphs',
  };
};

/** The fall-off of the grid of the start screen to the plain ground at its edges, strongest about the question. */
const fallOff =
  'radial-gradient(50% 50% at 50% var(--question-y, 50%), black 55%, transparent 100%)';

/**
 * The mask of the grid of the start screen: its fall-off less a hole at the resting place of every surface that lies on the grid, each card of the row and the bar of the sources as `layoutOf` lays them out, each hole half a unit less a pixel wider than the surface at every side, so that a dot on an edge or at a corner, its middle on a line the edge lies on, falls in the hole, and a dot a whole unit outside does not. Every hole is placed from the axis of the column and from the top of the row, `--grid-top`, as the grid is, so that it stays under its surface at every size of the window; a card lifted under the pointer leaves its hole where it rests.
 *
 * @param layout How the column is laid out.
 * @param count The number of cards in the row.
 */
const gridMaskOf = (layout: Layout, count: number) => {
  const margin = unit / 2 - 1;
  const rowWidth = count * layout.cardWidth + (count - 1) * card.gap;
  const rowHeight = layout.narrow
    ? count * layout.cardHeight + (count - 1) * card.rowGap
    : layout.cardHeight;
  // Each surface by its left edge from the axis, its top from the top of the row, its width and its height, in units.
  const surfaces = [
    {
      left: -layout.barWidth / 2,
      top: rowHeight + space.sources,
      width: layout.barWidth,
      height: bar.height,
    },
    ...Array.from({ length: count }, (_, index) =>
      layout.narrow
        ? {
            left: -layout.cardWidth / 2,
            top: index * (layout.cardHeight + card.rowGap),
            width: layout.cardWidth,
            height: layout.cardHeight,
          }
        : {
            left: -rowWidth / 2 + index * (layout.cardWidth + card.gap),
            top: 0,
            width: layout.cardWidth,
            height: layout.cardHeight,
          },
    ),
  ];
  const holes = surfaces.map(({ left, top, width, height }) => {
    const size = { width: width * unit + margin * 2, height: height * unit + margin * 2 };
    // A percentage of a position of a mask is of the room the layer leaves, so half of it, less half the size of the hole, puts the hole at the axis.
    return {
      position: `calc(50% + ${left * unit - margin + size.width / 2}px) calc(var(--grid-top) + ${top * unit - margin}px)`,
      size: `${size.width}px ${size.height}px`,
    };
  });
  return styles.gridMask(
    [fallOff, ...holes.map(() => 'linear-gradient(black, black)')].join(', '),
    ['0 0', ...holes.map(({ position }) => position)].join(', '),
    ['100% 100%', ...holes.map(({ size }) => size)].join(', '),
    'no-repeat',
    ['subtract', ...holes.map(() => 'add')].join(', '),
  );
};

/** How the column is laid out, by the room the window has: whether the cards are rows, the two lines of every example, and the width and the height of a card and of its window, in units. */
interface Layout {
  readonly narrow: boolean;
  readonly lines: boolean;
  readonly cardWidth: number;
  readonly cardHeight: number;
  readonly window: number;
  readonly barWidth: number;
  readonly labels: Labels;
}

/** The ghost of a box on the card Blank, in the pixels of the window of a card: half the size of a box of one port on the canvas, in its proportions. */
const ghost = { width: 64, height: 40 };

/** The styles of the start screen. Every length and color comes from `stylex.env`, save the lengths of the layout of the start screen itself. */
const styles = stylex.create({
  // The start screen: the whole window over the editor, the ground, the living background and the grid, under which the panels wait; nothing on it scrolls, as it is laid out to the height it has. It fades out over 300 milliseconds as it is left, and in as it comes back, at once where the person asks for less motion. It lies under the notifications and the menu of the file, which it opens. It says where the middle of the question lies, which the living background and the grid centre their light on.
  start: {
    '--top': top,
    '--question-size': questionSize,
    '--question-gap': questionGap,
    '--grid-top': gridTop,
    '--question-y': questionMiddle,
    position: 'fixed',
    inset: 0,
    zIndex: 2,
    overflow: 'hidden',
    backgroundColor: stylex.env.color.ground,
    color: stylex.env.color.text,
    transitionDuration: { default: '300ms', '@media (prefers-reduced-motion: reduce)': '0s' },
    transitionProperty: 'opacity, visibility',
    transitionTimingFunction: 'ease-out',
  },
  // The start screen left: faded out and unseen once it has faded, and inert, so that neither the pointer, the order of focus nor assistive technology finds it.
  startAway: {
    opacity: 0,
    visibility: 'hidden',
  },
  // The dots of the grid over the living background, across the window, falling off to the plain ground at its edges as the background does. The grid is anchored to the layout rather than to the corner of the window: a column of dots runs down the axis the column is centred on, and a row of dots along the top of the row of the cards, every dot the middle of a tile of one unit, so that every edge of what floats lies on a line of dots at every size of the window.
  grid: {
    position: 'absolute',
    inset: 0,
    pointerEvents: 'none',
    backgroundImage: `radial-gradient(${stylex.env.color.grid} 1.25px, transparent 1.25px)`,
    backgroundPosition: `50% calc(var(--grid-top) - ${unit / 2}px)`,
    backgroundSize: `${unit}px ${unit}px`,
    maskImage: fallOff,
    transitionDuration: { default: '300ms', '@media (prefers-reduced-motion: reduce)': '0s' },
    transitionProperty: 'background-position, background-size',
    transitionTimingFunction: 'ease-out',
  },
  // The grid with no dot under a surface that lies on it, every card and the bar of the sources: its fall-off less a hole at the resting place of each, half a unit wider than its edges at every side, `holesOf`, so that no dot lies on an edge or in the notch outside a rounded corner, and the first dots drawn lie whole, a unit outside every edge.
  gridMask: (image: string, position: string, size: string, repeat: string, composite: string) => ({
    maskComposite: composite,
    maskImage: image,
    maskPosition: position,
    maskRepeat: repeat,
    maskSize: size,
  }),
  // The grid as the start screen is left: gliding, as the start screen fades, to where the grid of the canvas lies, at the spacing of its dots, so that it does not jump as the canvas takes over.
  gridAt: (x: string, y: string, size: string) => ({
    backgroundPosition: `${x} ${y}`,
    backgroundSize: `${size} ${size}`,
  }),
  // The room of the column: the window less 32 pixels at its sides and its bottom, the column centred across it and starting a fifth of the way down where the height allows, `top`.
  room: {
    position: 'absolute',
    inset: 0,
    display: 'flex',
    alignItems: 'flex-start',
    justifyContent: 'center',
    paddingBlockStart: 'var(--top)',
    paddingBlockEnd: column.margin,
    paddingInline: column.margin,
    // The room takes the pointer only on its column, so that the top row over its edge stays reachable.
    pointerEvents: 'none',
  },
  // The top row of the start screen, 32 pixels off the edges of the window, on the ground with nothing behind it: the name of the editor at its start, and the button of its menu at its end.
  top: {
    position: 'absolute',
    insetBlockStart: column.margin,
    insetInline: column.margin,
    display: 'flex',
    alignItems: 'center',
    justifyContent: 'space-between',
    gap: stylex.env.space.two,
  },
  // The buttons of the theme and of the keys, side by side.
  buttons: {
    display: 'flex',
    gap: stylex.env.space.half,
  },
  // A button of the top row under the pointer: the solid wash, rather than a film over the canvas, so that no dot of the grid shows through it.
  topButton: {
    backgroundColor: { default: 'transparent', ':hover': stylex.env.color.wash },
    whiteSpace: 'nowrap',
  },
  // What the top row has room for in a wide window alone: the words of New project, and the button of the keys, which a phone has none of.
  wideOnly: {
    display: { default: 'inline-flex', '@media (max-width: 560px)': 'none' },
  },
  // What stands for the words of New project in a narrow window.
  narrowOnly: {
    display: { default: 'none', '@media (max-width: 560px)': 'inline-flex' },
  },
  // The name of the editor, the wordmark, quiet beside the question and never a second headline; no link and no button. A box of no height in the vertical middle of the row, so that the baseline of the wordmark at its bottom lies there.
  brand: {
    display: 'flex',
    alignItems: 'flex-end',
    alignSelf: 'center',
    height: 0,
    margin: 0,
  },
  // The wordmark, the one text in OpenMono, the mark of the brand: Medium at the size of body text, tracked a little open, with no ligature, its box trimmed to its baseline, so that its baseline lies on the vertical middle of the buttons at the other end of the row, the box of no height it lies in.
  wordmark: {
    color: stylex.env.color.text,
    fontFamily: stylex.env.font.wordmark,
    fontFeatureSettings: "'calt' 0, 'liga' 0, 'dlig' 0",
    fontSize: stylex.env.fontSize.body,
    fontStyle: 'normal',
    fontVariantLigatures: 'none',
    fontWeight: 500,
    letterSpacing: '0.02em',
    lineHeight: 1,
    textBox: 'trim-both cap alphabetic',
    whiteSpace: 'nowrap',
  },
  // The name of the product after the name of the company, in the quieter color, so that the company leads and the product follows.
  product: {
    color: stylex.env.color.mutedText,
  },
  // The link to the repository on GitHub, 16 pixels after the wordmark: a pill 26 pixels high, its ends fully rounded, within a hairline of the border, a boundary verified on the ground in both schemes, with no fill and its contents in the quieter color at rest, quieter than the wordmark; under the pointer the hairline and the contents rise to full ink over a film of ink, pressed the film deepens, and under the keyboard's focus the ring of the accent lies around it. Its middle lies on the middle of the x-height of the wordmark, 0.26 of the size of body text above the baseline, the bottom of the box of no height it lies in, and its target reaches 32 pixels high, 3 pixels beyond it above and below.
  repository: {
    position: 'relative',
    display: 'inline-flex',
    alignItems: 'center',
    alignSelf: 'flex-end',
    height: 26,
    marginInlineStart: 16,
    marginBlockEnd: `calc(${stylex.env.fontSize.body} * 0.26 - 13px)`,
    paddingInline: 10,
    borderRadius: 9999,
    backgroundColor: {
      default: 'transparent',
      ':hover': `color-mix(in oklch, ${stylex.env.color.text} 8%, transparent)`,
      ':active': `color-mix(in oklch, ${stylex.env.color.text} 14%, transparent)`,
    },
    boxShadow: {
      default: `inset 0 0 0 1px ${stylex.env.color.border}`,
      ':hover': `inset 0 0 0 1px ${stylex.env.color.text}`,
    },
    color: { default: stylex.env.color.mutedText, ':hover': stylex.env.color.text },
    fontSize: stylex.env.fontSize.small,
    lineHeight: 1,
    textDecoration: 'none',
    whiteSpace: 'nowrap',
    outlineColor: stylex.env.color.accent,
    outlineOffset: 2,
    outlineStyle: { default: 'none', ':focus-visible': 'solid' },
    outlineWidth: 2,
    '::after': { content: "''", position: 'absolute', inset: '-3px 0' },
  },
  // The mark of GitHub, as GitHub draws it, filled in one color.
  githubMark: {
    flexShrink: 0,
    fill: 'currentColor',
  },
  // The hairline between the mark and the star, as high as the glyphs, 6 pixels from each, so that the pill reads as GitHub, then the star and its count, in the color of the outline of the pill and rising to ink with it; it drops with the star on a narrow window.
  repositoryDivider: {
    flexShrink: 0,
    width: 1,
    height: 14,
    marginInline: 6,
    backgroundColor: {
      default: stylex.env.color.border,
      [stylex.when.ancestor(':hover', repositoryMarker)]: stylex.env.color.text,
    },
    display: { default: 'block', '@media (max-width: 420px)': 'none' },
  },
  // The star, in the line of the glyphs of the editor, filled while the link is pointed at; it drops second on a narrow window.
  star: {
    flexShrink: 0,
    fill: { default: 'none', [stylex.when.ancestor(':hover', repositoryMarker)]: 'currentColor' },
    stroke: 'currentColor',
    strokeLinejoin: 'round',
    strokeWidth: 1.5,
    display: { default: 'block', '@media (max-width: 420px)': 'none' },
  },
  // The star giving one brief pulse to full ink and back as a new count rolls in. Every motion of the count takes the 300 milliseconds of `Stars.rollDuration`, which StyleX cannot import.
  starPulse: {
    animationName: { default: pulse, '@media (prefers-reduced-motion: reduce)': 'none' },
    animationDuration: '300ms',
    animationTimingFunction: 'ease-in-out',
  },
  // The label after the star, 4 pixels after it, a line high, which clips a count rolling in or out: the count in the mono with figures of one width, or the word Star in the sans where none is known; it drops first on a narrow window.
  starLabel: {
    position: 'relative',
    display: { default: 'inline-block', '@media (max-width: 560px)': 'none' },
    height: '1em',
    marginInlineStart: 4,
    overflow: 'hidden',
    fontFamily: stylex.env.font.mono,
    fontVariantNumeric: 'tabular-nums',
    whiteSpace: 'nowrap',
    transitionDuration: {
      default: '300ms',
      '@media (prefers-reduced-motion: reduce)': '0s',
    },
    transitionProperty: 'width',
    transitionTimingFunction: 'cubic-bezier(0.2, 0, 0, 1)',
  },
  // The width of the count, as many widths of a figure of the mono as it has characters, so that the pill follows it toward its end as it rolls, the wordmark before it unmoved.
  starLabelWidth: (characters: number) => ({ width: `${characters}ch` }),
  // The word Star where no count is known, in the sans.
  starWord: {
    fontFamily: stylex.env.font.sans,
  },
  // A count in the label: the first of a visit fading in, a later one rolling in from below, and the one before rolling up and out over it.
  starCount: {
    display: 'block',
  },
  starCountFading: {
    animationName: { default: fadeIn, '@media (prefers-reduced-motion: reduce)': 'none' },
    animationDuration: '200ms',
  },
  starCountRolling: {
    animationName: { default: rollIn, '@media (prefers-reduced-motion: reduce)': 'none' },
    animationDuration: '300ms',
    animationTimingFunction: 'cubic-bezier(0.2, 0, 0, 1)',
  },
  starCountLeaving: {
    position: 'absolute',
    insetBlockStart: 0,
    insetInlineStart: 0,
    animationName: { default: rollOut, '@media (prefers-reduced-motion: reduce)': 'none' },
    animationDuration: '300ms',
    animationFillMode: 'forwards',
    animationTimingFunction: 'cubic-bezier(0.2, 0, 0, 1)',
  },
  // The column: every part centred on its one axis, 66 units wide at most whatever the window, so that a large window leaves more calm ground around it. No container is drawn behind it.
  column: {
    display: 'flex',
    flexDirection: 'column',
    alignItems: 'center',
    width: column.units * unit,
    maxWidth: '100%',
    maxHeight: '100%',
    minHeight: 0,
    color: stylex.env.color.text,
    pointerEvents: 'auto',
  },
  // The column while the onboarding stands in its place, so that its parts arrive once it is drawn.
  columnWaiting: {
    display: 'none',
  },
  // The question, the one thing on the screen set at a size of its own: fluid with the window between 44 and 72 pixels, on one line, in the serif at a regular weight, slightly tight, in full ink, with the kerning and the ligatures of the face.
  headline: {
    flexShrink: 0,
    margin: 0,
    marginBlockEnd: 'var(--question-gap)',
    color: stylex.env.color.text,
    fontFamily: stylex.env.font.serif,
    fontKerning: 'normal',
    fontOpticalSizing: 'auto',
    fontSize: questionSize,
    fontVariantLigatures: 'common-ligatures',
    fontWeight: 500,
    letterSpacing: '-0.015em',
    lineHeight: question.line,
    textAlign: 'center',
    whiteSpace: 'nowrap',
  },
  // The one word of the question in the true italic of the serif, of the same weight and color; a little room after it, the correction of the italic before the upright question mark.
  emphasis: {
    fontStyle: 'italic',
    paddingInlineEnd: '0.04em',
  },
  // The line of the sources under the row, centred, the last and quietest thing in the column.
  others: {
    display: 'flex',
    flexShrink: 0,
    justifyContent: 'center',
    maxWidth: '100%',
    marginBlockStart: space.sources * unit,
  },
  // A part of the start screen as it arrives, rising 8 pixels, the question first over 200 milliseconds, then the cards of the row about 40 milliseconds apart and the line of the sources, the whole sequence within 500 milliseconds; a text fades in as it rises, and a card rises solid, so that no frame shows the grid through it; at once where the person asks for less motion.
  arriving: {
    animationDuration: { default: '180ms', '@media (prefers-reduced-motion: reduce)': '0s' },
    animationFillMode: 'backwards',
    animationName: arrive,
    animationTimingFunction: 'ease-out',
  },
  arrivingSurface: {
    animationName: riseIn,
  },
  arrivingFirst: {
    animationDuration: { default: '200ms', '@media (prefers-reduced-motion: reduce)': '0s' },
  },
  after0: { animationDelay: '0ms' },
  after1: { animationDelay: { default: '60ms', '@media (prefers-reduced-motion: reduce)': '0s' } },
  after2: { animationDelay: { default: '120ms', '@media (prefers-reduced-motion: reduce)': '0s' } },
  after3: { animationDelay: { default: '160ms', '@media (prefers-reduced-motion: reduce)': '0s' } },
  after4: { animationDelay: { default: '200ms', '@media (prefers-reduced-motion: reduce)': '0s' } },
  after5: { animationDelay: { default: '240ms', '@media (prefers-reduced-motion: reduce)': '0s' } },
  after6: { animationDelay: { default: '280ms', '@media (prefers-reduced-motion: reduce)': '0s' } },
  after7: { animationDelay: { default: '300ms', '@media (prefers-reduced-motion: reduce)': '0s' } },
  // The cards of the row side by side, Blank and Package first, 2 units apart, as wide as the cards, so that the row is centred on the axis of the column.
  examples: {
    display: 'flex',
    flexShrink: 0,
    justifyContent: 'center',
    gap: card.gap * unit,
  },
  // On a window too narrow for the cards side by side, they are rows, one under another, a unit apart.
  examplesNarrow: {
    flexDirection: 'column',
    gap: card.rowGap * unit,
  },
  // A card of the row: its window on top, then its title, what it computes and its run, a unit inside its edge, its width and its height whole counts of units, `cardAt`, so that its edges lie on lines of dots.
  example: {
    position: 'relative',
    display: 'flex',
    flexDirection: 'column',
    gap: text.gap,
    flexGrow: 0,
    flexShrink: 0,
    boxSizing: 'border-box',
    minWidth: 0,
    padding: card.padding * unit,
    overflow: 'hidden',
  },
  cardAt: (width: string, height: string) => ({ width, height }),
  // A card as a row: a small window at its start, a unit inside its edge, and its text beside it.
  exampleNarrow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
    paddingBlock: card.padding * unit - text.gap,
  },
  // The text of a card on three lines of fixed heights, its title, its line of plain words and its run line or the hints of Blank, so that every line lies at the same height in every card of the row and none wraps.
  text: {
    display: 'flex',
    flexDirection: 'column',
    flexGrow: 1,
    gap: text.between,
    minWidth: 0,
  },
  // The line of the title of a card, which it has to itself.
  exampleHead: {
    display: 'flex',
    flexShrink: 0,
    height: text.title,
    minWidth: 0,
  },
  // The title of a card, in the serif at the step of the headings, on one line.
  title: {
    overflow: 'hidden',
    fontFamily: stylex.env.font.serif,
    fontSize: stylex.env.fontSize.heading,
    fontWeight: 600,
    letterSpacing: '-0.01em',
    lineHeight: `${text.title}px`,
    textOverflow: 'ellipsis',
    whiteSpace: 'nowrap',
  },
  // A line of a card under its title, of one height, on one line, cut with an ellipsis where the card is too narrow for it, never wrapped.
  line: {
    flexShrink: 0,
    height: text.line,
    overflow: 'hidden',
    lineHeight: `${text.line}px`,
    textOverflow: 'ellipsis',
    whiteSpace: 'nowrap',
  },
  // What a card gives in plain words, small and quiet.
  summary: {
    color: stylex.env.color.mutedText,
    fontSize: stylex.env.fontSize.small,
  },
  // The run line of an example, in the mono: its inputs and the arrow quiet, its outputs in ink, more space about the arrow than between the values, so that the inputs and the outputs read as two groups.
  run: {
    display: 'flex',
    flexWrap: 'nowrap',
    gap: '0.6ch',
    color: stylex.env.color.mutedText,
    fontFamily: stylex.env.font.mono,
    fontSize: stylex.env.fontSize.small,
    fontVariantNumeric: 'tabular-nums',
  },
  arrow: {
    marginInline: '0.5ch',
  },
  // The line of plain words of the card Blank, which has no run line under it and so takes the two lines of the words and the run, cut with an ellipsis after the second.
  twoLines: {
    display: '-webkit-box',
    height: text.line * 2 + text.between,
    WebkitBoxOrient: 'vertical',
    WebkitLineClamp: 2,
    whiteSpace: 'normal',
  },
  // An output of a run line, in ink; under the pointer or focus on its card it comes out after the ones before it, in step with the flow of the wires, and stays in ink where the person asks for less motion.
  output: {
    color: stylex.env.color.text,
    animationDuration: '240ms',
    animationFillMode: 'backwards',
    animationName: {
      default: 'none',
      [stylex.when.ancestor(':hover', cardMarker)]: light,
      [stylex.when.ancestor(':focus-visible', cardMarker)]: light,
      '@media (prefers-reduced-motion: reduce)': 'none',
    },
    animationTimingFunction: 'ease-out',
  },
  outputAt: (delay: string) => ({ animationDelay: delay }),
  // Open, with its arrow, in ink at the top corner of the window of a card, which comes in under the pointer and under focus; at once where the person asks for less motion.
  openHint: {
    position: 'absolute',
    insetInlineEnd: 24,
    insetBlockStart: 22,
    display: 'flex',
    alignItems: 'center',
    gap: stylex.env.space.half,
    color: stylex.env.color.text,
    fontSize: stylex.env.fontSize.small,
    fontWeight: 600,
    opacity: {
      default: 0,
      [stylex.when.ancestor(':hover', cardMarker)]: 1,
      [stylex.when.ancestor(':focus-visible', cardMarker)]: 1,
    },
    transitionDuration: { default: '150ms', '@media (prefers-reduced-motion: reduce)': '0s' },
    transitionProperty: 'opacity',
  },
  // The window of a card onto the canvas: a unit inside its card, as wide as the card less a unit at each side and a whole count of units high, `windowAt`, the same in every card, so that its edges lie on lines of dots; the ground with the grid of the canvas at its step, its dots in register with the dots around the card, as if the card had a window in it. Its diagram is scaled to fit it within its padding, as large as the window allows, its proportions kept, with room at its sides for the marks of its inputs and its output; it shrinks a unit at a time as the window runs out of height.
  // Its dots are drawn half a unit inside its edge alone, within an edge of no color, so that no part of a dot lies on its edge and the first dots lie a whole unit in from it on every side.
  window: {
    display: 'flex',
    flexShrink: 0,
    boxSizing: 'border-box',
    borderColor: 'transparent',
    borderStyle: 'solid',
    borderWidth: unit / 2,
    paddingBlock: 14 - unit / 2,
    paddingInline: 24 - unit / 2,
    borderRadius: 10,
    backgroundColor: 'transparent',
    backgroundImage: `radial-gradient(${stylex.env.color.grid} 1.25px, transparent 1.25px), linear-gradient(${stylex.env.color.ground}, ${stylex.env.color.ground})`,
    backgroundClip: 'padding-box, border-box',
    backgroundOrigin: 'border-box, border-box',
    backgroundPosition: `-${unit / 2}px -${unit / 2}px, 0 0`,
    backgroundSize: `${unit}px ${unit}px, 100% 100%`,
  },
  windowAt: (height: string) => ({ height }),
  // The window of a card as a row: 4 units by 2 at its start, a unit inside its edge.
  windowNarrow: {
    alignSelf: 'flex-start',
    width: card.rowWindow.width * unit,
    marginBlockStart: text.gap,
    paddingBlock: 0,
    paddingInline: 0,
  },
  thumbnail: {
    display: 'block',
    width: '100%',
    height: '100%',
    overflow: 'visible',
  },
  // A box of a diagram, as on the canvas: filled with the tint of a box, clearly off the ground of the window, edged thinly in its ink, a dot at each of its ports; the output box, where the result comes out, edged at full strength and the others more lightly.
  miniFill: {
    fill: category.tint,
    stroke: category.ink,
    strokeOpacity: 0.55,
    strokeWidth: 1,
    vectorEffect: 'non-scaling-stroke',
  },
  miniOutput: {
    strokeOpacity: 1,
    strokeWidth: 1.75,
  },
  miniPort: {
    fill: category.ink,
  },
  // A wire of a diagram, in the quieter ink with rounded turns, clearly seen, as a wire at rest on the canvas is; under the pointer or focus on its card it flows as the wires of a running design do, from the inputs to the outputs, and stays whole where the person asks for less motion.
  miniWire: {
    fill: 'none',
    stroke: stylex.env.color.mutedText,
    strokeLinecap: 'round',
    strokeLinejoin: 'round',
    strokeWidth: 1.75,
    vectorEffect: 'non-scaling-stroke',
    strokeDasharray: {
      default: 'none',
      [stylex.when.ancestor(':hover', cardMarker)]: '5 4',
      [stylex.when.ancestor(':focus-visible', cardMarker)]: '5 4',
      '@media (prefers-reduced-motion: reduce)': 'none',
    },
    animationDuration: '600ms',
    animationIterationCount: 'infinite',
    animationName: {
      default: 'none',
      [stylex.when.ancestor(':hover', cardMarker)]: flow,
      [stylex.when.ancestor(':focus-visible', cardMarker)]: flow,
      '@media (prefers-reduced-motion: reduce)': 'none',
    },
    animationTimingFunction: 'linear',
  },
  // The mark of where a design starts and ends, "in" beside its input boxes and "out" beside its output box, in the mono, tiny and quiet; its size is set in the units of the drawing, so that it reads at one size in every window.
  mark: {
    fill: stylex.env.color.mutedText,
    fontFamily: stylex.env.font.mono,
  },
  // The ghost of a box on the card Blank: a rounded rectangle in dashes in the quieter color with a plus at its centre, whose dashes march around it under the pointer or focus and stay still where the person asks for less motion.
  ghost: {
    display: 'block',
    maxWidth: '100%',
    maxHeight: '100%',
    margin: 'auto',
    overflow: 'visible',
    fill: 'none',
    stroke: stylex.env.color.mutedText,
    strokeLinecap: 'round',
    strokeWidth: 1.5,
  },
  ghostEdge: {
    strokeDasharray: '6 4',
    animationDuration: '700ms',
    animationIterationCount: 'infinite',
    animationName: {
      default: 'none',
      [stylex.when.ancestor(':hover', cardMarker)]: march,
      [stylex.when.ancestor(':focus-visible', cardMarker)]: march,
      '@media (prefers-reduced-motion: reduce)': 'none',
    },
    animationTimingFunction: 'linear',
  },
  // The mark of the state of a tool before its words, in the line of them: a ring that turns while the tool is looked for, and then a glyph in a circle in the color of the state, the glyph telling it without the color too.
  state: {
    display: 'inline-block',
    marginInlineEnd: 6,
    color: stylex.env.color.mutedText,
    verticalAlign: '-3px',
  },
  stateGlyph: {
    display: 'block',
  },
  stateAvailable: {
    color: stylex.env.color.proved,
  },
  stateUnavailable: {
    color: stylex.env.color.danger,
  },
  // The button of a tool at the end of the line of its title, as small as the line allows, its target 32 pixels high.
  resolve: {
    position: 'relative',
    height: 24,
    marginBlock: (text.title - 24) / 2,
    marginInlineStart: 'auto',
    paddingBlock: 0,
    paddingInline: 10,
    backgroundColor: {
      default: stylex.env.color.tint,
      ':hover': `color-mix(in oklch, ${stylex.env.color.text} 8%, ${stylex.env.color.tint})`,
    },
    fontSize: stylex.env.fontSize.small,
    '::before': {
      content: '""',
      position: 'absolute',
      insetBlock: -4,
      insetInline: 0,
    },
  },
  // The history of a tool that is there: whole, in ink.
  graphPresent: {
    stroke: stylex.env.color.text,
  },
  // A line of the history of a tool that is not there, in dashes, as the ghosts of Blank and Package are drawn.
  graphAbsent: {
    strokeDasharray: '6 4',
  },
  // A line of the history while the tool is looked for, whose dashes march and stay still where the person asks for less motion.
  graphLooking: {
    animationDuration: '700ms',
    animationIterationCount: 'infinite',
    animationName: { default: march, '@media (prefers-reduced-motion: reduce)': 'none' },
    animationTimingFunction: 'linear',
  },
  // The history in the small window of a row, 24 pixels high within its 32, its lines as thick as in the large one.
  graphNarrow: {
    height: 24,
    maxHeight: 'none',
    marginBlock: -4,
  },
  graphLine: {
    vectorEffect: 'non-scaling-stroke',
  },
  // A commit of the history, filled with the ground of the window, so that no line shows through it.
  graphCommit: {
    fill: stylex.env.color.ground,
  },
  // The card of a tool in the settings, a row on the surface of the dialog itself.
  settingsRow: {
    display: 'flex',
    flexGrow: 1,
    alignItems: 'center',
    gap: text.gap,
    minWidth: 0,
  },
});

/** The delays of the parts of the start screen in the order they arrive: the question, the cards of the row, and last the line of the sources. */
const after = [
  styles.after0,
  styles.after1,
  styles.after2,
  styles.after3,
  styles.after4,
  styles.after5,
  styles.after6,
  styles.after7,
];

/** The size of the marks "in" and "out" of a miniature, in CSS pixels at the full window of a card, and the inner size of that window, by which the drawing is scaled into it. */
const markSize = 9;

/** The inner size of the window of a card, within its padding, which the drawing is scaled into, in CSS pixels. */
const innerOf = (layout: Layout) => ({
  width: (layout.cardWidth - card.padding * 2) * unit - 48,
  height: layout.window * unit - 28,
});

/** The miniature of an example, drawn from its design: every wire in the quieter ink on the route the canvas gives it, and every box filled with the tint of a box, edged thinly in its ink with a dot at each port, the output box at full strength and the others quieter; where it is marked, "in" beside its input boxes and "out" beside its output box. */
const miniature = EditorDef.fragment((h, example: Examples.Example, layout: Layout) => {
  const { viewBox } = example.thumbnail;
  const marked = !layout.narrow;
  const inner = innerOf(layout);
  // The units of the drawing in a CSS pixel of the window, as it is scaled to fit it on its tighter axis.
  const scale = Math.max(viewBox.width / inner.width, viewBox.height / inner.height);
  return styled(
    h.svg.attrs({
      'aria-hidden': 'true',
      viewBox: `${viewBox.x} ${viewBox.y} ${viewBox.width} ${viewBox.height}`,
    }),
    styles.thumbnail,
  ).children(
    example.thumbnail.wires.map((path, index) =>
      styled(h.path.key(`wire:${index}`).attr('d', path), styles.miniWire),
    ),
    marked
      ? example.thumbnail.boxes.flatMap(({ bounds, input, output }, index) =>
          input || output
            ? [
                styled(
                  h.svgText.key(`mark:${index}`).attrs({
                    x: String(
                      input
                        ? bounds.x - markSize * scale * 0.5
                        : bounds.x + bounds.width + markSize * scale * 0.5,
                    ),
                    y: String(bounds.y + bounds.height / 2),
                    'font-size': String(markSize * scale),
                    'text-anchor': input ? 'end' : 'start',
                    'dominant-baseline': 'central',
                  }),
                  styles.mark,
                ).children(input ? 'in' : 'out'),
              ]
            : [],
        )
      : [],
    example.thumbnail.boxes.map(({ bounds, ports, output }, index) =>
      styled(h.g.key(`box:${index}`), kindColors.box).children(
        styled(
          h.rect.attrs({
            x: String(bounds.x),
            y: String(bounds.y),
            width: String(bounds.width),
            height: String(bounds.height),
            rx: '10',
          }),
          styles.miniFill,
          output && styles.miniOutput,
        ),
        ports.map(({ x, y }, port) =>
          styled(
            h.circle.key(`port:${port}`).attrs({ cx: String(x), cy: String(y), r: '5' }),
            styles.miniPort,
          ),
        ),
      ),
    ),
  );
});

/** One stream of a run line: its label where it has one, then its values. */
const runStream = (stream: Examples.RunStream) => [
  ...Option.match(stream.label, { onNone: () => [], onSome: (label) => [`${label}:`] }),
  ...stream.values,
];

/** The run line of an example: its inputs, the arrow and its outputs, the outputs in ink, each coming out after the one before it under the pointer or focus on its card. */
const runLine = EditorDef.fragment((h, line: Examples.RunLine) =>
  styled(h.span.attr('aria-hidden', 'true'), styles.line, styles.run).children(
    runStream(line.input).map((value, index) => h.span.key(`in:${index}`).children(value)),
    styled(h.span.key('arrow'), styles.arrow).children('→'),
    runStream(line.output).map((value, index) =>
      styled(
        h.span.key(`out:${index}`),
        styles.output,
        styles.outputAt(`${index * lightStep}ms`),
      ).children(value),
    ),
  ),
);

/** The parts of a card of the row: its window, and its text, a title on its line alone, a line of plain words, and what lies under it. */
interface CardParts {
  readonly key: string;
  readonly label: string;
  readonly title: string | undefined;
  readonly press: EditorMessage;
  readonly window: ReturnType<typeof miniature>;
  readonly titled: string;
  readonly words: string;
  readonly under: ReadonlyArray<ReturnType<typeof runLine>>;
  /** The mark before its words, which the card of a tool says its state by, the words then announced as they change. */
  readonly mark?: ReturnType<typeof runLine>;
  /** The button at the end of the line of its title, which the card of a tool to resolve has. */
  readonly action?: ReturnType<typeof resolveButton> | undefined;
}

/** The button Resolve of Git, unavailable on this machine, which does nothing yet. */
const resolveButton = EditorDef.fragment((h) =>
  styled(
    Button(h, {
      element: h.button.key('resolve'),
      onPress: EditorMessage.ClickedResolveGit(),
    }),
    common.button,
    styles.resolve,
  ).children('Resolve'),
);

/** What lies in a card: its window, a whole count of units high and the same in every card of a row; its title in the serif, with its button at the end of the line where it has one; and its line of plain words, after its mark where it has one, and what lies under it, as the room allows. */
const cardInside = EditorDef.fragment(
  (
    h,
    parts: Pick<CardParts, 'window' | 'titled' | 'words' | 'under' | 'mark' | 'action'>,
    shown: Pick<Layout, 'narrow' | 'lines' | 'window'>,
  ) => [
    styled(
      h.span.key('window'),
      styles.window,
      styles.windowAt(`${shown.window * unit}px`),
      shown.narrow && styles.windowNarrow,
    ).children(parts.window),
    styled(h.span.key('text'), styles.text).children(
      styled(h.span, styles.exampleHead).children(
        styled(h.span, styles.title).children(parts.titled),
        parts.action === undefined ? [] : [parts.action],
      ),
      shown.lines
        ? [
            styled(
              parts.mark === undefined ? h.span : h.span.attr('role', 'status'),
              styles.line,
              styles.summary,
              parts.under.length === 0 && styles.twoLines,
            ).children(parts.mark === undefined ? [] : [parts.mark], parts.words),
            ...parts.under,
          ]
        : [],
    ),
  ],
);

/** The card Blank, the first stop of the start screen, which takes the focus as the onboarding is left. */
export const firstCard = Html.ref('firstCard', 'button');

/** A card of the row, one button, its width and its height whole counts of units, so that its edges lie on lines of dots: what lies in it, `cardInside`; and Open with its arrow at the top corner of its window, which comes in under the pointer and under focus. On a narrow window, a row of a small window and its text. */
const rowCard = EditorDef.fragment(
  (h, parts: CardParts, number: number, shown: Layout, arriving: boolean) =>
    styled(
      Button(h, {
        element: number === 0 ? h.button.key(parts.key).ref(firstCard) : h.button.key(parts.key),
        onPress: parts.press,
      }).attrs({
        'aria-label': parts.label,
        title: parts.title,
      }),
      cardStyles.card,
      styles.example,
      shown.narrow && styles.exampleNarrow,
      styles.cardAt(`${shown.cardWidth * unit}px`, `${shown.cardHeight * unit}px`),
      cardMarker,
      arriving && styles.arriving,
      arriving && styles.arrivingSurface,
      arriving && (after[Math.min(number + 1, after.length - 2)] ?? null),
    ).children(
      ...cardInside(h, parts, shown),
      shown.narrow
        ? []
        : [
            styled(h.span.key('open').attr('aria-hidden', 'true'), styles.openHint).children(
              'Open',
              icon(h, Glyph.controls.open),
            ),
          ],
    ),
);

/** The card Blank, first in the row: the empty grid in its window with the ghost of one box and a plus at its centre, whose dashes march under the pointer or focus, and under its title an invitation on the two lines the examples give their words and their runs; it leaves the start screen for a blank canvas, as Escape does. */
const blankCard = EditorDef.fragment((h, shown: Layout, arriving: boolean) =>
  rowCard(
    h,
    {
      key: 'blank',
      label: 'Blank: An empty canvas',
      title: undefined,
      press: EditorMessage.ClickedStartOwn(),
      window: styled(
        h.svg.attrs({
          viewBox: `0 0 ${ghost.width} ${ghost.height}`,
          width: String(ghost.width),
          height: String(ghost.height),
          'aria-hidden': 'true',
        }),
        styles.ghost,
      ).children(
        styled(
          h.rect.attrs({
            x: '0.75',
            y: '0.75',
            width: String(ghost.width - 1.5),
            height: String(ghost.height - 1.5),
            rx: '8',
          }),
          styles.ghostEdge,
        ),
        h.path.attr(
          'd',
          `M${ghost.width / 2 - 6} ${ghost.height / 2}h12M${ghost.width / 2} ${ghost.height / 2 - 6}v12`,
        ),
      ),
      titled: 'Blank',
      words: 'Unleash your creativity or just wander around. No pressure!',
      under: [],
    },
    0,
    shown,
    arriving,
  ),
);

/** The card Package, second in the row: in its window the ghost of the frame of a package, its header and one module in it, drawn as the ghost of Blank is; under its title what a package is in plain words; it leaves the start screen for a library of one empty module, ready to rename and fill, whose properties say how it ships. */
const packageCard = EditorDef.fragment((h, shown: Layout, arriving: boolean) =>
  rowCard(
    h,
    {
      key: 'package',
      label: 'Package: A library or an application to publish, with one module to fill',
      title: undefined,
      press: EditorMessage.ClickedStartPackage(),
      window: styled(
        h.svg.attrs({
          viewBox: `0 0 ${ghost.width} ${ghost.height}`,
          width: String(ghost.width),
          height: String(ghost.height),
          'aria-hidden': 'true',
        }),
        styles.ghost,
      ).children(
        // The frame of the package and the line under its header.
        styled(
          h.rect.attrs({
            x: '0.75',
            y: '0.75',
            width: String(ghost.width - 1.5),
            height: String(ghost.height - 1.5),
            rx: '8',
          }),
          styles.ghostEdge,
        ),
        h.path.attr('d', `M1 11h${ghost.width - 2}`),
        // The group of its one module.
        styled(
          h.rect.attrs({ x: '8', y: '17', width: String(ghost.width - 16), height: '16', rx: '4' }),
          styles.ghostEdge,
        ),
      ),
      titled: 'Package',
      words: 'A library or an application to publish.',
      under: [],
    },
    1,
    shown,
    arriving,
  ),
);

/** A card of an example: its miniature, marked where it starts and ends, which shows the size of its design; its title; what it computes in plain words; and its run line. Its name is its title, what it computes and its description, which is its title for the pointer too, and a press opens it as its file would open. */
const exampleCard = EditorDef.fragment(
  (h, example: Examples.Example, number: number, shown: Layout, arriving: boolean) =>
    rowCard(
      h,
      {
        key: example.name,
        label: Examples.labelOf(example),
        title: example.description,
        press: EditorMessage.ChoseExample({ name: example.name }),
        window: miniature(h, example, shown),
        titled: example.title,
        words: example.summary,
        under: Option.match(example.line, {
          onNone: () => [],
          onSome: (line) => [runLine(h, line)],
        }),
      },
      number + 2,
      shown,
      arriving,
    ),
);

/** The size of the history of Git as it is drawn in the window of its card, in CSS pixels. */
const graph = { width: 96, height: 56 };

/** The history of a repository, a branch that leaves its line and comes back to it, which says by its form whether Git is there: whole and in ink where it is, in quiet dashes where it is not, and marching while the editor looks for it. */
const history = EditorDef.fragment((h, state: Tool['state'], narrow: boolean) =>
  styled(
    h.svg.attrs({
      viewBox: `0 0 ${graph.width} ${graph.height}`,
      width: String(graph.width),
      height: String(graph.height),
      'aria-hidden': 'true',
    }),
    styles.ghost,
    state === 'available' && styles.graphPresent,
    narrow && styles.graphNarrow,
  ).children(
    ['M10 42h76', 'M10 42c12 0 10-28 22-28h32c12 0 10 28 22 28'].map((path, index) =>
      styled(
        h.path.key(`line:${index}`).attr('d', path),
        styles.graphLine,
        state !== 'available' && styles.graphAbsent,
        state === 'looking' && styles.graphLooking,
      ),
    ),
    [
      ['10', '42'],
      ['48', '42'],
      ['86', '42'],
      ['48', '14'],
    ].map(([cx, cy], index) =>
      styled(
        h.circle.key(`commit:${index}`).attrs({ cx, cy, r: '5' }),
        styles.graphLine,
        styles.graphCommit,
      ),
    ),
  ),
);

/** What lies in the card of Git, in the onboarding and in the settings alike: its history; its name, with Resolve beside it where it is unavailable, the one state a person can change; what the editor says of it after the mark of its state; and its version where it is available. */
const gitInside = EditorDef.fragment(
  (h, model: EditorModel, shown: Pick<Layout, 'narrow' | 'lines' | 'window'>) => {
    const { state, words, version } = gitOf(model);
    return cardInside(
      h,
      {
        window: history(h, state, shown.narrow),
        titled: 'Git',
        words,
        under:
          version === null
            ? []
            : [
                styled(h.span, styles.line, styles.run).children(
                  'git',
                  styled(h.span.attr('aria-hidden', 'true'), styles.arrow).children('→'),
                  styled(h.span, styles.output).children(version),
                ),
              ],
        mark:
          state === 'looking'
            ? styled(h.span.attr('aria-hidden', 'true'), common.spinner, styles.state)
            : styled(
                h.span.attr('aria-hidden', 'true'),
                styles.state,
                state === 'available' && styles.stateAvailable,
                state === 'unavailable' && styles.stateUnavailable,
              ).children(icon(h, Glyph.controls[state], styles.stateGlyph)),
        action: state === 'unavailable' ? resolveButton(h) : undefined,
      },
      shown,
    );
  },
);

/** The card of Git as a row of the settings. */
export const gitRow = EditorDef.fragment((h, model: EditorModel) =>
  styled(h.div.key('git'), styles.settingsRow).children(
    gitInside(h, model, { narrow: true, lines: true, window: card.rowWindow.height }),
  ),
);

/** The one question of a column of the start screen, its word in the italic of the serif, which arrives before all else. */
const headline = EditorDef.fragment((h, before: string, word: string, arriving: boolean) =>
  styled(
    h.h2.key('question'),
    styles.headline,
    arriving && styles.arriving,
    arriving && styles.arrivingFirst,
    arriving && styles.after0,
  ).children(before, styled(h.em, styles.emphasis).children(word), '?'),
);

/** The onboarding, which the start screen opens with until the person has been through it, laid out as the column that follows it is: a question, a row of cards, one for every tool the editor works with, Git alone today, and the bar with the way on. A window too short for the lines of a card gives up its drawing instead, as what the card says is what it is for. */
const onboarding = EditorDef.fragment((h, model: EditorModel, shown: Layout, arriving: boolean) => [
  headline(h, 'Is everything ', 'ready', arriving),
  styled(
    h.div.key('tools').attrs({ role: 'group', 'aria-label': 'Tools' }),
    styles.examples,
    shown.narrow && styles.examplesNarrow,
  ).children(
    styled(
      h.div.key('git'),
      cardStyles.card,
      cardStyles.still,
      styles.example,
      shown.narrow && styles.exampleNarrow,
      styles.cardAt(`${shown.cardWidth * unit}px`, `${shown.cardHeight * unit}px`),
      arriving && styles.arriving,
      arriving && styles.arrivingSurface,
      arriving && styles.after1,
    ).children(
      shown.lines
        ? gitInside(h, model, shown)
        : gitInside(h, model, { ...shown, lines: true }).slice(1),
    ),
  ),
  styled(
    h.div.key('bar'),
    styles.others,
    arriving && styles.arriving,
    arriving && styles.after2,
  ).children(onboardingBar(h, shown.barWidth * unit, sourcesHeight)),
]);

/**
 * The start screen, while the editor starts with no design and after New design: the whole window over the editor, whose panels and clusters wait under it, with the living background and the grid, a quiet top row, the name of the editor and its buttons, and one column centred across the window, 82 units wide at most whatever the window, starting a fifth of the way down where the height allows, laid out on the grid. The question, What are you building?, the largest thing on the screen, its baseline on a row of dots. Then one row of cards, Blank first, Package beside it, and the examples after them; and last the sources to open a design from. Nothing on it scrolls: a window short of height shrinks the windows of the cards and then sheds the lines of the examples, `layoutOf`; a narrow one shows the cards as rows. As it appears its parts arrive one after another, the question first. As it is left, its grid glides to where the grid of the canvas lies.
 *
 * The buttons of the top row, Blank, Package, every example and the sources are the stops of the order of focus, in that order. The column hears its own presses and double clicks. Left, it fades out, inert and hidden from assistive technology, and comes back as New design brings it back.
 *
 * @param away Whether the start screen is left: the person started, or a box is being placed from the palette.
 */
export const start = EditorDef.fragment((h, model: EditorModel, away: boolean) => {
  // The room of the window, as wide and as high as the browser gives it, or as all of the column needs before it is measured.
  const room = model.viewport ?? {
    width: Number.POSITIVE_INFINITY,
    height: Number.POSITIVE_INFINITY,
  };
  // The onboarding stays in place as the start screen fades out, as when a file is opened from it.
  const first = model.restored && !model.onboarded;
  // The cards of the row: Blank, Package, and the examples; and the one of Git in the onboarding.
  const cards = Examples.examples.length + 2;
  const shown = layoutOf(room.width, room.height, cards, card.width);
  const tools = layoutOf(room.width, room.height, 1, card.toolWidth);
  // The groups arrive while the start screen shows; left, they wait, so that they arrive anew as it shows again.
  const arriving = !away;
  // Where the grid of the canvas lies in the window, which the grid of the start screen glides to as it is left: from the corner of the window, where the canvas starts under the floating panels, at the pan and the spacing of the view.
  const spacing = Geometry.dotSpacingOf(model.view.zoom);
  return styled(
    h.div.key('start').attrs({
      'data-start-screen': '',
      ...(away ? { inert: '', 'aria-hidden': 'true' } : {}),
    }),
    styles.start,
    away && styles.startAway,
  ).children(
    Backdrop(h, { key: 'backdrop', props: { active: !away } }),
    styled(
      h.div.attrs({ 'aria-hidden': 'true', 'data-hero': '' }),
      styles.grid,
      !away && (first ? gridMaskOf(tools, 1) : gridMaskOf(shown, cards)),
      away &&
        styles.gridAt(
          `${model.view.x - spacing / 2}px`,
          `${model.view.y - spacing / 2}px`,
          `${spacing}px`,
        ),
    ),
    styled(h.div, styles.top).children(
      styled(h.p, styles.brand).children(
        styled(h.span, styles.wordmark).children(
          'Falkara ',
          styled(h.span, styles.product).children('Workspace'),
        ),
        repositoryLink(h, model.stars),
      ),
      startButtons(h, model, away),
    ),
    styled(h.div, styles.room).children(
      first
        ? [
            styled(
              h.div
                .key('onboarding')
                .on('pointerdown', () => undefined)
                .on('dblclick', () => undefined),
              styles.column,
            ).children(onboarding(h, model, tools, arriving)),
          ]
        : [],
      // The column waits under the onboarding, out of the layout and out of reach, and its parts arrive as it is drawn.
      styled(
        h.div
          .key('hero')
          .attrs({
            'data-hero': '',
            inert: first ? '' : undefined,
            'aria-hidden': first ? 'true' : undefined,
          })
          .on('pointerdown', () => undefined)
          .on('dblclick', () => undefined),
        styles.column,
        first && styles.columnWaiting,
      ).children(
        headline(h, 'What are you ', 'building', arriving),
        // Named for assistive technology alone, as the question above it says what it is for.
        styled(
          h.div.key('cards').attrs({ role: 'group', 'aria-label': 'Starting points' }),
          styles.examples,
          shown.narrow && styles.examplesNarrow,
        ).children(
          blankCard(h, shown, arriving),
          packageCard(h, shown, arriving),
          Examples.examples.map((example, number) =>
            exampleCard(h, example, number, shown, arriving),
          ),
        ),
        styled(
          h.div.key('sources'),
          styles.others,
          arriving && styles.arriving,
          arriving && styles.after7,
        ).children(sources(h, model, shown.barWidth * unit, sourcesHeight, shown.labels)),
      ),
    ),
  );
});

/** The glyph of the question mark of the keys, on a square of sixteen: a ring and the mark within it. */
const questionMark = [
  'M8 1.5a6.5 6.5 0 1 0 0 13a6.5 6.5 0 1 0 0-13',
  'M6.2 6.2a1.9 1.9 0 1 1 2.6 1.7c-.5.3-.8.7-.8 1.3v.3',
  'M8 11.6v.1',
];

/** The glyph of a scheme the switch offers, or none. */
const schemeGlyph = (scheme: 'light' | 'dark'): ReadonlyArray<string> =>
  schemes.find((entry) => entry.scheme === scheme)?.glyph ?? [];

/** The mark of GitHub, as GitHub publishes it, drawn on a square of sixteen in one color. */
const githubMark =
  'M8 0c4.42 0 8 3.58 8 8a8.013 8.013 0 0 1-5.45 7.59c-.4.08-.55-.17-.55-.38 0-.27.01-1.13.01-2.2 0-.75-.25-1.23-.54-1.48 1.78-.2 3.65-.88 3.65-3.95 0-.88-.31-1.59-.82-2.15.08-.2.36-1.02-.08-2.12 0 0-.67-.22-2.2.82-.64-.18-1.32-.27-2-.27-.68 0-1.36.09-2 .27-1.53-1.03-2.2-.82-2.2-.82-.44 1.1-.16 1.92-.08 2.12-.51.56-.82 1.28-.82 2.15 0 3.06 1.86 3.75 3.64 3.95-.23.2-.44.55-.51 1.07-.46.21-1.61.55-2.33-.66-.15-.24-.6-.83-1.23-.82-.67.01-.27.38.01.53.34.19.73.9.82 1.13.16.45.68 1.31 2.69.94 0 .67.01 1.3.01 1.49 0 .21-.15.45-.55.38A7.995 7.995 0 0 1 0 8c0-4.42 3.58-8 8-8Z';

/** A star of five points, drawn on a square of sixteen as the glyphs of the editor are. */
const starPath =
  'M8 1.75l1.86 3.77 4.16.6-3.01 2.94.71 4.14L8 11.25l-3.72 1.95.71-4.14L1.98 6.12l4.16-.6z';

/** The name of the link to the repository, its title too, which carries the count of its stars as it stands, where one is known; no change of it is announced, as no live region holds it. */
export const repositoryNameOf = (count: number | null): string =>
  count === null
    ? 'Star Falkara Workspace on GitHub'
    : `Star Falkara Workspace on GitHub, ${count} ${count === 1 ? 'star' : 'stars'}`;

/** The label of the link after its star: the count written short, fading in as the first of a visit and rolling in from below later, while the one before rolls up and out over it, each motion played as its style comes on, so that the element of the count stays and hydration adopts it; or the word Star where no count is known, which the first paint replaces with the count the browser kept from a visit before, `data-stars`, as `src/Styles.css` says. */
const starLabel = EditorDef.fragment((h, stars: EditorModel['stars']) =>
  styled(
    h.span.attrs({
      'aria-hidden': 'true',
      'data-stars': stars.count === null ? 'waiting' : 'counted',
    }),
    styles.starLabel,
    stars.count !== null && styles.starLabelWidth(Stars.shortOf(stars.count).length),
  ).children(
    styled(
      h.span,
      styles.starCount,
      stars.count === null && styles.starWord,
      stars.motion === 'fade' && styles.starCountFading,
      stars.motion === 'roll' && styles.starCountRolling,
    ).children(stars.count === null ? 'Star' : Stars.shortOf(stars.count)),
    stars.motion === 'roll' && stars.before !== null
      ? styled(h.span, styles.starCount, styles.starCountLeaving).children(
          Stars.shortOf(stars.before),
        )
      : null,
  ),
);

/**
 * The link to the repository of Falkara Workspace on GitHub, beside the wordmark, which opens it in a new tab: the mark of GitHub, a hairline, a star, which pulses as a new count rolls in, and the label of its count. It is a link out and no connection, so a source connected below never changes it.
 */
const repositoryLink = EditorDef.fragment((h, stars: EditorModel['stars']) =>
  styled(
    h.a.attrs({
      href: Stars.repositoryUrl,
      target: '_blank',
      rel: 'noreferrer',
      title: repositoryNameOf(stars.count),
      'aria-label': repositoryNameOf(stars.count),
    }),
    repositoryMarker,
    styles.repository,
  ).children(
    styled(
      h.svg.attrs({ viewBox: '0 0 16 16', width: '14', height: '14', 'aria-hidden': 'true' }),
      styles.githubMark,
    ).children(h.path.attr('d', githubMark)),
    styled(h.span.attr('aria-hidden', 'true'), styles.repositoryDivider),
    styled(
      h.svg.attrs({ viewBox: '0 0 16 16', width: '14', height: '14', 'aria-hidden': 'true' }),
      styles.star,
      stars.motion === 'roll' && styles.starPulse,
    ).children(h.path.attr('d', starPath)),
    starLabel(h, stars),
  ),
);

/** The buttons at the end of the top row of the start screen, quiet glyphs that say what they do. The theme, a sun or a moon for the scheme in use, which opens the menu of the file there with the theme alone, anchored to it while the start screen shows; the scheme in use is known only to the document, as it follows the system until the person chooses, so both glyphs are drawn and `src/Styles.css` shows the one of the scheme in use from the first paint. The sliders, which open the settings. And the question mark, which opens the sheet of the keys. */
const startButtons = EditorDef.fragment((h, model: EditorModel, away: boolean) =>
  styled(h.div, styles.buttons).children(
    // Only where a server beside the editor creates projects, which a site has none of.
    model.projects === null
      ? []
      : [
          styled(
            Button(h, {
              element: h.button.key('project'),
              onPress: EditorMessage.ClickedNewProject(),
            }).attrs({
              'aria-label': 'New project',
              'aria-haspopup': 'dialog',
              title: 'Create a project on this machine and on GitHub',
            }),
            common.button,
            common.square,
            common.flat,
            styles.topButton,
          ).children(
            styled(h.span.key('words'), styles.wideOnly).children('New project'),
            styled(h.span.key('glyph'), styles.narrowOnly).children(icon(h, Glyph.controls.plus)),
          ),
        ],
    styled(
      Button(h, { element: h.button.key('theme'), onPress: EditorMessage.ClickedFileMenu() })
        .attrs({
          'aria-label': 'Theme',
          'aria-haspopup': 'menu',
          'aria-expanded': model.fileMenu ? 'true' : 'false',
          title: 'Theme: System, Light or Dark',
        })
        .style({ anchorName: away ? 'none' : '--file' }),
      common.button,
      common.square,
      common.flat,
      styles.topButton,
    ).children(
      (['light', 'dark'] as const).map((scheme) =>
        h.span
          .key(scheme)
          .attrs({ 'data-theme-glyph': scheme })
          .children(icon(h, schemeGlyph(scheme))),
      ),
    ),
    styled(
      Button(h, {
        element: h.button.key('settings'),
        onPress: EditorMessage.ChoseFileItem({ item: 'settings' }),
      }).attrs({ 'aria-label': 'Settings', 'aria-haspopup': 'dialog', title: 'Settings' }),
      common.button,
      common.square,
      common.flat,
      styles.topButton,
    ).children(icon(h, Glyph.controls.settings)),
    styled(
      Button(h, {
        element: h.button.key('keys'),
        onPress: EditorMessage.ChoseFileItem({ item: 'shortcuts' }),
      }).attrs({
        'aria-label': 'Keyboard shortcuts',
        'aria-keyshortcuts': '?',
        title: 'Keyboard shortcuts (?)',
      }),
      common.button,
      common.square,
      common.flat,
      styles.topButton,
      styles.wideOnly,
    ).children(icon(h, questionMark)),
  ),
);
