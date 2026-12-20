import { NodeRuntime, NodeServices } from '@effect/platform-node';
import { type Glue, Kernel } from '@falkara/kernel';
import { Clock, Data, Effect, FileSystem, Path, Schema } from 'effect';
import { format } from 'vite-plus/fmt';

// The configuration of the repository, whose options of oxfmt formatted the files that the program `elaborator` wrote.
import configuration from '../../../vite.config';

/** A check of the test that does not hold, with what was expected and what came. */
class Failed extends Data.TaggedError('Failed')<{ readonly message: string }> {}

/** A schema of what the test compares of the diagnostics of a design: whether Lean accepts it, every refusal, and the run that the kernel of Lean computed, which the kernel and the program `elaborator` give alike. */
const Answer = Schema.Struct({
  accepted: Schema.Boolean,
  refusals: Schema.Array(
    Schema.Struct({ kind: Schema.String, box: Schema.optionalKey(Schema.String) }),
  ),
  run: Schema.optionalKey(Schema.Json),
});

/** Whether two answers agree on acceptance, refusals and run, whatever the order of the keys of their objects. */
const sameRun = Schema.toEquivalence(Answer);

/** The diagrams of signals of the editor that the kernel checks, each beside the diagnostics that the program `elaborator` wrote of it. */
const samples = ['Accumulator', 'Twice', 'Threshold', 'Parity'];

/** The libraries of the repository that the kernel packages, each the name of its design and the folder of its package, which the program `elaborator` wrote. */
const packages = [
  { name: 'Simulation', folder: 'simulation' },
  { name: 'Presentation', folder: 'presentation' },
];

/** Formats a file of TypeScript by the options of oxfmt of the repository, as `vp fmt` formats the files that the program `elaborator` writes. */
const formatted = (fileName: string, text: string) =>
  Effect.promise(() => format(fileName, text, configuration.fmt)).pipe(
    Effect.flatMap(({ code, errors }) =>
      errors.length === 0
        ? Effect.succeed(code)
        : Effect.fail(
            new Failed({ message: `oxfmt refused ${fileName}: ${JSON.stringify(errors)}` }),
          ),
    ),
  );

/**
 * Has the kernel of Lean, built for WebAssembly, check every sample diagram of signals of the editor in Node.js, as a command line would run it, from the glue, the module and the image that the build of the checker writes, and fails where its diagnostics differ from those of the program `elaborator` in acceptance, refusals, or run, or where the program of the diagram and its test that the kernel gives, formatted, differ from the files that the program `elaborator` wrote. It then has it package the libraries of the repository from the compiled theory, and fails where a file of a package, formatted, differs from the file of the repository. It logs how long the kernel takes to check the image and every design. The checker has to be built into `applications/checker/build` first.
 */
const program = Effect.gen(function* () {
  const fileSystem = yield* FileSystem.FileSystem;
  const path = yield* Path.Path;
  const root = yield* path.fromFileUrl(new URL('../../../', import.meta.url));
  const checker = path.join(root, 'applications', 'checker');
  // The glue of Emscripten, read as the module of JavaScript it is.
  const { default: glue } = yield* Effect.promise(
    (): Promise<{ readonly default: Glue }> => import(path.join(checker, 'build', 'checker.mjs')),
  );
  // The module of WebAssembly, compiled as Node.js compiles one.
  const module = yield* Kernel.compile(
    yield* fileSystem.readFile(path.join(checker, 'build', 'checker.wasm')),
  );
  const image = yield* fileSystem.readFile(path.join(checker, 'assets', 'Simulation.export'));
  const theory = yield* fileSystem.readFile(path.join(checker, 'assets', 'Theory.compiled'));
  const started = yield* Clock.currentTimeMillis;
  const kernel = yield* Kernel.make({ glue, module, image, theory });
  yield* Effect.log(
    `image ${kernel.image} checked in ${(yield* Clock.currentTimeMillis) - started} ms`,
  );
  yield* Effect.forEach(
    packages,
    ({ name, folder }) =>
      Effect.gen(function* () {
        const library = path.join(root, 'libraries', folder);
        const design = yield* fileSystem.readFile(path.join(library, `${name}.library.json`));
        const before = yield* Clock.currentTimeMillis;
        const files = yield* kernel.packageLibrary(name, design).pipe(
          Effect.catchTag('ProgramRefused', ({ diagnostics }) =>
            Effect.fail(
              new Failed({
                message: `Expected a package of ${name}, and the kernel refuses it: ${JSON.stringify(diagnostics)}`,
              }),
            ),
          ),
        );
        const packaged = (yield* Clock.currentTimeMillis) - before;
        for (const { path: file, text } of files) {
          // Oxfmt formats the files of TypeScript, JSON and Markdown, and the license stays as it is.
          const given = /\.(ts|json|md)$/.test(file) ? yield* formatted(file, text) : text;
          if (given !== (yield* fileSystem.readFileString(path.join(library, file))))
            return yield* new Failed({
              message: `Expected the kernel to give ${file} of ${name} as the program elaborator wrote it, and it gives ${text}`,
            });
        }
        return yield* Effect.log(`${name} packaged in ${packaged} ms, ${files.length} files`);
      }),
    { discard: true },
  );
  return yield* Effect.forEach(
    samples,
    (name) =>
      Effect.gen(function* () {
        const designs = path.join(root, 'applications', 'editor', 'designs');
        const design = yield* fileSystem.readFile(path.join(designs, `${name}.wiring.json`));
        const before = yield* Clock.currentTimeMillis;
        const answer = yield* Schema.decodeUnknownEffect(Answer)(yield* kernel.check(name, design));
        const checked = (yield* Clock.currentTimeMillis) - before;
        const written = yield* Schema.decodeEffect(Schema.fromJsonString(Answer))(
          yield* fileSystem.readFileString(path.join(designs, `${name}.wiring.diagnostics.json`)),
        );
        if (!answer.accepted || !sameRun(answer, written))
          return yield* new Failed({
            message: `Expected ${name} accepted with the run the program design gives, and the kernel answers ${JSON.stringify(answer)}`,
          });
        yield* Effect.log(`${name} checked in ${checked} ms`);
        const started = yield* Clock.currentTimeMillis;
        const { program, test } = yield* kernel.program(name, design).pipe(
          Effect.catchTag('ProgramRefused', ({ diagnostics }) =>
            Effect.fail(
              new Failed({
                message: `Expected a program of ${name}, and the kernel refuses it: ${JSON.stringify(diagnostics)}`,
              }),
            ),
          ),
        );
        const printed = (yield* Clock.currentTimeMillis) - started;
        // The program and its test, formatted, are the files that the program `elaborator` wrote.
        for (const [file, text] of [
          [`${name}.wiring.ts`, program],
          [`${name}.wiring.test.ts`, test],
        ] as const) {
          if (
            (yield* formatted(file, text)) !==
            (yield* fileSystem.readFileString(path.join(designs, file)))
          )
            return yield* new Failed({
              message: `Expected the kernel to give ${file} as the program design wrote it, and it gives ${text}`,
            });
        }
        return yield* Effect.log(`${name} printed in ${printed} ms`);
      }),
    { discard: true },
  );
});

NodeRuntime.runMain(program.pipe(Effect.provide(NodeServices.layer)));
