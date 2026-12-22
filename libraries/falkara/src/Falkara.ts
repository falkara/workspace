import { Console, Effect, Layer } from 'effect';
import { Command } from 'effect/cli';

import type { Manifest } from '#src/Binary';
import * as Checker from '#src/Checker';
import * as Consent from '#src/Consent';
import * as Create from '#src/Create';
import * as Edit from '#src/Edit';
import * as Export from '#src/Export';

const about = (version: string): string => `\
Falkara ${version}
The command line for every Falkara product.

  Website   https://falkara.com
  Source    https://github.com/falkara/workspace
  Packages  https://npmjs.com/org/falkara
`;

/**
 * Builds the command `falkara`, in which every product is a group of commands.
 *
 * @param manifest The `package.json` of the binary.
 * @param shipped Where the build of the checker and the editor for workerd lie.
 */
export const command = Effect.fnUntraced(function* (
  manifest: Manifest,
  shipped: { readonly checker: Checker.Files; readonly selfHosted: URL },
) {
  const create = yield* Create.command('create', {
    before: Consent.ensureAsked,
    after: Effect.void,
  });
  const workspace = Command.make('workspace').pipe(
    Command.withDescription('Work on a Falkara Workspace project.'),
    Command.withSubcommands([
      create,
      Command.make('export', Export.flags, Export.handler).pipe(
        Command.withDescription(Export.description),
        Command.provide(Checker.layer(shipped.checker)),
      ),
      Command.make('edit', Edit.flags, Edit.handler).pipe(
        Command.withDescription(Edit.description),
        Command.provide(Layer.succeed(Edit.SelfHosted)({ directory: shipped.selfHosted })),
      ),
    ]),
  );
  return Command.make(manifest.name, {}, () => Console.log(about(manifest.version))).pipe(
    Command.withDescription(manifest.description),
    Command.withSubcommands([workspace]),
  );
});
