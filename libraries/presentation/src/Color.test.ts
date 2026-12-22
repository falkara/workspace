import { describe, expect, it } from '@effect/vitest';
import { Exit, Option, pipe, Rational, Schema } from 'effect';

import * as Color from '#src/Color';
import * as Colorimetry from '#src/Colorimetry';
import * as Tristimulus from '#src/Colorimetry/Tristimulus';
import * as Decimal from '#src/Decimal';
import * as Triple from '#src/Triple';
import * as Typography from '#src/Typography';

const zero = Rational.fromBigInt(0n);
const one = Rational.fromBigInt(1n);
const seven = Rational.fromBigInt(7n);

const black = 'oklch(0% 0 0)';
const white = 'oklch(100% 0 0)';

const stepOf = (minimumSize: string, maximumSize: string) => ({
  minimumSize: Rational.fromStringUnsafe(minimumSize),
  maximumSize: Rational.fromStringUnsafe(maximumSize),
});

/** A text smaller than large-scale text. */
const body = { step: stepOf('16/1', '20/1'), fontWeight: 400 };
/** A large-scale text. */
const heading = { step: stepOf('24/1', '30/1'), fontWeight: 400 };

const messageOf = <A, E extends { readonly message: string }>(exit: Exit.Exit<A, E>): string =>
  Option.getOrThrow(Exit.findErrorOption(exit)).message;

const integer = (minimum: number, maximum: number) =>
  Schema.Int.check(Schema.isBetween({ minimum, maximum }));

/** Gives the relative luminance of a color at a hue of 0 in rational numbers alone, as the cosine and the sine of 0 are 1 and 0. */
const luminanceOf = (
  lightness: Rational.Rational,
  chroma: Rational.Rational,
): Rational.Rational => {
  const roots = Colorimetry.transform(Color.oklabToLms, [lightness, chroma, zero]);
  const channels = Colorimetry.transform(
    Colorimetry.srgb.xyzToLinear,
    Colorimetry.transform(
      Color.lmsToXyz,
      Triple.map(roots, (root) => Rational.powUnsafe(root, 3)),
    ),
  );
  return Triple.dot(
    Color.luminanceWeights,
    Triple.map(channels, Rational.clamp({ minimum: zero, maximum: one })),
  );
};

const ratioOf = (first: Rational.Rational, second: Rational.Rational): Rational.Rational =>
  Rational.divideUnsafe(
    Rational.sum(Rational.max(first, second), Color.contrastFlare),
    Rational.sum(Rational.min(first, second), Color.contrastFlare),
  );

const numbers = <From extends string, To extends string>(
  matrix: Colorimetry.Matrix<From, To>,
): ReadonlyArray<ReadonlyArray<number>> =>
  matrix.map((row) => row.map((entry) => Rational.toNumberUnsafe(entry)));

const matrices = {
  oklabToLms: numbers(Color.oklabToLms),
  lmsToXyz: numbers(Color.lmsToXyz),
  xyzToLinear: numbers(Colorimetry.srgb.xyzToLinear),
};

const transform = (
  matrix: ReadonlyArray<ReadonlyArray<number>>,
  vector: ReadonlyArray<number>,
): ReadonlyArray<number> =>
  matrix.map((row) => row.reduce((sum, entry, index) => sum + entry * (vector[index] ?? 0), 0));

/** Gives the linear sRGB channels of a color in the numbers of JavaScript. */
const channelsOf = (lightness: number, chroma: number, degrees: number): ReadonlyArray<number> => {
  const hue = (degrees * Math.PI) / 180;
  const roots = transform(matrices.oklabToLms, [
    lightness,
    chroma * Math.cos(hue),
    chroma * Math.sin(hue),
  ]);
  return transform(
    matrices.xyzToLinear,
    transform(
      matrices.lmsToXyz,
      roots.map((root) => root ** 3),
    ),
  );
};

/** Gives the channels of a color in the steps of hex, before they are rounded to whole ones. */
const hexStepsOf = (color: string): ReadonlyArray<number> => {
  const [, lightness = '', chroma, hue] = /^oklch\((\S+) (\S+) (\S+)\)$/.exec(color) ?? [];
  return channelsOf(
    Number.parseFloat(lightness) / (lightness.endsWith('%') ? 100 : 1),
    Number(chroma),
    Number(hue),
  ).map((channel) => {
    const held = Math.min(Math.max(channel, 0), 1);
    return 255 * (held <= 0.0031308 ? 12.92 * held : 1.055 * held ** (1 / 2.4) - 0.055);
  });
};

