import * as Project from '@falkara/project';
import * as Creation from '@falkara/project/Creation';
import * as Naming from '@falkara/project/Naming';
import * as Repository from '@falkara/project/Repository';
import { Effect, Option, Result, Schema, type Terminal } from 'effect';
import { CliError, Flag, Prompt, TerminalCapabilities } from 'effect/cli';
import type { ChildProcessSpawner } from 'effect/process';

import * as Consent from '#src/Consent';
import * as Tracing from '#src/Tracing';
import * as Ui from '#src/Ui';

/** What the command that creates a project says it is for. */
export const description =
  'Create a new Falkara Workspace project and its private repository on GitHub.';

// Checks the value of a flag, and reports a refused one as every other flag that is wrong.
const validatedBy = (
  flag: string,
  validate: (value: string) => Naming.Validated,
): ((self: Flag.Flag<string>) => Flag.Flag<string>) =>
  Flag.mapEffect((value: string) =>
    Effect.mapError(
      Effect.fromResult(validate(value)),
      (expected) => new CliError.InvalidValue({ option: flag, value, expected, kind: 'flag' }),
    ),
  );

/** The flags of the command that creates a project. */
export const flags = {
  name: Flag.String('name').pipe(
    Flag.withAlias('n'),
    Flag.withDescription('Name of the workspace and of its repository, as GitHub takes it.'),
    validatedBy('name', Naming.validateName),
    Flag.optional,
  ),
  owner: Flag.String('owner').pipe(
    Flag.withAlias('o'),
    Flag.withDescription(
      'Account of GitHub that owns the repository, a person or an organization.',
    ),
    validatedBy('owner', Naming.validateOwner),
    Flag.optional,
  ),
  directory: Flag.String('directory').pipe(
    Flag.withAlias('d'),
    Flag.withDescription(
      'Directory to scaffold the workspace into; defaults to one named after the workspace.',
    ),
    validatedBy('directory', Naming.validateDirectory),
    Flag.optional,
  ),
  kind: Flag.Literals('kind', Project.kinds).pipe(
    Flag.withDescription(
      'How the project ships: a library other packages import, an application npm installs as a command, or a private project.',
    ),
    Flag.optional,
  ),
  install: Flag.Boolean('install').pipe(
    Flag.withDescription(
      'Install dependencies and create the repository on GitHub, which Alchemy does from the project; --no-install to write the files alone.',
    ),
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
  readonly owner: Option.Option<string>;
  readonly directory: Option.Option<string>;
  readonly kind: Option.Option<Project.Kind>;
  readonly install: Option.Option<boolean>;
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

// The directory that the name of a project gives, or the refusal of it as a value of `--directory`, which gets past it.
const directoryOf = (name: string) =>
  Result.mapError(
    Naming.validateDirectory(Naming.toDirectory(name)),
    (expected) =>
      new CliError.InvalidValue({
        option: 'directory',
        value: Naming.toDirectory(name),
        expected,
        kind: 'flag',
      }),
  );

// Refuses a repository that GitHub refuses or already holds, while the person can still name another one. Where Git cannot ask, the name stays, as creating the project asks again.
const checkFree = (repository: Repository.Repository) =>
  Repository.ensureFree(repository).pipe(
    Effect.catchTags({ PlatformError: () => Effect.void, ProgramFailed: () => Effect.void }),
    Effect.mapError(({ message }) => message),
  );

const resolve = Effect.fnUntraced(function* (inputs: Inputs) {
  const services = yield* Effect.context<ChildProcessSpawner.ChildProcessSpawner>();
  // Before the name, as GitHub is asked about the two together.
  const owner = yield* orAsk(
    'owner',
    inputs.owner,
    Prompt.String({
      message: 'Which GitHub account owns it?',
      validate: (value) => Effect.fromResult(Naming.validateOwner(value)),
    }),
  );
  const name = yield* orAsk(
    'name',
    inputs.name,
    Prompt.String({
      message: 'How do you call it?',
      default: yield* Naming.suggestName,
      validate: (value) =>
        Effect.fromResult(Naming.validateName(value)).pipe(
          // `--no-install` asks nothing of GitHub, and works without a network.
          Effect.tap((given) =>
            Option.contains(inputs.install, false)
              ? Effect.void
              : checkFree({ owner, name: given }),
          ),
          Effect.provideContext(services),
        ),
    }),
  );
  const kind = yield* orAsk(
    'kind',
    inputs.kind,
    Prompt.Select({ message: 'How does it ship?', choices: Project.kindChoices }),
  );
  const install = yield* orAsk(
    'install',
    inputs.install,
    Prompt.Confirm({ message: 'Install dependencies and create it on GitHub?', initial: true }),
  );
  const directory = yield* Option.match(inputs.directory, {
    onSome: Effect.succeed,
    // Not every name that a host takes for a repository is one of a directory on every system.
    onNone: () => Effect.fromResult(directoryOf(name)),
  });
  return { name, owner, directory, kind, install, force: inputs.force } satisfies Project.Project;
});

// Lists the files that creating the project would write.
const preview = Effect.fnUntraced(function* (project: Project.Project) {
  yield* Effect.forEach(
    (yield* Creation.plan(project)).files,
    ({ path, replaces }) =>
      (replaces ? Effect.logWarning('would replace') : Effect.logInfo('would create')).pipe(
        Effect.annotateLogs('subject', path),
      ),
    { discard: true },
  );
});

// A span of its own, so that its time holds no question.
const scaffold = Effect.fnUntraced(function* (project: Project.Project, dryRun: boolean) {
  return yield* dryRun
    ? preview(project)
    : Creation.create<Terminal.Terminal>(project, {
        step: Ui.step,
        // No turning mark, which would draw over what the program writes.
        talking: (label, work) =>
          Effect.andThen(
            Ui.print(() => `  ${label}\n`),
            work,
          ),
        telemetry: yield* Consent.granted,
      });
}, Tracing.measured('workspace.create.scaffold'));

// Says how to go on by the flags, for each failure that a flag gets past.
const hintOf = (error: Project.CreationError): string => {
  switch (error._tag) {
    case 'Occupied':
      return ' Re-run with --force to replace it, or choose an empty directory.';
    case 'NameRefused':
    case 'RepositoryExists':
      return ' Choose another --name or --owner.';
    default:
      return '';
  }
};

const isCreationError = Schema.is(Project.CreationError);

/**
 * Creates a project, and asks for every answer that no flag gives.
 *
 * @param consent Whether the question on telemetry comes before the others or after them, in either case before any file is written.
 */
export const handler = (consent: 'first' | 'last') =>
  Effect.fnUntraced(
    function* (inputs: Inputs) {
      if (consent === 'first') {
        yield* Consent.ensureAsked;
      }
      const project = yield* resolve(inputs);
      if (consent === 'last') {
        yield* Consent.ensureAsked;
      }

      const { canPrompt } = yield* TerminalCapabilities.TerminalCapabilities;
      // Nothing that a person typed, as the question on telemetry promises.
      yield* Effect.annotateCurrentSpan({
        'falkara.kind': project.kind,
        'falkara.install': project.install,
        'falkara.interactive': canPrompt,
        'falkara.dry_run': inputs.dryRun,
        'falkara.force': project.force,
      });
      yield* Ui.print(() => '');
      yield* scaffold(project, inputs.dryRun);
      yield* Ui.print(({ strong, subtle }) =>
        inputs.dryRun
          ? `\n${strong('  Nothing written.')}${subtle(' Re-run without --dry-run to create it.')}\n`
          : `\n${strong('  Ready.')}${subtle(` cd ${project.directory}`)}\n${
              project.install
                ? ''
                : `${subtle('  Not on GitHub yet: npm install, then npm run deploy.')}\n`
            }`,
      );
    },
    Tracing.operation('workspace.create'),
    // Outside the span, which records the tag of the failure itself.
    Effect.mapError((error) =>
      isCreationError(error)
        ? new CliError.UserError({
            cause: error,
            userMessage: `${error.message}${hintOf(error)}`,
          })
        : error,
    ),
  );
