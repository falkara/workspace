import { Effect, FileSystem, Option, Path, Schema } from 'effect';
import { CliError } from 'effect/cli';

/** A file to write, by its path from the directory it goes into. */
export interface File {
  readonly path: string;
  readonly contents: string;
}

/** Files to write into a directory, and the paths of those that are already there. */
export interface Plan {
  readonly root: string;
  readonly files: ReadonlyArray<File>;
  readonly occupied: ReadonlySet<string>;
}

/** The directory already holds files that would be written. */
export class Occupied extends Schema.TaggedError<Occupied, { readonly brand: unique symbol }>()(
  'Occupied',
  { root: Schema.String, paths: Schema.Array(Schema.String) },
) {
  override get [CliError.userMessage](): string {
    return [
      `${this.root} already holds:`,
      ...this.paths.map((path) => `    ${path}`),
      '  Re-run with --force to replace what is there, or choose another directory.',
    ].join('\n');
  }
}

/**
 * Plans to write files into a directory, and fails where it already holds some of them, unless they are to be replaced.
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
  const occupied = yield* Effect.filter(
    files.map((file) => file.path),
    (file) => fileSystem.exists(path.join(root, file)),
  );
  if (occupied.length > 0 && !force) {
    return yield* new Occupied({ root, paths: occupied });
  }
  return { root, files, occupied: new Set(occupied) } satisfies Plan;
});

/**
 * Writes the files of a plan.
 *
 * A new directory appears whole or not at all. In one that exists, a failure leaves the files written before it.
 *
 * @param plan The plan.
 */
export const write = Effect.fnUntraced(function* ({ root, files }: Plan) {
  const fileSystem = yield* FileSystem.FileSystem;
  const path = yield* Path.Path;
  const writeInto = (directory: string) =>
    Effect.forEach(
      files,
      (file) => {
        const target = path.join(directory, file.path);
        return Effect.andThen(
          fileSystem.makeDirectory(path.dirname(target), { recursive: true }),
          fileSystem.writeFileString(target, file.contents),
        );
      },
      { discard: true },
    );
  if (yield* fileSystem.exists(root)) {
    return yield* writeInto(root);
  }
  const parent = path.dirname(root);
  yield* fileSystem.makeDirectory(parent, { recursive: true });
  // Written into a directory within the temporary one, which only its owner may read.
  const staging = path.join(
    yield* fileSystem.makeTempDirectoryScoped({ directory: parent, prefix: '.falkara-' }),
    path.basename(root),
  );
  yield* writeInto(staging);
  return yield* fileSystem.rename(staging, root);
}, Effect.scoped);
