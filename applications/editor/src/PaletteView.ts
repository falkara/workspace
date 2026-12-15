import * as stylex from '@stylexjs/stylex';
import { Array, Order } from 'effect';
import { Html } from 'effect/ui/html';
import { Field, Input } from 'effect/ui/kit';

import * as Design from '#src/Design';
import {
  EditorDef,
  EditorMessage,
  type EditorModel,
  activeOf,
  groupKey,
  groupsOf,
  isDeclarationsTab,
  isOpen,
  rowKey,
} from '#src/EditorDefinition';
import * as Geometry from '#src/Geometry';
import * as Glyph from '#src/Glyph';
import * as Palette from '#src/Palette';
import { Session } from '#src/Session';
import { styled } from '#src/Styled';
import { common, icon, kindColors, listKeys, marked, modeSwitch, tabSwitch } from '#src/ViewParts';

// Relative, as StyleX finds variables by the path of the module that defines them.
import { category } from './Category.stylex';
import { fabric } from './Fabric.stylex';

/** The field of the search of the palette. Named so that the keys that go to the search move focus to it. */
export const searchField = Html.ref('search', 'input');

/** The item of the palette of a key, a group or a row, named so that the keys of the list move focus to it. */
export const paletteItem = (key: string) => Html.ref(`palette:${key}`, 'button');

/** The label of a group of the palette of a key, named as a row is, by the same name, as the keys of the list move focus to either. */
export const paletteGroup = (key: string) => Html.ref(`palette:${key}`, 'summary');

