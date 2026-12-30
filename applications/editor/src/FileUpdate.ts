import { Clipboard } from '@effect/platform-browser';
import { Array, Effect, Exit, Option, Result, Schema, Struct } from 'effect';
import { Command } from 'effect/ui';
import { HtmlCommand, HtmlFiles } from 'effect/ui/html';

import { canvas } from '#src/CanvasView';
import {
  designOf,
  opened,
  recorded,
  refused,
  selecting,
  selectingPackage,
  withToast,
  withoutPackage,
} from '#src/Changes';
import * as Design from '#src/Design';
import * as Distribution from '#src/Distribution';
import {
  EditorDef,
  EditorMessage,
  type EditorModel,
  boundsOfBox,
  isExpert,
} from '#src/EditorDefinition';
import * as Examples from '#src/Examples';
import { fileItem } from '#src/MenuView';

/** The Command that writes the text of the design file to the clipboard, and says whether the clipboard took it. It reaches the clipboard through the service of Effect, so that a test gives it one of its own. */
export class CopyDesign extends Command.Service<CopyDesign>()('editor/CopyDesign', {
  args: { json: Schema.String },
  success: EditorMessage,
}) {
  static readonly layer = this.toLayer(
    Effect.gen(function* () {
      const clipboard = yield* Clipboard.Clipboard;
      return ({ json }) =>
        clipboard.writeString(json).pipe(
          Effect.match({
            onSuccess: () => EditorMessage.SucceededCopyDesign({ json }),
            onFailure: () => EditorMessage.FailedCopyDesign({ json }),
          }),
        );
    }),
  );
}

/** The Command that writes the text of a file of the package of a library to the clipboard, as its preview shows it, and says whether the clipboard took it, by the path of the file. It reaches the clipboard through the service of Effect, as `CopyDesign` does. */
export class CopyFile extends Command.Service<CopyFile>()('editor/CopyFile', {
  args: { path: Schema.String, text: Schema.String },
  success: EditorMessage,
}) {
  static readonly layer = this.toLayer(
    Effect.gen(function* () {
      const clipboard = yield* Clipboard.Clipboard;
      return ({ path, text }) =>
        clipboard.writeString(text).pipe(
          Effect.match({
            onSuccess: () => EditorMessage.SucceededCopyFile({ path }),
            onFailure: () => EditorMessage.FailedCopyFile({ path }),
          }),
        );
    }),
  );
}

/** The Command that reads a design file the person chose and says whether it holds a design the editor could have made, by `designOf`. A file read anew interrupts the read before it, so that the last file chosen is the one opened. */
export const OpenDesign = Command.make(
  'editor/OpenDesign',
  { args: { file: Schema.instanceOf(File), expert: Schema.Boolean }, mode: 'switch' },
  ({ file, expert }) =>
    HtmlFiles.readAsText(file).pipe(
      Effect.match({
        onFailure: () =>
          EditorMessage.RefusedDesign({
            name: file.name,
            reason: 'The browser could not read the file.',
          }),
        onSuccess: (text) =>
          Result.match(designOf(text, expert), {
            onSuccess: (design) => EditorMessage.OpenedDesign({ name: file.name, design }),
            onFailure: (reason) => EditorMessage.RefusedDesign({ name: file.name, reason }),
          }),
      }),
    ),
);

/** The Command that gives the browser the text of a design to keep as a file of a name, which the browser saves where the person keeps downloads, and says the file keeps the design. */
export const SaveDesign = Command.make(
  'editor/SaveDesign',
  { args: { name: Schema.String, json: Schema.String, design: Design.Design } },
  ({ name, json, design }) =>
    HtmlFiles.download(new File([json], name, { type: 'application/json' })).pipe(
      Effect.as(EditorMessage.SavedDesign({ name, design })),
    ),
);

/** The Command that saves the design as it stands, to the file it was last opened from or saved to, or to `Untitled.design.json` while it has none; a design that has no text, which the editor never makes, saves nothing. */
const saveOf = (model: EditorModel) =>
  Exit.match(Design.toJson(model.design), {
    onFailure: () => Option.none(),
    onSuccess: (json) =>
      Option.some(
        SaveDesign.make({
          name: model.file?.name ?? 'Untitled.design.json',
          json,
          design: model.design,
        }),
      ),
  });

/** The change that New design makes: an empty design, untitled and at the origin, in place of the one on the canvas, in one step of the history unless the design was empty already, with nothing the person was doing to it, and the start screen shown again. */
const newDesignOf = (model: EditorModel): EditorModel => ({
  ...model,
  ...(Design.isEmpty(model.design) ? {} : recorded(model, null)),
  design: Design.empty,
  placed: 0,
  ...selecting(null),
  connecting: null,
  dragging: null,
  drawing: null,
  dragged: false,
  renaming: null,
  view: { x: 0, y: 0, zoom: 1 },
  gliding: false,
  panning: null,
  file: null,
  draft: null,
  expanded: [],
  inserted: null,
  refused: null,
  check: null,
  problem: null,
  started: false,
});

