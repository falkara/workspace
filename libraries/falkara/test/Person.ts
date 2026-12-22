import { NodeCrypto, NodeServices } from '@effect/platform-node';
import { ConfigProvider, Effect, Exit, FileSystem, Layer, Path, Sink, Stream } from 'effect';
import { Command, TerminalCapabilities } from 'effect/cli';
import { UserDirectories } from 'effect/persistence';
import { ChildProcess, ChildProcessSpawner } from 'effect/process';
import { TestConsole, TestTerminal } from 'effect/testing';

import type { Services } from '#src/Binary';
import * as Ui from '#src/Ui';

/** Every question of the command line, by the words it is recognized by. */
const questions = {
  telemetry: 'Send anonymous usage data?',
  product: 'What do you create?',
  name: 'How do you call it?',
  kind: 'How does it ship?',
  install: 'Install dependencies?',
} as const;

/** What a run left behind. */
export interface Run {
  readonly exit: Exit.Exit<void, unknown>;
  /** Everything the terminal and the console show, errors last. */
  readonly shown: string;
  /** The questions asked, in their order. */
  readonly asked: ReadonlyArray<string>;
  /** The programs that the command would have started. */
  readonly started: ReadonlyArray<{
    readonly command: string;
    readonly args: ReadonlyArray<unknown>;
    readonly directory: string | undefined;
  }>;
}

/**
 * Runs commands as a person does who has a home of their own and nothing real to change: the configuration lies in a temporary directory, and no program is started.
 *
 * @param exitCode The exit code of every program that a command starts.
 */
export const person = Effect.fnUntraced(function* (exitCode = 0) {
  const fileSystem = yield* FileSystem.FileSystem;
  const path = yield* Path.Path;
  const home = yield* fileSystem.makeTempDirectoryScoped({ prefix: 'falkara-test-' });
  const work = path.join(home, 'work');
  yield* fileSystem.makeDirectory(work);

  /**
   * Runs a command.
   *
   * @param build Builds the command.
   * @param args The arguments.
   * @param keys What the person types, with `\r` as return and `^C` to leave; without it there is no terminal.
   */
  const run = <Name extends string, Input, ContextInput, E, E2>(
    build: Effect.Effect<Command.Command<Name, Input, ContextInput, E, Services>, E2, Services>,
    args: ReadonlyArray<string>,
    keys?: string,
  ): Effect.Effect<Run> => {
    const started: Array<Run['started'][number]> = [];
    const spawner = ChildProcessSpawner.make((command) =>
      Effect.sync(() => {
        if (ChildProcess.isStandardCommand(command)) {
          started.push({
            command: command.command,
            args: command.args,
            directory: command.options.cwd,
          });
        }
        return ChildProcessSpawner.makeHandle({
          pid: ChildProcessSpawner.ProcessId(1),
          exitCode: Effect.succeed(ChildProcessSpawner.ExitCode(exitCode)),
          exitStatus: Effect.die('unused'),
          isRunning: Effect.succeed(false),
          kill: () => Effect.void,
          stdin: Sink.drain,
          stdout: Stream.empty,
          stderr: Stream.empty,
          all: Stream.empty,
          getInputFd: () => Sink.drain,
          getOutputFd: () => Stream.empty,
          unref: Effect.succeed(Effect.void),
        });
      }),
    );
    return Effect.gen(function* () {
      const [typed = '', left] = (keys ?? '').split('^C');
      yield* TestTerminal.inputText(typed);
      if (left !== undefined) {
        yield* TestTerminal.inputKey('c', { ctrl: true });
      }
      const exit = yield* Effect.exit(
        Effect.flatMap(build, (command) => Command.runWith(command, { version: '1.2.3' })(args)),
      );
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
      return { exit, shown, asked, started };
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
              Layer.succeed(TerminalCapabilities.TerminalCapabilities)({
                canColor: false,
                canAnimate: false,
                canPrompt: keys !== undefined,
              }),
              Layer.succeed(ChildProcessSpawner.ChildProcessSpawner)(spawner),
            ),
          ),
          Layer.provideMerge(NodeServices.layer),
        ),
      ),
    );
  };

  return {
    run,
    /** The directory the person works in, and where their decision on telemetry is kept. */
    work,
    decision: path.join(home, 'config', 'falkara', 'telemetry.json'),
  };
});