/** The styles of the palette. Every length and color comes from `stylex.env`, which the Vite config works out with Falkara Presentation. */
const styles = stylex.create({
  // The palette stands the whole height of its room and holds its edge, which lies on its right side; its top, the way home, the search and the mode, stays where it is while its list scrolls under it.
  palette: {
    position: 'relative',
    display: 'flex',
    flexDirection: 'column',
    flexGrow: 1,
    gap: stylex.env.space.oneAndHalf,
  },
  // The rail the palette folds to, as narrow as a glyph and the room around it.
  rail: {
    paddingInline: stylex.env.space.one,
  },
  // The row of the way home and the button that folds the palette, a column of the two on the rail.
  paletteBar: {
    display: 'flex',
    flexShrink: 0,
    alignItems: 'center',
    gap: stylex.env.space.half,
  },
  railBar: {
    flexDirection: 'column',
  },
  // The way home: the wordmark, Falkara Workspace, in OpenMono as on the start screen, Falkara in full ink and Workspace in the quieter color, a quiet button with no fill at rest, a film of ink under the pointer and the ring of the accent under the keyboard's focus, cut with an ellipsis on a palette too narrow for it; on the rail its mark alone, the F.
  home: {
    minHeight: 32,
    minWidth: 32,
    overflow: 'hidden',
    textOverflow: 'ellipsis',
    whiteSpace: 'nowrap',
    paddingInline: stylex.env.space.one,
    borderWidth: 0,
    borderRadius: stylex.env.space.one,
    backgroundColor: {
      default: 'transparent',
      ':hover': `color-mix(in oklch, ${stylex.env.color.text} 8%, transparent)`,
      ':active': `color-mix(in oklch, ${stylex.env.color.text} 14%, transparent)`,
    },
    color: stylex.env.color.text,
    cursor: 'pointer',
    fontFamily: stylex.env.font.wordmark,
    fontFeatureSettings: "'calt' 0, 'liga' 0, 'dlig' 0",
    fontSize: stylex.env.fontSize.body,
    fontVariantLigatures: 'none',
    fontWeight: 500,
    letterSpacing: '0.02em',
    lineHeight: 1,
    outlineColor: stylex.env.color.accent,
    outlineOffset: 2,
    outlineStyle: { default: 'none', ':focus-visible': 'solid' },
    outlineWidth: 2,
  },
  // The name of the product after the name of the company, in the quieter color, as the wordmark of the start screen sets it.
  product: {
    color: stylex.env.color.mutedText,
  },
  // The search on a row of its own under the way home.
  searchRow: {
    flexShrink: 0,
  },
  // The key of the search, shown at the end of the field while it is empty.
  searchHint: {
    position: 'absolute',
    insetBlockStart: '50%',
    insetInlineEnd: stylex.env.space.one,
    paddingInline: stylex.env.space.half,
    borderRadius: stylex.env.space.half,
    boxShadow: `inset 0 0 0 1px color-mix(in oklch, ${stylex.env.color.border} 35%, transparent)`,
    color: stylex.env.color.mutedText,
    fontFamily: stylex.env.font.mono,
    fontVariantNumeric: 'tabular-nums',
    fontSize: stylex.env.fontSize.small,
    lineHeight: 1.4,
    pointerEvents: 'none',
    transform: 'translateY(-50%)',
  },
  // The button that clears the search, a glyph at the end of the field.
  clear: {
    position: 'absolute',
    insetBlockStart: '50%',
    insetInlineEnd: 2,
    display: 'grid',
    placeItems: 'center',
    minWidth: 28,
    minHeight: 28,
    padding: 0,
    borderWidth: 0,
    borderRadius: stylex.env.space.half,
    backgroundColor: { default: 'transparent', ':hover': stylex.env.color.wash },
    color: { default: stylex.env.color.mutedText, ':hover': stylex.env.color.text },
    cursor: 'pointer',
    transform: 'translateY(-50%)',
    outlineColor: stylex.env.color.accent,
    outlineOffset: 0,
    outlineStyle: { default: 'none', ':focus-visible': 'solid' },
    outlineWidth: 2,
  },
  // The button that folds the palette to its rail and unfolds it, a glyph as large as a target the pointer hits, at the end of the row of the way home.
  folding: {
    display: 'grid',
    flexShrink: 0,
    placeItems: 'center',
    minWidth: 32,
    minHeight: 32,
    marginInlineStart: 'auto',
    padding: 0,
    borderWidth: 0,
    borderRadius: stylex.env.space.one,
    backgroundColor: {
      default: 'transparent',
      ':hover': `color-mix(in oklch, ${stylex.env.color.text} 8%, transparent)`,
    },
    color: { default: stylex.env.color.mutedText, ':hover': stylex.env.color.text },
    cursor: 'pointer',
    outlineColor: stylex.env.color.accent,
    outlineOffset: 2,
    outlineStyle: { default: 'none', ':focus-visible': 'solid' },
    outlineWidth: 2,
  },
  // The list of the groups of the palette and their rows, which scrolls inside the palette, a little wider than its column so that the ring of the keyboard's focus around a row is not cut by the edge it scrolls within.
  list: {
    display: 'grid',
    flexGrow: 1,
    flexShrink: 1,
    alignContent: 'start',
    minHeight: 0,
    marginInline: -4,
    paddingInline: 4,
    paddingBlockEnd: 4,
    overflowY: 'auto',
    scrollbarWidth: 'thin',
  },
  // The search of the palette: a field with the glyph of a lens inside its start, which takes no pointer, so that a click on it reaches the field.
  search: {
    position: 'relative',
  },
  searchGlyph: {
    position: 'absolute',
    insetBlockStart: '50%',
    insetInlineStart: stylex.env.space.one,
    color: stylex.env.color.mutedText,
    pointerEvents: 'none',
    transform: 'translateY(-50%)',
  },
  // The field of the search: a quiet fill a step off the panel within a faint hairline, with no bright edge at rest, and the ring of the accent only under focus.
  searchField: {
    paddingInlineStart: `calc(${stylex.env.space.one} * 2 + 16px)`,
    borderColor: `color-mix(in oklch, ${stylex.env.color.border} 30%, transparent)`,
    borderRadius: stylex.env.space.one,
    backgroundColor: stylex.env.color.wash,
  },
  // A group of the palette lies on the panel itself, one after another in one list, set apart by space alone, so that the palette is quiet and its colors are the glyphs of its rows. It is opened and closed by its label: the whole row, a quiet label in capitals with a chevron at its end that turns as the group opens, with a ring of the accent under the keyboard's focus, as a button has. The marker the browser draws is left out, as the chevron takes its place.
  group: {
    marginBlockStart: {
      default: stylex.env.space.oneAndHalf,
      ':first-child': 0,
    },
  },
  // The title of a group, cut short by an ellipsis where the panel is too narrow for it, rather than pushed past its edge.
  // The tabs of the palette of a library and the mode within the tab of the boxes, one choice over the other.
  choice: {
    display: 'grid',
    gap: stylex.env.space.half,
    flexShrink: 0,
  },
  // The row of the mode under the tab of the boxes, set in from the start under the middle of that tab, so that it hangs from it.
  within: {
    display: 'flex',
    alignItems: 'flex-start',
    paddingInlineStart: stylex.env.space.two,
  },
  // The elbow that hangs the mode from the tab of the boxes: a line down from under the tab, turning toward the mode at its middle, in the quieter color.
  elbow: {
    flexShrink: 0,
    width: stylex.env.space.oneAndHalf,
    height: 16,
    marginBlockStart: `calc(-1 * ${stylex.env.space.half})`,
    borderColor: stylex.env.color.mutedText,
    borderEndStartRadius: 6,
    borderStyle: 'solid',
    borderWidth: '0 0 1px 1px',
    opacity: 0.6,
  },
  withinSwitch: {
    flexGrow: 1,
    minWidth: 0,
  },
  groupTitle: {
    minWidth: 0,
    overflow: 'hidden',
    textOverflow: 'ellipsis',
    whiteSpace: 'nowrap',
  },
  // The title of a place of the catalog, which folds nothing, so it answers no pointer.
  placeTitle: {
    backgroundColor: { default: 'transparent', ':hover': 'transparent' },
    color: { default: stylex.env.color.mutedText, ':hover': stylex.env.color.mutedText },
    cursor: 'default',
  },
  // The row that starts the package of a design that has none, apart from the list of the boxes by a hairline under it.
  packageRow: {
    display: 'grid',
    flexShrink: 0,
    paddingBlockEnd: stylex.env.space.one,
    borderBlockEndColor: `color-mix(in oklch, ${stylex.env.color.border} 40%, transparent)`,
    borderBlockEndStyle: 'solid',
    borderBlockEndWidth: 1,
  },
  // The row of the package while the design has one already: quiet, washed by nothing under the pointer, and not grabbed, as choosing it starts nothing.
  unavailable: {
    color: stylex.env.color.mutedText,
    backgroundColor: { default: 'transparent', ':hover': 'transparent' },
    cursor: 'default',
  },
  summary: {
    display: 'flex',
    alignItems: 'center',
    gap: stylex.env.space.one,
    minHeight: 32,
    paddingInline: stylex.env.space.half,
    borderRadius: stylex.env.space.one,
    backgroundColor: { default: 'transparent', ':hover': stylex.env.color.wash },
    color: {
      default: stylex.env.color.mutedText,
      ':hover': stylex.env.color.text,
    },
    fontFamily: stylex.env.font.mono,
    fontSize: `calc(${stylex.env.fontSize.small} * 0.9)`,
    fontWeight: 500,
    letterSpacing: '0.08em',
    textTransform: 'uppercase',
    listStyleType: 'none',
    cursor: 'pointer',
    userSelect: 'none',
    outlineColor: stylex.env.color.accent,
    outlineOffset: 2,
    outlineStyle: { default: 'none', ':focus-visible': 'solid' },
    outlineWidth: 2,
    '::-webkit-details-marker': { display: 'none' },
  },
  // The chevron of a group, right after its label, so that the eye finds the two together, while the whole row stays the target; it points along the label while the group is closed and down once it opens, turning between, but where the person asks for less motion.
  chevron: {
    flexShrink: 0,
    transitionDuration: {
      default: '140ms',
      '@media (prefers-reduced-motion: reduce)': '0s',
    },
    transitionProperty: 'transform',
    transitionTimingFunction: 'cubic-bezier(0.2, 0, 0, 1)',
  },
  // The rows of a group, one above another, each as wide as the panel, close together, as each is set off by its wash under the pointer.
  tiles: {
    display: 'grid',
    gap: 2,
    marginBlock: 0,
    padding: 0,
    listStyleType: 'none',
  },
  // A group of declarations is as wide as the palette whatever the path of its module, which its title cuts short, as the list lays its groups in one column of the content's width otherwise.
  fitted: {
    minWidth: 0,
  },
  // The row of a declaration the library exports already, in the quieter color, as choosing it adds nothing.
  exported: {
    color: stylex.env.color.mutedText,
  },
  // The title of the row of a declaration, in the mono, as it is the name of the declaration as its package writes it.
  declarationTitle: {
    minWidth: 0,
    overflow: 'hidden',
    fontFamily: stylex.env.font.mono,
    fontSize: stylex.env.fontSize.small,
    textOverflow: 'ellipsis',
    whiteSpace: 'nowrap',
  },
  // The title of the heading of a group of declarations, the type of its module, in full ink and the weight of a heading, as it names what the rows under it are done with.
  headingTitle: {
    fontWeight: 700,
  },
  // A row under the heading of its group, set in a step, so that the rows read as belonging to the type above them.
  nested: {
    paddingInlineStart: `calc(${stylex.env.space.half} + ${stylex.env.space.two})`,
  },
  // A law unfolded under the row of the laws, set in a step further.
  law: {
    paddingInlineStart: `calc(${stylex.env.space.half} + ${stylex.env.space.two} + ${stylex.env.space.two})`,
  },
  // The row of the laws of a module, which folds and unfolds them: its chevron and the count of the laws, in small capitals of the mono in the quieter color, as the label of a group is, as it holds rows rather than exports one.
  lawsRow: {
    gap: stylex.env.space.one,
    color: stylex.env.color.mutedText,
    cursor: 'pointer',
  },
  lawsTitle: {
    fontFamily: stylex.env.font.mono,
    fontSize: stylex.env.fontSize.small,
    letterSpacing: '0.08em',
    textTransform: 'uppercase',
  },
  // An item of the palette: its row, with the pin over the end of the row, so that every row is as wide as the others, and the card of the row, which lies beside the palette.
  item: {
    position: 'relative',
  },
  // A row is a button flat on the panel, washed under the pointer, that shows the glyph of its primitive on the tint of its category and its title on one line, at least as high as a target the pointer hits easily, so that every row is as high as the others and the whole row is the target, with a ring of the accent under the keyboard's focus. A press on it may drag a box of it onto the canvas, so it shows it can be grabbed, a touch that pans along the palette scrolls it, and dragging selects no text.
  tile: {
    display: 'flex',
    alignItems: 'center',
    gap: stylex.env.space.oneAndHalf,
    boxSizing: 'border-box',
    width: '100%',
    minHeight: 32,
    paddingBlock: stylex.env.space.half,
    paddingInlineStart: stylex.env.space.half,
    paddingInlineEnd: 32,
    borderWidth: 0,
    borderRadius: stylex.env.space.one,
    backgroundColor: {
      default: 'transparent',
      ':hover': stylex.env.color.wash,
    },
    color: stylex.env.color.text,
    fontFamily: 'inherit',
    fontSize: 'inherit',
    fontWeight: 500,
    lineHeight: 'inherit',
    overflow: 'hidden',
    textAlign: 'start',
    textOverflow: 'ellipsis',
    whiteSpace: 'nowrap',
    cursor: 'grab',
    touchAction: 'pan-y',
    userSelect: 'none',
    outlineColor: stylex.env.color.accent,
    outlineOffset: 2,
    outlineStyle: { default: 'none', ':focus-visible': 'solid' },
    outlineWidth: 2,
    transitionDuration: {
      default: '120ms',
      '@media (prefers-reduced-motion: reduce)': '0s',
    },
    transitionProperty: 'background-color',
  },
  // The tile whose box is being dragged, on the tint of its category, as the header of the box it carries is.
  lifted: {
    backgroundColor: {
      default: category.tint,
      ':hover': category.tint,
    },
    cursor: 'grabbing',
  },
  // A row of the rail: its glyph alone, in the middle, its title read aloud and not seen.
  railTile: {
    justifyContent: 'center',
    paddingInline: stylex.env.space.half,
  },
  // The pin of a primitive, a glyph in outline over the end of its row, as large as a target the pointer hits, shown while the pointer is over its row or the keyboard's focus is in it, and always, filled and in the accent, once the primitive is pinned.
  pin: {
    position: 'absolute',
    insetBlockStart: '50%',
    insetInlineEnd: 2,
    display: 'grid',
    placeItems: 'center',
    minWidth: 28,
    minHeight: 28,
    padding: 0,
    borderWidth: 0,
    borderRadius: stylex.env.space.half,
    backgroundColor: { default: 'transparent', ':hover': stylex.env.color.tint },
    color: {
      default: stylex.env.color.mutedText,
      ':hover': stylex.env.color.text,
    },
    cursor: 'pointer',
    opacity: {
      default: 0,
      [stylex.when.ancestor(':hover')]: 1,
      [stylex.when.ancestor(':focus-within')]: 1,
    },
    transform: 'translateY(-50%)',
    outlineColor: stylex.env.color.accent,
    outlineOffset: 2,
    outlineStyle: { default: 'none', ':focus-visible': 'solid' },
    outlineWidth: 2,
  },
  pinned: {
    color: {
      default: stylex.env.color.accent,
      ':hover': stylex.env.color.accent,
    },
    opacity: 1,
  },
  // A glyph filled with the color of its lines, as the pin of a pinned primitive is.
  filled: {
    fill: 'currentColor',
  },
  // The card of a row: what the primitive makes and its ports, beside the palette, at the top of its row, which it is anchored to by CSS anchor positioning, over the canvas rather than the list, which it never covers. Fixed, it is clipped by no panel that scrolls. It takes the pointer nowhere, so that a click or a drag reaches what lies under it. It shows a short while after the pointer comes to rest on the row or the keyboard's focus comes to it, so that a pointer passing over the list shows none, fading in but where the person asks for less motion, and goes at once, with no fade, so that a card never lingers as it goes, as it would where the page is drawn before its styles reach it, every card fading out from where it was drawn as text.
  card: {
    position: 'fixed',
    insetBlockStart: 'anchor(top)',
    insetInlineStart: `calc(anchor(right) + ${stylex.env.space.two})`,
    zIndex: 2,
    display: 'grid',
    // One column as wide as the card, never wider than it whatever it holds, so that a long line wraps or is cut rather than pushes the card past its edge.
    gridTemplateColumns: 'minmax(0, 1fr)',
    boxSizing: 'border-box',
    width: '18rem',
    overflow: 'hidden',
    // The rim of the card, a band of clear glass around the cloth and the raised surface, the same all the way around, as bright as a polished edge of glass catching light, solid with no blur behind it and no shadow under the card.
    borderColor: `color-mix(in oklch, white 70%, ${stylex.env.color.border})`,
    borderRadius: stylex.env.space.oneAndHalf,
    borderStyle: 'solid',
    borderWidth: 2,
    backgroundColor: stylex.env.color.raised,
    color: stylex.env.color.text,
    fontSize: stylex.env.fontSize.small,
    pointerEvents: 'none',
    opacity: {
      default: 0,
      [stylex.when.ancestor(':hover')]: 1,
      [stylex.when.ancestor(':has(:focus-visible)')]: 1,
    },
    transitionDelay: {
      default: '0s',
      [stylex.when.ancestor(':hover')]: '400ms',
      [stylex.when.ancestor(':has(:focus-visible)')]: '400ms',
    },
    transitionDuration: {
      default: '0s',
      [stylex.when.ancestor(':hover')]: {
        default: '120ms',
        '@media (prefers-reduced-motion: reduce)': '0s',
      },
      [stylex.when.ancestor(':has(:focus-visible)')]: {
        default: '120ms',
        '@media (prefers-reduced-motion: reduce)': '0s',
      },
    },
    transitionProperty: 'opacity',
  },
  // The heading of a card: the name of what the row places on the left and its category on the right, on one plain color, the tint of its kind, a stuffed fabric, its swell and its grain over the tint, so that its text stays on the tint the build verifies; it is tucked in by soft shades along its edges, deepest along its bottom, and lit along its top, as padding pressed into its seams is.
  cardHead: {
    display: 'flex',
    alignItems: 'baseline',
    justifyContent: 'space-between',
    gap: stylex.env.space.one,
    paddingBlock: stylex.env.space.one,
    paddingInline: stylex.env.space.oneAndHalf,
    backgroundColor: category.tint,
    backgroundImage: `${fabric.swell}, ${fabric.grain}`,
    backgroundSize: '100% 100%, 120px 120px',
    boxShadow: `inset 0 1px 0 color-mix(in oklch, white 24%, transparent), inset 0 -4px 6px -2px color-mix(in oklch, black 22%, transparent), inset 6px 0 8px -6px color-mix(in oklch, black 14%, transparent), inset -6px 0 8px -6px color-mix(in oklch, black 14%, transparent), 0 1px 0 color-mix(in oklch, black 12%, transparent)`,
  },
  cardTitle: {
    minWidth: 0,
    overflow: 'hidden',
    fontWeight: 700,
    textOverflow: 'ellipsis',
    whiteSpace: 'nowrap',
  },
  // The kind of what the row places, at the end of its heading, in small capitals of the mono, as the label of a group is.
  cardKind: {
    flexShrink: 0,
    fontFamily: stylex.env.font.mono,
    fontSize: stylex.env.fontSize.small,
    letterSpacing: '0.08em',
    textTransform: 'uppercase',
  },
  // What the card says under its heading.
  cardBody: {
    display: 'grid',
    gridTemplateColumns: 'minmax(0, 1fr)',
    gap: stylex.env.space.half,
    paddingBlock: stylex.env.space.one,
    paddingInline: stylex.env.space.oneAndHalf,
  },
  // What the primitive makes, cut to two lines, as the card says it in passing.
  // What it is, in full, as the card is where a person reads it.
  cardText: {
    color: stylex.env.color.mutedText,
  },
  // What Mathlib says of it, a quotation set in a step behind a hairline of the quieter color, in the serif of the mathematics, as it is the words of its source.
  quote: {
    display: 'grid',
    gap: stylex.env.space.half,
    marginBlockStart: stylex.env.space.half,
    paddingInlineStart: stylex.env.space.one,
    boxShadow: `inset 1px 0 0 color-mix(in oklch, ${stylex.env.color.border} 60%, transparent)`,
    color: stylex.env.color.mutedText,
    fontFamily: stylex.env.font.serif,
    fontStyle: 'italic',
  },
  quoteParagraph: {
    display: 'block',
  },
  // The notation of Mathlib in its docstring, upright in the mono and in ink, as the code it is written as, until the host makes the elements of MathML that would typeset it.
  notation: {
    color: stylex.env.color.text,
    fontFamily: stylex.env.font.mono,
    fontStyle: 'normal',
    fontSize: '0.92em',
  },
  // The source of what the row places, apart from what it is by a hairline across the card: its pill over what it holds.
  // The fine print along the foot of the card, on the wash, a quiet band set apart from what the card says by its surface alone: what the row places in Lean on the left, taking what room there is, and its source kept whole on the right, on the line of the first line of the name.
  cardSource: {
    display: 'flex',
    alignItems: 'baseline',
    gap: stylex.env.space.oneAndHalf,
    paddingBlock: stylex.env.space.one,
    paddingInline: stylex.env.space.oneAndHalf,
    backgroundColor: stylex.env.color.wash,
  },
  // The seal of a verified source after its name, in ink, the one mark of the band that is not quiet, as a mark of verification follows the name it confirms.
  seal: {
    display: 'inline-flex',
    alignSelf: 'center',
    color: stylex.env.color.text,
  },
  // The source of a declaration, its name in the sans at the small step, quiet as the rest of the band, kept whole at its end.
  sourceName: {
    display: 'inline-flex',
    alignItems: 'baseline',
    flexShrink: 0,
    gap: 3,
    marginInlineStart: 'auto',
    color: stylex.env.color.mutedText,
    fontSize: stylex.env.fontSize.small,
    fontWeight: 500,
    whiteSpace: 'nowrap',
  },
  // The name in Lean of a declaration, or the ports of a box, in the mono in the quieter color, taking the room the source leaves.
  cardPorts: {
    flexGrow: 1,
    minWidth: 0,
    color: stylex.env.color.mutedText,
    fontFamily: stylex.env.font.mono,
    fontSize: stylex.env.fontSize.small,
    fontVariantNumeric: 'tabular-nums',
    // A name in Lean longer than the card wraps, at a dot where it can, as it holds no space.
    overflowWrap: 'anywhere',
  },
});

