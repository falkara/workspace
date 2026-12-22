import { NodeCrypto, NodeServices } from '@effect/platform-node';
import { Effect, Layer } from 'effect';
import { Command, TerminalCapabilities } from 'effect/cli';
import { UserDirectories } from 'effect/persistence';

import * as Tracing from '#src/Tracing';
import * as Ui from '#src/Ui';

/** What the `package.json` of a binary says of it, whose command has the name of the package. */
export interface Manifest {
  readonly name: string;
  readonly version: string;
  readonly description: string;
}

const layer = (manifest: Manifest) =>
  Tracing.layer(manifest).pipe(
    Layer.provideMerge(Layer.merge(Ui.layer, UserDirectories.layer)),
    Layer.provideMerge(TerminalCapabilities.layer),
    Layer.provideMerge(Layer.merge(NodeServices.layer, NodeCrypto.layerSecureRandom)),
  );

/** What every command of a binary can use. */
export type Services = Layer.Success<ReturnType<typeof layer>>;

/**
 * Runs a binary with the arguments of the process.
 *
 * Only `NodeRuntime.runMain` gives the exit code of `--help` as 0 and sends the last spans after Ctrl-C.
 *
 * @param manifest The `package.json` of the binary.
 * @param command Builds its root command.
 */
export const run = <Name extends string, Input, ContextInput, E, E2>(
  manifest: Manifest,
  command: Effect.Effect<Command.Command<Name, Input, ContextInput, E, Services>, E2, Services>,
) =>
  command.pipe(
    Effect.flatMap(Command.run({ version: manifest.version })),
    Effect.provide(layer(manifest)),
  );
