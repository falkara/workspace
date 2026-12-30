import { Effect, Layer, type Redacted, Sink, Stream } from 'effect';
import { ChildProcessSpawner } from 'effect/process';

/** How a program ends that is asked for. */
export interface Ended {
  readonly exitCode: number;
  readonly output: string;
}

/** A program that was asked for. */
export interface Program {
  /** The program and its arguments, as a person types them. */
  readonly line: string;
  readonly directory: string | undefined;
  /** The environment that was added to that of the process. */
  readonly environment: Readonly<Record<string, string | Redacted.Redacted | undefined>>;
  /** Whether the program was given the standard input or output of the process that asked for it. */
  readonly attached: boolean;
}

/** Ends every program well, as GitHub holds no repository that Git asks for. */
export const free = (line: string): Ended =>
  line.startsWith('git ls-remote')
    ? { exitCode: 128, output: 'ERROR: Repository not found.' }
    : { exitCode: 0, output: '' };

/** Ends every program well, as GitHub refuses the name of every repository that Git asks for, in the words it answered with on 2026-12-30. */
export const refusing = (line: string): Ended => {
  const repository = /^git ls-remote git@github\.com:(.*)\.git$/u.exec(line)?.[1];
  return repository === undefined
    ? { exitCode: 0, output: '' }
    : {
        exitCode: 128,
        output: `fatal: remote error: \n  ${repository} is not a valid repository name\nVisit https://support.github.com/ for help`,
      };
};

/**
 * Keeps every program that is asked for, and starts none.
 *
 * @param ends How each program ends, by the line that a person types for it.
 */
export const make = (ends: (line: string) => Ended) => {
  const kept: Array<Program> = [];
  const ran: ReadonlyArray<Program> = kept;
  const spawner = ChildProcessSpawner.make((command) =>
    Effect.sync(() => {
      // No program is piped into another.
      if (command._tag !== 'StandardCommand') {
        throw new Error('A pipe of programs is not expected.');
      }
      const words = command.args.map((word) => (typeof word === 'string' ? word : '<redacted>'));
      const line = [command.command, ...words].join(' ');
      const { cwd, env = {}, stdin, stdout } = command.options;
      const attached = stdin === 'inherit' || stdout === 'inherit';
      kept.push({ line, directory: cwd, environment: env, attached });
      const { exitCode, output } = ends(line);
      const text = Stream.encodeText(Stream.make(output));
      return ChildProcessSpawner.makeHandle({
        pid: ChildProcessSpawner.ProcessId(1),
        exitCode: Effect.succeed(ChildProcessSpawner.ExitCode(exitCode)),
        exitStatus: Effect.die('Not asked for.'),
        isRunning: Effect.succeed(false),
        kill: () => Effect.void,
        stdin: Sink.drain,
        stdout: text,
        stderr: Stream.empty,
        all: text,
        getInputFd: () => Sink.drain,
        getOutputFd: () => Stream.empty,
        unref: Effect.succeed(Effect.void),
      });
    }),
  );
  return { ran, layer: Layer.succeed(ChildProcessSpawner.ChildProcessSpawner)(spawner) };
};