/** The name of every kind, as the heading of a card says it. */
/** What the row Package of the palette starts, in plain words. */
const packageHint = 'A library or an application, as its properties say';

const kindTitles = { box: 'Box', type: 'Type', function: 'Function', theorem: 'Theorem' } as const;

/** The card of a row of the palette, beside the palette and anchored to its row, which describes it: a heading of stuffed cloth in the colors of its kind, its name on the left and its kind on the right, Box, Function, Theorem, or the subkind of a type as the translator reads it, such as Bundled structure, as the group of the row says where it belongs; what it is, in full; and its fine print, a quiet band along its foot, the name in Lean of a declaration or the ports of a box in the mono, and the source of a declaration at its end, Mathlib with the seal of a verified source or Falkara. It is hidden while a box is dragged. */
const paletteCard = EditorDef.fragment(
  (
    h,
    card: {
      readonly id: string;
      readonly kind: 'box' | 'type' | 'function' | 'theorem';
      readonly subkind?: Palette.Declaration['subkind'];
      readonly title: string;
      readonly text: string;
      readonly source: 'Mathlib' | 'Falkara' | null;
      readonly quote: string | undefined;
      readonly detail: string;
      readonly hidden: boolean;
    },
  ) =>
    styled(
      h.span.key('card').attrs({ id: card.id, role: 'tooltip' }),
      kindColors[card.kind],
      styles.card,
      card.hidden && common.unseen,
    )
      .style({ positionAnchor: `--${card.id}` })
      .children(
        styled(h.span, styles.cardHead).children(
          styled(h.strong, styles.cardTitle).children(card.title),
          // A type by the kind the translator reads it as, as the inspector of its box says it.
          styled(h.span, styles.cardKind).children(
            card.subkind === undefined ? kindTitles[card.kind] : Palette.subkindOf(card.subkind),
          ),
        ),
        styled(h.span, styles.cardBody).children(
          styled(h.span, styles.cardText).children(card.text),
          // What Mathlib says of it, in its own words, under what the binding says, each paragraph of its docstring a block and its notation, in backticks, set apart in the mono, as the host makes no element of MathML yet (`EFFECT-UI.md` entry 51).
          card.quote === undefined
            ? []
            : [
                styled(h.span.key('quote'), styles.quote).children(
                  card.quote
                    .trim()
                    .split(/\n\s*\n/)
                    .map((paragraph, index) =>
                      styled(h.span.key(`${index}`), styles.quoteParagraph).children(
                        paragraph
                          .replace(/\s+/g, ' ')
                          .split('`')
                          .map((part, at) =>
                            at % 2 === 1
                              ? styled(h.code.key(`${at}`), styles.notation).children(part)
                              : part,
                          ),
                      ),
                    ),
                ),
              ],
        ),
        // The fine print of the card, one quiet band along its foot: the name in Lean of a declaration, or the ports of a box, on the left, and the source of a declaration on the right, Mathlib or Falkara.
        styled(h.span, styles.cardSource).children(
          // A name in Lean may break after any of its dots, as a long one wraps there rather than inside a part.
          styled(h.span, styles.cardPorts).children(
            card.detail
              .split('.')
              .flatMap((part, index) => (index === 0 ? [part] : [h.wbr.key(`${index}`), part]))
              .map((part, index, parts) =>
                typeof part === 'string' && index < parts.length - 1 ? `${part}.` : part,
              ),
          ),
          card.source === null
            ? []
            : [
                styled(h.span, styles.sourceName).children(
                  card.source,
                  // Mathlib carries the seal of a verified source after its name, as a mark of verification follows the name it confirms, so that a person reads who it is and then trusts it at a glance.
                  card.source === 'Mathlib'
                    ? styled(
                        h.span.attrs({ role: 'img', 'aria-label': 'Verified' }),
                        styles.seal,
                      ).children(icon(h, Glyph.controls.verified))
                    : [],
                ),
              ],
        ),
      ),
);

