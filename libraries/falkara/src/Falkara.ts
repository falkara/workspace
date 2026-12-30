import { Console, Layer } from 'effect';
import { Command } from 'effect/cli';

import type { Manifest } from '#src/Binary';
import * as Catalog from '#src/Catalog';
import * as Check from '#src/Check';
import * as Checker from '#src/Checker';
import * as Create from '#src/Create';
import * as Edit from '#src/Edit';
import * as Export from '#src/Export';
import * as Format from '#src/Format';
import * as Mcp from '#src/Mcp';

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
export const command = (
  manifest: Manifest,
  shipped: { readonly checker: Checker.Files; readonly selfHosted: URL },
) =>
  Command.make(manifest.name, {}, () => Console.log(about(manifest.version))).pipe(
    Command.withDescription(manifest.description),
    Command.withSubcommands([
      Command.make('workspace').pipe(
        Command.withDescription('Work on a Falkara Workspace project.'),
        Command.withSubcommands([
          Command.make('create', Create.flags, Create.handler('first')).pipe(
            Command.withDescription(Create.description),
          ),
          Command.make('catalog', Catalog.flags, Catalog.handler).pipe(
            Command.withDescription(Catalog.description),
          ),
          Command.make('format', {}, () => Format.handler).pipe(
            Command.withDescription(Format.description),
          ),
          Command.make('check', Check.flags, Check.handler).pipe(
            Command.withDescription(Check.description),
            Command.provide(Checker.layer(shipped.checker)),
          ),
          Command.make('export', Export.flags, Export.handler).pipe(
            Command.withDescription(Export.description),
            Command.provide(Checker.layer(shipped.checker)),
          ),
          Command.make('edit', Edit.flags, Edit.handler).pipe(
            Command.withDescription(Edit.description),
            Command.provide(Layer.succeed(Edit.SelfHosted)({ directory: shipped.selfHosted })),
          ),
        ]),
      ),
      Command.make('mcp', {}, () => Mcp.serve(manifest, Checker.make(shipped.checker))).pipe(
        Command.withDescription(Mcp.description),
      ),
    ]),
  );
