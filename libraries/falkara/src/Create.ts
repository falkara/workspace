import { Effect, Option, Schema } from 'effect';
import { CliError, Flag, Prompt, TerminalCapabilities } from 'effect/cli';

import * as Consent from '#src/Consent';
import * as Files from '#src/Files';
import * as Naming from '#src/Naming';
import * as Package from '#src/Package';
import * as Template from '#src/Template';
import * as Tracing from '#src/Tracing';
import * as Ui from '#src/Ui';

/** What the command that creates a project says it is for. */
export const description = 'Scaffold a new Falkara Workspace project.';

/** The flags of the command that creates a project. */
export const flags = {
  name: Flag.String('name').pipe(
    Flag.withAlias('n'),
    Flag.withDescription('Name of the workspace.'),
    Naming.validatedBy('name', Naming.validateName),
    Flag.optional,
  ),
  directory: Flag.String('directory').pipe(
    Flag.withAlias('d'),
    Flag.withDescription(
      'Directory to scaffold the workspace into; defaults to one named after the workspace.',
    ),
    Naming.validatedBy('directory', Naming.validateDirectory),
    Flag.optional,
  ),
  kind: Flag.Literals('kind', Package.kinds).pipe(
    Flag.withDescription(
      'How the project ships: a library other packages import, an application npm installs as a command, or a private project.',
    ),
    Flag.optional,
  ),
  install: Flag.Boolean('install').pipe(
    Flag.withDescription('Install dependencies after scaffolding; --no-install to skip.'),
    Flag.optional,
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
};

/** What the flags say, before anything is asked. */
export interface Inputs {
  readonly name: Option.Option<string>;
  readonly directory: Option.Option<string>;
  readonly kind: Option.Option<Package.Kind>;
  readonly install: Option.Option<boolean>;
  readonly force: boolean;
  readonly dryRun: boolean;
}

interface Answers {
  readonly name: string;
  readonly directory: string;
  readonly kind: Package.Kind;
  readonly install: boolean;
  readonly force: boolean;
  readonly dryRun: boolean;
}

/** An answer that no flag gives is missing, and there is no terminal to ask for it in. */
export class UnderSpecified extends Schema.TaggedError<
  UnderSpecified,
  { readonly brand: unique symbol }
>()('UnderSpecified', { answer: Schema.String }) {
  override get [CliError.userMessage](): string {
    return `Cannot ask for ${this.answer}: not a terminal. Pass --${this.answer} instead.`;
  }
}

// Not the fallback prompt of a flag, which asks while the flags are read, before the question on telemetry.
const orAsk = Effect.fnUntraced(function* <A>(
  answer: string,
  flag: Option.Option<A>,
  prompt: Prompt.Prompt<A>,
) {
  if (Option.isSome(flag)) {
    return flag.value;
  }
  const { canPrompt } = yield* TerminalCapabilities.TerminalCapabilities;
  return canPrompt ? yield* prompt : yield* new UnderSpecified({ answer });
});

const resolve = Effect.fnUntraced(function* (inputs: Inputs) {
  const name = yield* orAsk(
    'name',
    inputs.name,
    Prompt.String({
      message: 'How do you call it?',
      default: yield* Naming.suggestName,
      validate: (value) => Effect.fromResult(Naming.validateName(value)),
    }),
  );
  const kind = yield* orAsk(
    'kind',
    inputs.kind,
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
      ] as const,
    }),
  );
  const install = yield* orAsk(
    'install',
    inputs.install,
    Prompt.Confirm({ message: 'Install dependencies?', initial: true }),
  );
  const directory = Option.getOrElse(inputs.directory, () => Naming.toDirectory(name));
  return { ...inputs, name, directory, kind, install } satisfies Answers;
});

// A span of its own, so that its time holds no question.
const scaffold = Effect.fnUntraced(function* (answers: Answers) {
  const files = yield* Template.forWorkspace({ name: answers.name, kind: answers.kind });
  const plan = Files.plan(answers.directory, files, answers.force);

  if (answers.dryRun) {
    yield* Effect.forEach(
      (yield* plan).files,
      ({ path, replaces }) =>
        (replaces ? Effect.logWarning('would replace') : Effect.logInfo('would create')).pipe(
          Effect.annotateLogs('subject', path),
        ),
      { discard: true },
    );
    return;
  }

  yield* Ui.step(
    `Creating ${answers.name} in ${answers.directory}`,
    Effect.flatMap(plan, Files.write),
  );
  if (answers.install) {
    yield* Effect.logWarning('Installing dependencies is not implemented yet, and was skipped.');
  }
}, Tracing.measured('workspace.create.scaffold'));

/**
 * Creates a project, and asks for every answer that no flag gives.
 *
 * @param consent Whether the question on telemetry comes before the others or after them, in either case before any file is written.
 */
export const handler = (consent: 'first' | 'last') =>
  Effect.fnUntraced(function* (inputs: Inputs) {
    if (consent === 'first') {
      yield* Consent.ensureAsked;
    }
    const answers = yield* resolve(inputs);
    if (consent === 'last') {
      yield* Consent.ensureAsked;
    }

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
  }, Tracing.operation('workspace.create'));
