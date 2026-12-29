import { DateTime, Effect, FileSystem, Option, Path, Schema } from 'effect';
import { Prompt, TerminalCapabilities } from 'effect/cli';
import { SecureRandom } from 'effect/crypto';
import { UserDirectories } from 'effect/persistence';

import * as Ui from '#src/Ui';

// The random `installId` tells installations apart. A UUID of version 7 would tell when Falkara was installed as well.
const Decision = Schema.fromJsonString(
  Schema.Struct({
    granted: Schema.Boolean,
    decidedAt: Schema.DateTimeUtcFromString,
    installId: Schema.String,
  }),
  { space: 2 },
);

// One file for every binary, as a person decides for Falkara as a whole.
const decisionFile = Effect.gen(function* () {
  const path = yield* Path.Path;
  const directories = yield* UserDirectories.UserDirectories;
  return path.join(yield* directories.config('falkara'), 'telemetry.json');
});

/** The decision on telemetry that a person made, or none where no file holds one. Fails where the file cannot be read, which is neither a yes nor a question never asked. */
export const recorded = Effect.gen(function* () {
  const fileSystem = yield* FileSystem.FileSystem;
  return yield* fileSystem.readFileString(yield* decisionFile).pipe(
    Effect.flatMap(Schema.decodeEffect(Decision)),
    Effect.asSome,
    Effect.catchIf(
      (error) => error._tag === 'PlatformError' && error.reason._tag === 'NotFound',
      () => Effect.succeedNone,
    ),
  );
});

/** Whether a person allowed usage data, which a decision that cannot be read never does. */
export const granted = recorded.pipe(
  Effect.map((decision) => Option.isSome(decision) && decision.value.granted),
  Effect.orElseSucceed(() => false),
);

// Renamed into place, so that a run cut short leaves no half of a decision behind.
const record = Effect.fnUntraced(function* (granted: boolean) {
  const fileSystem = yield* FileSystem.FileSystem;
  const path = yield* Path.Path;
  const secureRandom = yield* SecureRandom.SecureRandom;
  const file = yield* decisionFile;
  const temporary = `${file}.${yield* secureRandom.uuidV4()}.tmp`;
  const decision = yield* Schema.encodeEffect(Decision)({
    granted,
    decidedAt: yield* DateTime.now,
    installId: yield* secureRandom.uuidV4(),
  });
  yield* fileSystem.makeDirectory(path.dirname(file), { recursive: true });
  yield* fileSystem.writeFileString(temporary, `${decision}\n`).pipe(
    Effect.andThen(fileSystem.rename(temporary, file)),
    Effect.onError(() => Effect.ignore(fileSystem.remove(temporary, { force: true }))),
  );
});

// What `Tracing` sends has to stay within this text.
const notice = (file: string): string => `\
  Falkara can send anonymous usage data to help us find what breaks.

    Sent      which command ran, whether it succeeded, how long it took,
              the kind of error when it fails, which options you picked
              from a fixed list of choices, and the Falkara, Node and
              operating system versions.
    Never     file contents, file paths, workspace names, or anything you
              type. Error messages are not sent, only the kind of error.

  Change this any time by deleting ${file}.
  Details: https://falkara.com/privacy
`;

/** Asks a person once whether Falkara may send usage data, from the next run on. Asks nothing without a terminal, nor where a decision cannot be read, as a new answer would replace it. */
export const ensureAsked = Effect.gen(function* () {
  const { canPrompt } = yield* TerminalCapabilities.TerminalCapabilities;
  const unanswered = yield* recorded.pipe(
    Effect.map(Option.isNone),
    Effect.orElseSucceed(() => false),
  );
  if (!canPrompt || !unanswered) {
    return;
  }
  const file = yield* decisionFile;
  yield* Ui.print(() => notice(file));
  // Return alone declines, as it is no consent.
  yield* record(yield* Prompt.Confirm({ message: 'Send anonymous usage data?', initial: false }));
});
