import { Effect, FileSystem, Path, Runtime, Schema } from 'effect';
import { Argument } from 'effect/cli';

/** The extension of the file of a diagram of signals, after the name of the diagram. */
export const extension = '.wiring.json';

/**
 * The file is no diagram of signals, as its name does not end in `.wiring.json`. A design whose boxes hold texts of Lean, `<Name>.design.json`, takes the program `elaborator` of the theory, which elaborates the texts with Lean.
 */
export class NotADiagram extends Schema.TaggedError<
  NotADiagram,
  { readonly brand: unique symbol }
>()('NotADiagram', {
  /** The file that was given. */
  file: Schema.String,
}) {
  /** Reported by the handler, which says what went wrong. */
  override readonly [Runtime.errorReported] = false;

  override get message() {
    return `${this.file} is no diagram of signals: its name does not end in ${extension}. A design whose boxes hold texts of Lean takes \`lake exe elaborator\` in the theory.`;
  }
}

/** The argument of a command that takes a diagram of signals. */
export const argument = Argument.File('design', { mustExist: true }).pipe(
  Argument.withDescription(`The diagram of signals, a file <Name>${extension}.`),
);

/**
 * Reads the file of a diagram of signals, giving the name of the diagram and the bytes of the file, which the kernel of Lean reads as they are.
 *
 * @param file The path of the file.
 */
export const read = Effect.fnUntraced(function* (file: string) {
  const fileSystem = yield* FileSystem.FileSystem;
  const path = yield* Path.Path;
  const base = path.basename(file);
  if (!base.endsWith(extension) || base.length === extension.length) {
    return yield* new NotADiagram({ file });
  }
  return {
    name: base.slice(0, -extension.length),
    bytes: yield* fileSystem.readFile(file),
  };
});
