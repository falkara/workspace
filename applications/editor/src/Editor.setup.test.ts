// @vitest-environment happy-dom
import { afterEach, describe, expect, it } from '@effect/vitest';
import { Effect } from 'effect';
import { HtmlCommand } from 'effect/ui/html';
import { HtmlLocator, HtmlScene } from 'effect/ui/html/testing';
import { Locator, Story } from 'effect/ui/testing';

import { Editor } from '#src/Editor';
import { EditorMessage } from '#src/EditorDefinition';
import { schemeKey } from '#src/Scheme';
import { Session, SessionEvents } from '#src/Session';

/** The question of the onboarding. */
const onboarding = HtmlLocator.role('heading', { name: 'Is everything ready?' });

/** The question of the start screen, which follows the onboarding. */
const question = HtmlLocator.role('heading', { name: 'What are you building?' });

/** The buttons of the onboarding and of the settings. */
const start = HtmlLocator.role('button', { name: 'Get started' });
const resolve = HtmlLocator.role('button', { name: 'Resolve' });

/** The editor as a person opens it for the first time: the browser keeps no session. */
const opened = Effect.map(HtmlScene.make(Editor, {}), (scene) =>
  scene.childEmit(Session, 'session', SessionEvents.FoundNoSession()),
);

const demo = EditorMessage.AnsweredSetup({ setup: { _tag: 'Demo' } });
const missing = EditorMessage.AnsweredSetup({ setup: { _tag: 'Machine', git: null } });
const present = EditorMessage.AnsweredSetup({ setup: { _tag: 'Machine', git: '2.50.1' } });

afterEach(() => {
  globalThis.localStorage.clear();
});

describe('onboarding', () => {
  it.effect.each([{ scheme: 'light' }, { scheme: 'dark' }])(
    'opens the editor for the first time, says that a demo does not offer Git, and goes on to the start screen, in the $scheme scheme',
    ({ scheme }) =>
      Effect.gen(function* () {
        globalThis.localStorage.setItem(schemeKey, scheme);
        (yield* opened)
          .expect(onboarding)
          .toExist()
          .expect(question)
          .toHaveCount(0)
          .expect(Locator.text('Looking for Git…'))
          .toExist()
          .subscription('setup', demo)
          .expect(Locator.text('Git tool is not offered in demo.'))
          .toExist()
          .expect(resolve)
          .toHaveCount(0)
          .click(start)
          .resolve(HtmlCommand.Focus, { found: true })
          .expect(onboarding)
          .toHaveCount(0)
          .expect(question)
          .toExist();
      }),
  );

  it.effect('says that Git is available, with its version and nothing to resolve', () =>
    Effect.gen(function* () {
      (yield* opened)
        .subscription('setup', present)
        .expect(Locator.text('Git tool is available on this machine.'))
        .toExist()
        .expect(Locator.text('2.50.1'))
        .toExist()
        .expect(resolve)
        .toHaveCount(0);
    }),
  );

  it.effect('offers to resolve Git where it is unavailable, which changes nothing yet', () =>
    Effect.gen(function* () {
      (yield* opened)
        .subscription('setup', missing)
        .expect(Locator.text('Git tool is not available on this machine.'))
        .toExist()
        .click(resolve)
        .expect(Locator.text('Git tool is not available on this machine.'))
        .toExist()
        .expect(resolve)
        .toExist();
    }),
  );

  it.effect('is left by Escape for the start screen, and not for the canvas', () =>
    Effect.gen(function* () {
      (yield* opened)
        .fireDocument('keydown', { key: 'Escape' })
        .resolve(HtmlCommand.Focus, { found: true })
        .expect(question)
        .toExist();
    }),
  );

  it.effect('shows once, and nothing is looked for after it', () =>
    Effect.gen(function* () {
      const story = yield* Story.make(Editor, {});
      expect(story.subscriptions).not.toContain('setup');

      story.send(EditorMessage.FoundNoSession());
      expect(story.subscriptions).toContain('setup');

      story
        .send(EditorMessage.ClickedGetStarted())
        .resolve(HtmlCommand.Focus, { found: true })
        .send(EditorMessage.ClickedStartOwn())
        .resolve(HtmlCommand.Focus, { found: true })
        .send(EditorMessage.ChoseFileItem({ item: 'new' }))
        .resolve(HtmlCommand.Focus, { found: true });
      expect(story.model.onboarded).toBe(true);
      expect(story.model.started).toBe(false);
      expect(story.subscriptions).not.toContain('setup');
    }),
  );
});

describe('settings', () => {
  it.effect.each([{ scheme: 'light' }, { scheme: 'dark' }])(
    'show the same Git as the onboarding, looked for anew as they open, in the $scheme scheme',
    ({ scheme }) =>
      Effect.gen(function* () {
        globalThis.localStorage.setItem(schemeKey, scheme);
        const dialog = HtmlLocator.role('dialog', { name: 'Settings' });

        (yield* opened)
          .subscription('setup', missing)
          .click(start)
          .resolve(HtmlCommand.Focus, { found: true })
          .click(HtmlLocator.role('button', { name: 'Settings' }))
          .expect(Locator.inside(dialog, Locator.text('Looking for Git…')))
          .toExist()
          .subscription('setup', missing)
          .expect(Locator.inside(dialog, resolve))
          .toExist()
          .click(Locator.inside(dialog, HtmlLocator.role('button', { name: 'Close' })))
          .expect(dialog)
          .toHaveCount(0)
          // Git installed meanwhile shows as the settings open again.
          .click(HtmlLocator.role('button', { name: 'Settings' }))
          .subscription('setup', present)
          .expect(Locator.inside(dialog, Locator.text('Git tool is available on this machine.')))
          .toExist()
          .expect(Locator.inside(dialog, resolve))
          .toHaveCount(0);
      }),
  );
});
