import { Effect, Exit, FileSystem, Option, Path, type PlatformError, Schema } from 'effect';
import { CliError } from 'effect/cli';
import { SecureRandom } from 'effect/crypto';

/** A file to write, by its path from the directory it goes into. */
export interface File {
  readonly path: string;
  readonly contents: string;
}

/** A file to write, and whether it replaces one that is already there. */
export interface Planned extends File {
  readonly replaces: boolean;
}

/** Files to write into a directory, compared with what it holds. */
export interface Plan {
  readonly root: string;
  readonly rootExists: boolean;
  readonly files: ReadonlyArray<Planned>;
}

/** The directory already holds a file that would be written. */
export class Occupied extends Schema.TaggedError<Occupied, { readonly brand: unique symbol }>()(
  'Occupied',
  { path: Schema.String, root: Schema.String },
) {
  override get [CliError.userMessage](): string {
    return (
      `${this.path} already exists in ${this.root}. ` +
      'Re-run with --force to replace it, or choose an empty directory.'
    );
  }
}

/**
 * Plans to write files into a directory, and fails where it already holds one of them, unless they are to be replaced.
 *
 * Dies where a path leaves the directory or differs from another in case alone, which is one file on some systems.
 *
 * @param directory The directory, which need not exist.
 * @param files The files to write.
 * @param force Whether to replace files that are already there.
 */
export const plan = Effect.fnUntraced(function* (
  directory: string,
  files: ReadonlyArray<File>,
  force: boolean,
) {
  const fileSystem = yield* FileSystem.FileSystem;
  const path = yield* Path.Path;
  const root = path.resolve(directory);
  const claimed = new Set([root.toLowerCase()]);
  for (const file of files) {
    const target = Option.getOrElse(path.resolveWithin(root, file.path), () => root).toLowerCase();
    if (claimed.has(target)) {
      return yield* Effect.die(new Error(`${file.path} leaves its directory or is taken twice.`));
    }
    claimed.add(target);
  }
  const rootExists = yield* fileSystem.exists(root);
  const planned: Array<Planned> = [];
  for (const file of files) {
    const replaces = rootExists && (yield* fileSystem.exists(path.join(root, file.path)));
    if (replaces && !force) {
      return yield* new Occupied({ path: file.path, root });
    }
    planned.push({ ...file, replaces });
  }
  return { root, rootExists, files: planned } satisfies Plan;
});

// Written beside its place and renamed into it, so that the directory appears whole or not at all.
const intoNew = Effect.fnUntraced(function* ({ root, files }: Plan) {
  const fileSystem = yield* FileSystem.FileSystem;
  const path = yield* Path.Path;
  const secureRandom = yield* SecureRandom.SecureRandom;
  const parent = path.dirname(root);
  const staging = path.join(
    parent,
    `.${path.basename(root)}.${yield* secureRandom.uuidV4()}.falkara`,
  );
  yield* fileSystem.makeDirectory(parent, { recursive: true });
  yield* Effect.gen(function* () {
    yield* fileSystem.makeDirectory(staging);
    for (const file of files) {
      const target = path.join(staging, file.path);
      yield* fileSystem.makeDirectory(path.dirname(target), { recursive: true });
      yield* fileSystem.writeFileString(target, file.contents, { flag: 'wx' });
    }
    yield* fileSystem.rename(staging, root);
  }).pipe(
    Effect.onError(() =>
      Effect.ignore(fileSystem.remove(staging, { recursive: true, force: true })),
    ),
  );
});

// No system changes many files at once, so every change notes how to undo it, which a failure or Ctrl-C does in reverse.
const intoExisting = Effect.fnUntraced(function* ({ root, files }: Plan) {
  const fileSystem = yield* FileSystem.FileSystem;
  const path = yield* Path.Path;
  const secureRandom = yield* SecureRandom.SecureRandom;
  const undo: Array<Effect.Effect<void, PlatformError.PlatformError>> = [];
  const backups: Array<string> = [];

  // One directory at a time, so that only those that the run made are removed again, and only while nothing else is in them.
  const makeAncestors = Effect.fnUntraced(function* (directory: string) {
    let current = root;
    for (const segment of path.relative(root, directory).split(path.sep)) {
      current = path.join(current, segment);
      if (yield* fileSystem.exists(current)) {
        continue;
      }
      const made = current;
      yield* fileSystem.makeDirectory(made);
      undo.push(
        Effect.flatMap(fileSystem.readDirectory(made), (entries) =>
          entries.length === 0 ? fileSystem.remove(made, { recursive: true }) : Effect.void,
        ),
      );
    }
  });

  const commit = Effect.gen(function* () {
    for (const file of files) {
      const target = path.join(root, file.path);
      yield* makeAncestors(path.dirname(target));
      // `wx` refuses a file that has appeared since the plan was made.
      if (!file.replaces) {
        yield* fileSystem.writeFileString(target, file.contents, { flag: 'wx' });
        undo.push(fileSystem.remove(target, { force: true }));
        continue;
      }
      // The old file moves only once the new one is written, as the write is what fails most.
      const temporary = `${target}.${yield* secureRandom.uuidV4()}.falkara-tmp`;
      yield* fileSystem.writeFileString(temporary, file.contents, { flag: 'wx' });
      undo.push(fileSystem.remove(temporary, { force: true }));
      const backup = `${target}.${yield* secureRandom.uuidV4()}.falkara-backup`;
      yield* fileSystem.rename(target, backup);
      undo.push(fileSystem.rename(backup, target));
      backups.push(backup);
      yield* fileSystem.rename(temporary, target);
    }
  });

  yield* Effect.onExit(commit, (exit) =>
    Effect.forEach(
      Exit.isSuccess(exit)
        ? backups.map((backup) => fileSystem.remove(backup, { force: true }))
        : undo.toReversed(),
      (step) => Effect.ignore(step),
      { discard: true },
    ),
  );
});

/**
 * Writes the files of a plan, all of them or, where a write fails, none.
 *
 * @param plan The plan.
 */
export const write = (plan: Plan) => (plan.rootExists ? intoExisting(plan) : intoNew(plan));
