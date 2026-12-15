import { Clipboard } from '@effect/platform-browser';
import { describe, expect, it } from '@effect/vitest';
import { Effect, Layer } from 'effect';
import { HtmlCommand } from 'effect/ui/html';
import { HtmlLocator, HtmlScene } from 'effect/ui/html/testing';
import { Locator, Story } from 'effect/ui/testing';

import { Editor } from '#src/Editor';
import { EditorMessage } from '#src/EditorDefinition';
import { CopyDesign } from '#src/FileUpdate';
import * as Palette from '#src/Palette';

/** The answer of the development server to the editor as it starts, which a Story and a Scene give in place of the Subscription that asks for it: it checks and runs a design and elaborates the texts of Lean, so that the palette offers every primitive. */
const development = EditorMessage.AnsweredCapabilities({
  offer: { check: true, run: true, expert: true, image: Palette.image },
});

describe('view', () => {
  it.effect(
    'shows the text of the design file in a dialog, every line numbered, in a region the keyboard reaches',
    () =>
      Effect.gen(function* () {
        const scene = (yield* HtmlScene.make(Editor, {}))
          .fireDocument('keydown', { key: 'Escape' })
          .subscription('capabilities', development);

        scene
          .click(HtmlLocator.role('button', { name: 'File' }))
          .resolve(HtmlCommand.Focus, { found: true })
          .click(HtmlLocator.role('menuitem', { name: 'View JSON' }))
          .expect(HtmlLocator.role('group', { name: 'Design file' }))
          .toHaveAttribute('tabindex', '0');
        // Read from the element itself, as the text an expectation compares has its white space collapsed; the numbers of the lines lead them.
        expect(Locator.textOf(scene.get(HtmlLocator.role('group', { name: 'Design file' })))).toBe(
          '1{2  "boxes": [],3  "wires": []4}',
        );
      }),
  );

  it.effect('copies the design file from the menu of the file and says so in a notification', () =>
    Effect.gen(function* () {
      const scene = (yield* HtmlScene.make(Editor, {}))
        .fireDocument('keydown', { key: 'Escape' })
        .subscription('capabilities', development);

      scene
        .click(HtmlLocator.role('button', { name: 'File' }))
        .resolve(HtmlCommand.Focus, { found: true })
        .click(HtmlLocator.role('menuitem', { name: 'Copy as JSON' }))
        .expectExact(CopyDesign)
        .resolve(
          CopyDesign,
          EditorMessage.SucceededCopyDesign({ json: '{\n  "boxes": [],\n  "wires": []\n}' }),
        )
        .expect(
          Locator.inside(
            HtmlLocator.role('region', { name: 'Notifications' }),
            Locator.text('Copied the design file as JSON.'),
          ),
        )
        .toExist();
    }),
  );

  it.effect('says when the clipboard refused the design file', () =>
    Effect.gen(function* () {
      const scene = (yield* HtmlScene.make(Editor, {}))
        .fireDocument('keydown', { key: 'Escape' })
        .subscription('capabilities', development);

      scene
        .click(HtmlLocator.role('button', { name: 'File' }))
        .resolve(HtmlCommand.Focus, { found: true })
        .click(HtmlLocator.role('menuitem', { name: 'Copy as JSON' }))
        .resolve(
          CopyDesign,
          EditorMessage.FailedCopyDesign({ json: '{\n  "boxes": [],\n  "wires": []\n}' }),
        )
        .expect(
          Locator.inside(
            HtmlLocator.role('region', { name: 'Notifications' }),
            Locator.text('Could not copy the design file. Select its text in View JSON instead.'),
          ),
        )
        .toExist();
    }),
  );
});

describe('export', () => {
  /** The scene with the menu of the file open, beside a checker that offers what it is given. */
  const withMenu = (program: boolean) =>
    Effect.gen(function* () {
      const scene = (yield* HtmlScene.make(Editor, {}))
        .fireDocument('keydown', { key: 'Escape' })
        .subscription(
          'capabilities',
          EditorMessage.AnsweredCapabilities({
            offer: { check: true, run: true, program, expert: false, image: Palette.image },
          }),
        );
      return scene
        .click(HtmlLocator.role('button', { name: 'File' }))
        .resolve(HtmlCommand.Focus, { found: true });
    });

  it.effect(
    'offers Export program where the checker gives programs, disabled while the canvas is empty',
    () =>
      Effect.gen(function* () {
        (yield* withMenu(true))
          .expect(HtmlLocator.role('menuitem', { name: 'Export program' }))
          .toHaveAttribute('aria-disabled', 'true');
      }),
  );

  it.effect('offers no Export program where the checker gives no program', () =>
    Effect.gen(function* () {
      (yield* withMenu(false))
        .expect(HtmlLocator.role('menuitem', { name: 'Export program' }))
        .toBeAbsent();
    }),
  );
});

