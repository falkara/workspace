import { describe, expect, it } from '@effect/vitest';
import { Effect, Exit, Option, Rational, Record, Schema } from 'effect';

import * as Colorimetry from '#src/Colorimetry';
import * as Chromaticity from '#src/Colorimetry/Chromaticity';
import * as Tristimulus from '#src/Colorimetry/Tristimulus';
import * as Decimal from '#src/Decimal';
import * as Triple from '#src/Triple';

const rational = Rational.fromStringUnsafe;
const zero = rational('0');
const one = rational('1');

const valueOf = <A, E>(exit: Exit.Exit<A, E>): A => Option.getOrThrow(Exit.getSuccess(exit));

const errorOf = <A, E>(exit: Exit.Exit<A, E>): E => Option.getOrThrow(Exit.findErrorOption(exit));

const rowOf = (wavelength: number, xBar: string, yBar: string, zBar: string) => ({
  wavelength,
  xBar: Decimal.read(xBar),
  yBar: Decimal.read(yBar),
  zBar: Decimal.read(zBar),
});

/** Rows of the CIE 1931 2° observer as the CIE publishes them. */
const rows = {
  518: rowOf(518, '0.04798504', '0.6708752', '0.08998272'),
  532: rowOf(532, '0.18914', '0.8849624', '0.03693564'),
  630: rowOf(630, '0.6424', '0.265', '0.00004999999'),
};

const lightOf = ({ xBar, yBar, zBar }: (typeof rows)[518]): Tristimulus.Tristimulus =>
  Tristimulus.makeUnsafe({ X: xBar, Y: yBar, Z: zBar });

const purple = valueOf(Colorimetry.complementaryWavelength(rows[518]));
const green = valueOf(Colorimetry.dominantWavelength(rows[518]));

const standardMedia: ReadonlyArray<Colorimetry.Medium> = Object.values(Colorimetry.media);

const media = [
  ...standardMedia.map((medium) => [medium.colorSpace, medium] as const),
  ...standardMedia.map(
    (medium) =>
      [`${medium.colorSpace} on the exact white`, Colorimetry.onExactWhite(medium)] as const,
  ),
];

const channelsOf = (
  medium: Colorimetry.Medium,
  color: Tristimulus.Tristimulus,
): Triple.Triple<Rational.Rational> =>
  Colorimetry.transform(medium.xyzToLinear, Colorimetry.xyzOf(color));

const colorOf = (
  medium: Colorimetry.Medium,
  channels: Triple.Triple<Rational.Rational>,
): Tristimulus.Tristimulus => {
  const [X, Y, Z] = Colorimetry.transform(medium.linearToXyz, channels);
  return Tristimulus.makeUnsafe({ X, Y, Z });
};

/** Writes the gray of a medium whose linear channels are all the same, and gives that channel as it is written. */
const writeChannel = (medium: Colorimetry.Medium, channel: Rational.Rational): string => {
  const color = valueOf(Colorimetry.inGamut(medium, colorOf(medium, [channel, channel, channel])));
  const [, colorSpace, ...channels] =
    /^color\((\S+) (\S+) (\S+) (\S+)\)$/.exec(Colorimetry.write(medium, color)) ?? [];

  expect(colorSpace).toBe(medium.colorSpace);
  expect(new Set(channels).size).toBe(1);
  return channels[0] ?? '';
};

/** Tells whether a vector is a positive multiple of another. */
const isAlong = (
  first: Triple.Triple<Rational.Rational>,
  second: Triple.Triple<Rational.Rational>,
): boolean =>
  Triple.cross(first, second).every(Rational.isZero) &&
  Rational.isPositive(Triple.dot(first, second));

const largest = (channels: Triple.Triple<Rational.Rational>): Rational.Rational =>
  channels.reduce(Rational.max);

