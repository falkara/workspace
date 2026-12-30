import { NodeCrypto, NodeServices } from '@effect/platform-node';
import { ConfigProvider, Effect, type Exit, FileSystem, Layer, Path } from 'effect';
import { Command, TerminalCapabilities } from 'effect/cli';
import { UserDirectories } from 'effect/persistence';
import { TestConsole, TestTerminal } from 'effect/testing';

import type { Services } from '#src/Binary';
import * as Ui from '#src/Ui';

import * as Programs from '../../project/test/Programs';

/** Every question of the command line, by the words it is recognized by. */
const questions = {
  telemetry: 'Send anonymous usage data?',
  product: 'What do you create?',
  name: 'How do you call it?',
  owner: 'Which GitHub account owns it?',
  kind: 'How does it ship?',
  install: 'Install dependencies and create it on GitHub?',
} as const;

/** What a run left behind. */
export interface Run {
  readonly exit: Exit.Exit<void, unknown>;
  /** Everything the terminal and the console show, errors last. */
  readonly shown: string;
  /** The questions asked, in their order. */
  readonly asked: ReadonlyArray<string>;
}

/**
 * Runs commands as a person does who has a home of their own and nothing real to change, as the configuration lies in a temporary directory and no program is ever started.
 *
 * @param programs How each program ends that a command runs, by the line that a person types for it.
 */
export const person = Effect.fnUntraced(function* (
  programs: (line: string) => Programs.Ended = () => ({ exitCode: 0, output: '' }),
) {
  const fileSystem = yield* FileSystem.FileSystem;
  const path = yield* Path.Path;
  const home = yield* fileSystem.makeTempDirectoryScoped({ prefix: 'falkara-test-' });
  const work = path.join(home, 'work');
  yield* fileSystem.makeDirectory(work);

  const { ran, layer: spawner } = Programs.make(programs);

  /**
   * Runs a command.
   *
   * @param command The command.
   * @param args The arguments.
   * @param keys What the person types, with `\r` as return and `^C` to leave; without it there is no terminal.
   */
  const run = <Name extends string, Input, ContextInput, E>(
    command: Command.Command<Name, Input, ContextInput, E, Services>,
    args: ReadonlyArray<string>,
    keys?: string,
  ): Effect.Effect<Run> =>
    Effect.gen(function* () {
      const [typed = '', left] = (keys ?? '').split('^C');
      yield* TestTerminal.inputText(typed);
      if (left !== undefined) {
        yield* TestTerminal.inputKey('c', { ctrl: true });
      }
      const exit = yield* Effect.exit(Command.runWith(command, { version: '1.2.3' })(args));
      const shown = [
        ...(yield* TestTerminal.output),
        ...(yield* TestConsole.logLines),
        ...(yield* TestConsole.errorLines),
      ].join('\n');
      const asked = Object.entries(questions)
        .map(([question, words]) => [question, shown.indexOf(words)] as const)
        .filter(([, position]) => position !== -1)
        .toSorted(([, first], [, second]) => first - second)
        .map(([question]) => question);
      return { exit, shown, asked };
    }).pipe(
      Effect.provide(
        Ui.layer.pipe(
          Layer.provideMerge(
            Layer.mergeAll(
              TestConsole.layer,
              TestTerminal.layer(),
              UserDirectories.layer,
              NodeCrypto.layerSecureRandom,
              ConfigProvider.layer(
                ConfigProvider.fromEnv({ env: { XDG_CONFIG_HOME: path.join(home, 'config') } }),
              ),
              spawner,
              Layer.succeed(TerminalCapabilities.TerminalCapabilities)({
                canColor: false,
                canAnimate: false,
                canPrompt: keys !== undefined,
              }),
            ),
          ),
          Layer.provideMerge(NodeServices.layer),
        ),
      ),
    );

  return {
    run,
    /** Every program that the commands ran, in their order. */
    ran,
    /** The directory the person works in, and where their decision on telemetry is kept. */
    work,
    decision: path.join(home, 'config', 'falkara', 'telemetry.json'),
  };
});
