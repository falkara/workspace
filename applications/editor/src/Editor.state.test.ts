import { describe, expect, it } from '@effect/vitest';
import { Effect, Option } from 'effect';
import { HtmlCommand } from 'effect/ui/html';
import { HtmlScene } from 'effect/ui/html/testing';
import { Story } from 'effect/ui/testing';

import * as Design from '#src/Design';
import { Editor } from '#src/Editor';
import { EditorMessage, isDirty, isSelecting, middleOf, roomOf } from '#src/EditorDefinition';

/** The message that places a box of the input of a design. */
const placedInput = EditorMessage.ClickedPrimitive({ primitive: 'Wiring.input', pointer: false });

/** The message that places a box of an addition. */
const placedAdd = EditorMessage.ClickedPrimitive({ primitive: 'Operation.add', pointer: false });

/** The canvas panel as a measurement gives it, as large as a window of 1440 by 900 CSS pixels. */
const panel = {
  x: 0,
  y: 0,
  width: 1440,
  height: 900,
  top: 0,
  left: 0,
  right: 1440,
  bottom: 900,
};

/** The name in Lean of the declaration that the library exports. */
const declaration = 'CategoryTheory.Functor';

/** The messages that start a library of one module, which exports one declaration. */
const starting = [
  EditorMessage.NamedPackage({ name: 'systems', start: false }),
  EditorMessage.ClickedPaletteDeclaration({ declaration, pointer: false }),
];

/** The editor with a library of one module that exports one declaration, and no box. */
const library = Effect.map(Story.make(Editor, {}), (story) => {
  for (const message of starting) story.send(message);
  return story;
});

describe('a library without a box', () => {
  it.effect('counts as unsaved, and comes back by undo after New design', () =>
    Effect.gen(function* () {
      const story = yield* library;
      const design = story.model.design;
      expect(design.boxes).toStrictEqual([]);
      expect(isDirty(story.model)).toBe(true);

      story
        .send(EditorMessage.ChoseFileItem({ item: 'new' }))
        .resolve(HtmlCommand.Focus, { found: true });
      expect(story.model.design).toStrictEqual(Design.empty);

      story.send(EditorMessage.PressedUndo());
      expect(story.model.design).toStrictEqual(design);
    }),
  );

  it.effect('stays where the session is read after it was started', () =>
    Effect.gen(function* () {
      const story = yield* library;
      const design = story.model.design;

      story.send(
        EditorMessage.RestoredSession({
          design: Design.empty,
          view: { x: 0, y: 0, zoom: 1 },
          collapsed: [],
          pinned: [],
          paletteWidth: 256,
          rail: false,
          inspectorWidth: 320,
          inspectorFolded: false,
          file: null,
          started: true,
          connections: [],
          recent: [],
          onboarded: true,
        }),
      );

      expect(story.model.design).toStrictEqual(design);
    }),
  );
});