describe('dominantWavelength and complementaryWavelength', () => {
  it('point to the spectral light and away from it', () => {
    const spectralLight = lightOf(rows[518]);

    expect(green).toEqual({ spectralLight, direction: spectralLight });
    expect(purple).toEqual({
      spectralLight,
      direction: Tristimulus.scale(spectralLight, rational('-1')),
    });
  });

  it.each([
    ['dominant', Colorimetry.dominantWavelength],
    ['complementary', Colorimetry.complementaryWavelength],
  ])('refuse what no %s wavelength has, with the reasons', (name, hueOf) => {
    const range = `Expected a ${name} wavelength from 360 nm to 830 nm, the range over which ISO/CIE 11664-1 tabulates the CIE 1931 2° observer, so that the observer's color-matching functions are known there
  at ["wavelength"]`;
    const { X, Y, Z } = Tristimulus.scale(Tristimulus.white, rational('1/7'));

    expect(errorOf(hueOf({ ...rows[518], wavelength: 359 })).message).toBe(range);
    expect(errorOf(hueOf({ ...rows[518], wavelength: 831, xBar: rational('-1') })).message).toBe(
      `${range}
Expected an x̄ of at least 0, as no color-matching function of the CIE 1931 2° observer is negative
  at ["xBar"]`,
    );
    expect(errorOf(hueOf({ wavelength: 518, xBar: zero, yBar: zero, zBar: zero })).message).toBe(
      'Expected x̄, ȳ and z̄ not to be all 0, so that there is a spectral light to mix with the white',
    );
    expect(errorOf(hueOf({ wavelength: 518, xBar: X, yBar: Y, zBar: Z })).message).toBe(
      'Expected a spectral light not parallel to the white, so that mixing it with the white changes the hue, as no spectral light of the observer has the chromaticity of the white',
    );
  });
});

describe('media', () => {
  it.each([
    [
      'srgb',
      [
        '506752/1228815 87881/245763 12673/70218',
        '87098/409605 175762/245763 12673/175545',
        '7918/409605 87881/737289 1001167/1053270',
      ],
      [
        '12831/3959 -329/214 -1974/3959',
        '-851781/878810 1648619/878810 36519/878810',
        '705/12673 -2585/12673 705/667',
      ],
    ],
    [
      'displayP3',
      [
        '608311/1250200 189793/714400 198249/1000160',
        '35783/156275 247089/357200 198249/2500400',
        '0/1 32229/714400 5220557/5000800',
      ],
      [
        '446124/178915 -333277/357830 -72051/178915',
        '-14852/17905 63121/35810 423/17905',
        '11844/330415 -50337/660830 316169/330415',
      ],
    ],
    [
      'rec2020',
      [
        '63426534/99577255 20160776/139408157 47086771/278816314',
        '26158966/99577255 472592308/697040785 8267143/139408157',
        '0/1 19567812/697040785 295819943/278816314',
      ],
      [
        '30757411/17917100 -6372589/17917100 -4539589/17917100',
        '-19765991/29648200 47925759/29648200 467509/29648200',
        '792561/44930125 -1921689/44930125 42328811/44930125',
      ],
    ],
  ] as const)('convert %s by the matrices of CSS Color 4', (name, linearToXyz, xyzToLinear) => {
    const write = (matrix: Triple.Triple<Triple.Triple<Rational.Rational>>) =>
      matrix.map((row) => row.map(Rational.format).join(' '));

    expect(write(Colorimetry.media[name].linearToXyz)).toEqual(linearToXyz);
    expect(write(Colorimetry.media[name].xyzToLinear)).toEqual(xyzToLinear);
  });

  it.each(media)('take channels of 1 in %s to its white and back', (_, medium) => {
    const color = valueOf(Colorimetry.inMedium(Colorimetry.white, medium));

    expect(color.Y).toEqual(one);
    expect(Chromaticity.ofTristimulus(color)).toEqual(Option.some(medium.white));
    expect(channelsOf(medium, color)).toEqual([one, one, one]);
  });

  it.each(standardMedia.map((medium) => [medium.colorSpace, medium] as const))(
    'rest %s on the white of its standard or on the exact one',
    (_, medium) => {
      expect(medium.white).toEqual({ x: Decimal.read('0.3127'), y: Decimal.read('0.329') });
      expect(Colorimetry.onExactWhite(medium).white).toEqual(Chromaticity.white);
    },
  );
});