/** Measures the contrast of two colors as a tool does from hex, in the numbers of JavaScript. */
const hexContrast = (text: string, background: string): number => {
  const luminance = (color: string): number => {
    const [red = 0, green = 0, blue = 0] = hexStepsOf(color).map((step) => {
      const read = Math.round(step) / 255;
      return read <= 0.04045 ? read / 12.92 : ((read + 0.055) / 1.055) ** 2.4;
    });
    return 0.2126 * red + 0.7152 * green + 0.0722 * blue;
  };
  const [first, second] = [luminance(text), luminance(background)];
  return (Math.max(first, second) + 0.05) / (Math.min(first, second) + 0.05);
};

describe('Color', () => {
  const decode = Schema.decodeExit(Color.Color);

  it.each([
    ['oklch(64% 25% 147)', 'oklch(0.64 0.1 147 / 1)'],
    ['OKLCH( 0.1  0.01\t0.1DEG/100% )', 'oklch(0.1 0.01 0.1 / 1)'],
    ['oklch(+6.4e1% 1.0E-1 -147grad / 1e0)', 'oklch(0.64 0.1 -147grad / 1)'],
    ['oklch(.5 0.0000001 1.5RAD)', 'oklch(0.5 0.0000001 1.5rad / 1)'],
    ['oklch(150% 0 0.25turn / 1.5)', 'oklch(1 0 0.25turn / 1)'],
    ['oklch(-10% -0.1 20)', 'oklch(0 0 20 / 1)'],
    ['oklch(none none none)', 'oklch(0 0 0 / 1)'],
  ])('reads %s as CSS Color 4 does and writes it exactly', (color, written) => {
    const decoded = decode(color);
    const encoded = Exit.isSuccess(decoded)
      ? Schema.encodeExit(Color.Color)(decoded.value)
      : undefined;

    expect(encoded).toEqual(Exit.succeed(written));
    expect(decode(written)).toEqual(decoded);
  });

  const syntax =
    'Expected a color written in oklch() as CSS Color 4 writes it, such as oklch(64% 0.17 147), with no math function or relative color';
  const opaque = 'Expected an opaque color, as WCAG 2.2 defines no contrast for a translucent one';
  const inGamut =
    'Expected a color within sRGB, the color space whose relative luminance WCAG 2.2 gives and in which it asks authors to evaluate contrast unless another is known to be used';

  it.each([
    ['#ffffff', syntax],
    ['oklch(50%0 0)', syntax],
    ['oklch(5.% 0 0)', syntax],
    ['oklch(calc(1 / 2) 0 0)', syntax],
    [
      'oklch(50% 0 1e99999)',
      'Expected each number within the range BigDecimal reads exactly, an exponent of at most 10000 either way',
    ],
    ['oklch(50% 0 0 / 50%)', opaque],
    ['oklch(50% 0 0 / none)', opaque],
    ['oklch(70% 0.35 147)', inGamut],
  ])('refuses %s with the reason', (color, message) => {
    expect(messageOf(decode(color))).toBe(message);
  });

  it('refuses a component that CSS does not write exactly', () => {
    expect(
      messageOf(
        Schema.encodeExit(Color.Color)({
          lightness: Rational.makeUnsafe(1n, 3n),
          chroma: zero,
          hue: zero,
          hueUnit: 'deg',
          alpha: one,
        }),
      ),
    ).toBe(
      'Expected a number whose decimal expansion ends, as CSS writes numbers in decimal\n  at ["lightness"]',
    );
  });

  it('takes a color whose channels leave sRGB by less than hex tells, as red does', () => {
    // The channels of red lie at 255.06, −0.39, and −0.14 steps of 255.
    expect(Exit.isSuccess(decode('oklch(62.8% 0.2578 29.23)'))).toBe(true);
    // The green channel lies at −0.77 steps.
    expect(Exit.isSuccess(decode('oklch(62.8% 0.2579 29.23)'))).toBe(false);
    // The red channel lies at 255.85 steps.
    expect(Exit.isSuccess(decode('oklch(84% 0.09 30)'))).toBe(false);
  });
});

