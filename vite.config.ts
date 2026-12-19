import { globSync, readFileSync } from 'node:fs';

import { Result, Schema } from 'effect';
import { Toml } from 'effect/encoding';
import { defineConfig, mergeConfig } from 'vite-plus';

// The configuration that every project of Falkara Workspace starts from, read from its source, as the repository checks itself before it packs the library.
import { workspace } from './libraries/workspace/src/Vite';

// The sources of the theory, the templates among them, and what pins its toolchain and its packages, as Lake reads every built file of Mathlib beside them.
const theory = [
  'theory/**/*.lean',
  'theory/**/*.template',
  'theory/lakefile.toml',
  'theory/lake-manifest.json',
  'theory/lean-toolchain',
  '!theory/.lake/**',
];

// What the tasks read of the package of the theory: its default targets, its test driver, its libraries, of which the checks and the programs alone take globs, as they have no root module, and its programs.
const Lakefile = Schema.Struct({
  defaultTargets: Schema.Array(Schema.String),
  testDriver: Schema.String,
  lean_lib: Schema.Array(
    Schema.Struct({ name: Schema.String, globs: Schema.optionalKey(Schema.Array(Schema.String)) }),
  ),
  lean_exe: Schema.Array(Schema.Struct({ name: Schema.String, root: Schema.String })),
});

// The package of the theory as `lakefile.toml` declares it, the one place that names its libraries and its programs, from which every task of the theory takes them.
const lakefile = Schema.decodeUnknownSync(Lakefile)(
  Result.getOrThrow(
    Toml.parse(readFileSync(new URL('theory/lakefile.toml', import.meta.url), 'utf8')),
  ),
);

// The libraries that have a root module, which imports every module of the library.
const libraries = lakefile.lean_lib
  .filter((library) => library.globs === undefined)
  .map((library) => library.name);

// The programs of the theory.
const programs = lakefile.lean_exe.map((program) => program.name);

// The root modules of the programs, each of which declares a `main`, which one environment holds once, so the linters take each in a process of its own.
const programModules = lakefile.lean_exe.map((program) => program.root);

// The libraries of the checks, which take every module under their directories, save the library that holds the root modules of the programs.
const checks = lakefile.lean_lib
  .filter(
    (library) =>
      library.globs !== undefined &&
      !programModules.some((module) => module.split('.')[0] === library.name),
  )
  .map((library) => library.name);

// Every module of the checks, which no root module imports, so the linters take each by name.
const checkModules = checks
  .flatMap((library) =>
    globSync(`${library}/**/*.lean`, { cwd: new URL('theory', import.meta.url) }),
  )
  .map((file) => file.replace(/\.lean$/, '').replaceAll('/', '.'))
  .toSorted();

