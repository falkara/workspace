import { defineConfig, mergeConfig } from 'vite-plus';

// The configuration that every project of Falkara Workspace starts from, read from its source, as the repository checks itself before it packs the library.
import { workspace } from './libraries/workspace/src/Vite';

// The sources of the theory and what pins its toolchain and its packages, as Lake reads every built file of Mathlib beside them.
const theory = [
  'theory/**/*.lean',
  'theory/lakefile.toml',
  'theory/lake-manifest.json',
  'theory/lean-toolchain',
  '!theory/.lake/**',
];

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
          command:
            'LEAN_NUM_THREADS=4 lake build --wfail Falkara Examples Operation Translator Translation Binding Semantics Correctness Design Checker Palette Elaborator Audit Fixture translator palette elaborator checker',
          cwd: 'theory',
          // Built files kept by Lake under `theory/.lake` instead.
          cache: { input: theory, output: [] },
        },
        'theory:test': {
          // At most four modules built at once by Lake, as each holds Mathlib in memory.
          command: [
            'LEAN_NUM_THREADS=4 lake test --wfail',
            'LEAN_NUM_THREADS=4 lake build --wfail ExamplesTest OperationTest TranslatorTest TranslationTest BindingTest SemanticsTest CorrectnessTest DesignTest CheckerTest PaletteTest ElaboratorTest AuditTest FixtureTest',
          ],
          cwd: 'theory',
          dependsOn: ['theory:build'],
          // Built files kept by Lake under `theory/.lake` instead.
          cache: { input: theory, output: [] },
        },
        'theory:lint': {
          command: [
            'lake lint',
            'lake exe runLinter Design',
            'lake exe runLinter Checker',
            'lake exe runLinter Translator',
            'lake exe runLinter Translation',
            'lake exe runLinter Binding',
            'lake exe runLinter Semantics',
            'lake exe runLinter Correctness',
            'lake exe runLinter Palette',
            'lake exe runLinter Elaborator',
            'lake exe runLinter Examples',
            'lake exe runLinter Audit',
            'lake exe runLinter Fixture',
            'lake exe mk_all --check --lib Falkara',
            'lake exe mk_all --check --lib Operation',
            'lake exe mk_all --check --lib Design',
            'lake exe mk_all --check --lib Checker',
            'lake exe mk_all --check --lib Translator',
            'lake exe mk_all --check --lib Translation',
            'lake exe mk_all --check --lib Binding',
            'lake exe mk_all --check --lib Semantics',
            'lake exe mk_all --check --lib Correctness',
            'lake exe mk_all --check --lib Palette',
            'lake exe mk_all --check --lib Elaborator',
            'lake exe mk_all --check --lib Examples',
            'lake exe mk_all --check --lib Audit',
            'lake exe mk_all --check --lib Fixture',
            // The palette, the design, and the checker take a run each, as their programs and that of the translator each declare a `main`, which one environment holds once.
            'lake shake Falkara Examples Operation Translator Translation Binding Semantics Correctness Design Audit Fixture',
            'lake shake Palette',
            'lake shake Elaborator',
            'lake shake Checker',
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
          command: [
            'lake exe translator Presentation ../libraries/presentation/src',
            'lake exe translator Simulation ../libraries/simulation/src',
            'lake exe translator Cli ../libraries/cli/src',
            'lake exe translator conformance ../libraries/conformance',
          ],
          cwd: 'theory',
          dependsOn: ['theory:build'],
          // Written files kept by Git as `generate` formats them instead.
          cache: { input: theory, output: [] },
        },
        'theory:palette': {
          command: [
            'lake exe palette Simulation ../applications/editor/src/Palette.theory.ts ../applications/checker/assets/Simulation.export Falkara.Simulation.Coalgebra.MealyMachine',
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
          ],
          cwd: 'theory',
          dependsOn: ['theory:build'],
          cache: {
            input: [
              ...theory,
              'applications/editor/designs/*.design.json',
              'applications/editor/designs/*.wiring.json',
              'libraries/presentation/Presentation.library.json',
            ],
            // Written files kept by Git as `generate` formats them instead.
            output: [],
          },
        },
        'checker:build': {
          // Fails the build on every warning that remains, as the builds of Mathlib do. At most four modules built at once by Lake, as each holds Mathlib in memory.
          command: 'LEAN_NUM_THREADS=4 lake build --wfail Checker checker',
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
            'vp fmt libraries/simulation/src libraries/cli/src libraries/presentation libraries/conformance/Translation.test.ts libraries/conformance/ASSUMPTIONS.md applications/editor/src/Palette.theory.ts applications/editor/src/Design.theory.ts applications/editor/src/Diagnostics.theory.ts applications/editor/src/Value.theory.ts applications/editor/designs',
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