describe('contrast', () => {
  /** A color at a hue of 0 within sRGB, a gray where it is light. */
  const color = (lightness: number, saturation: number) => {
    const share = (index: number): Rational.Rational =>
      Rational.makeUnsafe(BigInt(index), 100_000n);
    const l = share(lightness);
    const c = share(lightness > 65_000 ? 0 : Math.trunc((lightness * saturation) / 100_000));
    return {
      written: `oklch(${Decimal.writeExactly(l)} ${Decimal.writeExactly(c)} 0)`,
      luminance: luminanceOf(l, c),
    };
  };

  it.prop(
    'is the number nearest to the exact ratio, which the colors reach, and no display shows more',
    [integer(0, 100_000), integer(0, 20_000), integer(0, 100_000), integer(0, 20_000)],
    ([textLightness, textSaturation, lightness, saturation]) => {
      const [text, background] = [
        color(textLightness, textSaturation),
        color(lightness, saturation),
      ];
      const colors = { text: text.written, background: background.written };
      const exact = ratioOf(text.luminance, background.luminance);
      const above = Rational.sum(exact, Decimal.read('0.0000001'));

      expect(Color.contrast(colors.text, colors.background)).toEqual(
        Exit.succeed(Rational.toNumberUnsafe(exact)),
      );
      expect(Color.reaches(colors, exact)).toEqual(Exit.succeed(true));
      expect(Color.reaches(colors, Rational.min(above, Color.maximumContrastRatio))).toEqual(
        Exit.succeed(Rational.isGreaterThan(above, Color.maximumContrastRatio)),
      );
    },
  );

  it('falls slightly short of 21 for black against white, as the matrices of CSS Color 4 are rounded', () => {
    expect(Color.contrast(black, white)).toEqual(Exit.succeed(20.999999999999993));
    expect(Color.contrast(white, black)).toEqual(Exit.succeed(20.999999999999993));
  });

  it.each(['180deg', '200grad', '0.5turn', '-180', '360000000000180', '1e300turn'])(
    'takes a hue of %s to the angle it stands for',
    (hue) => {
      expect(Color.contrast(`oklch(70% 0.1 ${hue})`, white)).toEqual(
        Color.contrast(`oklch(70% 0.1 ${hue === '1e300turn' ? 0 : 180})`, white),
      );
    },
  );

  it('takes a hue in radians', () => {
    const [inRadians, inDegrees] = ['2rad', `${360 / Math.PI}`].map((hue) =>
      Option.getOrThrow(Exit.getSuccess(Color.contrast(`oklch(70% 0.1 ${hue})`, white))),
    );

    expect(inRadians).toBeCloseTo(inDegrees ?? 0, 12);
  });

  it('names every invalid color', () => {
    expect(messageOf(Color.contrast('#000000', 'oklch(50% 0 0 / 0)'))).toBe(
      `Expected a color written in oklch() as CSS Color 4 writes it, such as oklch(64% 0.17 147), with no math function or relative color
  at ["text"]
Expected an opaque color, as WCAG 2.2 defines no contrast for a translucent one
  at ["background"]`,
    );
  });
});

