import { Effect, Option, Stream } from 'effect';
import { Command, Subscription } from 'effect/ui';
import { HtmlCommand } from 'effect/ui/html';

import {
  EditorDef,
  EditorMessage,
  type EditorModel,
  type Setup,
  isOnboarding,
} from '#src/EditorDefinition';
import { Projects } from '#src/Projects';
import { firstCard } from '#src/StartView';

/** The update of what the editor works with: what it found, a tool to resolve, and the onboarding left. */
export const setupUpdate = {
  AnsweredSetup: EditorDef.update('AnsweredSetup', ($, { setup }) =>
    $.evolve({ setup: () => setup, checkingSetup: false }),
  ),
  // Resolve does nothing yet.
  ClickedResolveGit: EditorDef.update('ClickedResolveGit', ($) => $.evolve({})),
  // The button goes with the onboarding, so the focus goes on to the first card.
  ClickedGetStarted: EditorDef.update('ClickedGetStarted', ($) =>
    $.evolve({ onboarded: true }).run(
      HtmlCommand.Focus.make({ ref: firstCard }).pipe(Command.asNoop),
    ),
  ),
};

/** The Subscription that finds what the editor works with, while the onboarding or the settings show it and it is to be found anew: the tools of the machine of the server beside the editor, or a demo where no server answers, as on a site. A Story or a Scene runs no Subscription, so a test gives the answer itself. */
export const setupSubscriptions = (model: EditorModel) =>
  model.checkingSetup && (isOnboarding(model) || model.dialog === 'settings')
    ? [
        Subscription.make(
          'setup',
          Stream.fromEffect(
            Projects.use((projects) => projects.tools).pipe(
              Effect.map(
                Option.match({
                  onNone: (): Setup => ({ _tag: 'Demo' }),
                  onSome: (tools): Setup => ({ _tag: 'Machine', ...tools }),
                }),
              ),
              Effect.map((setup) => EditorMessage.AnsweredSetup({ setup })),
            ),
          ),
        ),
      ]
    : [];