describe('inGamut', () => {
  it.each([
    ['srgb', '1', undefined],
    ['srgb', '100001/100000', 'from 0 to 1; its red channel is 1.00001'],
    ['srgb', '-1/100000', 'from 0 to 1; its red channel is -0.00001'],
    // BT.2100 encodes up to 10 000 cd/m², and the white lies at 203 cd/m².
    ['rec2100Pq', '10000/203', undefined],
    ['rec2100Pq', '10001/203', 'from 0 to 49.26108; its red channel is 49.26601'],
    ['rec2100Hlg', '2', 'from 0 to 1; its red channel is 2'],
  ] as const)('judges in %s a red channel of %s', (name, red, reason) => {
    const medium: Colorimetry.Medium = Colorimetry.media[name];
    const color = colorOf(medium, [rational(red), one, zero]);

    expect(Colorimetry.inGamut(medium, color)).toEqual(
      reason === undefined
        ? Exit.succeed(color)
        : Exit.fail(
            new Colorimetry.OutOfGamut({
              medium: medium.colorSpace,
              message: `Expected a color within the gamut of ${medium.colorSpace}, each linear channel ${reason}`,
            }),
          ),
    );
  });
});

describe('write', () => {
  /** The transfer functions as CSS Color 4 and ITU-R BT.2100 print them, in the numbers of JavaScript. */
  const encode: { readonly [Space in Colorimetry.ColorSpace]: (channel: number) => number } = {
    srgb: (channel) =>
      channel <= 0.0031308 ? 12.92 * channel : 1.055 * channel ** (1 / 2.4) - 0.055,
    'display-p3': (channel) => encode.srgb(channel),
    rec2020: (channel) => channel ** (1 / 2.4),
    'rec2100-pq': (channel) => {
      const power = ((channel * 203) / 10_000) ** 0.1593017578125;
      return ((0.8359375 + 18.8515625 * power) / (1 + 18.6875 * power)) ** 78.84375;
    },
    'rec2100-hlg': (channel) =>
      channel / 3.7743 <= 1 / 12
        ? Math.sqrt((3 * channel) / 3.7743)
        : 0.17883277 * Math.log((12 * channel) / 3.7743 - 0.28466892) + 0.55991073,
  };

  it.prop(
    'encodes a channel as the standard of its medium does, to the nearest fifth decimal place',
    [Schema.Int.check(Schema.isBetween({ minimum: 0, maximum: 1000 }))],
    ([index]) => {
      for (const medium of standardMedia) {
        // The cube draws many channels of the segment near black, which each standard encodes in its own way.
        const channel = Rational.multiply(
          Rational.powUnsafe(Rational.makeUnsafe(BigInt(index), 1000n), 3),
          medium.peak,
        );
        const written = writeChannel(medium, channel);

        expect(written).toMatch(/^(?:0|1|0\.\d{1,5})$/);
        expect(
          Math.abs(Number(written) - encode[medium.colorSpace](Rational.toNumberUnsafe(channel))),
          medium.colorSpace,
        ).toBeLessThan(0.000005 + 1e-12);
      }
    },
  );

  it.each([
    ['srgb', '0', '0'],
    // The curve begins at 0.0031308, and the linear segment would give 0.04522.
    ['srgb', '7/2000', '0.04499'],
    ['srgb', '1', '1'],
    ['rec2020', '1', '1'],
    ['rec2100Pq', '0', '0'],
    ['rec2100Pq', '1', '0.58069'],
    ['rec2100Pq', '10000/203', '1'],
    ['rec2100Hlg', '0', '0'],
    // CSS Color HDR prints the scale that puts the white at 0.75 to 4 decimal places.
    ['rec2100Hlg', '1', '0.74999'],
  ] as const)('gives in %s a channel of %s as %s', (name, channel, written) => {
    expect(writeChannel(Colorimetry.media[name], rational(channel))).toBe(written);
  });

  it('rounds a channel however close it lies to halfway, and from halfway up', () => {
    // On its first segment, HLG encodes this channel as 0.123455.
    const halfway = Rational.divideUnsafe(
      Rational.multiply(Rational.powUnsafe(Decimal.read('0.123455'), 2), Colorimetry.hlgScale),
      rational('3'),
    );
    const hairsbreadth = Decimal.read('1e-60');

    expect(
      [Rational.subtract(halfway, hairsbreadth), halfway, Rational.sum(halfway, hairsbreadth)].map(
        (channel) => writeChannel(Colorimetry.rec2100Hlg, channel),
      ),
    ).toEqual(['0.12345', '0.12346', '0.12346']);
    // On its first segment, sRGB encodes this channel as 0.000015.
    expect(
      writeChannel(
        Colorimetry.srgb,
        Rational.divideUnsafe(Decimal.read('0.000015'), Decimal.read('12.92')),
      ),
    ).toBe('0.00002');
  });
});