describe('reaches', () => {
  it('counts a contrast that no display can tell from the ratio as reaching it', () => {
    const colors = { text: 'oklch(0.4 0 0)', background: white };
    const exact = ratioOf(luminanceOf(Decimal.read('0.4'), zero), luminanceOf(one, zero));

    expect(Color.reaches(colors, Rational.sum(exact, Decimal.read('0.000000001')))).toEqual(
      Exit.succeed(true),
    );
    expect(Color.reaches({ text: black, background: white }, Color.maximumContrastRatio)).toEqual(
      Exit.succeed(true),
    );
  });

  it('judges colors in the channels of a display apart from the exact colors', () => {
    const colors = { text: 'oklch(0.47317 0.07 0)', background: white };

    expect(hexContrast(colors.text, colors.background)).toBeLessThan(7);
    expect(Color.reaches(colors, seven)).toEqual(Exit.succeed(true));
    expect(Color.reaches({ ...colors, channelBits: 8 }, seven)).toEqual(Exit.succeed(false));
  });

  it('decides on the channels of a display exactly, at the ratio itself and however close to it', () => {
    const hairsbreadth = Rational.makeUnsafe(1n, 10n ** 40n);
    // The gray of 10 steps of 255 is read back on the linear segment, so its contrast against black is rational.
    const gray = Rational.divideUnsafe(Rational.makeUnsafe(10n, 255n), Decimal.read('12.92'));
    const dark = { text: 'oklch(14.5% 0 0)', background: black, channelBits: 8 };
    const same = { text: 'oklch(50% 0.1 30)', background: 'oklch(50% 0.1 30)', channelBits: 8 };

    expect(Color.reaches(dark, ratioOf(gray, zero))).toEqual(Exit.succeed(true));
    expect(Color.reaches(dark, Rational.sum(ratioOf(gray, zero), hairsbreadth))).toEqual(
      Exit.succeed(false),
    );
    expect(Color.reaches(same, one)).toEqual(Exit.succeed(true));
    expect(Color.reaches(same, Rational.sum(one, hairsbreadth))).toEqual(Exit.succeed(false));
  });

  it('takes the ratio alone as well', () => {
    expect(pipe({ text: black, background: white }, Color.reaches(seven))).toEqual(
      Exit.succeed(true),
    );
  });

  it('refuses a ratio and bits that no colors have, with the reasons', () => {
    expect(
      messageOf(
        Color.reaches(
          { text: black, background: white, channelBits: 17 },
          Rational.fromBigInt(25n),
        ),
      ),
    ).toBe(
      `Expected from 1 to 16 bits per channel, as displays and image formats hold them
  at ["channelBits"]
Expected a contrast ratio from 1:1 to 21:1, the range of the contrast WCAG 2.2 defines
  at ["ratio"]`,
    );
  });
});

describe('verify', () => {
  const gray = { text: 'oklch(50% 0 0)', background: white };

  it.each([
    ['16/1', 400, '7/1'],
    ['22/1', 400, '7/1'],
    ['24/1', 400, '9/2'],
    ['56/3', 600, '7/1'],
    ['56/3', 700, '9/2'],
  ])(
    'asks of text that is %s px small at weight %i for a contrast of %s',
    (size, fontWeight, ratio) => {
      const exit = Color.verify({
        text: white,
        background: white,
        step: stepOf(size, size),
        fontWeight,
      });

      expect(Option.getOrThrow(Exit.findErrorOption(exit))).toMatchObject({
        _tag: 'ContrastShortfall',
        contrast: 1,
        requiredContrast: Rational.fromStringUnsafe(ratio),
      });
    },
  );

  it('gives the contrast of a pair that has the one its text needs, and fails otherwise', () => {
    expect(Color.verify({ ...gray, ...heading })).toEqual(Color.contrast(gray.text, white));
    expect(messageOf(Color.verify({ ...gray, ...body }))).toBe(
      'Expected a contrast of at least 7:1 for text of 16 px at weight 400, as WCAG 2.2 Contrast (Enhanced) requires',
    );
  });

  it('holds a pair to a stricter contrast that the project asks for', () => {
    expect(
      messageOf(Color.verify({ ...gray, ...heading, minimumContrast: Decimal.read('6.5') })),
    ).toBe('Expected a contrast of at least 6.5:1, the ratio the project asks for');
  });

  it('takes a step of a type scale', () => {
    const [step] = Option.getOrThrow(
      Exit.getSuccess(
        Typography.scale({
          minimumFactor: Decimal.read('1.2'),
          maximumFactor: Decimal.read('1.25'),
          maximumBodyFontSize: Rational.fromBigInt(20n),
        }),
      ),
    );

    expect(
      step &&
        Exit.isSuccess(Color.verify({ text: black, background: white, step, fontWeight: 400 })),
    ).toBe(true);
  });

  it.prop(
    'gives the contrast that a tool measures from hex for a channel of 8 bits',
    [integer(5_000, 60_000), integer(0, 10_000), integer(0, 359_999), integer(0, 100_000)],
    ([lightness, saturation, hue, backgroundLightness]) => {
      const text = `oklch(${lightness / 100_000} ${((lightness * saturation) / 1e10).toFixed(5)} ${hue / 1000})`;
      const background = `oklch(${backgroundLightness / 100_000} 0 0)`;
      // A channel within a step of 16 bits of halfway counts as there, where a tool may still round it down.
      if (
        [text, background].flatMap(hexStepsOf).some((step) => Math.abs((step % 1) - 0.5) < 1 / 256)
      ) {
        return;
      }
      const exit = Color.verify({ text, background, ...body, channelBits: 8 });
      const error = Option.getOrUndefined(Exit.findErrorOption(exit));
      const contrast = Exit.isSuccess(exit)
        ? exit.value
        : error?._tag === 'ContrastShortfall'
          ? error.contrast
          : undefined;

      expect(contrast).toBeCloseTo(hexContrast(text, background), 11);
    },
  );

  it('refuses a step that shrinks, a font weight of 0, and a contrast below the standard, with the reasons', () => {
    expect(
      messageOf(
        Color.verify({
          ...gray,
          step: stepOf('24/1', '12/1'),
          fontWeight: 0,
          minimumContrast: Rational.fromBigInt(25n),
        }),
      ),
    ).toBe(
      `Expected a maximum size of 24 px to 38.4 px, so that the step never shrinks below its size at the minimum viewport width and grows no faster than text that can be enlarged to 200 %, as WCAG 2.2 Resize Text requires, within the 300 % page zoom of Safari, the lowest maximum among the Baseline core browsers
  at ["step"]["maximumSize"]
Expected a font weight from 1 to 1000, as CSS Fonts allows
  at ["fontWeight"]
Expected a minimum contrast of at most 21:1, the largest contrast WCAG 2.2 defines, of black against white
  at ["minimumContrast"]`,
    );
    expect(
      messageOf(Color.verify({ ...gray, ...body, minimumContrast: Rational.fromBigInt(5n) })),
    ).toBe(
      `Expected a minimum contrast of at least 7:1, the ratio WCAG 2.2 Contrast (Enhanced) requires for text of 16 px at weight 400
  at ["minimumContrast"]`,
    );
  });
});

