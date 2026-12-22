import { Effect, Option, Path, Runtime, Schema } from 'effect';
import { CliError, Command, Flag, Prompt, TerminalCapabilities } from 'effect/cli';
import { ChildProcess, ChildProcessSpawner } from 'effect/process';

import type { Services } from '#src/Binary';
import { isFilename } from '#src/Filename';
import * as Files from '#src/Files';
import * as Package from '#src/Package';
import * as Suggestion from '#src/Suggestion';
import * as Template from '#src/Template';
import * as Tracing from '#src/Tracing';
import * as Ui from '#src/Ui';

/** npm did not install the dependencies of a new project, whose files stay. */
export class InstallFailed extends Schema.TaggedError<
  InstallFailed,
  { readonly brand: unique symbol }
>()('InstallFailed', { directory: Schema.String, exitCode: Schema.Int }) {
  override readonly [Runtime.errorExitCode] = this.exitCode;

  override get [CliError.userMessage](): string {
    return `npm install failed with exit code ${this.exitCode}. The project is in ${this.directory}, where you can run it again.`;
  }
}

const filename =
  'a name of letters from A to Z, digits, ".", "_", and "-", with no "-" first and no "." last, and none that Windows reserves, such as CON';

const install = Effect.fnUntraced(function* (directory: string) {
  const spawner = yield* ChildProcessSpawner.ChildProcessSpawner;
  yield* Ui.print(() => '  Installing dependencies with npm\n');
  const exitCode = yield* spawner.exitCode(
    ChildProcess.make('npm', ['install'], {
      cwd: directory,
      stdout: 'inherit',
      stderr: 'inherit',
    }),
  );
  return exitCode === 0 ? undefined : yield* new InstallFailed({ directory, exitCode });
});

interface Answers {
  readonly name: string;
  readonly directory: string;
  readonly kind: Package.Kind;
  readonly install: boolean;
  readonly force: boolean;
  readonly dryRun: boolean;
}

// A span of its own, so that its time holds no question.
const scaffold = Effect.fnUntraced(function* (answers: Answers) {
  const files = yield* Template.forWorkspace({ name: answers.name, kind: answers.kind });
  const plan = yield* Files.plan(answers.directory, files, answers.force);

  if (answers.dryRun) {
    yield* Effect.forEach(
      plan.files,
      ({ path }) =>
        (plan.occupied.has(path)
          ? Effect.logWarning('would replace')
          : Effect.logInfo('would create')
        ).pipe(Effect.annotateLogs('subject', path)),
      { discard: true },
    );
    if (answers.install) {
      yield* Effect.logInfo('would run').pipe(Effect.annotateLogs('subject', 'npm install'));
    }
    return;
  }

  yield* Ui.step(`Creating ${answers.name} in ${answers.directory}`, Files.write(plan));
  if (answers.install) {
    yield* install(plan.root);
  }
}, Tracing.measured('workspace.create.scaffold'));

const create = Effect.fnUntraced(function* (answers: Answers) {
  const { canPrompt } = yield* TerminalCapabilities.TerminalCapabilities;
  // Nothing that a person typed, as the question on telemetry promises.
  yield* Effect.annotateCurrentSpan({
    'falkara.kind': answers.kind,
    'falkara.install': answers.install,
    'falkara.interactive': canPrompt,
    'falkara.dry_run': answers.dryRun,
    'falkara.force': answers.force,
  });
  yield* Ui.print(() => '');
  yield* scaffold(answers);
  yield* Ui.print(({ strong, subtle }) =>
    answers.dryRun
      ? `\n${strong('  Nothing written.')}${subtle(' Re-run without --dry-run to create it.')}\n`
      : `\n${strong('  Ready.')}${subtle(` cd ${answers.directory}`)}\n`,
  );
});

/**
 * Builds the command that creates a project, which asks for every flag left out.
 *
 * @param name The name of the command.
 * @param around What runs before the first question, and what runs after the last one and before any file is written.
 */
export const command = Effect.fnUntraced(function* <Name extends string>(
  name: Name,
  around: {
    readonly before: Effect.Effect<void, never, Services>;
    readonly after: Effect.Effect<void, never, Services>;
  },
) {
  const services = yield* Effect.context<Services>();
  const suggestion = yield* Suggestion.name;

  const before = yield* Effect.cached(Effect.provideContext(around.before, services));
  // Asks within the effect that builds the prompt, as Effect reports a question that a person leaves as a missing flag, where Ctrl-C has to end the run.
  const orAsk = <A>(prompt: Prompt.Prompt<A>) =>
    Flag.withFallbackPrompt(
      before.pipe(
        Effect.andThen(Prompt.run(prompt)),
        Effect.catchTag('QuitError', () => Effect.interrupt),
        Effect.map(Prompt.succeed),
      ),
    );

  return Command.make(
    name,
    {
      name: Flag.String('name').pipe(
        Flag.withAlias('n'),
        Flag.withDescription('Name of the workspace.'),
        Flag.map((value) => value.trim()),
        Flag.filter(isFilename, () => filename),
        orAsk(
          Prompt.String({
            message: 'How do you call it?',
            default: suggestion,
            validate: (value) =>
              isFilename(value.trim())
                ? Effect.succeed(value.trim())
                : Effect.fail(`It takes ${filename}.`),
          }),
        ),
      ),
      directory: Flag.String('directory').pipe(
        Flag.withAlias('d'),
        Flag.withDescription(
          'Directory to scaffold the workspace into; defaults to one named after the workspace.',
        ),
        Flag.mapEffect((value) =>
          Effect.flatMap(Path.Path, (path) =>
            isFilename(path.basename(value.trim()))
              ? Effect.succeed(value.trim())
              : Effect.fail(
                  new CliError.InvalidValue({
                    option: 'directory',
                    value,
                    expected: `a path that ends in ${filename}`,
                    kind: 'flag',
                  }),
                ),
          ),
        ),
        Flag.optional,
      ),
      kind: Flag.Literals('kind', Package.kinds).pipe(
        Flag.withDescription(
          'How the project ships: a library other packages import, an application npm installs as a command, or a private project.',
        ),
        orAsk(
          Prompt.Select({
            message: 'How does it ship?',
            choices: [
              { title: 'Library', value: 'library', description: 'Other packages import it.' },
              {
                title: 'Application',
                value: 'application',
                description: 'npm installs it as a command.',
              },
              { title: 'Private', value: 'private', description: 'It is never published.' },
            ],
          }),
        ),
      ),
      install: Flag.Boolean('install').pipe(
        Flag.withDescription('Install dependencies after scaffolding; --no-install to skip.'),
        orAsk(Prompt.Confirm({ message: 'Install dependencies?', initial: true })),
      ),
      force: Flag.Boolean('force').pipe(
        Flag.withAlias('f'),
        Flag.withDescription('Replace files that are already there.'),
        Flag.withDefault(false),
      ),
      dryRun: Flag.Boolean('dry-run').pipe(
        Flag.withDescription('Show what would be written, and write none of it.'),
        Flag.withDefault(false),
      ),
    },
    (inputs) =>
      around.after.pipe(
        Effect.andThen(
          create({
            ...inputs,
            directory: Option.getOrElse(inputs.directory, () => `./${inputs.name}`),
          }),
        ),
        Tracing.operation('workspace.create'),
      ),
  ).pipe(
    Command.withDescription('Scaffold a new Falkara Workspace project.'),
    Command.provideEffectDiscard(before),
  );
});
