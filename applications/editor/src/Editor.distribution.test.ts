import { describe, expect, it } from '@effect/vitest';
import { Effect, Option, Random, Schema } from 'effect';
import { HtmlCommand } from 'effect/ui/html';
import { HtmlLocator, HtmlScene } from 'effect/ui/html/testing';
import { Checkbox, CheckboxEvents, RadioGroup, RadioGroupEvents } from 'effect/ui/kit';
import { Locator, Story } from 'effect/ui/testing';

import { CheckDesign, PreviewPackage } from '#src/CheckUpdate';
import * as Design from '#src/Design';
import type * as Diagnostics from '#src/Diagnostics';
import * as Distribution from '#src/Distribution';
import { Editor } from '#src/Editor';
import {
  EditorMessage,
  boundsOfBox,
  distributionBoundsOf,
  exportsOf,
  invalidOf,
  isDesignWide,
  selectedDeclarationOf,
  selectedModuleOf,
} from '#src/EditorDefinition';
import { CopyFile } from '#src/FileUpdate';
import * as Geometry from '#src/Geometry';
import * as PackageName from '#src/PackageName';
import { NamePackage } from '#src/PackageName';
import * as Palette from '#src/Palette';
import { rowsOf, treeOf } from '#src/PreviewView';
import { wordsOf } from '#src/PropertiesView';
import { PaletteTabRadioGroup } from '#src/ViewParts';

/** The answer of the development server to the editor as it starts, which a Story and a Scene give in place of the Subscription that asks for it. */
const development = EditorMessage.AnsweredCapabilities({
  offer: { check: true, run: true, expert: true, image: Palette.image },
});

/** The name drawn for a package, as a Story and a Scene give it in place of the Command that draws it, with whether the start screen is left for it. */
const named = (start: boolean) => EditorMessage.NamedPackage({ name: 'quiet-harbor', start });

/** A box of a design at a position, exporting its value from a module where one is given. */
const boxAt = (id: string, x: number, y: number, module?: string): Design.Box => ({
  id,
  primitive: 'Wiring.constant',
  position: { x, y },
  parameters: {},
  ...(module === undefined
    ? {}
    : { export: { module, name: id, documentation: `The value ${id}.` } }),
});

/** The counterpart in Effect of the hue that the module `Color` of the checks exports. */
const hueInEffect: Diagnostics.Counterpart = {
  target: 'effect',
  names: ['Hue', 'make'],
  signature:
    "export const Hue = Schema.Struct({ angle: Schema.Rational }).pipe(Schema.brand('Hue'));",
};

/** A declaration that the module `Color` of the checks exports, with its counterpart in Effect. */
const hue: Diagnostics.ExportedDeclaration = {
  declaration: 'Units.Hue',
  kind: 'dataStructure',
  roles: ['schema', 'constructor'],
  counterparts: [hueInEffect],
};

/** A declaration that the module `Color` of the checks exports and that has no counterpart in any target, which the node lists nowhere. */
const unexported: Diagnostics.ExportedDeclaration = {
  declaration: 'Units.chroma',
  kind: 'value',
  roles: [],
  counterparts: [],
};

/** The rectangle of every box of a design, by its id, as the canvas lays them out. */
const boundsOf = (boxes: ReadonlyArray<Design.Box>) =>
  new Map(
    boxes.map((box) => [
      box.id,
      { ...box.position, width: Geometry.boxWidth, height: Geometry.boxHeight(1) },
    ]),
  );

describe('layout', () => {
  it('lays out nothing for a design that ships as no package', () => {
    expect(Distribution.layoutOf({ boxes: [], wires: [] }, new Map())).toBeUndefined();
  });

  it('frames the boxes of a library and links every box a module exports to the row of its module', () => {
    const boxes = [boxAt('half', 0, 0, 'Length'), boxAt('hue', 0, 96, 'Color'), boxAt('x', 0, 192)];
    const layout = Distribution.layoutOf(
      {
        boxes,
        wires: [],
        package: {
          name: 'units',
          kind: 'library',
          modules: [{ path: 'Color' }, { path: 'Length', theory: 'Falkara.Length' }],
        },
      },
      boundsOf(boxes),
    );

    expect(layout?.rows).toStrictEqual([
      { name: 'Color', theory: undefined, exported: undefined },
      { name: 'Length', theory: 'Falkara.Length', exported: undefined },
    ]);
    expect(layout?.frame).toStrictEqual({
      x: -Distribution.framePadding,
      y: -Distribution.framePadding,
      width: Geometry.boxWidth + Distribution.framePadding * 2,
      height: 192 + Geometry.boxHeight(1) + Distribution.framePadding * 2,
    });
    const at = layout?.package.bounds ?? { x: 0, y: 0 };
    expect(layout?.links).toStrictEqual([
      {
        key: 'export:half',
        from: { x: Geometry.boxWidth, y: Geometry.headerHeight / 2 },
        to: Distribution.rowAnchor(at, 1),
      },
      {
        key: 'export:hue',
        from: { x: Geometry.boxWidth, y: 96 + Geometry.headerHeight / 2 },
        to: Distribution.rowAnchor(at, 0),
      },
    ]);
  });

  it('frames the boxes of an application, which send its program to the package, and links every output of the package to the destinations that take its target', () => {
    const boxes = [boxAt('a', 0, 0), boxAt('b', 320, 64)];
    const layout = Distribution.layoutOf(
      {
        boxes,
        wires: [],
        package: {
          name: 'tool',
          kind: 'application',
          position: { x: 800, y: 0 },
          destinations: [
            {
              _tag: 'Registry',
              registry: 'npm',
              target: 'webassembly',
              position: { x: 1200, y: 32 },
            },
            {
              _tag: 'Registry',
              registry: 'jsr',
              target: 'typescript',
              position: { x: 1200, y: 160 },
            },
            { _tag: 'Files', target: 'webassembly', position: { x: 1200, y: 288 } },
          ],
        },
      },
      boundsOf(boxes),
    );

    expect(layout?.rows).toStrictEqual([
      { name: 'program', theory: undefined, exported: undefined },
    ]);
    expect(layout?.frame).toStrictEqual({
      x: -Distribution.framePadding,
      y: -Distribution.framePadding,
      width: 320 + Geometry.boxWidth + Distribution.framePadding * 2,
      height: 64 + Geometry.boxHeight(1) + Distribution.framePadding * 2,
    });
    // An output for every target, once each in the order of the theory, and a node tall enough for both.
    expect(layout?.outputs).toStrictEqual(['typescript', 'webassembly']);
    expect(layout?.package.bounds.height).toBe(Geometry.boxHeight(2));
    expect(layout?.links.slice(1)).toStrictEqual([
      {
        key: 'destination:npm',
        from: Geometry.outputAnchor({ x: 800, y: 0 }, 1),
        to: Distribution.rowAnchor({ x: 1200, y: 32 }, 0),
      },
      {
        key: 'destination:jsr',
        from: Geometry.outputAnchor({ x: 800, y: 0 }, 0),
        to: Distribution.rowAnchor({ x: 1200, y: 160 }, 0),
      },
      {
        key: 'destination:files',
        from: Geometry.outputAnchor({ x: 800, y: 0 }, 1),
        to: Distribution.rowAnchor({ x: 1200, y: 288 }, 0),
      },
    ]);
  });

  it('gives files every target and a registry those a program in JavaScript imports, as the schema of the design file does', () => {
    const position = { x: 0, y: 0 };
    const isTaken = (destination: unknown) => Schema.is(Design.Destination)(destination);

    expect(Design.targetsOf('files')).toStrictEqual(['typescript', 'webassembly', 'c']);
    expect(Design.targetsOf('npm')).toStrictEqual(['typescript', 'webassembly']);
    expect(Option.isNone(Design.destinationOf('npm', 'c', position))).toBe(true);
    expect(isTaken({ _tag: 'Files', target: 'c', position })).toBe(true);
    expect(isTaken({ _tag: 'Registry', registry: 'npm', target: 'c', position })).toBe(false);
  });

  it('opens a design kept before the destinations with its package, which goes nowhere', () => {
    const kept = {
      boxes: [],
      wires: [],
      package: {
        name: 'tool',
        kind: 'library',
        registries: [{ registry: 'npm', position: { x: 0, y: 0 } }],
      },
    };

    expect(Schema.decodeUnknownSync(Design.Design)(kept).package).toStrictEqual({
      name: 'tool',
      kind: 'library',
    });
  });

  it('lists every declaration a module exports under its module, by its name in the target, and links boxes to the module rows alone', () => {
    const boxes = [boxAt('half', 0, 0, 'Length')];
    const layout = Distribution.layoutOf(
      {
        boxes,
        wires: [],
        package: {
          name: 'units',
          kind: 'library',
          modules: [{ path: 'Color' }, { path: 'Length' }],
        },
      },
      boundsOf(boxes),
      { Color: [hue, unexported] },
    );

    expect(layout?.rows).toStrictEqual([
      { name: 'Color', theory: undefined, exported: undefined },
      {
        name: 'Hue',
        theory: undefined,
        exported: { path: 'Color', declaration: 'Units.Hue', counterpart: hueInEffect },
      },
      { name: 'Length', theory: undefined, exported: undefined },
    ]);
    expect(layout?.package.bounds.height).toBe(Geometry.boxHeight(3));
    expect(layout?.links[0]?.to).toStrictEqual(
      Distribution.rowAnchor(layout?.package.bounds ?? { x: 0, y: 0 }, 2),
    );
  });

  it('draws a library whose modules hold declarations as a frame of groups, each with its declarations and then its theorems as boxes, named before any check by the design and after one by their counterparts', () => {
    const design: Design.Design = {
      boxes: [],
      wires: [],
      package: {
        name: 'units',
        kind: 'library',
        position: { x: 0, y: 0 },
        modules: [
          {
            path: 'Color',
            declarations: [
              { declaration: 'Units.Hue' },
              { declaration: 'Units.chroma', name: 'saturation' },
              { declaration: 'Units.lightness', targets: [{ target: 'effect', name: 'tone' }] },
              { declaration: 'Units.Hue.angle_lt' },
            ],
          },
          { path: 'Length' },
        ],
        destinations: [
          {
            _tag: 'Registry',
            registry: 'npm',
            target: 'typescript',
            position: { x: 2000, y: 0 },
          },
        ],
      },
    };
    const before = Distribution.layoutOf(design, new Map());
    const after = Distribution.layoutOf(design, new Map(), { Color: [hue] });
    const namesOf = (layout: Distribution.Layout | undefined) =>
      layout?.groups.map((group) =>
        group.cards.map((card) => `${card.theorem ? 'theorem ' : ''}${card.name}`),
      );

    expect(before?.rows).toStrictEqual([]);
    expect(before?.groups.map((group) => group.path)).toStrictEqual(['Color', 'Length']);
    expect(namesOf(before)).toStrictEqual([['Hue', 'saturation', 'tone', 'theorem angle_lt'], []]);
    // Once checked, the diagnostics tell the theorems apart: every declaration they give no export of.
    expect(namesOf(after)).toStrictEqual([
      ['Hue', 'theorem saturation', 'theorem tone', 'theorem angle_lt'],
      [],
    ]);
    expect(after?.groups[0]?.cards[0]?.title).toBe(hueInEffect.signature);
    const frame = before?.package.bounds ?? { x: 0, y: 0, width: 0, height: 0 };
    // Every group and every box lies inside the frame, and the theorems lie under the declarations.
    for (const group of before?.groups ?? []) {
      expect(group.bounds.x + group.bounds.width).toBeLessThanOrEqual(frame.x + frame.width);
      expect(group.bounds.y + group.bounds.height).toBeLessThanOrEqual(frame.y + frame.height);
      for (const card of group.cards) {
        expect(card.bounds.y + card.bounds.height).toBeLessThanOrEqual(
          group.bounds.y + group.bounds.height,
        );
      }
    }
    expect(before?.groups[0]?.theorems?.y).toBeGreaterThan(
      before?.groups[0]?.cards[2]?.bounds.y ?? 0,
    );
    // The package sends what it is written in to the registry from the end of its header.
    expect(before?.links[0]?.from).toStrictEqual({
      x: frame.width,
      y: Geometry.headerHeight / 2,
    });
  });

  it('places a package the design places nowhere right of every box, level with the highest', () => {
    const boxes = [boxAt('a', 0, 40), boxAt('b', 320, -8)];
    expect(
      Distribution.packagePositionOf(
        { boxes, wires: [], package: { name: 'tool', kind: 'application' } },
        [...boundsOf(boxes).values()],
      ),
    ).toStrictEqual(Geometry.snap({ x: 320 + Geometry.boxWidth + Geometry.largeStep, y: -8 }));
  });
});