/** The update of the design file: the theme chosen, the menu of the file and its items, a save, a file dropped, picked, opened or refused, an example chosen, the dialogs, and the text of the file copied. */
export const fileUpdate = {
  ChoseTheme: EditorDef.update('ChoseTheme', ($) => $.evolve({ fileMenu: false })),
  // The menu opens with focus on its first item, as a menu of the system does, and closes again by the same button.
  ClickedFileMenu: EditorDef.update('ClickedFileMenu', ($) =>
    $.model.fileMenu
      ? $.evolve({ fileMenu: false })
      : $.evolve({ fileMenu: true, menu: null, zoomMenu: false }).run(
          HtmlCommand.Focus.make({ ref: fileItem(0) }).pipe(Command.asNoop),
        ),
  ),
  // Every item does what its name says, and the menu closes.
  ChoseFileItem: EditorDef.update('ChoseFileItem', ($, { item }) => {
    const closed = { ...$.model, fileMenu: false };
    return item === 'new'
      ? $.set(newDesignOf(closed)).run(HtmlCommand.Focus.make({ ref: canvas }).pipe(Command.asNoop))
      : item === 'open'
        ? $.set(closed).run(
            HtmlFiles.pick(({ files }) => EditorMessage.PickedDesignFile({ files }), {
              accept: ['.json', 'application/json'],
            }),
          )
        : item === 'save'
          ? Option.match(saveOf($.model), {
              onNone: () => $.set(closed),
              onSome: (save) => $.set(closed).run(save),
            })
          : item === 'copy'
            ? Exit.match(Design.toJson($.model.design), {
                onFailure: () => $.set(closed),
                onSuccess: (json) => $.set(closed).run(CopyDesign.make({ json })),
              })
            : item === 'package'
              ? $.evolve({ ...closed, ...selectingPackage($.model) })
              : // The settings show what the editor works with as it is now, so it is found anew.
                $.set({
                  ...closed,
                  dialog: item,
                  checkingSetup: item === 'settings' || $.model.checkingSetup,
                });
  }),
  PressedSave: EditorDef.update('PressedSave', ($) =>
    Option.match(saveOf($.model), { onNone: () => $.model, onSome: (save) => $.run(save) }),
  ),
  // The file keeps the design as it was given to the browser, which has no changes to keep until it changes again.
  SavedDesign: EditorDef.update('SavedDesign', ($, { name, design }) =>
    $.evolve({ file: { name, design }, ...withToast($.model, 'success', `Saved ${name}.`) }),
  ),
  // A file dropped on the window is opened as one chosen in the picker.
  DroppedFiles: EditorDef.update('DroppedFiles', ($, { files }) =>
    Option.match(Array.head(files), {
      onNone: () => $.model,
      onSome: (file) => $.run(OpenDesign.make({ file, expert: isExpert($.model) })),
    }),
  ),
  ClosedDialog: EditorDef.update('ClosedDialog', ($) => $.evolve({ dialog: null })),
  // How the package ships, which the design takes at once, in one step of the history, a library with a placeholder in every field of publishing it lacks, `Design.publishedOf`; the kind it has already changes nothing.
  PickedPackageKind: EditorDef.update('PickedPackageKind', ($, { kind }) => {
    const chosen = $.model.design.package;
    if (chosen === undefined || chosen.kind === kind) return $.model;
    return $.evolve({
      ...recorded($.model, null),
      design: Design.setPackage(Design.publishedOf({ ...chosen, kind })),
    });
  }),
  // The target picked shows the exports in its package at once, on the canvas too, as it changes no field of the design.
  PickedExportTarget: EditorDef.update('PickedExportTarget', ($, { target }) =>
    $.evolve({ exportTarget: () => target }),
  ),
  // A place ticked sends the package there in TypeScript, its node placed right of the package, as wide as its frame where it is drawn as one, under the destinations already placed; unticked, the package goes there no longer; either in one step of the history.
  ToggledDestination: EditorDef.update('ToggledDestination', ($, { place, checked }) => {
    const chosen = $.model.design.package;
    if (chosen === undefined) return $.model;
    const kept = (chosen.destinations ?? []).filter(
      (destination) => Design.placeOf(destination) !== place,
    );
    const at = Distribution.packagePositionOf(
      $.model.design,
      $.model.design.boxes.map(boundsOfBox),
    );
    const width = Distribution.layoutOf(
      $.model.design,
      new Map($.model.design.boxes.map((box) => [box.id, boundsOfBox(box)])),
    )?.package.bounds.width;
    const position = Distribution.destinationPositionOf(at, kept.length, width);
    const destinations = checked
      ? [...kept, ...Option.toArray(Design.destinationOf(place, 'typescript', position))]
      : kept;
    return $.evolve({
      ...recorded($.model, null),
      design: Design.setPackage(
        destinations.length === 0
          ? Struct.omit(chosen, ['destinations'])
          : { ...chosen, position: at, destinations },
      ),
    });
  }),
  // The target the package is written in at one of its places, which the design takes at once, in one step of the history, its node where it lies; a target the place takes none of, or takes already, changes nothing.
  PickedDestinationTarget: EditorDef.update('PickedDestinationTarget', ($, { place, target }) => {
    const chosen = $.model.design.package;
    const taken = chosen?.destinations?.find(
      (destination) => Design.placeOf(destination) === place,
    );
    if (chosen === undefined || taken === undefined || taken.target === target) return $.model;
    return Option.match(Design.destinationOf(place, target, taken.position), {
      onNone: () => $.model,
      onSome: (picked) =>
        $.evolve({
          ...recorded($.model, null),
          design: Design.setPackage({
            ...chosen,
            destinations: (chosen.destinations ?? []).map((destination) =>
              Design.placeOf(destination) === place ? picked : destination,
            ),
          }),
        }),
    });
  }),
  // The design ships as no package, in one step of the history, and the package is selected no longer.
  RemovedPackage: EditorDef.update('RemovedPackage', ($) => $.evolve(withoutPackage($.model))),
  PressedShortcutsKey: EditorDef.update('PressedShortcutsKey', ($) =>
    $.evolve({ dialog: (dialog) => (dialog === 'shortcuts' ? null : 'shortcuts') }),
  ),
  // The text of the design file as it stands goes to the clipboard. A design that has no text, which the editor never makes, copies nothing.
  ClickedCopy: EditorDef.update('ClickedCopy', ($) =>
    Exit.match(Design.toJson($.model.design), {
      onFailure: () => $.model,
      onSuccess: (json) => $.run(CopyDesign.make({ json })),
    }),
  ),
  SucceededCopyDesign: EditorDef.update('SucceededCopyDesign', ($) =>
    $.evolve(withToast($.model, 'success', 'Copied the design file as JSON.')),
  ),
  // The text of the file that the preview of the package shows goes to the clipboard; a preview that shows no file copies nothing.
  ClickedCopyFile: EditorDef.update('ClickedCopyFile', ($) =>
    Option.match(
      Option.fromNullishOr(
        $.model.preview?.files.find((file) => file.path === $.model.preview?.chosen),
      ),
      { onNone: () => $.model, onSome: (file) => $.run(CopyFile.make(file)) },
    ),
  ),
  SucceededCopyFile: EditorDef.update('SucceededCopyFile', ($, { path }) =>
    $.evolve(withToast($.model, 'success', `Copied ${path}.`)),
  ),
  FailedCopyFile: EditorDef.update('FailedCopyFile', ($, { path }) =>
    $.evolve(withToast($.model, 'error', `Could not copy ${path}. Select its text instead.`)),
  ),
  FailedCopyDesign: EditorDef.update('FailedCopyDesign', ($) =>
    $.evolve(
      withToast(
        $.model,
        'error',
        'Could not copy the design file. Select its text in View JSON instead.',
      ),
    ),
  ),
  // The browser's picker offers JSON files.
  ClickedOpen: EditorDef.update('ClickedOpen', ($) =>
    $.evolve({ fileMenu: false }).run(
      HtmlFiles.pick(({ files }) => EditorMessage.PickedDesignFile({ files }), {
        accept: ['.json', 'application/json'],
      }),
    ),
  ),
  // The file chosen is read; a picker dismissed reads nothing.
  PickedDesignFile: EditorDef.update('PickedDesignFile', ($, { files }) =>
    Option.match(Array.head(files), {
      onNone: () => $.model,
      onSome: (file) => $.run(OpenDesign.make({ file, expert: isExpert($.model) })),
    }),
  ),
  OpenedDesign: EditorDef.update('OpenedDesign', ($, { name, design }) =>
    $.evolve(opened($.model, name, design)),
  ),
  RefusedDesign: EditorDef.update('RefusedDesign', ($, { name, reason }) =>
    $.evolve(refused($.model, name, reason)),
  ),
  // An example opens as the file of its name would, its text read by `designOf`, and the menu closes.
  ChoseExample: EditorDef.update('ChoseExample', ($, { name }) =>
    Option.match(Examples.named(name), {
      onNone: () => $.evolve({ fileMenu: false }),
      onSome: ({ text }) =>
        $.evolve({
          ...Result.match(designOf(text, isExpert($.model)), {
            onSuccess: (design) => opened($.model, name, design),
            onFailure: (reason) => refused($.model, name, reason),
          }),
          fileMenu: false,
        }),
    }),
  ),
};