/**
 * The palette, named by its label alone, as its search and its list show what it is: a search, and one list of the primitives in groups, first those the person pinned, while there are any, and then every category, in the order a design flows, each group opened and closed by its label.
 *
 * A row shows the glyph of its primitive, on the tint of its category, as the header of a box of it does, and its title. A click on a row, or Enter, places a box of the primitive in the middle of the view; a drag from it carries the box onto the canvas, where it follows the pointer as a box moved does and is placed where the pointer is released. While the pointer rests on a row, or the keyboard's focus is on it, a card beside the palette says what the primitive makes and what its ports are, and a pin at the end of the row pins it to the first group. A search shows only the primitives whose title or category holds it, every group open, the part it matches marked.
 *
 * The list is one stop of the order of focus, which its keys move within. The palette is as wide as the person drags its edge, and folds to a rail of glyphs by its button or by Command-B or Control-B.
 */
export const palette = EditorDef.fragment((h, model: EditorModel) => {
  const query = model.search.trim();
  const groups = groupsOf(model);
  const active = activeOf(model);
  // The declarations of the theory that a library may export, while the palette of a library shows their tab, as the search finds them: those the catalog holds grouped by their places in it, and every other grouped by the module its binding places it in, each in the order of their paths.
  const offered = isDeclarationsTab(model)
    ? Palette.declarations.filter((declaration) => Palette.declarationMatches(declaration, query))
    : [];
  const places = Array.sort(
    Array.dedupe(offered.flatMap(({ catalog }) => (catalog === undefined ? [] : [catalog]))),
    Order.String,
  );
  const uncataloged = offered.filter(({ catalog }) => catalog === undefined);
  const modules = Array.sort(
    Array.dedupe(uncataloged.map((declaration) => declaration.module)),
    Order.String,
  );
  // The row of a declaration, a button that exports it from its module, ticked and quiet once the library exports it, with the badge of its kind, its title, and its card: the heading of its group, a row under the heading, or a law unfolded under the row of the laws.
  const declarationRow = (declaration: Palette.Declaration, place: 'heading' | 'row' | 'law') => {
    const exported = Design.isExported(model.design, declaration.declaration);
    // The id of the card of the row and the name of the row as its anchor, as a row of a primitive has.
    const card = `palette-declaration-${declaration.declaration}`.replaceAll(
      /[^A-Za-z0-9_-]/g,
      '-',
    );
    return styled(
      h.li.key(declaration.declaration),
      styles.item,
      styles.fitted,
      stylex.defaultMarker(),
    )
      .style({ anchorName: `--${card}` })
      .children(
        styled(
          h.button
            .attrs({
              type: 'button',
              'aria-label': `${declaration.declaration}: ${declaration.description}`,
              'aria-describedby': card,
              'aria-pressed': exported ? 'true' : 'false',
            })
            .on('keydown', () => undefined)
            // A press may become a drag that drops the declaration on the group of a module, and holds the pointer from then on; its moves and its end are heard while it lasts. The click that ends a press, or that Enter makes, comes with the kind of pointer that made it, none for the keyboard.
            .on(
              'pointerdown',
              ({ button, x, y }) =>
                button === 0
                  ? EditorMessage.PressedPaletteDeclaration({
                      declaration: declaration.declaration,
                      x,
                      y,
                    })
                  : undefined,
              { capturePointer: true },
            )
            .on('pointermove', ({ x, y }) =>
              model.placingDeclaration?.declaration === declaration.declaration
                ? EditorMessage.MovedPaletteDeclaration({ x, y })
                : undefined,
            )
            .on('pointerup', ({ x, y }) =>
              model.placingDeclaration?.declaration === declaration.declaration
                ? EditorMessage.ReleasedPaletteDeclaration({ x, y })
                : undefined,
            )
            .on('pointercancel', () =>
              model.placingDeclaration?.declaration === declaration.declaration
                ? EditorMessage.CancelledPaletteDeclaration()
                : undefined,
            )
            .on('click', ({ pointerType }) =>
              EditorMessage.ClickedPaletteDeclaration({
                declaration: declaration.declaration,
                pointer: pointerType !== '',
              }),
            ),
          styles.tile,
          place !== 'heading' && styles.nested,
          place === 'law' && styles.law,
          exported && styles.exported,
          model.placingDeclaration?.declaration === declaration.declaration &&
            model.dragged &&
            styles.lifted,
        ).children(
          // The badge of its kind, as a primitive's row shows the badge of a box: the glyph of a type, a function or a theorem in the ink of the kind on its tint.
          styled(
            h.span.attr('aria-hidden', 'true'),
            kindColors[declaration.kind],
            common.badge,
          ).children(icon(h, Glyph.kinds[declaration.kind])),
          styled(
            h.span,
            styles.declarationTitle,
            place === 'heading' && styles.headingTitle,
          ).children(marked(h, declaration.title, model.search)),
        ),
        paletteCard(h, {
          id: card,
          kind: declaration.kind,
          ...(declaration.subkind === undefined ? {} : { subkind: declaration.subkind }),
          title: declaration.title,
          text: declaration.description,
          // Where it comes from, as the theory gives it by the module that declares it, as a declaration of the theory may lie in a namespace of Mathlib.
          source: declaration.source,
          quote: declaration.mathlib,
          detail: declaration.declaration,
          hidden: model.placing !== null,
        }),
      );
  };
  return styled(
    h.aside.attr('aria-label', 'Palette'),
    common.panel,
    styles.palette,
    model.rail && styles.rail,
  ).children(
    // The way home, which returns to the start screen as New design does, and the fold of the palette.
    styled(h.div.key('bar'), styles.paletteBar, model.rail && styles.railBar).children(
      styled(
        h.button
          .key('home')
          .attrs({
            type: 'button',
            title: 'Back to start',
            // The name begins with the words it shows, so that a person who speaks to the page names it by what they see.
            'aria-label': 'Falkara Workspace: Back to start',
          })
          .on('click', EditorMessage.ChoseFileItem({ item: 'new' })),
        styles.home,
      ).children(
        model.rail
          ? 'F'
          : ['Falkara ', styled(h.span.key('product'), styles.product).children('Workspace')],
      ),
      styled(
        h.button
          .attrs({
            type: 'button',
            'aria-label': model.rail ? 'Unfold the palette' : 'Fold the palette',
            'aria-keyshortcuts': 'Control+B Meta+B',
            'aria-expanded': model.rail ? 'false' : 'true',
            title: model.rail ? 'Unfold the palette (⌘B)' : 'Fold the palette (⌘B)',
          })
          .on('click', EditorMessage.ToggledRail()),
        styles.folding,
      ).children(icon(h, Glyph.controls.sidebar)),
    ),
    model.rail
      ? []
      : [
          styled(h.div.key('search'), styles.searchRow).children(
            Field(h, {
              key: 'search',
              view: (field) =>
                styled(field.root(h.div), styles.search).children(
                  styled(field.label(h.label), common.unseen).children('Search'),
                  icon(h, Glyph.controls.search, styles.searchGlyph),
                  styled(
                    Input(h, {
                      element: field.control(
                        h.input
                          .ref(searchField)
                          .attrs({
                            type: 'search',
                            placeholder: isDeclarationsTab(model)
                              ? 'Search declarations'
                              : 'Search primitives',
                            'aria-keyshortcuts': '/',
                          })
                          .on(
                            'keydown',
                            ({ key }) =>
                              key === 'Enter'
                                ? EditorMessage.SubmittedSearch()
                                : key === 'ArrowDown'
                                  ? EditorMessage.PressedSearchDown()
                                  : key === 'Escape'
                                    ? EditorMessage.PressedSearchEscape()
                                    : undefined,
                            { preventDefault: true },
                          ),
                      ),
                      props: { value: model.search },
                      onUpdate: ({ value }) => EditorMessage.UpdatedSearch({ search: value }),
                    }),
                    common.control,
                    styles.searchField,
                  ),
                  // The key of the search, shown inside the field while it is empty, and the button that clears it once it is not.
                  query === ''
                    ? styled(h.kbd.attr('aria-hidden', 'true'), styles.searchHint).children('/')
                    : styled(
                        h.button
                          .attrs({
                            type: 'button',
                            'aria-label': 'Clear the search',
                            title: 'Clear',
                          })
                          .on('click', EditorMessage.ClickedClearSearch()),
                        styles.clear,
                      ).children(icon(h, Glyph.controls.clear)),
                ),
            }),
          ),
        ],
    // The switch of the mode, the same switch the start screen shows as tiles, over the same mode. In a library it is the child of the tabs of the palette, its boxes and its declarations, as the two are different things to place and the mode chooses among the boxes alone: the tabs first, and under the tab of the boxes, while it is chosen, the mode, lower and quieter, hung from it by an elbow, so that it reads as a choice within the boxes.
    model.rail
      ? []
      : model.design.package?.kind === 'library'
        ? [
            styled(h.div.key('choice'), styles.choice).children(
              tabSwitch(h, model.paletteTab),
              isDeclarationsTab(model)
                ? []
                : [
                    styled(h.div.key('within'), styles.within).children(
                      styled(h.span.attr('aria-hidden', 'true'), styles.elbow),
                      styled(h.div, styles.withinSwitch).children(modeSwitch(h, model.mode, true)),
                    ),
                  ],
            ),
          ]
        : [modeSwitch(h, model.mode)],
    // The package of the design, to start from the palette: one row with the glyph of a package, as a library and an application are one package whose inspector says how it ships; as a design ships as one package at most, the row stays once it has one, disabled and quiet, its title saying the package it ships as, so that the palette always shows where a package comes from.
    model.rail
      ? []
      : [
          styled(h.div.key('package'), styles.packageRow).children(
            styled(
              h.button
                .attrs({
                  type: 'button',
                  title:
                    model.design.package === undefined
                      ? packageHint
                      : `The design ships as ${model.design.package.name} already, and a design ships as one package.`,
                  'aria-label': `Start a package: ${packageHint}`,
                  'aria-disabled': model.design.package === undefined ? undefined : 'true',
                })
                .on('click', EditorMessage.ClickedPalettePackage()),
              styles.tile,
              model.design.package !== undefined && styles.unavailable,
            ).children(
              styled(h.span.attr('aria-hidden', 'true'), common.badge).children(
                icon(h, Glyph.controls.package),
              ),
              styled(h.span, common.tileTitle).children('Package'),
            ),
          ),
        ],
    query !== '' && groups.length === 0 && offered.length === 0
      ? [
          styled(h.p.key('no-match'), common.empty).children(
            `No ${isDeclarationsTab(model) ? 'declaration' : 'primitive'} matches “${query}”.`,
          ),
        ]
      : [],
    // The list of the groups and their rows, which hears the keys that move within it.
    styled(h.div.attrs({ role: 'group', 'aria-label': 'Primitives' }), styles.list)
      .on(
        'keydown',
        ({ key, ctrl, meta, alt }) =>
          ctrl || meta || alt
            ? undefined
            : listKeys.includes(key) || /^[\p{L}\p{N}]$/u.test(key)
              ? EditorMessage.PressedPaletteKey({ key })
              : undefined,
        { preventDefault: true },
      )
      .children(
        groups.map(({ group, title, primitives }) => {
          const open = isOpen(model, group);
          return styled(h.details.key(group).open(open), styles.group)
            .on('toggle', ({ open: toggled }) =>
              query === '' && toggled === model.collapsed.includes(group)
                ? EditorMessage.ToggledGroup({ group, open: toggled })
                : undefined,
            )
            .children(
              styled(
                h.summary
                  .ref(paletteGroup(groupKey(group)))
                  .attr('tabindex', active === groupKey(group) ? '0' : '-1')
                  .on('focusin', EditorMessage.FocusedPaletteItem({ key: groupKey(group) })),
                styles.summary,
              ).children(
                styled(h.span, styles.groupTitle, model.rail && common.unseen).children(title),
                icon(h, Glyph.controls.chevron, [
                  styles.chevron,
                  open && common.chevronOpen,
                  model.rail && common.unseen,
                ]),
              ),
              styled(h.ul, styles.tiles).children(
                primitives.map((primitive) => {
                  const key = rowKey(group, primitive);
                  const isPinned = model.pinned.includes(primitive.name);
                  // The id of the card of the row, which the row is described by, and the name of the row as the anchor of its card, of the group too, as a pinned primitive has a row in two groups.
                  const card = `palette-${group}-${primitive.name}`.replaceAll('.', '-');
                  // A press on the row may become a drag that places a box, and holds the pointer from then on. The click that ends a press, or that Enter makes, comes with the kind of pointer that made it, none for the keyboard.
                  const tile = h.button
                    .ref(paletteItem(key))
                    .attrs({
                      type: 'button',
                      tabindex: active === key ? '0' : '-1',
                      'aria-describedby': card,
                    })
                    .on('focusin', EditorMessage.FocusedPaletteItem({ key }))
                    .on(
                      'pointerdown',
                      ({ button, x, y }) =>
                        button === 0
                          ? EditorMessage.PressedPrimitive({ primitive: primitive.name, x, y })
                          : undefined,
                      { capturePointer: true },
                    )
                    .on('click', ({ pointerType }) =>
                      EditorMessage.ClickedPrimitive({
                        primitive: primitive.name,
                        pointer: pointerType !== '',
                      }),
                    );
                  // Whether a box of this primitive is being dragged from the palette.
                  const isLifted = model.placing?.primitive === primitive.name;
                  // The row names itself as the anchor of its card, which StyleX writes no property for, so the style of the element carries it.
                  return styled(
                    h.li.key(primitive.name),
                    kindColors.box,
                    styles.item,
                    stylex.defaultMarker(),
                  )
                    .style({ anchorName: `--${card}` })
                    .children(
                      // The moves and the end of the press are heard only while it lasts.
                      styled(
                        isLifted
                          ? tile
                              .on('pointermove', ({ x, y }) =>
                                EditorMessage.MovedPrimitive({ x, y }),
                              )
                              .on('pointerup', ({ x, y }) =>
                                EditorMessage.ReleasedPrimitive({ x, y }),
                              )
                              .on('pointercancel', EditorMessage.CancelledPrimitive())
                          : tile,
                        styles.tile,
                        model.rail && styles.railTile,
                        isLifted && model.dragged && styles.lifted,
                      ).children(
                        styled(h.span, common.badge).children(
                          icon(h, Glyph.ofPrimitive(primitive)),
                        ),
                        styled(h.span, common.tileTitle, model.rail && common.unseen).children(
                          marked(h, primitive.title, model.search),
                        ),
                      ),
                      model.rail
                        ? []
                        : [
                            styled(
                              h.button
                                .key('pin')
                                .attrs({
                                  type: 'button',
                                  tabindex: '-1',
                                  'aria-label': `Pin ${primitive.title}`,
                                  'aria-pressed': isPinned ? 'true' : 'false',
                                  title: isPinned ? 'Unpin' : 'Pin',
                                })
                                .on(
                                  'click',
                                  EditorMessage.ClickedPin({ primitive: primitive.name }),
                                ),
                              styles.pin,
                              isPinned && styles.pinned,
                            ).children(icon(h, Glyph.controls.pin, isPinned && styles.filled)),
                          ],
                      // The card of the row, beside the palette, over the canvas, and taking no pointer, so that it covers no row and stops no click or drag; gone while a box is dragged.
                      paletteCard(h, {
                        id: card,
                        kind: 'box',
                        title: primitive.title,
                        text: primitive.description,
                        source: null,
                        quote: undefined,
                        detail: `${primitive.inputs.map(({ name }) => name).join(', ')} → ${primitive.outputs.map(({ name }) => name).join(', ')}`,
                        hidden: model.placing !== null,
                      }),
                    );
                }),
              ),
            );
        }),
        // The declarations the catalog holds, a group for every place in it, such as System, titled by the place, with every item a row under it.
        places.map((place) =>
          styled(
            h.div.key(`catalog:${place}`).attrs({ role: 'group', 'aria-label': place }),
            styles.group,
            styles.fitted,
          ).children(
            styled(h.div, styles.summary, styles.placeTitle).children(
              styled(h.span, styles.groupTitle).children(place),
            ),
            styled(h.ul, styles.tiles).children(
              offered
                .filter(({ catalog }) => catalog === place)
                .map((declaration) => declarationRow(declaration, 'row')),
            ),
          ),
        ),
        // Every other declaration a library may export, a group for every module, as a module is one thing and what is done with it: the type of the module as the heading of its group, or the first declaration of a module that holds no type; under it every function of the module; and last the row of its laws, the theorems of the module, folded under it until it is clicked, unfolded while a search shows them, so that the laws never bury the functions. The rows keep their keys from the list of the primitives, as Tab and Enter reach them.
        modules.map((path) => {
          const declared = uncataloged.filter((declaration) => declaration.module === path);
          const heading = declared.find(({ kind }) => kind === 'type') ?? declared[0];
          const functions = declared.filter(
            (declaration) => declaration !== heading && declaration.kind !== 'theorem',
          );
          const laws = declared.filter(
            (declaration) => declaration !== heading && declaration.kind === 'theorem',
          );
          const lawsOpen = query !== '' || model.lawsOpen.includes(path);
          return styled(
            h.div.key(`declarations:${path}`).attrs({ role: 'group', 'aria-label': path }),
            styles.group,
            styles.fitted,
          ).children(
            styled(h.ul, styles.tiles).children(
              heading === undefined ? [] : [declarationRow(heading, 'heading')],
              functions.map((declaration) => declarationRow(declaration, 'row')),
              laws.length === 0
                ? []
                : [
                    styled(h.li.key('laws'), styles.item, styles.fitted).children(
                      styled(
                        h.button
                          .attrs({
                            type: 'button',
                            'aria-expanded': lawsOpen ? 'true' : 'false',
                          })
                          .on('click', EditorMessage.ToggledPaletteLaws({ path })),
                        styles.tile,
                        styles.nested,
                        styles.lawsRow,
                      ).children(
                        icon(h, Glyph.controls.chevron, [
                          styles.chevron,
                          lawsOpen && common.chevronOpen,
                        ]),
                        styled(h.span, styles.lawsTitle).children(`Laws · ${laws.length}`),
                      ),
                    ),
                  ],
              lawsOpen ? laws.map((declaration) => declarationRow(declaration, 'law')) : [],
            ),
          );
        }),
      ),
    // The edge of the palette, which a pointer drags and the arrow keys move, to make the palette wider or narrower; the rail has none.
    model.rail
      ? []
      : [
          styled(
            h.div
              .key('edge')
              .attrs({
                role: 'separator',
                tabindex: '0',
                'aria-label': 'Width of the palette',
                'aria-orientation': 'vertical',
                'aria-valuemin': String(Geometry.paletteWidths.minimum),
                'aria-valuemax': String(Geometry.paletteWidths.maximum),
                'aria-valuenow': String(model.paletteWidth),
              })
              .on(
                'pointerdown',
                ({ button, x }) =>
                  button === 0 ? EditorMessage.PressedPaletteEdge({ x }) : undefined,
                { capturePointer: true },
              )
              .on('pointermove', ({ x }) =>
                model.resizing === null ? undefined : EditorMessage.MovedPaletteEdge({ x }),
              )
              .on('pointerup', EditorMessage.ReleasedPaletteEdge())
              .on('pointercancel', EditorMessage.ReleasedPaletteEdge())
              .on(
                'keydown',
                ({ key }) =>
                  key === 'ArrowLeft' || key === 'ArrowRight'
                    ? EditorMessage.PressedPaletteEdgeArrow({ key })
                    : undefined,
                { preventDefault: true },
              ),
            common.edge,
            model.resizing !== null && common.edgeActive,
          ),
        ],
    // The reading of the session the browser keeps, a component of its own, which tells the editor what it read and says where the browser keeps nothing.
    Session(h, {
      key: 'session',
      props: {},
      onEmit: {
        RestoredSession: ({ kept }) => EditorMessage.RestoredSession(kept),
        FoundNoSession: () => EditorMessage.FoundNoSession(),
      },
    }),
  );
});
