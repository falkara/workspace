import { Effect, type FileSystem, type Path } from 'effect';
import type { SecureRandom } from 'effect/crypto';
import type { ChildProcessSpawner } from 'effect/process';

import * as Files from '#src/Files';
import * as Naming from '#src/Naming';
import type { Project } from '#src/Project';
import * as Repository from '#src/Repository';
import * as Template from '#src/Template';

/** Runs a step under a label that says what it does, by the services `S` that showing it takes. */
export type Show<S> = <A, E, R>(
  label: string,
  work: Effect.Effect<A, E, R>,
) => Effect.Effect<A, E, R | S>;

/** How the program that creates a project shows its work and what it may send. */
export interface Options<S> {
  /** Runs a step that writes nothing by itself. */
  readonly step: Show<S>;
  /** Runs a step that writes to the terminal and asks in it by itself. */
  readonly talking: Show<S>;
  /** Whether Alchemy may send usage data of its own, as the person decided on telemetry. */
  readonly telemetry: boolean;
}

/** What creating a project needs of the system. */
export type Services =
  | ChildProcessSpawner.ChildProcessSpawner
  | FileSystem.FileSystem
  | Path.Path
  | SecureRandom.SecureRandom;

const repositoryOf = (project: Project): Repository.Repository => ({
  owner: project.owner,
  name: Naming.toRepository(project.name),
});

/**
 * Compares the files of a project with what its directory holds, and fails where it already holds one of them, unless they are to be replaced.
 *
 * @param project The project.
 */
export const plan = Effect.fnUntraced(function* (project: Project) {
  const files = yield* Template.forWorkspace(project, repositoryOf(project));
  return yield* Files.plan(project.directory, files, project.force);
});

/**
 * Creates a project: writes its files and, where the dependencies are to be installed, installs them, has Alchemy create the repository, and pushes the first commit to it.
 *
 * A name that is taken on GitHub fails before any file is written. A program that fails leaves the project as far as it got.
 *
 * @param project The project.
 * @param options How the work is shown.
 */
export const create = Effect.fnUntraced(function* <S>(project: Project, options: Options<S>) {
  const repository = repositoryOf(project);
  if (project.install) {
    yield* Repository.ensureFree(repository);
  }
  const planned = yield* options.step(
    `Creating ${project.name} in ${project.directory}`,
    Effect.tap(plan(project), Files.write),
  );
  if (!project.install) {
    return;
  }
  const { root } = planned;
  const name = `${repository.owner}/${repository.name}`;
  yield* options.step('Installing dependencies', Repository.install(root));
  yield* options.talking(
    `Creating ${name} on GitHub with Alchemy`,
    Repository.deploy(root, options.telemetry),
  );
  yield* options.step(
    `Pushing the first commit to ${name}`,
    Repository.push(
      root,
      planned.files.map((file) => file.path),
      repository,
    ),
  );
});