describe('purest', () => {
  it.each(media)(
    'mixes the white of %s with the direction of a hue up to the edge of the gamut and the white level',
    (_, medium) => {
      const white = Colorimetry.xyzOf(Tristimulus.white);

      for (const hue of [purple, green]) {
        const color = valueOf(Colorimetry.inMedium(Colorimetry.purest({ hue }), medium));
        const xyz = Colorimetry.xyzOf(color);
        const direction = Colorimetry.xyzOf(hue.direction);
        const plane = Triple.cross(white, direction);
        const channels = channelsOf(medium, color);
        const changes = channelsOf(medium, hue.direction);

        // The color αW + βD of the white W and the direction D gives αW × D and βW × D here.
        expect(isAlong(Triple.cross(xyz, direction), plane)).toBe(true);
        expect(isAlong(Triple.cross(white, xyz), plane)).toBe(true);
        // A channel at 0 that falls along the direction keeps every purer color out of the gamut.
        expect(
          channels.some(
            (channel, index) =>
              Rational.isZero(channel) && Rational.isNegative(changes[index] ?? zero),
          ),
        ).toBe(true);
        expect(Colorimetry.inGamut(medium, color)).toEqual(Exit.succeed(color));
        expect(largest(channels)).toEqual(one);
      }
    },
  );

  it.each([rows[532], rows[630]])(
    'gives the spectral light of $wavelength nm itself where the gamut holds it',
    (row) => {
      const light = lightOf(row);
      const definition = Colorimetry.purest({ hue: valueOf(Colorimetry.dominantWavelength(row)) });

      for (const [name, medium] of media) {
        const color = valueOf(Colorimetry.inMedium(definition, medium));

        expect(isAlong(Colorimetry.xyzOf(color), Colorimetry.xyzOf(light)), name).toBe(
          name.startsWith('rec'),
        );
        expect(largest(channelsOf(medium, color)), name).toEqual(one);
      }
    },
  );

  const purestAt = (medium: Colorimetry.Medium, headroom: string) =>
    Colorimetry.inMedium(
      Colorimetry.purest({
        hue: purple,
        headroom: Colorimetry.relativeToWhite(rational(headroom)),
      }),
      medium,
    );

  it('brings the largest channel to the headroom', () => {
    expect(
      largest(
        channelsOf(Colorimetry.rec2100Pq, valueOf(purestAt(Colorimetry.rec2100Pq, '10000/203'))),
      ),
    ).toEqual(rational('10000/203'));
  });

  it.each([
    [
      'srgb',
      '2',
      'Expected a headroom of at most 1 for srgb, so that the color stays within the medium, as its channels reach no further than its white',
    ],
    [
      'rec2100Pq',
      '50',
      'Expected a headroom of at most 10000/203 for rec2100-pq, so that the color stays within the medium, as BT.2100 encodes no luminance above 10 000 cd/m²',
    ],
    [
      'rec2100Hlg',
      '2',
      'Expected a headroom of at most 1 for rec2100-hlg, so that the color stays within the medium, as how far HLG reaches above the white is not decided yet',
    ],
    [
      'srgb',
      '0',
      'Expected a positive headroom, so that the color gives off light, as the purest color of a hue is not black',
    ],
  ] as const)('refuses in %s a headroom of %s, with the reason', (name, headroom, message) => {
    expect(errorOf(purestAt(Colorimetry.media[name], headroom)).message).toBe(
      `${message}\n  at ["headroom"]`,
    );
  });
});