describe('shade', () => {
  it.each([
    [
      'keeps a color that has the contrast',
      'oklch(0.1234567 0.01 30)',
      white,
      'oklch(0.1234567 0.01 30)',
    ],
    [
      'darkens a color and takes the largest chroma that sRGB holds',
      'oklch(64% 0.17 147)',
      white,
      'oklch(0.4491 0.13347 147)',
    ],
    [
      'lightens a color against a dark background',
      'oklch(64% 0.17 147)',
      black,
      'oklch(0.65288 0.17 147)',
    ],
    [
      'moves a color that has the contrast in hex alone',
      'oklch(66.8% 0.01 167)',
      black,
      'oklch(0.66817 0.01 167)',
    ],
    ['keeps the unit of the hue', 'oklch(64% 0.17 0.4turn)', black, 'oklch(0.65314 0.17 0.4turn)'],
    // sRGB holds the chroma of 0.16121 at this lightness and leaves out that of 0.161219.
    [
      'takes the largest chroma below one of many decimal places',
      'oklch(0.4 0.161219 3)',
      white,
      'oklch(0.4 0.16121 3)',
    ],
  ])('%s', (_, color, background, expected) => {
    expect(Color.shade({ color, background, ...body })).toEqual(Exit.succeed(expected));
  });

  it('takes the shade closest by deltaEOK, not by lightness alone', () => {
    expect(
      Color.shade({ color: 'oklch(54% 0.16 0)', background: 'oklch(56.2% 0 0)', ...heading }),
    ).toEqual(Exit.succeed('oklch(0.0869 0.03524 0)'));
  });

  it.each([
    ['oklch(64% 0.17 147)', white, '7/1'],
    ['oklch(64% 0.17 147)', white, '10/1'],
    ['oklch(55% 0.18 300)', 'oklch(98% 0.01 90)', '7/1'],
    ['oklch(60% 0.2 30)', white, '7/1'],
    ['oklch(40% 0.1 250)', 'oklch(15% 0.02 250)', '7/1'],
    ['oklch(50% 0.08 200)', 'oklch(20% 0 0)', '7/1'],
  ])('finds for %s on %s a contrast of %s both exactly and in hex', (color, background, ratio) => {
    const minimumContrast = Rational.fromStringUnsafe(ratio);
    const text = Option.getOrThrow(
      Exit.getSuccess(Color.shade({ color, background, ...body, minimumContrast })),
    );

    expect(Color.reaches({ text, background }, minimumContrast)).toEqual(Exit.succeed(true));
    expect(Color.reaches({ text, background, channelBits: 8 }, minimumContrast)).toEqual(
      Exit.succeed(true),
    );
    expect(hexContrast(text, background)).toBeGreaterThanOrEqual(
      Rational.toNumberUnsafe(minimumContrast),
    );
  });

  it('passes over a shade that tools round differently', () => {
    const background = 'oklch(15% 0.02 250)';
    // A few ten-thousandths of a step separate its green channel from the middle of two steps.
    const text = 'oklch(0.6856 0.1 250)';

    expect(Color.reaches({ text, background, channelBits: 8 }, seven)).toEqual(Exit.succeed(true));
    expect(hexContrast(text, background)).toBeLessThan(7);
    expect(Color.shade({ color: 'oklch(40% 0.1 250)', background, ...body })).not.toEqual(
      Exit.succeed(text),
    );
  });

  it('rests on a largest chroma in sRGB that rises with the lightness to one peak and falls after it', () => {
    // A channel at a lightness L and a chroma sL is L³ f(s) for a cubic f, so the lightest color in sRGB of a saturation s has a lightness of max f(s)^(−1/3).
    const saturations = Array.from({ length: 200 }, (_, index) => index / 250);

    for (let hue = 0; hue < 360; hue += 3) {
      const channels = saturations.map((saturation) => channelsOf(1, saturation, hue));
      const isHeld = channels.map((values) => Math.min(...values) >= 0);
      const lightest = channels
        .slice(0, isHeld.indexOf(false))
        .map((values) => Math.max(...values) ** (-1 / 3));
      const chromas = lightest.map((lightness, index) => lightness * (saturations[index] ?? 0));

      expect(isHeld.lastIndexOf(true), `${hue}°`).toBe(lightest.length - 1);
      expect(lightest, `${hue}°`).toEqual(lightest.toSorted((a, b) => b - a));
      expect(chromas, `${hue}°`).toEqual(chromas.toSorted((a, b) => a - b));
    }
  });

  it('fails where no shade has the contrast', () => {
    expect(
      messageOf(
        Color.shade({ color: 'oklch(64% 0.17 147)', background: 'oklch(60% 0 0)', ...body }),
      ),
    ).toBe(
      'Expected a background against which a shade of the color within sRGB reaches 7:1, the contrast WCAG 2.2 Contrast (Enhanced) requires for text of 16 px at weight 400',
    );
  });

  it('refuses a step and a contrast that no text has, with the reasons', () => {
    expect(
      messageOf(
        Color.shade({
          color: black,
          background: white,
          step: stepOf('12/1', '15/1'),
          fontWeight: 1200,
          minimumContrast: Rational.fromBigInt(25n),
        }),
      ),
    ).toBe(
      `Expected a minimum size of at least 13 px, the smallest size of the USWDS 3 theme type scale
  at ["step"]["minimumSize"]
Expected a font weight from 1 to 1000, as CSS Fonts allows
  at ["fontWeight"]
Expected a minimum contrast of at most 21:1, the largest contrast WCAG 2.2 defines, of black against white
  at ["minimumContrast"]`,
    );
  });
});

describe('types', () => {
  it('keep the spaces of the matrices apart, as the cube roots of the cone responses are cubed between two', () => {
    const roots = Colorimetry.transform(Color.oklabToLms, [one, zero, zero]);

    // @ts-expect-error The cube roots of the cone responses are taken for the responses.
    Colorimetry.transform(Color.lmsToXyz, roots);
    // @ts-expect-error The matrix that gives XYZ is taken for one that takes XYZ.
    Colorimetry.transform(Color.lmsToXyz, Colorimetry.xyzOf(Tristimulus.white));
    // @ts-expect-error The matrix of a medium is taken for one of Oklab.
    Colorimetry.transform(Colorimetry.srgb.xyzToLinear, roots);
    expect(roots).toEqual([one, one, one]);
  });
});
