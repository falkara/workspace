import { Effect, Stream } from 'effect';
import { ChildProcess } from 'effect/process';

import { ProgramFailed, RepositoryExists } from '#src/Project';

/** A repository on GitHub, by the account that owns it and its name there. */
export interface Repository {
  readonly owner: string;
  readonly name: string;
}

const remoteOf = ({ owner, name }: Repository): string => `git@github.com:${owner}/${name}.git`;

// Runs a program without showing its output, which only a failure needs.
const quietly = Effect.fnUntraced(function* (
  program: string,
  args: ReadonlyArray<string>,
  cwd?: string,
) {
  const child = yield* ChildProcess.make(program, args, {
    ...(cwd === undefined ? {} : { cwd }),
    stdin: 'inherit',
  });
  const [output, exitCode] = yield* Effect.all(
    [Stream.mkString(Stream.decodeText(child.all)), child.exitCode],
    { concurrency: 'unbounded' },
  );
  return exitCode === 0
    ? undefined
    : yield* new ProgramFailed({
        program: [program, ...args.slice(0, 1)].join(' '),
        output: output.trim(),
      });
}, Effect.scoped);

/**
 * Fails where GitHub already holds the repository, as Alchemy takes over a repository of that name and replaces its settings, and where Git cannot reach GitHub.
 *
 * @param repository The repository.
 */
export const ensureFree = Effect.fnUntraced(function* (repository: Repository) {
  yield* quietly('git', ['ls-remote', remoteOf(repository)]).pipe(
    Effect.andThen(new RepositoryExists({ repository: `${repository.owner}/${repository.name}` })),
    Effect.catchIf(
      (error) => error._tag === 'ProgramFailed' && error.output.includes('Repository not found'),
      () => Effect.void,
    ),
  );
});

/**
 * Installs the dependencies of a project.
 *
 * @param directory The directory of the project.
 */
export const install = (directory: string) =>
  quietly('npm', ['install', '--no-audit', '--no-fund'], directory);

/**
 * Creates the repository that the `alchemy.run.ts` of a project declares, which Alchemy does, together with every question on how to sign in to GitHub.
 *
 * @param directory The directory of the project.
 * @param telemetry Whether Alchemy may send usage data of its own.
 */
export const deploy = Effect.fnUntraced(function* (directory: string, telemetry: boolean) {
  const child = yield* ChildProcess.make('npm', ['run', 'deploy', '--', '--yes'], {
    cwd: directory,
    ...(telemetry ? {} : { env: { DO_NOT_TRACK: '1' }, extendEnv: true }),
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
  const git = (...args: ReadonlyArray<string>) => quietly('git', args, directory);
  yield* git('init', '--initial-branch=main');
  // Never everything, as the directory may hold files that are not of the project.
  yield* git('add', '--', ...files, 'package-lock.json');
  yield* git('commit', '--message', 'Create the project with Falkara Workspace');
  yield* git('remote', 'add', 'origin', remoteOf(repository));
  yield* git('push', '--set-upstream', 'origin', 'main');
});
