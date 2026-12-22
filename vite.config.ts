import { globSync, readFileSync } from 'node:fs';

import { Result, Schema } from 'effect';
import { Toml } from 'effect/encoding';
import { defineConfig, mergeConfig } from 'vite-plus';

// The configuration that every project of Falkara Workspace starts from, read from its source, as the repository checks itself before it packs the library.
import { workspace } from './libraries/workspace/src/Vite';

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
    run: {
      tasks: {
        'theory:build': {
          // Fails the build on every warning that remains, as the builds of Mathlib do. At most four modules built at once by Lake, as each holds Mathlib in memory.
          command: `LEAN_NUM_THREADS=4 lake build --wfail ${[...libraries, ...programs].join(' ')}`,
          cwd: 'theory',
          // Built files kept by Lake under `theory/.lake` instead.
          cache: { output: [] },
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
          cache: { output: [] },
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
          cache: { output: [] },
        },
        'theory:audit': {
          command:
            'lake exe translator rules ../libraries/presentation/Presentation.library.json ../libraries/simulation/Simulation.library.json ../libraries/cli/Cli.library.json ../libraries/proportion/Proportion.library.json',
          cwd: 'theory',
          dependsOn: ['theory:build'],
          // Nothing written, as the command checks alone.
          cache: { output: [] },
        },
        'theory:translate': {
          // The modules of the published libraries written by the program `elaborator` beside their packages in `theory:designs` instead.
          command: [
            // Written apart, as the program writes an entry point too, whose place in `falkara` is taken by the command line.
            'lake exe translator ../libraries/cli/Cli.library.json .lake/typescript/cli',
            'cp .lake/typescript/cli/Filename.ts .lake/typescript/cli/Filename.test.ts ../libraries/falkara/src',
            'lake exe translator python ../libraries/proportion/Proportion.library.json ../libraries/proportion/python',
            'lake exe translator conformance ../libraries/conformance ../libraries/presentation/Presentation.library.json ../libraries/simulation/Simulation.library.json ../libraries/cli/Cli.library.json',
          ],
          cwd: 'theory',
          dependsOn: ['theory:build'],
          // Run every time, as the command reads the files it writes, which `generate` formats.
          cache: false,
        },
        'theory:python': {
          // The Python of the sample theory at samples of its arguments, which checks every rule of the target Python, and the Python that `generate` writes at its vectors, each run by the Python of the environment without writing its compiled files.
          command: [
            'lake exe translator python conformance .lake/python',
            'python3 -B -m unittest discover -s .lake/python',
            'python3 -B -m unittest discover -s ../libraries/proportion/python',
          ],
          cwd: 'theory',
          dependsOn: ['theory:build'],
          // Written files kept under `theory/.lake`, which Git ignores, instead.
          cache: false,
        },
        'theory:check': {
          // The type check and the lint of the TypeScript of the packages whose modules the translator writes, after `generate` writes and formats it.
          command:
            'vp check libraries/falkara/src/Filename.ts libraries/falkara/src/Filename.test.ts libraries/presentation/src',
          dependsOn: ['generate'],
          // Nothing written, as the command checks alone.
          cache: false,
        },
        'theory:javascript': {
          // The JavaScript of the packages whose modules the translator writes, erased from their TypeScript only once `theory:check` passes, and compared with what the type stripper of Node.js gives of the same TypeScript.
          command: [
            'lake exe translator javascript ../libraries/cli/Cli.library.json .lake/javascript/cli',
            'lake exe translator javascript ../libraries/presentation/Presentation.library.json .lake/javascript/presentation',
            'node ../scripts/compare-erasure.ts .lake/typescript/cli .lake/javascript/cli',
            'node ../scripts/compare-erasure.ts ../libraries/presentation/src .lake/javascript/presentation',
          ],
          cwd: 'theory',
          dependsOn: ['theory:check'],
          // Written files kept under `theory/.lake`, which Git ignores, instead.
          cache: false,
        },
        'theory:palette': {
          command: [
            'lake exe elaborator palette ../libraries/simulation/Simulation.library.json ../applications/editor/src/Palette.theory.ts ../applications/checker/assets/Simulation.export Falkara.Simulation.Coalgebra.MealyMachine',
            'lake exe elaborator schemas ../applications/editor/src',
            'lake exe translator compile ../applications/checker/assets/Theory.compiled',
          ],
          cwd: 'theory',
          dependsOn: ['theory:build'],
          // Run every time, as the command reads the files it writes, which `generate` formats.
          cache: false,
        },
        'theory:designs': {
          command: [
            'lake exe elaborator ../libraries/simulation/Simulation.library.json ../applications/editor/designs/Twice.design.json ../applications/editor/designs',
            'lake exe elaborator ../libraries/simulation/Simulation.library.json ../applications/editor/designs/Accumulator.wiring.json ../applications/editor/designs',
            'lake exe elaborator ../libraries/simulation/Simulation.library.json ../applications/editor/designs/Twice.wiring.json ../applications/editor/designs',
            'lake exe elaborator ../libraries/simulation/Simulation.library.json ../applications/editor/designs/Threshold.wiring.json ../applications/editor/designs',
            'lake exe elaborator ../libraries/presentation/Presentation.library.json ../libraries/presentation',
            'lake exe elaborator ../libraries/simulation/Simulation.library.json ../libraries/simulation',
          ],
          cwd: 'theory',
          dependsOn: ['theory:build'],
          // Run every time, as the command reads the files it writes, which `generate` formats.
          cache: false,
        },
        'checker:build': {
          // Fails the build on every warning that remains, as the builds of Mathlib do. At most four modules built at once by Lake, as each holds Mathlib in memory.
          command: 'LEAN_NUM_THREADS=4 lake build --wfail checker',
          cwd: 'theory',
          // Built files kept by Lake under `theory/.lake` instead.
          cache: { output: [] },
        },
        'checker:wasm': {
          command: 'make -C applications/checker/wasm',
          dependsOn: ['checker:build'],
          cache: {
            // Where Emscripten lies and where the recipe takes the C of the library of Lean from, as a task sees no other variable.
            untrackedEnv: ['EMSDK', 'EMSDK_*', 'EM_*', 'LIBRARY_C'],
            // The recipe with its patches, the C that `checker:build` writes, and the version of Lean, each named here, as the tracking of Vite+ misses a change of the `Makefile`.
            input: [
              'applications/checker/wasm/**',
              'theory/.lake/build/ir/**/*.c',
              'theory/lean-toolchain',
            ],
            // Everything else of the build kept by Make under `applications/checker/build/wasm` instead.
            output: [
              'applications/checker/build/checker.mjs',
              'applications/checker/build/checker.wasm',
            ],
          },
        },
        generate: {
          command:
            'vp fmt libraries/simulation libraries/falkara/src/Filename.ts libraries/falkara/src/Filename.test.ts libraries/presentation libraries/conformance/Translation.test.ts libraries/conformance/ASSUMPTIONS.md applications/editor/src/Palette.theory.ts applications/editor/src/Design.theory.ts applications/editor/src/Diagnostics.theory.ts applications/editor/src/Value.theory.ts applications/editor/designs',
          dependsOn: ['theory:translate', 'theory:palette', 'theory:designs'],
          // Run every time, as the command rewrites the files it reads.
          cache: false,
        },
      },
    },
    test: {
      projects: ['applications/*', 'libraries/*'],
    },
  }),
);
