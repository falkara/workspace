// Written by the design program from the design `Presentation`, so every change by hand is lost when the design program runs.
import { describe, expect, it } from '@effect/vitest';

// The files that the design program writes, by their paths from the package, but this test, which `import.meta.glob` leaves out.
const designed = ['./vite.config.ts', './package.test.ts', './src/Entrypoint.ts'];
// The modules that the translator writes from the theory, by their paths from the package without their extension.
const translated = [
  './src/Colorimetry/Chromaticity',
  './src/Colorimetry/Tristimulus',
  './src/Layout',
  './src/Length',
  './src/Viewport',
];

describe('provenance', () => {
  it('opens every file that the design program writes with its header, every module that the translator writes and its test with the header of the translator, and no other file of the package', () => {
    // Every file of the package by its path and its text, but its dependencies and what Vite+ packs.
    const files = Object.entries(
      import.meta.glob(['./**/*', '!./dist/**'], { query: '?raw', import: 'default', eager: true }),
    );
    // The files whose first line is a header of a program, a comment of TypeScript or of Markdown that opens with `Written by`, the program, and `from`.
    const headedBy = (program: string): ReadonlyArray<string> =>
      files
        .filter(
          ([, text]) =>
            text.startsWith(`// Written by ${program} from`) ||
            text.startsWith(`<!-- Written by ${program} from`),
        )
        .map(([path]) => path)
        .sort();

    expect(headedBy('the design program')).toEqual([...designed].sort());
    expect(headedBy('the translator')).toEqual(
      files
        .map(([path]) => path)
        .filter((path) =>
          translated.some((module) => path === `${module}.ts` || path === `${module}.test.ts`),
        )
        .sort(),
    );
  });
});