describe('the selection', () => {
  it.effect('of a declaration, a module, or the package is deleted, and comes back by undo', () =>
    Effect.gen(function* () {
      const story = yield* library;
      const design = story.model.design;
      const module = design.package?.modules?.[0]?.path ?? '';

      for (const [select, isGone] of [
        [
          EditorMessage.ClickedDeclaration({ declaration }),
          (now: Design.Design) => !Design.isExported(now, declaration),
        ],
        [
          EditorMessage.ClickedModule({ module }),
          (now: Design.Design) => now.package?.modules?.length === 0,
        ],
        [EditorMessage.ClickedNode(), (now: Design.Design) => now.package === undefined],
      ] as const) {
        story.send(select);
        expect(isSelecting(story.model)).toBe(true);

        story
          .send(EditorMessage.PressedDelete())
          .expectExact(HtmlCommand.Focus)
          .resolve(HtmlCommand.Focus, { found: true });
        expect(isGone(story.model.design)).toBe(true);
        expect(isSelecting(story.model)).toBe(false);

        story.send(EditorMessage.PressedUndo());
        expect(story.model.design).toStrictEqual(design);
      }
    }),
  );

  it.effect('of a declaration is heard by the keys Escape and Delete', () =>
    Effect.gen(function* () {
      const scene = (yield* HtmlScene.make(Editor, {})).fireDocument('keydown', { key: 'Escape' });
      const selecting = EditorMessage.ClickedDeclaration({ declaration });
      for (const message of [...starting, selecting]) scene.subscription('capabilities', message);

      scene
        .fireDocument('keydown', { key: 'Escape' })
        .expectDefaultPrevented()
        // Nothing is selected any more, so nothing hears Delete.
        .fireDocument('keydown', { key: 'Delete' })
        .expectIgnored()
        .subscription('capabilities', selecting)
        .fireDocument('keydown', { key: 'Delete' })
        .expectDefaultPrevented()
        .resolve(HtmlCommand.Focus, { found: true })
        // The declaration is gone and nothing is selected, so a second Delete is heard by nothing.
        .fireDocument('keydown', { key: 'Delete' })
        .expectIgnored();
    }),
  );
});

describe('the free canvas', () => {
  it.effect('takes a box chosen in the inspector out from under the palette', () =>
    Effect.gen(function* () {
      const story = yield* Story.make(Editor, {});
      story
        .send(placedAdd)
        .send(EditorMessage.ClickedEntity({ entity: { _tag: 'Box', id: 'box-1' } }))
        .resolve(HtmlCommand.Measure, Option.some(panel));

      const left = (story.model.design.boxes[0]?.position.x ?? 0) + story.model.view.x;
      expect(left).toBeGreaterThanOrEqual(roomOf(story.model, panel).x);
    }),
  );

  it.effect('keeps its middle where it is as a level of the zoom is chosen', () =>
    Effect.gen(function* () {
      const story = yield* Story.make(Editor, {});
      const middle = middleOf(story.model, panel);

      story
        .send(EditorMessage.ChoseZoom({ choice: 2 }))
        .resolve(HtmlCommand.Measure, Option.some(panel));

      expect((middle.x - story.model.view.x) / 2).toBeCloseTo(middle.x);
      expect((middle.y - story.model.view.y) / 2).toBeCloseTo(middle.y);
    }),
  );
});

describe('a drag the browser takes over', () => {
  it.effect('leaves the next click to select the box', () =>
    Effect.gen(function* () {
      const story = yield* Story.make(Editor, {});
      story
        .send(placedInput)
        .send(placedAdd)
        .send(EditorMessage.PressedHeader({ id: 'box-1', x: 0, y: 0, shift: false }))
        .send(EditorMessage.MovedPointer({ x: 80, y: 80, alt: false }));
      expect(story.model.dragged).toBe(true);

      story
        .send(EditorMessage.CancelledPointer())
        .send(EditorMessage.ClickedBox({ id: 'box-2', shift: false }));

      expect(story.model.selected).toStrictEqual({ _tag: 'Box', id: 'box-2' });
    }),
  );
});

describe('the outline', () => {
  it.effect(
    'moves focus to the next row as a row is deleted, and to the canvas after the last',
    () =>
      Effect.gen(function* () {
        const story = yield* Story.make(Editor, {});
        story
          .send(placedInput)
          .send(placedAdd)
          .send(EditorMessage.FocusedOutlineRow({ key: 'box:box-1' }))
          .send(EditorMessage.PressedOutlineKey({ key: 'Delete' }))
          .expectExact(HtmlCommand.Focus)
          .resolve(HtmlCommand.Focus, { found: true });
        expect(story.model.outlineActive).toBe('box:box-2');

        story
          .send(EditorMessage.PressedOutlineKey({ key: 'Delete' }))
          .expectExact(HtmlCommand.Focus)
          .resolve(HtmlCommand.Focus, { found: true });
        expect(story.model.design.boxes).toStrictEqual([]);
      }),
  );
});