export default defineConfig(
  mergeConfig(workspace, {
    fmt: {
      // The vendored schemas are kept byte-identical to what they were published as, so re-vendoring one stays a clean diff. The skills are formatted once, under `.agents`, which `.claude` links to.
      ignorePatterns: ['scripts/schemas/**', '.claude/**'],
    },
    lint: {
      // The skills are checked once, under `.agents`, which `.claude` links to.
      ignorePatterns: ['.claude/**'],
      overrides: [
        {
          // The scripts are `vp pack` build hooks and their tooling: they run synchronously inside Vite Plus's build pipeline, not inside an Effect runtime, so Node's own modules and console are their native vocabulary rather than a detour around Effect's.
          files: ['scripts/**'],
          rules: {
            'effecttsgo/global-console': 'off',
            'effecttsgo/node-builtin-import': 'off',
          },
        },
      ],
    },
    run: {
      tasks: {
        'theory:build': {
          // Fails the build on every warning that remains, as the builds of Mathlib do. At most four modules built at once by Lake, as each holds Mathlib in memory.
          command: `LEAN_NUM_THREADS=4 lake build --wfail ${[...libraries, ...programs].join(' ')}`,
          cwd: 'theory',
          // Built files kept by Lake under `theory/.lake` instead.
          cache: { input: theory, output: [] },
        },
        'theory:test': {
          // At most four modules built at once by Lake, as each holds Mathlib in memory.
          command: [
            'LEAN_NUM_THREADS=4 lake test --wfail',
            `LEAN_NUM_THREADS=4 lake build --wfail ${checks.filter((library) => library !== lakefile.testDriver).join(' ')}`,
          ],
          cwd: 'theory',
          dependsOn: ['theory:build'],
          // Built files kept by Lake under `theory/.lake` instead.
          cache: { input: theory, output: [] },
        },
        'theory:lint': {
          command: [
            // The linters of the environment on the default targets, which the lint driver lints, on every other library, and on every program.
            'lake lint',
            ...libraries
              .filter((library) => !lakefile.defaultTargets.includes(library))
              .map((library) => `lake exe runLinter ${library}`),
            ...programModules.map((module) => `lake exe runLinter ${module}`),
            // The root module of every library that has one, by one run of the generator of Mathlib, which takes the libraries apart by commas.
            `lake exe mk_all --check --lib ${libraries.join(',')}`,
            // Every program takes a run of its own, as each declares a `main`, which one environment holds once.
            `lake shake ${libraries.join(' ')}`,
            ...programModules.map((module) => `lake shake ${module}`),
            // Each module of the checks is linted in a process of its own, as the environments that one process imports add up past the memory of the runner.
            ...checkModules.map((module) => `lake exe runLinter ${module}`),
          ],
          cwd: 'theory',
          dependsOn: ['theory:build'],
          // Nothing written, as every command checks alone.
          cache: { input: theory, output: [] },
        },
        'theory:audit': {
          command: 'lake exe translator rules Presentation Simulation Cli',
          cwd: 'theory',
          dependsOn: ['theory:build'],
          // Nothing written, as the command checks alone.
          cache: { input: theory, output: [] },
        },
        'theory:translate': {
          // The modules of `libraries/simulation`, whose design states its exports, written by the program `elaborator` from the design in `theory:designs` instead.
          command: [
            'lake exe translator Presentation ../libraries/presentation/src',
            'lake exe translator Cli ../libraries/cli/src',
            'lake exe translator conformance ../libraries/conformance',
          ],
          cwd: 'theory',
          dependsOn: ['theory:build'],
          // Written files kept by Git as `generate` formats them instead.
          cache: { input: theory, output: [] },
        },
        'theory:check': {
          // The type check and the lint of the TypeScript of the packages whose modules the translator writes, after `generate` writes and formats it.
          command: 'vp check libraries/cli/src libraries/presentation/src',
          dependsOn: ['generate'],
          // Nothing written, as the command checks alone.
          cache: false,
        },
        'theory:javascript': {
          // The JavaScript of the packages whose modules the translator writes, erased from their TypeScript only once `theory:check` passes, and compared with what the type stripper of Node.js gives of the same TypeScript.
          command: [
            'lake exe translator javascript Cli .lake/javascript/cli',
            'lake exe translator javascript Presentation .lake/javascript/presentation',
            'node ../scripts/compare-erasure.ts ../libraries/cli/src .lake/javascript/cli',
            'node ../scripts/compare-erasure.ts ../libraries/presentation/src .lake/javascript/presentation',
          ],
          cwd: 'theory',
          dependsOn: ['theory:check'],
          // Written files kept under `theory/.lake`, which Git ignores, instead.
          cache: false,
        },
        'theory:palette': {
          command: [
            'lake exe elaborator palette Simulation ../applications/editor/src/Palette.theory.ts ../applications/checker/assets/Simulation.export Falkara.Simulation.Coalgebra.MealyMachine',
            'lake exe elaborator schemas ../applications/editor/src',
          ],
          cwd: 'theory',
          dependsOn: ['theory:build'],
          // Written files kept by Git as `generate` formats them instead.
          cache: { input: theory, output: [] },
        },
        'theory:designs': {
          command: [
            'lake exe elaborator Simulation ../applications/editor/designs/Twice.design.json ../applications/editor/designs',
            'lake exe elaborator Simulation ../applications/editor/designs/Accumulator.wiring.json ../applications/editor/designs',
            'lake exe elaborator Simulation ../applications/editor/designs/Twice.wiring.json ../applications/editor/designs',
            'lake exe elaborator Simulation ../applications/editor/designs/Threshold.wiring.json ../applications/editor/designs',
            'lake exe elaborator ../libraries/presentation/Presentation.library.json ../libraries/presentation',
            'lake exe elaborator ../libraries/simulation/Simulation.library.json ../libraries/simulation',
          ],
          cwd: 'theory',
          dependsOn: ['theory:build'],
          cache: {
            input: [
              ...theory,
              'applications/editor/designs/*.design.json',
              'applications/editor/designs/*.wiring.json',
              'libraries/presentation/Presentation.library.json',
              'libraries/simulation/Simulation.library.json',
            ],
            // Written files kept by Git as `generate` formats them instead.
            output: [],
          },
        },
        'checker:build': {
          // Fails the build on every warning that remains, as the builds of Mathlib do. At most four modules built at once by Lake, as each holds Mathlib in memory.
          command: 'LEAN_NUM_THREADS=4 lake build --wfail checker',
          cwd: 'theory',
          // Built files kept by Lake under `theory/.lake` instead.
          cache: { input: theory, output: [] },
        },
        'checker:wasm': {
          command: 'make -C applications/checker/wasm',
          dependsOn: ['checker:build'],
          cache: {
            // Where Emscripten lies and where the recipe takes the C of the library of Lean from, as a task sees no other variable.
            untrackedEnv: ['EMSDK', 'EMSDK_*', 'EM_*', 'LIBRARY_C'],
            input: [...theory, 'applications/checker/wasm/**'],
            // Everything else of the build kept by Make under `applications/checker/build/wasm` instead.
            output: [
              'applications/checker/build/checker.mjs',
              'applications/checker/build/checker.wasm',
            ],
          },
        },
        generate: {
          command:
            'vp fmt libraries/simulation libraries/cli/src libraries/presentation libraries/conformance/Translation.test.ts libraries/conformance/ASSUMPTIONS.md applications/editor/src/Palette.theory.ts applications/editor/src/Design.theory.ts applications/editor/src/Diagnostics.theory.ts applications/editor/src/Value.theory.ts applications/editor/designs',
          dependsOn: ['theory:translate', 'theory:palette', 'theory:designs'],
          // Run every time, as the command rewrites the files it reads.
          cache: false,
        },
      },
    },
    test: {
      projects: [
        'applications/*',
        'libraries/*',
        // Tooling, and the repository's own configuration: not a workspace member, so it needs a project of its own.
        { test: { name: 'scripts', root: './scripts', include: ['**/*.test.ts'] } },
      ],
    },
  }),
);