describe('view', () => {
  /** The scene with a box placed and the package selected from the menu of the file, a library named after the design, its properties in the inspector. */
  const withPackageDialog = Effect.gen(function* () {
    const scene = (yield* HtmlScene.make(Editor, {}))
      .fireDocument('keydown', { key: 'Escape' })
      .subscription('capabilities', development);
    return scene
      .subscription(
        'capabilities',
        EditorMessage.ClickedPrimitive({ primitive: 'MealyMachine.make', pointer: false }),
      )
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
    'draws the package and every destination ticked in its properties on the canvas, each with the target picked for it, which the design file holds',
    () =>
      Effect.gen(function* () {
        const scene = (yield* withPackageDialog)
          .childEmit(RadioGroup, 'kind', RadioGroupEvents.Picked({ value: 'application' }))
          .childEmit(Checkbox, 'destination:npm', CheckboxEvents.Toggled({ checked: true }))
          .childEmit(Checkbox, 'destination:jsr', CheckboxEvents.Toggled({ checked: true }))
          .childEmit(Checkbox, 'destination:files', CheckboxEvents.Toggled({ checked: true }))
          .childEmit(
            RadioGroup,
            'destination-target:npm',
            RadioGroupEvents.Picked({ value: 'webassembly' }),
          )
          .childEmit(
            RadioGroup,
            'destination-target:files',
            RadioGroupEvents.Picked({ value: 'c' }),
          );

        scene
          .expect(
            HtmlLocator.role('button', {
              name: 'Package design, an application, published to npm and JSR, written to files',
            }),
          )
          .toExist()
          .expect(
            HtmlLocator.role('button', {
              name: 'Registry npm, which takes the package of WebAssembly',
            }),
          )
          .toExist()
          .expect(HtmlLocator.role('button', { name: 'Files, which take the package of C' }))
          .toExist()
          .expect(
            HtmlLocator.role('button', {
              name: 'Registry JSR, which takes the package of TypeScript',
            }),
          )
          .toExist();
        const file = designFileOf(scene);
        expect(file).toContain('"registry": "npm"');
        expect(file).toContain('"registry": "jsr"');
        expect(file).toContain('"_tag": "Files"');
        expect(file).toContain('"target": "c"');
      }),
  );

  it.effect(
    'names the one target of a library in the header of its frame, and the number of several',
    () =>
      Effect.gen(function* () {
        const scene = (yield* HtmlScene.make(Editor, {}))
          .fireDocument('keydown', { key: 'Escape' })
          .subscription('capabilities', development)
          .subscription('capabilities', EditorMessage.ClickedPalettePackage())
          .resolve(NamePackage, named(false))
          .childEmit(Checkbox, 'destination:npm', CheckboxEvents.Toggled({ checked: true }))
          .childEmit(Checkbox, 'destination:files', CheckboxEvents.Toggled({ checked: true }));
        const frame = HtmlLocator.role('button', { name: /^Package quiet-harbor, / });

        scene.expect(Locator.inside(frame, Locator.text('TypeScript'))).toExist();
        scene
          .childEmit(
            RadioGroup,
            'destination-target:files',
            RadioGroupEvents.Picked({ value: 'c' }),
          )
          .expect(Locator.inside(frame, Locator.text('2 targets')))
          .toExist();
      }),
  );

  it.effect('says that a package written to files alone is never published', () =>
    Effect.gen(function* () {
      const scene = (yield* withPackageDialog).childEmit(
        Checkbox,
        'destination:files',
        CheckboxEvents.Toggled({ checked: true }),
      );

      scene.expect(Locator.text('The package is never published.')).toExist();
      scene
        .expect(
          HtmlLocator.role('button', {
            name: 'Package design, a library, published to no registry, written to files',
          }),
        )
        .toExist();
    }),
  );

  it.effect('publishes a package to no registry where none is ticked, as its properties say', () =>
    Effect.gen(function* () {
      const scene = (yield* withPackageDialog)
        .childEmit(Checkbox, 'destination:npm', CheckboxEvents.Toggled({ checked: true }))
        .childEmit(Checkbox, 'destination:npm', CheckboxEvents.Toggled({ checked: false }));

      scene.expect(Locator.text('The package is never published.')).toExist();
      scene
        .expect(
          HtmlLocator.role('button', {
            name: 'Package design, a library, published to no registry',
          }),
        )
        .toExist();
      expect(designFileOf(scene)).not.toContain('"destinations"');
    }),
  );

  it.effect(
    'selects the package by a click on its node, its properties in the inspector, and moves the node by its header',
    () =>
      Effect.gen(function* () {
        const scene = (yield* withPackageDialog).click(
          HtmlLocator.role('button', { name: /^Back to the outline of / }),
        );
        const node = HtmlLocator.role('button', {
          name: 'Package design, a library, published to no registry',
        });

        scene
          .click(node)
          .expect(HtmlLocator.role('textbox', { name: 'Name' }))
          .toHaveValue('design');

        const header = Locator.inside(node, Locator.text('design'));
        scene
          .fire(header, 'pointerdown', { button: 0, x: 100, y: 100 })
          .fire(header, 'pointermove', { x: 100 + Geometry.gridStep * 4, y: 100 })
          .fire(header, 'pointerup');
        expect(designFileOf(scene)).toContain('"position": {      "x":');
      }),
  );

  it('draws the files of a package as a tree, each folder before the files beside it, a folded folder without what it holds', () => {
    const tree = treeOf([
      'package.json',
      'src/b/Deep.ts',
      'src/Module.ts',
      'README.md',
      'src/A.ts',
    ]);
    const drawn = (folded: ReadonlyArray<string>) =>
      rowsOf(tree, folded).map(({ entry, depth }) => `${'  '.repeat(depth)}${entry.name}`);
    expect(drawn([])).toStrictEqual([
      'src',
      '  b',
      '    Deep.ts',
      '  A.ts',
      '  Module.ts',
      'README.md',
      'package.json',
    ]);
    expect(drawn(['src/b'])).toStrictEqual([
      'src',
      '  b',
      '  A.ts',
      '  Module.ts',
      'README.md',
      'package.json',
    ]);
    expect(drawn(['src'])).toStrictEqual(['src', 'README.md', 'package.json']);
    expect(tree[0]?.children?.[0]?.children?.[0]?.path).toBe('src/b/Deep.ts');
  });

  it.effect(
    'previews the package of a library in the inspector, asks anew as the design rests, marks the files the answer changed, drops a stale answer and keeps the files through a refusal',
    () =>
      Effect.gen(function* () {
        const story = yield* Story.make(Editor, {});
        const design: Design.Design = {
          boxes: [],
          wires: [],
          package: {
            name: 'library',
            kind: 'library',
            modules: [{ path: 'Module', declarations: [] }],
          },
        };
        const entrypoint = (modules: ReadonlyArray<string>) =>
          modules.map((module) => `export * as ${module} from '#src/${module}';\n`).join('');
        story
          .send(
            EditorMessage.AnsweredCapabilities({
              offer: { check: true, run: true, expert: true, program: true, image: Palette.image },
            }),
          )
          .send(EditorMessage.OpenedDesign({ name: 'Library.library.json', design }))
          .send(EditorMessage.ToggledInspector())
          .send(EditorMessage.ClickedViewPackage())
          .expectExact(PreviewPackage);
        // The preview opens in the inspector, unfolded, and awaits the package of the design as it stands.
        expect(story.model.inspectorFolded).toBe(false);
        expect(story.model.preview?.loading).toBe(true);
        const first = story.model.preview?.requested ?? '';
        story.resolve(
          PreviewPackage,
          EditorMessage.AnsweredPackagePreview({
            requested: first,
            files: [
              { path: 'package.json', text: '{}\n' },
              { path: 'src/Entrypoint.ts', text: entrypoint(['Module']) },
              { path: 'src/Module.ts', text: 'export {};\n' },
            ],
            refusals: [],
          }),
        );
        // The first module of the source is shown, and the first answer marks nothing.
        expect(story.model.preview?.chosen).toBe('src/Entrypoint.ts');
        expect(story.model.preview?.changed).toStrictEqual([]);
        expect(story.model.preview?.loading).toBe(false);

        // A module added: the design rests, the preview asks anew, and the answer marks what it added or changed.
        story
          .send(EditorMessage.OpenedMenu({ x: 0, y: 0, target: null }))
          .resolve(HtmlCommand.Focus, { found: true })
          .send(EditorMessage.ChoseMenuItem({ item: 'addModule' }))
          .resolve(HtmlCommand.Focus, { found: true })
          .send(EditorMessage.RestedDesign())
          .expectExact(PreviewPackage);
        const second = story.model.preview?.requested ?? '';
        expect(second).not.toBe(first);
        story.resolve(
          PreviewPackage,
          EditorMessage.AnsweredPackagePreview({
            requested: second,
            files: [
              { path: 'package.json', text: '{}\n' },
              { path: 'src/Entrypoint.ts', text: entrypoint(['Module', 'Module2']) },
              { path: 'src/Module.ts', text: 'export {};\n' },
              { path: 'src/Module2.ts', text: 'export {};\n' },
            ],
            refusals: [],
          }),
        );
        expect(story.model.preview?.changed).toStrictEqual(['src/Entrypoint.ts', 'src/Module2.ts']);
        expect(story.model.preview?.chosen).toBe('src/Entrypoint.ts');

        // An answer to a text asked for before is dropped; a refusal keeps the files before in sight.
        story
          .send(EditorMessage.AnsweredPackagePreview({ requested: first, files: [], refusals: [] }))
          .send(
            EditorMessage.AnsweredPackagePreview({
              requested: second,
              files: null,
              refusals: ['The package `library` publishes no library without its `version`.'],
            }),
          );
        expect(story.model.preview?.files.length).toBe(4);
        expect(story.model.preview?.refusals).toStrictEqual([
          'The package `library` publishes no library without its `version`.',
        ]);

        story.send(EditorMessage.ChosePreviewFile({ path: 'src/Module2.ts' }));
        expect(story.model.preview?.chosen).toBe('src/Module2.ts');
        // Copy gives the clipboard the text of the file shown, and a notification says which file it took.
        story
          .send(EditorMessage.ClickedCopyFile())
          .expectExact(CopyFile)
          .resolve(CopyFile, EditorMessage.SucceededCopyFile({ path: 'src/Module2.ts' }));
        expect(story.model.toasts.at(-1)).toMatchObject({ text: 'Copied src/Module2.ts.' });
        // A folder folds and unfolds by its path.
        story.send(EditorMessage.ToggledPreviewFolder({ path: 'src' }));
        expect(story.model.preview?.folded).toStrictEqual(['src']);
        story.send(EditorMessage.ToggledPreviewFolder({ path: 'src' }));
        expect(story.model.preview?.folded).toStrictEqual([]);
        story.send(EditorMessage.ClosedPreview());
        expect(story.model.preview).toBe(null);
      }),
  );

  it.effect(
    'says a refusal of a library, which names the library rather than a box, in a notification as the chip steps to it, and in the outline',
    () =>
      Effect.gen(function* () {
        const story = yield* Story.make(Editor, {});
        const design: Design.Design = {
          boxes: [],
          wires: [],
          package: {
            name: 'library',
            kind: 'library',
            modules: [{ path: 'Module', declarations: [] }],
          },
        };
        const message =
          'The term of `Editor` has no program: The package `library` publishes no library without its `version`.';
        story
          .send(development)
          .send(EditorMessage.OpenedDesign({ name: 'Editor.library.json', design }))
          .send(EditorMessage.ClickedCheck())
          .expectExact(CheckDesign);
        story.resolve(
          CheckDesign,
          EditorMessage.SucceededCheckDesign({
            diagnostics: {
              design: 'Editor',
              accepted: false,
              refusals: [{ kind: 'untranslatable', box: 'Editor', message }],
              types: {},
              terms: {},
            },
            outputs: null,
          }),
        );
        expect(
          isDesignWide(story.model.design, { kind: 'untranslatable', box: 'Editor', message }),
        ).toBe(true);

        story.send(EditorMessage.ClickedProblems());
        expect(story.model.selected).toBe(null);
        expect(story.model.toasts.map(({ text }) => text)).toContain(message);
      }),
  );

  it.effect(
    'shows the declarations the diagnostics of a library give under its modules, in the target picked, until the design changes',
    () =>
      Effect.gen(function* () {
        const story = yield* Story.make(Editor, {});
        const design: Design.Design = {
          boxes: [boxAt('half', 0, 0, 'Length')],
          wires: [],
          package: {
            name: 'units',
            kind: 'library',
            modules: [{ path: 'Color' }, { path: 'Length' }],
          },
        };
        story
          .send(development)
          .send(EditorMessage.OpenedDesign({ name: 'Units.library.json', design }))
          .send(EditorMessage.ClickedCheck())
          .expectExact(CheckDesign);
        story.resolve(
          CheckDesign,
          EditorMessage.SucceededCheckDesign({
            diagnostics: {
              design: 'Units',
              accepted: true,
              refusals: [],
              types: {},
              terms: {},
              modules: { Color: [hue] },
            },
            outputs: null,
          }),
        );

        expect(exportsOf(story.model)).toStrictEqual({ Color: [hue] });
        expect(distributionBoundsOf(story.model.design, exportsOf(story.model))[0]?.height).toBe(
          Geometry.boxHeight(3),
        );

        story.send(EditorMessage.PickedExportTarget({ target: 'effect' }));
        expect(story.model.exportTarget).toBe('effect');

        // A change that Lean reads leaves the diagnostics behind, and the declarations with them.
        story.send(EditorMessage.ClickedClear());
        expect(exportsOf(story.model)).toStrictEqual({});
      }),
  );

  it.effect(
    'drags the box of a declaration in the group of its module, never over its title, as one step of the history, and opens no dialog by its click',
    () =>
      Effect.gen(function* () {
        const story = yield* Story.make(Editor, {});
        const design: Design.Design = {
          boxes: [],
          wires: [],
          package: {
            name: 'units',
            kind: 'library',
            position: { x: 0, y: 0 },
            modules: [{ path: 'Color', declarations: [{ declaration: 'Units.Hue' }] }],
          },
        };
        const placedOf = () =>
          story.model.design.package?.modules?.[0]?.declarations?.[0]?.position;
        story.send(EditorMessage.OpenedDesign({ name: 'Units.library.json', design }));
        const zoom = story.model.view.zoom;

        story
          .send(EditorMessage.PressedNode({ node: { declaration: 'Units.Hue' }, x: 0, y: 0 }))
          .send(
            EditorMessage.MovedNode({
              x: 10 * Geometry.gridStep * zoom,
              y: 4 * Geometry.gridStep * zoom,
            }),
          )
          .send(EditorMessage.ReleasedNode())
          .send(EditorMessage.ClickedDeclaration({ declaration: 'Units.Hue' }));

        // The box lay a step of the grid in from the left of its group and under its title.
        expect(placedOf()).toStrictEqual({
          x: 11 * Geometry.gridStep,
          y: Geometry.headerHeight + 4 * Geometry.gridStep,
        });
        expect(story.model.dialog).not.toBe('package');
        // The group grows to hold the box where it lies.
        const group = Distribution.layoutOf(story.model.design, new Map())?.groups[0];
        const card = group?.cards[0];
        expect((card?.bounds.x ?? 0) - (group?.bounds.x ?? 0)).toBe(11 * Geometry.gridStep);
        expect(group?.bounds.width).toBe(
          11 * Geometry.gridStep + (card?.bounds.width ?? 0) + Geometry.gridStep,
        );

        // A drag above and left of the group stops under its title and inside its padding.
        story
          .send(EditorMessage.PressedNode({ node: { declaration: 'Units.Hue' }, x: 0, y: 0 }))
          .send(EditorMessage.MovedNode({ x: -1000, y: -1000 }))
          .send(EditorMessage.ReleasedNode());
        expect(placedOf()).toStrictEqual({ x: Geometry.gridStep, y: Geometry.headerHeight });

        story.send(EditorMessage.PressedUndo());
        expect(placedOf()).toStrictEqual({
          x: 11 * Geometry.gridStep,
          y: Geometry.headerHeight + 4 * Geometry.gridStep,
        });
      }),
  );

  it.effect(
    'drags the group of a module by its title in the frame, never over its header, its boxes with it, as one step of the history',
    () =>
      Effect.gen(function* () {
        const story = yield* Story.make(Editor, {});
        const design: Design.Design = {
          boxes: [],
          wires: [],
          package: {
            name: 'units',
            kind: 'library',
            position: { x: 0, y: 0 },
            modules: [
              { path: 'Color', declarations: [{ declaration: 'Units.Hue' }] },
              { path: 'Length', declarations: [{ declaration: 'Units.inch' }] },
            ],
          },
        };
        const positionOf = () => story.model.design.package?.modules?.[0]?.position;
        const layoutOf = () => Distribution.layoutOf(story.model.design, new Map());
        story.send(EditorMessage.OpenedDesign({ name: 'Units.library.json', design }));
        const zoom = story.model.view.zoom;
        const slot = layoutOf()?.groups[1]?.bounds;

        story
          .send(EditorMessage.PressedNode({ node: { module: 'Color' }, x: 0, y: 0 }))
          .send(
            EditorMessage.MovedNode({
              x: 4 * Geometry.gridStep * zoom,
              y: 20 * Geometry.gridStep * zoom,
            }),
          )
          .send(EditorMessage.ReleasedNode())
          .send(EditorMessage.ClickedFrame());

        // The group lay two steps in from the frame and two under its header before the drag.
        expect(positionOf()).toStrictEqual({
          x: 6 * Geometry.gridStep,
          y: Geometry.headerHeight + 22 * Geometry.gridStep,
        });
        const layout = layoutOf();
        const [color, length] = layout?.groups ?? [];
        // Its box goes with it, the other group keeps its place, and the frame grows to hold it.
        expect((color?.cards[0]?.bounds.x ?? 0) - (color?.bounds.x ?? 0)).toBe(Geometry.gridStep);
        expect(length?.bounds).toStrictEqual(slot);
        expect(
          (layout?.package.bounds.height ?? 0) >=
            (color?.bounds.y ?? 0) + (color?.bounds.height ?? 0),
        ).toBe(true);
        expect(story.model.dialog).not.toBe('package');

        // A drag above and left of the frame stops under its header and inside its margin.
        story
          .send(EditorMessage.PressedNode({ node: { module: 'Color' }, x: 0, y: 0 }))
          .send(EditorMessage.MovedNode({ x: -5000, y: -5000 }))
          .send(EditorMessage.ReleasedNode());
        expect(positionOf()).toStrictEqual({
          x: 2 * Geometry.gridStep,
          y: Geometry.headerHeight + 2 * Geometry.gridStep,
        });

        story.send(EditorMessage.PressedUndo());
        expect(positionOf()).toStrictEqual({
          x: 6 * Geometry.gridStep,
          y: Geometry.headerHeight + 22 * Geometry.gridStep,
        });
      }),
  );

  it.effect(
    'pushes every group a dragged group would collide with down out of its way, live, and keeps them pushed as the drag ends',
    () =>
      Effect.gen(function* () {
        const story = yield* Story.make(Editor, {});
        const design: Design.Design = {
          boxes: [],
          wires: [],
          package: {
            name: 'units',
            kind: 'library',
            position: { x: 0, y: 0 },
            modules: [
              { path: 'Color', declarations: [{ declaration: 'Units.Hue' }] },
              { path: 'Length', declarations: [{ declaration: 'Units.inch' }] },
            ],
          },
        };
        const groupsOf = () =>
          Distribution.layoutOf(story.model.design, new Map(), {}, 'effect', 'Color')?.groups ?? [];
        story.send(EditorMessage.OpenedDesign({ name: 'Units.library.json', design }));
        const zoom = story.model.view.zoom;
        const [color, length] = groupsOf();
        const over = (length?.bounds.x ?? 0) - (color?.bounds.x ?? 0);

        // Color is dragged onto the place of Length.
        story
          .send(EditorMessage.PressedNode({ node: { module: 'Color' }, x: 0, y: 0 }))
          .send(EditorMessage.MovedNode({ x: over * zoom, y: 0 }));
        const [dragged, pushed] = groupsOf();
        expect(dragged?.bounds.x).toBe(length?.bounds.x);
        // Length lies under Color, a gap of two steps apart, while the drag lasts.
        expect(pushed?.bounds.y).toBe(
          (dragged?.bounds.y ?? 0) + (dragged?.bounds.height ?? 0) + 2 * Geometry.gridStep,
        );

        story.send(EditorMessage.ReleasedNode());
        // The design keeps Length where it was pushed, so that it stays there after the drag.
        expect(story.model.design.package?.modules?.[1]?.position).toStrictEqual({
          x: (pushed?.bounds.x ?? 0) - 0,
          y: pushed?.bounds.y ?? 0,
        });
        const [, kept] = Distribution.layoutOf(story.model.design, new Map())?.groups ?? [];
        expect(kept?.bounds).toStrictEqual(pushed?.bounds);

        // One undo takes back the drag and the push together: Color lies where it lay, and Length is in its slot again.
        story.send(EditorMessage.PressedUndo());
        const [back, slot] = Distribution.layoutOf(story.model.design, new Map())?.groups ?? [];
        expect(back?.bounds).toStrictEqual(color?.bounds);
        expect(slot?.bounds).toStrictEqual(length?.bounds);
        expect(story.model.design.package?.modules?.[1]?.position).toBe(undefined);
      }),
  );

  it.effect(
    'adds a module of a free name to a library from the menu of the canvas, its group where the menu was opened in the frame, in one step of the history',
    () =>
      Effect.gen(function* () {
        const story = yield* Story.make(Editor, {});
        const design: Design.Design = {
          boxes: [],
          wires: [],
          package: {
            name: 'units',
            kind: 'library',
            position: { x: 0, y: 0 },
            modules: [{ path: 'Module', declarations: [{ declaration: 'Units.Hue' }] }],
          },
        };
        story.send(EditorMessage.OpenedDesign({ name: 'Units.library.json', design }));
        const { view } = story.model;
        // The menu opens at a point of the canvas in the frame, written as the pointer gives it in the viewport.
        const at = { x: 4 * Geometry.gridStep, y: 5 * Geometry.gridStep };
        story
          .send(
            EditorMessage.OpenedMenu({
              x: (story.model.panel?.x ?? 0) + view.x + at.x * view.zoom,
              y: (story.model.panel?.y ?? 0) + view.y + at.y * view.zoom,
              target: null,
            }),
          )
          .resolve(HtmlCommand.Focus, { found: true })
          .send(EditorMessage.ChoseMenuItem({ item: 'addModule' }))
          .resolve(HtmlCommand.Focus, { found: true });

        const added = story.model.design.package?.modules?.[1];
        expect(added).toStrictEqual({ path: 'Module2', declarations: [], position: at });
        const group = Distribution.layoutOf(story.model.design, new Map())?.groups[1];
        expect(group?.path).toBe('Module2');
        expect(group?.cards).toStrictEqual([]);

        story.send(EditorMessage.PressedUndo());
        expect(story.model.design.package?.modules?.map((module) => module.path)).toStrictEqual([
          'Module',
        ]);
      }),
  );

  it.effect(
    'sizes the frame of a library by its corner, never smaller than its groups need, one step of the history',
    () =>
      Effect.gen(function* () {
        const story = yield* Story.make(Editor, {});
        story.send(EditorMessage.ClickedPalettePackage()).resolve(NamePackage, named(false));
        const boundsOf = (design: Design.Design = story.model.design) =>
          Option.getOrThrow(Option.fromNullishOr(Distribution.layoutOf(design, new Map())?.package))
            .bounds;
        const before = boundsOf();
        story
          .send(EditorMessage.PressedNode({ node: { sizedPackage: true }, x: 0, y: 0 }))
          .send(EditorMessage.MovedNode({ x: 320, y: 160 }))
          .send(EditorMessage.ReleasedNode());
        expect(boundsOf().width).toBe(before.width + 320);
        expect(boundsOf().height).toBe(before.height + 160);

        // Dragged smaller than its groups need, the frame keeps the size they need.
        story
          .send(EditorMessage.PressedNode({ node: { sizedPackage: true }, x: 0, y: 0 }))
          .send(EditorMessage.MovedNode({ x: -2000, y: -2000 }))
          .send(EditorMessage.ReleasedNode());
        expect(boundsOf()).toStrictEqual(before);

        story.send(EditorMessage.PressedUndo());
        expect(boundsOf().width).toBe(before.width + 320);

        // Compact leaves the frame as small as its groups need, nothing in it placed or sized, one step of the history, and a frame already compact stays as it is.
        expect(Design.isArranged(story.model.design)).toBe(true);
        expect(boundsOf(Design.compact(story.model.design))).toStrictEqual(before);
        expect(Design.isArranged(Design.compact(story.model.design))).toBe(false);
        const compacted = Design.compact(story.model.design);
        expect(Design.compact(compacted)).toBe(compacted);
        story
          .send(EditorMessage.OpenedMenu({ target: null, x: 0, y: 0 }))
          .resolve(HtmlCommand.Focus, { found: true })
          .send(EditorMessage.ChoseMenuItem({ item: 'compact' }))
          .resolve(HtmlCommand.Focus, { found: true });
        expect(boundsOf()).toStrictEqual(before);
        story.send(EditorMessage.PressedUndo());
        expect(boundsOf().width).toBe(before.width + 320);
      }),
  );

  it.effect(
    'starts the package of a blank design from the palette, selected so that the inspector says how it ships, and offers it no more once the design has one',
    () =>
      Effect.gen(function* () {
        const scene = (yield* HtmlScene.make(Editor, {})).click(
          HtmlLocator.role('button', { name: 'Blank: An empty canvas' }),
        );
        const row = HtmlLocator.role('button', {
          name: 'Start a package: A library or an application, as its properties say',
        });
        scene
          .resolve(HtmlCommand.Focus, { found: true })
          .expect(row)
          .toHaveCount(1)
          .click(row)
          // The package takes the name drawn for it.
          .resolve(NamePackage, named(false))
          // The row stays, disabled, as the design ships as one package at most.
          .expect(row)
          .toHaveAttribute('aria-disabled', 'true')
          .expect(
            HtmlLocator.role('button', {
              name: 'Package quiet-harbor, a library, published to no registry',
            }),
          )
          .toHaveCount(1)
          // The inspector says how the package ships.
          .expect(HtmlLocator.role('radio', { name: 'Application' }))
          .toHaveCount(1)
          // Back in the outline, the package is a row with its module under it, and the row shows its properties again.
          .click(HtmlLocator.role('button', { name: /^Back to the outline of / }))
          .expect(HtmlLocator.role('radio', { name: 'Application' }))
          .toHaveCount(0)
          .expect(Locator.text('A library · 1 module'))
          .toExist()
          .expect(Locator.attr('title', 'Show the properties of the module'))
          .toExist()
          .click(Locator.attr('title', 'Show the properties of the package'))
          .expect(HtmlLocator.role('radio', { name: 'Application' }))
          .toHaveCount(1);

        // A design that has a package takes no second one.
        const story = yield* Story.make(Editor, {});
        story.send(EditorMessage.ClickedPalettePackage()).resolve(NamePackage, named(false));
        expect(story.model.selectedPackage).toBe(true);
        const started = story.model.design;
        story.send(EditorMessage.ClickedPalettePackage()).send(named(false));
        expect(story.model.design).toBe(started);

        // A name is drawn from the words of the editor, the same for a seed.
        const name = yield* PackageName.drawn.pipe(Random.withSeed('seed'));
        const [quality = '', thing = ''] = name.split('-');
        expect(PackageName.qualities.some((word) => word === quality)).toBe(true);
        expect(PackageName.things.some((word) => word === thing)).toBe(true);
        expect(yield* PackageName.drawn.pipe(Random.withSeed('seed'))).toBe(name);
      }),
  );

  it.effect(
    'starts a library of one empty module from the card Package of the start screen, and makes a blank design a library by Add module',
    () =>
      Effect.gen(function* () {
        const fromStart = yield* Story.make(Editor, {});
        fromStart
          .send(EditorMessage.ClickedStartPackage())
          .resolve(NamePackage, named(true))
          .resolve(HtmlCommand.Focus, { found: true });
        expect(fromStart.model.started).toBe(true);
        expect(fromStart.model.design.package?.name).toBe('quiet-harbor');
        expect(fromStart.model.design.package?.kind).toBe('library');
        expect(fromStart.model.design.package?.version).toBe('0.0.0');
        expect(fromStart.model.design.package?.readme).toBe('# quiet-harbor\n');
        expect(fromStart.model.design.package?.modules).toStrictEqual([
          { path: 'Module', declarations: [] },
        ]);
        // The frame lies in the middle of the free canvas, so that no panel covers it.
        expect(fromStart.model.design.package?.position).not.toBe(undefined);
        expect(Distribution.layoutOf(fromStart.model.design, new Map())?.groups[0]?.path).toBe(
          'Module',
        );

        // A blank design takes a library with a module from the menu of the canvas, its frame where the menu was opened.
        const blank = yield* Story.make(Editor, {});
        blank.send(EditorMessage.ClickedStartOwn()).resolve(HtmlCommand.Focus, { found: true });
        const { view } = blank.model;
        const at = { x: 10 * Geometry.gridStep, y: 6 * Geometry.gridStep };
        blank
          .send(
            EditorMessage.OpenedMenu({
              x: (blank.model.panel?.x ?? 0) + view.x + at.x * view.zoom,
              y: (blank.model.panel?.y ?? 0) + view.y + at.y * view.zoom,
              target: null,
            }),
          )
          .resolve(HtmlCommand.Focus, { found: true })
          .send(EditorMessage.ChoseMenuItem({ item: 'addModule' }))
          .resolve(HtmlCommand.Focus, { found: true });
        // The library takes a placeholder in every field Lean asks of a library it publishes, so that Check accepts it before its author writes them.
        expect(blank.model.design.package).toStrictEqual({
          name: 'design',
          kind: 'library',
          version: '0.0.0',
          description: '',
          license: 'UNLICENSED',
          author: '',
          repository: '',
          directory: '',
          readme: '# design\n',
          licenseText: '',
          changelog: '',
          modules: [{ path: 'Module', declarations: [] }],
          position: at,
        });
      }),
  );

  it.effect(
    'selects a module by the title of its group and renames it in the inspector to a path no other module has, in one step of the history',
    () =>
      Effect.gen(function* () {
        const story = yield* Story.make(Editor, {});
        const design: Design.Design = {
          boxes: [],
          wires: [],
          package: {
            name: 'units',
            kind: 'library',
            modules: [
              { path: 'Module', declarations: [] },
              { path: 'Length', declarations: [{ declaration: 'Units.inch' }] },
            ],
          },
        };
        const pathsOf = () => (story.model.design.package?.modules ?? []).map((each) => each.path);
        const rename = (value: string) =>
          story
            .send(EditorMessage.UpdatedDraft({ key: 'module:Module', value }))
            .send(EditorMessage.SubmittedDraft());
        story
          .send(EditorMessage.OpenedDesign({ name: 'Units.library.json', design }))
          .send(EditorMessage.ClickedModule({ module: 'Module' }));
        expect(selectedModuleOf(story.model)).toBe('Module');

        // A path another module has, or no path of a module, leaves the module as it was.
        rename('Length');
        expect(pathsOf()).toStrictEqual(['Module', 'Length']);
        expect(invalidOf('module:Module', 'Color space')).not.toStrictEqual(Option.none());
        rename('Color space');
        expect(pathsOf()).toStrictEqual(['Module', 'Length']);

        story.send(EditorMessage.RevertedDraft());
        rename('Color/Space');
        expect(pathsOf()).toStrictEqual(['Color/Space', 'Length']);
        // The module stays selected under its new path.
        expect(selectedModuleOf(story.model)).toBe('Color/Space');

        story.send(EditorMessage.PressedUndo());
        expect(pathsOf()).toStrictEqual(['Module', 'Length']);
      }),
  );

  it.effect(
    'sizes the group of a module by its corner, never smaller than its title and one box, its boxes in as many columns as its width holds',
    () =>
      Effect.gen(function* () {
        const story = yield* Story.make(Editor, {});
        const declarations = ['Units.a', 'Units.b', 'Units.c', 'Units.d', 'Units.e'].map(
          (declaration) => ({ declaration }),
        );
        const design: Design.Design = {
          boxes: [],
          wires: [],
          package: {
            name: 'units',
            kind: 'library',
            position: { x: 0, y: 0 },
            modules: [{ path: 'Color', declarations }],
          },
        };
        const groupOf = () => Distribution.layoutOf(story.model.design, new Map())?.groups[0];
        story.send(EditorMessage.OpenedDesign({ name: 'Units.library.json', design }));
        const zoom = story.model.view.zoom;
        const before = groupOf();
        const linesOf = () => new Set(groupOf()?.cards.map((card) => card.bounds.y)).size;
        expect(linesOf()).toBe(2);

        // The corner is dragged right by the width of two more boxes.
        story
          .send(EditorMessage.PressedNode({ node: { sized: 'Color' }, x: 0, y: 0 }))
          .send(EditorMessage.MovedNode({ x: 22 * Geometry.gridStep * zoom, y: 0 }))
          .send(EditorMessage.ReleasedNode());
        expect(story.model.design.package?.modules?.[0]?.size).toStrictEqual({
          width: (before?.bounds.width ?? 0) + 22 * Geometry.gridStep,
          height: before?.bounds.height,
        });
        expect(linesOf()).toBe(1);

        // A drag far up and left stops at the title and one box.
        story
          .send(EditorMessage.PressedNode({ node: { sized: 'Color' }, x: 0, y: 0 }))
          .send(EditorMessage.MovedNode({ x: -5000, y: -5000 }))
          .send(EditorMessage.ReleasedNode());
        expect(story.model.design.package?.modules?.[0]?.size).toStrictEqual({
          width: 12 * Geometry.gridStep,
          height: Geometry.headerHeight + Geometry.portHeight + Geometry.gridStep,
        });
        // The group stays as large as its boxes need, in one column.
        expect(linesOf()).toBe(5);

        // Every sizing is one step of the history.
        story.send(EditorMessage.PressedUndo());
        expect(story.model.design.package?.modules?.[0]?.size?.width).toBe(
          (before?.bounds.width ?? 0) + 22 * Geometry.gridStep,
        );
        story.send(EditorMessage.PressedUndo());
        expect(groupOf()?.bounds).toStrictEqual(before?.bounds);
      }),
  );

  it.effect(
    'selects the box of a declaration by its click, puts it aside for a box or a click on the frame, and removes it from the library',
    () =>
      Effect.gen(function* () {
        const story = yield* Story.make(Editor, {});
        const design: Design.Design = {
          boxes: [],
          wires: [],
          package: {
            name: 'units',
            kind: 'library',
            modules: [
              {
                path: 'Color',
                declarations: [{ declaration: 'Units.Hue' }, { declaration: 'Units.chroma' }],
              },
              { path: 'Length', declarations: [{ declaration: 'Units.inch' }] },
            ],
          },
        };
        const modulesOf = () =>
          (story.model.design.package?.modules ?? []).map((module) => [
            module.path,
            (module.declarations ?? []).map((each) => each.declaration),
          ]);
        story
          .send(EditorMessage.OpenedDesign({ name: 'Units.library.json', design }))
          .send(EditorMessage.ClickedDeclaration({ declaration: 'Units.Hue' }));
        expect(selectedDeclarationOf(story.model)).toBe('Units.Hue');
        expect(story.model.dialog).not.toBe('package');

        // A click on the frame where no box lies selects nothing, and opens no dialog.
        story.send(EditorMessage.ClickedFrame());
        expect(selectedDeclarationOf(story.model)).toBe(null);
        expect(story.model.dialog).not.toBe('package');

        story
          .send(EditorMessage.ClickedDeclaration({ declaration: 'Units.Hue' }))
          .send(EditorMessage.ClickedRemoveDeclaration({ declaration: 'Units.Hue' }));
        expect(modulesOf()).toStrictEqual([
          ['Color', ['Units.chroma']],
          ['Length', ['Units.inch']],
        ]);
        expect(selectedDeclarationOf(story.model)).toBe(null);

        // The last declaration of a module takes the module with it, as a module exports what its boxes are.
        story.send(EditorMessage.ClickedRemoveDeclaration({ declaration: 'Units.inch' }));
        expect(modulesOf()).toStrictEqual([['Color', ['Units.chroma']]]);

        story.send(EditorMessage.PressedUndo()).send(EditorMessage.PressedUndo());
        expect(modulesOf()).toStrictEqual([
          ['Color', ['Units.Hue', 'Units.chroma']],
          ['Length', ['Units.inch']],
        ]);
      }),
  );

  it.effect(
    'offers a library the declarations of the catalog alone, under their places in it, and its boxes on the other tab',
    () =>
      Effect.gen(function* () {
        // A library from the start screen, whose palette offers the declarations.
        const scene = (yield* HtmlScene.make(Editor, {}))
          .click(
            HtmlLocator.role('button', {
              name: 'Package: A library or an application to publish, with one module to fill',
            }),
          )
          .resolve(NamePackage, named(true))
          .resolve(HtmlCommand.Focus, { found: true });
        const palette = HtmlLocator.role('complementary', { name: 'Palette' });
        const rowOf = ({ declaration, description }: Palette.Declaration) =>
          HtmlLocator.role('button', { name: `${declaration}: ${description}` });
        const add = Locator.inside(palette, HtmlLocator.role('button', { name: 'Add' }));

        expect(Palette.offeredDeclarations.length).toBeGreaterThan(0);
        for (const declaration of Palette.declarations) {
          const place = HtmlLocator.role('group', { name: declaration.catalog ?? 'none' });
          scene
            .expect(Locator.inside(palette, rowOf(declaration)))
            .toHaveCount(declaration.catalog === undefined ? 0 : 1)
            .expect(Locator.inside(place, rowOf(declaration)))
            .toHaveCount(declaration.catalog === undefined ? 0 : 1);
        }
        // The palette of a library opens on its declarations, and the tab of its boxes shows the boxes in place of them.
        scene
          .expect(HtmlLocator.role('radiogroup', { name: 'Show' }))
          .toHaveCount(1)
          .expect(add)
          .toHaveCount(0)
          .childEmit(PaletteTabRadioGroup, 'palette-tab', {
            _tag: 'Picked' as const,
            value: 'boxes' as const,
          })
          .expect(add)
          .toHaveCount(1);
        for (const declaration of Palette.offeredDeclarations)
          scene.expect(Locator.inside(palette, rowOf(declaration))).toHaveCount(0);
      }),
  );

  it.effect('offers every item of the catalog once, in the group of its place there', () =>
    Effect.gen(function* () {
      const scene = (yield* HtmlScene.make(Editor, {}))
        .click(
          HtmlLocator.role('button', {
            name: 'Package: A library or an application to publish, with one module to fill',
          }),
        )
        .resolve(NamePackage, named(true))
        .resolve(HtmlCommand.Focus, { found: true });
      const items = Palette.declarations.flatMap(({ catalog, declaration, description }) =>
        catalog === undefined ? [] : [{ place: catalog, name: `${declaration}: ${description}` }],
      );
      expect(items.length).toBeGreaterThan(0);
      items.forEach(({ place, name }) => {
        const row = HtmlLocator.role('button', { name });
        scene
          .expect(row)
          .toHaveCount(1)
          .expect(Locator.inside(HtmlLocator.role('group', { name: place }), row))
          .toHaveCount(1);
      });
    }),
  );

  it.effect(
    'shows what a declaration names and what the translator derives from it in the inspector, as the design states them',
    () =>
      Effect.gen(function* () {
        const coalgebra = Option.getOrThrow(
          Palette.findDeclaration('CategoryTheory.Endofunctor.Coalgebra'),
        );
        const scene = (yield* HtmlScene.make(Editor, {}))
          .click(
            HtmlLocator.role('button', {
              name: 'Package: A library or an application to publish, with one module to fill',
            }),
          )
          .resolve(NamePackage, named(true))
          .resolve(HtmlCommand.Focus, { found: true })
          // The declaration chosen in the palette lies in the module, and a click on its box selects it.
          .click(
            HtmlLocator.role('button', {
              name: `${coalgebra.declaration}: ${coalgebra.description}`,
            }),
          )
          .click(
            Locator.attr(
              'title',
              `${coalgebra.declaration}\nNeeds Functor, which the library exports no box of.`,
            ),
          );
        scene
          // The kind of the type in the words that name it in any language, by what the translator reads it as.
          .expect(Locator.text('Bundled structure of Module'))
          .toExist()
          // The names that a binder and a field take in TypeScript are none of the editor, which is the same in every language.
          .expect(Locator.text('Names'))
          .toHaveCount(0)
          .expect(Locator.text('F → Endofunctor'))
          .toHaveCount(0)
          // The comments of the constructors and of the guard, which the translator writes itself, are none of the design.
          .expect(Locator.text('Constructor'))
          .toHaveCount(0)
          .expect(Locator.text('Primitive constructor'))
          .toHaveCount(0);
        expect(wordsOf('primitiveConstructor')).toBe('primitive constructor');
      }),
  );

  it.effect(
    'exports a declaration chosen in the palette from the module selected, else the first, once, never making a module for it, in one step of the history',
    () =>
      Effect.gen(function* () {
        const story = yield* Story.make(Editor, {});
        const design: Design.Design = {
          boxes: [],
          wires: [],
          package: {
            name: 'systems',
            kind: 'library',
            modules: [
              { path: 'Machines', declarations: [] },
              { path: 'Systems', declarations: [] },
            ],
          },
        };
        const declarationsOf = () =>
          (story.model.design.package?.modules ?? []).map((module) => [
            module.path,
            (module.declarations ?? []).map((each) => each.declaration),
          ]);
        const chose = (declaration: string) =>
          EditorMessage.ClickedPaletteDeclaration({ declaration, pointer: false });
        story
          .send(EditorMessage.OpenedDesign({ name: 'Systems.library.json', design }))
          // With nothing selected, the first module takes it, and a second click adds nothing.
          .send(chose('CategoryTheory.Functor'))
          .send(chose('CategoryTheory.Functor'))
          // With a module selected, that module takes it.
          .send(EditorMessage.ClickedModule({ module: 'Systems' }))
          .send(chose('CategoryTheory.Endofunctor.Coalgebra'));

        expect(declarationsOf()).toStrictEqual([
          ['Machines', ['CategoryTheory.Functor']],
          ['Systems', ['CategoryTheory.Endofunctor.Coalgebra']],
        ]);
        // The box names the declaration alone, and the editor shows it as the palette states it: its comment, and the names of its binders.
        expect(story.model.design.package?.modules?.[0]?.declarations?.[0]).toStrictEqual({
          declaration: 'CategoryTheory.Functor',
        });
        expect(Palette.statedOf({ declaration: 'CategoryTheory.Functor' }).documentation).toBe(
          Option.getOrThrow(Palette.findDeclaration('CategoryTheory.Functor')).description,
        );
        expect(
          Palette.statedOf({ declaration: 'CategoryTheory.Endofunctor.Coalgebra' }).clauses?.map(
            ({ name }) => name,
          ),
        ).toStrictEqual(['Endofunctor', 'State', 'structure']);

        story.send(EditorMessage.PressedUndo());
        expect(declarationsOf()).toStrictEqual([
          ['Machines', ['CategoryTheory.Functor']],
          ['Systems', []],
        ]);

        // A library that holds no module takes nothing and says to add one first.
        const empty = yield* Story.make(Editor, {});
        empty
          .send(
            EditorMessage.OpenedDesign({
              name: 'Empty.library.json',
              design: { ...design, package: { name: 'empty', kind: 'library', modules: [] } },
            }),
          )
          .send(chose('CategoryTheory.Functor'));
        expect(empty.model.design.package?.modules).toStrictEqual([]);
        expect(empty.model.toasts.map(({ text }) => text)).toContain(
          'Add a module to the library first, by Add module in the menu of the canvas, then choose the declaration or drop it on the module.',
        );
      }),
  );

  it.effect(
    'drops a declaration dragged from the palette on the group of a module, and moves the box of a declaration into the group of another module as it is dragged over it, back where it was pressed where the browser takes the drag over',
    () =>
      Effect.gen(function* () {
        const story = yield* Story.make(Editor, {});
        const design: Design.Design = {
          boxes: [],
          wires: [],
          package: {
            name: 'systems',
            kind: 'library',
            position: { x: 0, y: 0 },
            modules: [
              { path: 'Machines', declarations: [], position: { x: 32, y: 64 } },
              { path: 'Systems', declarations: [], position: { x: 32, y: 320 } },
            ],
          },
        };
        story.send(EditorMessage.OpenedDesign({ name: 'Systems.library.json', design }));
        const groupOf = (path: string) => {
          const layout = Distribution.layoutOf(story.model.design, new Map());
          return Option.getOrThrow(
            Option.fromNullishOr(layout?.groups.find((group) => group.path === path)),
          );
        };
        // The viewport point of a point of the canvas, through the view.
        const onScreen = (point: Design.Position) => ({
          x: (story.model.panel?.x ?? 0) + story.model.view.x + point.x * story.model.view.zoom,
          y: (story.model.panel?.y ?? 0) + story.model.view.y + point.y * story.model.view.zoom,
        });
        const systems = groupOf('Systems').bounds;
        // The middle of a group, which an empty group holds however small it is.
        const middleOf = (bounds: Geometry.Bounds) => ({
          x: bounds.x + bounds.width / 2,
          y: bounds.y + bounds.height / 2,
        });
        const drop = onScreen(middleOf(systems));
        story
          .send(
            EditorMessage.PressedPaletteDeclaration({
              declaration: 'CategoryTheory.Functor',
              x: 0,
              y: 0,
            }),
          )
          .send(EditorMessage.MovedPaletteDeclaration(drop))
          .send(EditorMessage.ReleasedPaletteDeclaration(drop))
          // The click that ends the drag adds nothing more.
          .send(
            EditorMessage.ClickedPaletteDeclaration({
              declaration: 'CategoryTheory.Functor',
              pointer: true,
            }),
          );
        expect(Design.moduleOfDeclaration(story.model.design, 'CategoryTheory.Functor')).toBe(
          'Systems',
        );
        expect(
          story.model.design.package?.modules?.flatMap((module) => module.declarations ?? []),
        ).toHaveLength(1);

        // The box dragged over the group of Machines moves into Machines, and a cancelled drag puts it back in Systems.
        const card = Option.getOrThrow(Option.fromNullishOr(groupOf('Systems').cards[0])).bounds;
        const press = onScreen({ x: card.x + 8, y: card.y + 8 });
        const machines = groupOf('Machines').bounds;
        const over = onScreen(middleOf(machines));
        story
          .send(
            EditorMessage.PressedNode({
              node: { declaration: 'CategoryTheory.Functor' },
              ...press,
            }),
          )
          .send(EditorMessage.MovedNode(over));
        expect(Design.moduleOfDeclaration(story.model.design, 'CategoryTheory.Functor')).toBe(
          'Machines',
        );
        story.send(EditorMessage.CancelledNode());
        expect(Design.moduleOfDeclaration(story.model.design, 'CategoryTheory.Functor')).toBe(
          'Systems',
        );

        // A drag released over it keeps it there, one step of the history.
        story
          .send(
            EditorMessage.PressedNode({
              node: { declaration: 'CategoryTheory.Functor' },
              ...press,
            }),
          )
          .send(EditorMessage.MovedNode(over))
          .send(EditorMessage.ReleasedNode());
        expect(Design.moduleOfDeclaration(story.model.design, 'CategoryTheory.Functor')).toBe(
          'Machines',
        );
        story.send(EditorMessage.PressedUndo());
        expect(Design.moduleOfDeclaration(story.model.design, 'CategoryTheory.Functor')).toBe(
          'Systems',
        );
      }),
  );

  it('wires the box of every declaration to the boxes that need it first, and warns on a box whose need has no box', () => {
    const designOf = (declarations: ReadonlyArray<string>): Design.Design => ({
      boxes: [],
      wires: [],
      package: {
        name: 'systems',
        kind: 'library',
        position: { x: 0, y: 0 },
        modules: [
          {
            path: 'Coalgebra',
            declarations: declarations.map((declaration) => ({ declaration })),
          },
        ],
      },
    });
    const coalgebra = 'CategoryTheory.Endofunctor.Coalgebra';
    const functor = 'CategoryTheory.Functor';
    const alone = Distribution.layoutOf(designOf([coalgebra]), new Map());
    const both = Distribution.layoutOf(designOf([functor, coalgebra]), new Map());

    expect(alone?.groups[0]?.cards[0]?.missing).toStrictEqual(['Functor']);
    expect(alone?.references).toStrictEqual([]);
    expect(both?.groups[0]?.cards[1]?.missing).toStrictEqual([]);
    const wire = both?.references.find((each) => each.key === `${functor}>${coalgebra}`);
    const [needed, needing] = both?.groups[0]?.cards ?? [];
    // The wire leaves the right edge of the box needed and enters the left edge of the box that needs it, each at the middle of its heading, as the box lists its members under it.
    expect(wire?.points[0]).toStrictEqual({
      x: (needed?.bounds.x ?? 0) + (needed?.bounds.width ?? 0),
      y: (needed?.bounds.y ?? 0) + Distribution.cardHeight / 2,
    });
    expect(wire?.points.at(-1)).toStrictEqual({
      x: needing?.bounds.x,
      y: (needing?.bounds.y ?? 0) + Distribution.cardHeight / 2,
    });
  });

  it('lists in the box of a declaration the members that come with it, but one the design states a box of, and lays the next line of boxes under the highest box', () => {
    const functor = 'CategoryTheory.Functor';
    const groupOf = (declarations: ReadonlyArray<string>) =>
      Distribution.layoutOf(
        {
          boxes: [],
          wires: [],
          package: {
            name: 'systems',
            kind: 'library',
            position: { x: 0, y: 0 },
            modules: [
              {
                path: 'Functor',
                declarations: declarations.map((declaration) => ({ declaration })),
              },
            ],
          },
        },
        new Map(),
      )?.groups[0];
    const alone = groupOf([functor]);
    const [box] = alone?.cards ?? [];

    expect(box?.members.map((member) => member.name)).toStrictEqual(['id', 'comp', 'const']);
    expect(box?.bounds.height).toBe(
      Distribution.cardHeight + Distribution.memberHeight * 3 + Geometry.gridStep,
    );
    // The group holds the whole box.
    expect((alone?.bounds.y ?? 0) + (alone?.bounds.height ?? 0)).toBe(
      (box?.bounds.y ?? 0) + (box?.bounds.height ?? 0) + Geometry.gridStep,
    );

    const several = groupOf([
      functor,
      `${functor}.id`,
      'CategoryTheory.coyoneda',
      'CategoryTheory.Endofunctor.Coalgebra',
    ]);
    const [first, stated, , next] = several?.cards ?? [];
    expect(first?.members.map((member) => member.name)).toStrictEqual(['comp', 'const']);
    expect(stated?.members).toStrictEqual([]);
    expect(stated?.bounds.height).toBe(Distribution.cardHeight);
    expect(next?.bounds.y).toBe(
      (first?.bounds.y ?? 0) + (first?.bounds.height ?? 0) + Geometry.gridStep,
    );
  });

  it.effect(
    'offers a declaration that no package can hold yet, and says so on its card, on its box, and in the inspector',
    () =>
      Effect.gen(function* () {
        const polynomial = Option.getOrThrow(Palette.findDeclaration('PFunctor'));
        const row = HtmlLocator.role('button', {
          name: `${polynomial.declaration}: ${polynomial.description}`,
        });
        const box = Locator.attr('title', `${polynomial.declaration}\n${Palette.untranslatedText}`);
        const scene = (yield* HtmlScene.make(Editor, {}))
          .click(
            HtmlLocator.role('button', {
              name: 'Package: A library or an application to publish, with one module to fill',
            }),
          )
          .resolve(NamePackage, named(true))
          .resolve(HtmlCommand.Focus, { found: true });

        // Its card alone says it before it is chosen, and no card of a declaration that a package can hold.
        scene
          .expect(Locator.text(Palette.untranslatedText))
          .toHaveCount(Palette.offeredDeclarations.filter(({ translated }) => !translated).length)
          .expect(box)
          .toHaveCount(0)
          .click(row)
          .expect(box)
          .toHaveCount(1)
          .click(box)
          .expect(
            Locator.inside(
              HtmlLocator.role('complementary', { name: 'Inspector' }),
              Locator.text(Palette.untranslatedText),
            ),
          )
          .toHaveCount(1);
      }),
  );

  it.effect('shows the members of a declaration in its box and in the inspector', () =>
    Effect.gen(function* () {
      const functor = Option.getOrThrow(Palette.findDeclaration('CategoryTheory.Functor'));
      const scene = (yield* HtmlScene.make(Editor, {}))
        .click(
          HtmlLocator.role('button', {
            name: 'Package: A library or an application to publish, with one module to fill',
          }),
        )
        .resolve(NamePackage, named(true))
        .resolve(HtmlCommand.Focus, { found: true })
        .click(
          HtmlLocator.role('button', { name: `${functor.declaration}: ${functor.description}` }),
        );
      for (const member of Palette.membersOf(functor.declaration))
        scene.expect(Locator.attr('title', member.declaration)).toHaveCount(1);
      scene
        .click(Locator.attr('title', functor.declaration))
        .expect(Locator.text('Members'))
        .toExist();
      for (const member of Palette.membersOf(functor.declaration))
        scene.expect(Locator.text(member.description)).toExist();
      scene.expect(Locator.text(Palette.leftOutText)).toHaveCount(0);
    }),
  );

  it.effect('says in the inspector which members the package of a declaration leaves out', () =>
    Effect.gen(function* () {
      const coalgebra = Option.getOrThrow(
        Palette.findDeclaration('CategoryTheory.Endofunctor.Coalgebra'),
      );
      // The declaration needs the functor first, which the box would warn of.
      const functor = Option.getOrThrow(Palette.findDeclaration('CategoryTheory.Functor'));
      const leftOut = Palette.membersOf(coalgebra.declaration).filter(
        ({ translated }) => !translated,
      );
      const scene = (yield* HtmlScene.make(Editor, {}))
        .click(
          HtmlLocator.role('button', {
            name: 'Package: A library or an application to publish, with one module to fill',
          }),
        )
        .resolve(NamePackage, named(true))
        .resolve(HtmlCommand.Focus, { found: true })
        .click(
          HtmlLocator.role('button', { name: `${functor.declaration}: ${functor.description}` }),
        )
        .click(
          HtmlLocator.role('button', {
            name: `${coalgebra.declaration}: ${coalgebra.description}`,
          }),
        )
        // The box names a member that lies under another by its name under the item, as the inspector does.
        .expect(Locator.attr('title', `${coalgebra.declaration}.Hom.id`))
        .toHaveText('Hom.id')
        // The box takes no warning, as a package can hold the declaration without them.
        .click(Locator.attr('title', coalgebra.declaration));

      expect(leftOut.length).toBeGreaterThan(0);
      for (const member of leftOut)
        scene.expect(Locator.text(`${member.description} ${Palette.leftOutText}`)).toExist();
    }),
  );

  it.effect('takes the node back to where it lay where the browser takes the drag over', () =>
    Effect.gen(function* () {
      const story = yield* Story.make(Editor, {});
      story
        .send(EditorMessage.ClickedPrimitive({ primitive: 'MealyMachine.make', pointer: false }))
        .send(EditorMessage.ChoseFileItem({ item: 'package' }));
      const before = story.model.design;

      story
        .send(EditorMessage.PressedNode({ node: 'package', x: 0, y: 0 }))
        .send(EditorMessage.MovedNode({ x: 200, y: 200 }))
        .send(EditorMessage.CancelledNode());

      expect(story.model.design.package?.position).toStrictEqual(
        Distribution.packagePositionOf(before, before.boxes.map(boundsOfBox)),
      );
      expect(story.model.carrying).toBe(null);

      story.send(EditorMessage.ClickedBack()).send(EditorMessage.ClickedNode());
      expect(story.model.selectedPackage).toBe(true);
    }),
  );
});
