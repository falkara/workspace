import { Effect } from 'effect';
import { CliError, Command, Prompt, TerminalCapabilities } from 'effect/cli';

import type { Manifest, Services } from '../../falkara/src/Binary';
import * as Consent from '../../falkara/src/Consent';
import * as Create from '../../falkara/src/Create';
import * as Ui from '../../falkara/src/Ui';

/**
 * Builds the command `create-falkara`, which asks for the product to create. Every product is a command of its own as well.
 *
 * @param manifest The `package.json` of the binary.
 */
export const command = Effect.fnUntraced(function* (manifest: Manifest) {
  const workspace = (before: Effect.Effect<void, never, Services>) =>
    Create.command('workspace', { before, after: Consent.ensureAsked });
  const chosen = { workspace: yield* workspace(Effect.void) };

  const choose = Effect.gen(function* () {
    const { canPrompt } = yield* TerminalCapabilities.TerminalCapabilities;
    if (!canPrompt) {
      const userMessage = `Cannot ask which product to create: not a terminal. Run \`${manifest.name} workspace\` instead.`;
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
      ],
    });
    // The outer run reports the errors.
    return yield* Command.runWith(chosen[product], {
      version: manifest.version,
      renderErrors: false,
    })([]);
  });

  return Command.make(manifest.name, {}, () => choose).pipe(
    Command.withDescription(manifest.description),
    Command.provideEffectDiscard(Ui.splash(manifest.name)),
    Command.withSubcommands([yield* workspace(Ui.splash(`${manifest.name} workspace`))]),
  );
});