describe('definitions', () => {
  const brand = Colorimetry.purest({ hue: purple });
  const dimmed = Colorimetry.purest({
    hue: purple,
    headroom: Colorimetry.relativeToWhite(rational('1/2')),
  });

  it('are written in every medium of a record under its name', () => {
    const exact = Record.map(Colorimetry.media, Colorimetry.onExactWhite);

    for (const selected of [Colorimetry.media, exact]) {
      expect(Colorimetry.writeMedia(brand, selected)).toEqual(
        Exit.succeed(
          Record.map(selected, (medium: Colorimetry.Medium) =>
            Colorimetry.write(medium, valueOf(Colorimetry.inMedium(brand, medium))),
          ),
        ),
      );
    }
    expect(Colorimetry.writeMedia(brand)).toEqual(Colorimetry.writeMedia(brand, Colorimetry.media));
  });

  it('take the exception of byMedium in its medium alone, on either white', () => {
    const excepted = Colorimetry.byMedium(brand, { displayP3: dimmed });

    for (const [name, medium] of media) {
      expect(Colorimetry.inMedium(excepted, medium), name).toEqual(
        Colorimetry.inMedium(medium.colorSpace === 'display-p3' ? dimmed : brand, medium),
      );
    }
  });

  it('fail in every medium that refuses them, with its name and the reason', () => {
    const exit = Colorimetry.writeMedia(
      Colorimetry.purest({
        hue: purple,
        headroom: Colorimetry.relativeToWhite(rational('2')),
      }),
    );
    const failures = Exit.isFailure(exit)
      ? exit.cause.reasons.flatMap((reason) => (reason._tag === 'Fail' ? [reason.error] : []))
      : [];

    expect(failures.map(({ medium }) => medium)).toEqual([
      'srgb',
      'displayP3',
      'rec2020',
      'rec2100Hlg',
    ]);
    expect(failures[0]).toMatchObject({
      _tag: 'FailedInMedium',
      error: { _tag: 'SchemaError' },
      message:
        'In srgb: Expected a headroom of at most 1 for srgb, so that the color stays within the medium, as its channels reach no further than its white\n  at ["headroom"]',
    });
  });

  it('fail by the rule that defines them', () => {
    const leaving = Colorimetry.define((medium) =>
      Effect.flatMap(Colorimetry.inMedium(brand, medium), (color) =>
        Colorimetry.inGamut(medium, Tristimulus.add(color, purple.direction)),
      ),
    );

    expect(errorOf(Colorimetry.inMedium(leaving, Colorimetry.srgb))).toMatchObject({
      _tag: 'OutOfGamut',
      medium: 'srgb',
      message:
        'Expected a color within the gamut of srgb, each linear channel from 0 to 1; its red channel is 1.92074',
    });
  });
});

