import { Context, Effect, Option, Stream } from 'effect';
import { ChildProcess } from 'effect/process';

import { NameRefused, ProgramFailed, RepositoryExists } from '#src/Project';

/** A repository on GitHub, by the account that owns it and its name there. */
export interface Repository {
  readonly owner: string;
  readonly name: string;
}

// Everything that is of GitHub rather than of Git: where it is, and how it says that it holds no such repository.
const host = { address: 'github.com', absent: 'Repository not found' };

const remoteOf = ({ owner, name }: Repository): string =>
  `git@${host.address}:${owner}/${name}.git`;

// The words of a host that refuses a request, which Git puts under this line of its own whatever the host is.
const refusal = /^fatal: remote error:\s*(.+)$/mu;

/**
 * Whether a person sits at the terminal of the process, so that the programs it runs may ask there. Where nobody does, as in a server whose standard input and output carry a protocol, the programs get no input, everything they write is taken from them, and one that would ask a question fails.
 */
export const Attended = Context.Reference<boolean>('@falkara/project/Repository/Attended', {
  defaultValue: () => true,
});

// Runs a program without showing its output, and gives it.
const quietly = Effect.fnUntraced(function* (
  program: string,
  args: ReadonlyArray<string>,
  options: Pick<ChildProcess.CommandOptions, 'cwd' | 'env' | 'extendEnv'>,
) {
  const child = yield* ChildProcess.make(program, args, {
    ...options,
    stdin: (yield* Attended) ? 'inherit' : 'ignore',
  });
  const [output, exitCode] = yield* Effect.all(
    [Stream.mkString(Stream.decodeText(child.all)), child.exitCode],
    { concurrency: 'unbounded' },
  );
  return exitCode === 0
    ? output.trim()
    : yield* new ProgramFailed({
        program: [program, ...args.slice(0, 1)].join(' '),
        output: output.trim(),
      });
}, Effect.scoped);

/** The version of Git on this machine, or none where Git does not run, as on a Mac without its developer tools. */
export const gitVersion = quietly('git', ['--version'], {}).pipe(
  Effect.option,
  Effect.map(
    Option.flatMap((output) => Option.fromNullishOr(/^git version (\S+)/u.exec(output)?.[1])),
  ),
);

/**
 * Asks GitHub through Git whether it would take a repository. Fails where GitHub refuses the name, in its own words, where it already holds the repository, as Alchemy takes over a repository of that name and replaces its settings, and where Git cannot reach GitHub.
 *
 * GitHub answers the same for a repository that is hidden from the person as for one that is not there, and lets a few names pass here that it refuses as the repository is created, such as one of more than 100 characters.
 *
 * @param repository The repository.
 */
export const ensureFree = Effect.fnUntraced(function* ({ owner, name }: Repository) {
  const failure = yield* quietly('git', ['ls-remote', remoteOf({ owner, name })], {
    // Git translates its own lines, which the answer is read by.
    env: { LC_ALL: 'C' },
    extendEnv: true,
  }).pipe(
    Effect.andThen(new RepositoryExists({ repository: `${owner}/${name}` })),
    Effect.catchTag('ProgramFailed', Effect.succeed),
  );
  const reason = refusal.exec(failure.output)?.[1];
  if (reason !== undefined) {
    return yield* new NameRefused({ reason: reason.trim() });
  }
  return failure.output.includes(host.absent) ? undefined : yield* failure;
});

/**
 * Installs the dependencies of a project.
 *
 * @param directory The directory of the project.
 */
export const install = (directory: string) =>
  quietly('npm', ['install', '--no-audit', '--no-fund'], { cwd: directory });

/**
 * Creates the repository that the `alchemy.run.ts` of a project declares, which Alchemy does, together with every question on how to sign in to GitHub. Where nobody is {@link Attended}, Alchemy asks nothing, and fails with the command that signs in.
 *
 * @param directory The directory of the project.
 * @param telemetry Whether Alchemy may send usage data of its own.
 */
export const deploy = Effect.fnUntraced(function* (directory: string, telemetry: boolean) {
  const args = ['run', 'deploy', '--', '--yes'];
  const options = {
    cwd: directory,
    ...(telemetry ? {} : { env: { DO_NOT_TRACK: '1' }, extendEnv: true }),
  };
  if (!(yield* Attended)) {
    return yield* Effect.asVoid(quietly('npm', args, options));
  }
  const child = yield* ChildProcess.make('npm', args, {
    ...options,
    stdin: 'inherit',
    stdout: 'inherit',
    stderr: 'inherit',
  });
  return (yield* child.exitCode) === 0
    ? undefined
    : yield* new ProgramFailed({ program: 'npm run deploy', output: '' });
}, Effect.scoped);

/**
 * Commits the files of a new project and pushes them as the first commit of its repository.
 *
 * @param directory The directory of the project.
 * @param files The files that the command wrote, by their paths from the directory.
 * @param repository The repository, which GitHub holds empty.
 */
export const push = Effect.fnUntraced(function* (
  directory: string,
  files: ReadonlyArray<string>,
  repository: Repository,
) {
  const git = (...args: ReadonlyArray<string>) => quietly('git', args, { cwd: directory });
  yield* git('init', '--initial-branch=main');
  // Never everything, as the directory may hold files that are not of the project.
  yield* git('add', '--', ...files, 'package-lock.json');
  yield* git('commit', '--message', 'Create the project with Falkara Workspace');
  yield* git('remote', 'add', 'origin', remoteOf(repository));
  yield* git('push', '--set-upstream', 'origin', 'main');
});
