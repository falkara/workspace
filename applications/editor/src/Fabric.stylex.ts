import * as stylex from '@stylexjs/stylex';

/**
 * The cloth of the editor, a fine fabric that is stuffed, which the heading of a card of the palette, the header of a box on the canvas and the box of a declaration in the frame of a library are covered with, over the tint of their kind, so that a thing is of one plain color, the hue of its kind, and of one material wherever it lies. Each is a layer of a background, drawn of light and shade alone, so that the hue stays the kind's in either scheme, and faint, a shade of a fifth at its deepest, so that the text on it keeps the contrast the build verifies on the tint. StyleX shares constants in a `.stylex.ts` module of their own.
 */
export const fabric = stylex.defineConsts({
  /** The weave, a grain so fine and faint that it is felt rather than seen: a tile of noise of SVG of 120 pixels, its specks of shade and of light at random, drawn as a tile with no view box, so that a smaller tile shows a part of it unscaled. */
  grain: `url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='120' height='120'%3E%3Cfilter id='s'%3E%3CfeTurbulence type='fractalNoise' baseFrequency='1.3' numOctaves='2' seed='3' stitchTiles='stitch'/%3E%3CfeColorMatrix values='0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0.32 0 0 0 -0.12'/%3E%3C/filter%3E%3Cfilter id='l'%3E%3CfeTurbulence type='fractalNoise' baseFrequency='1.1' numOctaves='2' seed='11' stitchTiles='stitch'/%3E%3CfeColorMatrix values='0 0 0 0 1 0 0 0 0 1 0 0 0 0 1 0.26 0 0 0 -0.1'/%3E%3C/filter%3E%3Crect width='120' height='120' filter='url(%23s)'/%3E%3Crect width='120' height='120' filter='url(%23l)'/%3E%3C/svg%3E")`,
  /** The stuffing, a swell of light high in the middle of the cloth, so that it bulges. */
  swell:
    'radial-gradient(ellipse 75% 140% at 50% 30%, color-mix(in oklch, white 12%, transparent), transparent 70%)',
  /** The seams the stuffing is pressed into, a line of light along the top of the cloth and a shade deepening along its bottom, as padding tucks in under its edge. */
  tuck: 'linear-gradient(to bottom, color-mix(in oklch, white 22%, transparent) 0, transparent 1.5px, transparent calc(100% - 5px), color-mix(in oklch, black 18%, transparent))',
});