describe('mix', () => {
  const tint = Colorimetry.purest({ hue: purple });
  const mixtureOf = (
    share: string,
    luminance: string,
    colors = { base: Colorimetry.white, tint },
  ) =>
    Colorimetry.mix({
      ...colors,
      share: rational(share),
      luminance: Colorimetry.relativeLuminance(rational(luminance)),
    });

  it.each(['0', '1/20', '1/3', '1'])(
    'mixes a share of %s of the tint into the base as lights mix, at the luminance given',
    (share) => {
      for (const [name, medium] of media) {
        const xyzOf = (definition: Colorimetry.Definition<unknown>) =>
          Colorimetry.xyzOf(valueOf(Colorimetry.inMedium(definition, medium)));
        const [base, tinted, color] = Triple.map(
          [Colorimetry.white, tint, mixtureOf(share, '1/10')],
          xyzOf,
        );
        const mixture = Triple.zipWith(
          Triple.scale(base, Rational.subtract(one, rational(share))),
          Triple.scale(tinted, rational(share)),
          Rational.sum,
        );

        expect(isAlong(color, mixture), name).toBe(true);
        expect(color[1], name).toEqual(rational('1/10'));
      }
    },
  );

  it('fails where the luminance takes the mixture out of the gamut', () => {
    expect(errorOf(Colorimetry.writeMedia(mixtureOf('1', '1')))).toMatchObject({
      medium: 'srgb',
      error: { _tag: 'OutOfGamut', medium: 'srgb' },
      message:
        'In srgb: Expected a color within the gamut of srgb, each linear channel from 0 to 1; its red channel is 3.92117',
    });
  });

  it('fails where the colors mix to black', () => {
    const black = Colorimetry.define((medium) =>
      Colorimetry.inGamut(medium, Tristimulus.scale(Tristimulus.white, zero)),
    );
    const mixture = Colorimetry.mix({
      base: black,
      tint: black,
      share: rational('1/2'),
      luminance: Colorimetry.relativeLuminance(one),
    });

    expect(errorOf(Colorimetry.inMedium(mixture, Colorimetry.srgb))).toMatchObject({
      _tag: 'BlackMixture',
      medium: 'srgb',
      message:
        'Expected a mixture that gives off light, so that it can be scaled to a luminance; its base and tint mix to black in srgb',
    });
  });

  it('refuses a share and a luminance that no mixture has, with the reasons', () => {
    const share =
      'Expected a share of the tint from 0 to 1, as the percentage of the tint in color-mix() runs from 0% to 100%\n  at ["share"]';

    expect(errorOf(Colorimetry.inMedium(mixtureOf('3/2', '0'), Colorimetry.srgb)).message).toBe(
      `${share}\nExpected a positive luminance, so that the surface gives off light\n  at ["luminance"]`,
    );
    expect(errorOf(Colorimetry.inMedium(mixtureOf('-1/2', '3/2'), Colorimetry.srgb)).message).toBe(
      `${share}\nExpected a luminance of at most 1, the luminance of the white, as a surface is no brighter than the white\n  at ["luminance"]`,
    );
  });
});

describe('types', () => {
  const brand = Colorimetry.purest({ hue: purple });
  const color = valueOf(Colorimetry.inMedium(brand, Colorimetry.srgb));

  it('keep the spaces of vectors and matrices apart', () => {
    const channels = Colorimetry.transform(Colorimetry.srgb.xyzToLinear, Colorimetry.xyzOf(color));

    // @ts-expect-error The matrix to XYZ takes linear channels.
    Colorimetry.transform(Colorimetry.srgb.linearToXyz, Colorimetry.xyzOf(color));
    // @ts-expect-error The linear channels of sRGB are not those of Display P3.
    Colorimetry.transform(Colorimetry.displayP3.linearToXyz, channels);
    // @ts-expect-error The linear channels on the white of the standard are not those on the exact white.
    Colorimetry.transform(Colorimetry.onExactWhite(Colorimetry.srgb).linearToXyz, channels);
  });

  it('write a color only in the medium that is proven to hold it', () => {
    // @ts-expect-error A color in the gamut of sRGB is not proven to lie in that of Display P3.
    Colorimetry.write(Colorimetry.displayP3, color);
    // @ts-expect-error A color on the white of the standard is not proven on the exact white.
    Colorimetry.write(Colorimetry.onExactWhite(Colorimetry.srgb), color);
    // @ts-expect-error A color not proven to lie in any gamut is not written.
    Colorimetry.write(Colorimetry.srgb, Tristimulus.white);
    // @ts-expect-error A color proven in sRGB is not one of whichever medium the rule is given.
    Colorimetry.define(() => Colorimetry.inGamut(Colorimetry.srgb, Tristimulus.white));
  });

  it('keep a luminance, a headroom, and a relative luminance apart', () => {
    // @ts-expect-error A luminance in cd/m² is not relative to the white.
    Colorimetry.purest({ hue: purple, headroom: Colorimetry.pqPeakLuminance });
    // @ts-expect-error A number without a brand is not relative to the white.
    Colorimetry.purest({ hue: purple, headroom: one });
    const mixture = { base: Colorimetry.white, tint: brand, share: one };
    // @ts-expect-error The white level bounds a linear channel, not the luminance.
    Colorimetry.mix({ ...mixture, luminance: Colorimetry.whiteLevel });
  });

  it('take exceptions by the names of media alone', () => {
    const exceptions = { displayP3: brand, cmyk: brand };
    // @ts-expect-error A name of no medium is refused, even in a variable.
    Colorimetry.byMedium(brand, exceptions);
  });
});