describe('package', () => {
  /** The scene with the package selected from the menu of the file, its properties in the inspector. */
  const withPackageDialog = Effect.gen(function* () {
    const scene = (yield* HtmlScene.make(Editor, {}))
      .fireDocument('keydown', { key: 'Escape' })
      .subscription('capabilities', development);
    return scene
      .click(HtmlLocator.role('button', { name: 'File' }))
      .resolve(HtmlCommand.Focus, { found: true })
      .click(HtmlLocator.role('menuitem', { name: 'Package…' }));
  });

  /** The text of the design file, as View JSON shows it, without the numbers of its lines. */
  const designFileOf = (scene: Effect.Success<typeof withPackageDialog>) =>
    Locator.textOf(
      scene
        .click(HtmlLocator.role('button', { name: 'File' }))
        .resolve(HtmlCommand.Focus, { found: true })
        .click(HtmlLocator.role('menuitem', { name: 'View JSON' }))
        .get(HtmlLocator.role('group', { name: 'Design file' })),
    ).replace(/\d+(?=[{} "\]])/g, '');

  it.effect(
    'selects the package from the menu of the file, a library named after the design first, with a placeholder in every field of publishing, whose properties the inspector shows',
    () =>
      Effect.gen(function* () {
        const scene = yield* withPackageDialog;

        scene
          .expect(
            Locator.inside(
              HtmlLocator.role('complementary', { name: 'Inspector' }),
              HtmlLocator.role('textbox', { name: 'Name' }),
            ),
          )
          .toHaveValue('design')
          .expect(HtmlLocator.role('radio', { name: 'Library' }))
          .toHaveAttribute('aria-checked', 'true');
        expect(designFileOf(scene)).toContain(
          // The view numbers its lines, and the reading drops every number before a space, so the version reads `0.0.`.
          '"package": {    "name": "design",    "kind": "library",    "version": "0.0.",    "description": "",    "license": "UNLICENSED",    "author": "",    "repository": "",    "directory": "",    "readme": "# design\\n",    "licenseText": "",    "changelog": ""  }',
        );
      }),
  );

  it.effect(
    'takes the name written in the properties of the package and the way it ships picked there, each one step of the history',
    () =>
      Effect.gen(function* () {
        const story = yield* Story.make(Editor, {});
        story
          .send(EditorMessage.ChoseFileItem({ item: 'package' }))
          .send(EditorMessage.UpdatedDraft({ key: 'package:name', value: '@acme/accumulator' }))
          .send(EditorMessage.SubmittedDraft())
          .send(EditorMessage.PickedPackageKind({ kind: 'application' }));

        expect(story.model.selectedPackage).toBe(true);
        expect(story.model.design.package?.name).toBe('@acme/accumulator');
        expect(story.model.design.package?.kind).toBe('application');
        story.send(EditorMessage.PressedUndo());
        expect(story.model.design.package?.kind).toBe('library');
        expect(story.model.design.package?.name).toBe('@acme/accumulator');
      }),
  );

  it.effect(
    'takes a name of any words for the package, and keeps its name where none is written',
    () =>
      Effect.gen(function* () {
        const story = yield* Story.make(Editor, {});
        story
          .send(EditorMessage.ChoseFileItem({ item: 'package' }))
          .send(EditorMessage.UpdatedDraft({ key: 'package:name', value: 'My Simulation' }))
          .send(EditorMessage.SubmittedDraft());

        expect(story.model.design.package?.name).toBe('My Simulation');
        expect(story.model.draft).toBe(null);

        story
          .send(EditorMessage.UpdatedDraft({ key: 'package:name', value: '  ' }))
          .send(EditorMessage.SubmittedDraft());

        expect(story.model.design.package?.name).toBe('My Simulation');
        expect(story.model.draft).toStrictEqual({ key: 'package:name', value: '  ' });
      }),
  );

  it.effect('removes the package of the design in its properties, one step of the history', () =>
    Effect.gen(function* () {
      const scene = (yield* withPackageDialog).click(
        HtmlLocator.role('button', { name: 'Remove package' }),
      );

      expect(designFileOf(scene)).not.toContain('"package"');
    }),
  );
});

describe('CopyDesign', () => {
  it.effect('writes the text to the clipboard and says the clipboard took it', () =>
    Effect.gen(function* () {
      const written: Array<string> = [];

      const message = yield* CopyDesign.make({ json: '{}' }).effect.pipe(
        Effect.provide(
          CopyDesign.layer.pipe(
            Layer.provide(
              Layer.succeed(
                Clipboard.Clipboard,
                Clipboard.make({
                  read: Effect.succeed([]),
                  readString: Effect.succeed(''),
                  write: () => Effect.void,
                  writeString: (text) => Effect.sync(() => void written.push(text)),
                }),
              ),
            ),
          ),
        ),
      );

      expect(message).toStrictEqual(EditorMessage.SucceededCopyDesign({ json: '{}' }));
      expect(written).toStrictEqual(['{}']);
    }),
  );

  it.effect('says the clipboard refused the text when it does', () =>
    Effect.gen(function* () {
      const message = yield* CopyDesign.make({ json: '{}' }).effect.pipe(
        Effect.provide(
          CopyDesign.layer.pipe(
            Layer.provide(
              Layer.succeed(
                Clipboard.Clipboard,
                Clipboard.make({
                  read: Effect.succeed([]),
                  readString: Effect.succeed(''),
                  write: () => Effect.void,
                  writeString: () =>
                    Effect.fail(
                      new Clipboard.ClipboardError({ message: 'refused', cause: undefined }),
                    ),
                }),
              ),
            ),
          ),
        ),
      );

      expect(message).toStrictEqual(EditorMessage.FailedCopyDesign({ json: '{}' }));
    }),
  );
});
