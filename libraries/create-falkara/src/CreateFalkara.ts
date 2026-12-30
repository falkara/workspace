import { Effect, Option } from 'effect';
import { CliError, Command, Prompt, TerminalCapabilities } from 'effect/cli';

import type { Manifest } from '../../falkara/src/Binary';
import * as Create from '../../falkara/src/Create';
import * as Ui from '../../falkara/src/Ui';

const workspace = Create.handler('last');

// How each product is created where no flag of it is given.
const create = {
  workspace: workspace({
    name: Option.none(),
    owner: Option.none(),
    directory: Option.none(),
    kind: Option.none(),
    install: Option.none(),
    force: false,
    dryRun: false,
  }),
};

const choose = Effect.fnUntraced(function* (command: string) {
  const { canPrompt } = yield* TerminalCapabilities.TerminalCapabilities;
  if (!canPrompt) {
    const userMessage = `Cannot ask which product to create: not a terminal. Run \`${command} workspace\` instead.`;
    return yield* new CliError.UserError({ cause: userMessage, userMessage });
  }
  const product = yield* Prompt.Select({
    message: 'What do you create?',
    choices: [
      {
        title: 'Workspace',
        value: 'workspace',
        description: 'A project built on Falkara Workspace.',
      },
    ] as const,
  });
  return yield* create[product];
});

/**
 * Builds the command `create-falkara`, which asks for the product to create. Every product is a command of its own as well.
 *
 * @param manifest The `package.json` of the binary.
 */
export const command = (manifest: Manifest) =>
  Command.make(manifest.name, {}, () => choose(manifest.name)).pipe(
    Command.withDescription(manifest.description),
    Command.provideEffectDiscard(Ui.splash(manifest.name)),
    Command.withSubcommands([
      Command.make('workspace', Create.flags, workspace).pipe(
        Command.withDescription(Create.description),
        Command.provideEffectDiscard(Ui.splash(`${manifest.name} workspace`)),
      ),
    ]),
  );
