import { Duration, Effect, Exit, Option, Schema } from 'effect';
import { HttpClient, HttpClientRequest, HttpClientResponse } from 'effect/http';
import { Command } from 'effect/ui';
import { HtmlFiles } from 'effect/ui/html';

import { selecting, withProblem, withToast } from '#src/Changes';
import * as Design from '#src/Design';
import * as Diagnostics from '#src/Diagnostics';
import {
  EditorDef,
  EditorMessage,
  type EditorModel,
  isExportable,
  isProgramOffered,
} from '#src/EditorDefinition';
import * as Palette from '#src/Palette';
import * as Run from '#src/Run';
import * as Zip from '#src/Zip';

/** The post of the JSON text of a design file to a path of the checker, under `?name=` the name of the file without its extensions where that is a name the checker takes, a letter and then letters, digits and underscores, 64 at most, so that the checker names the design as its file does. */
const postOf = (path: string, json: string, file: string | null) =>
  HttpClientRequest.post(path).pipe(
    HttpClientRequest.bodyText(json, 'application/json'),
    (request) =>
      Option.match(
        Option.filter(Option.fromNullishOr(file?.split('.')[0]), (name) =>
          /^[A-Za-z][A-Za-z0-9_]{0,63}$/.test(name),
        ),
        {
          onNone: () => request,
          onSome: (name) => HttpClientRequest.setUrlParam(request, 'name', name),
        },
      ),
  );

/** The Command that has a checker check a design, and run its program where it is to: it posts the design file to `/design/check`, which the checker answers with the diagnostics of the design, or to `/design/run`, which the development server answers with the diagnostics and the first elements of every stream of the program, and says what came back, or why nothing did. The design goes by a name, the name of its file without its extensions where that is a name the checker takes, a letter and then letters, digits and underscores, 64 at most, so that its diagnostics name it as its file does. It reaches the checker through the HTTP client of Effect, so that a test gives it diagnostics of its own. */
export class CheckDesign extends Command.Service<CheckDesign>()('editor/CheckDesign', {
  args: { design: Design.Design, run: Schema.Boolean, file: Schema.NullOr(Schema.String) },
  success: EditorMessage,
}) {
  /** The Command over the HTTP client of Effect, whose answer must have a status of success and be the answer of the development server or the diagnostics alone, as the checker of production answers, which give no outputs. */
  static readonly layer = this.toLayer(
    Effect.gen(function* () {
      const client = (yield* HttpClient.HttpClient).pipe(HttpClient.filterStatusOk);
      return ({ design, run, file }) =>
        Schema.encodeEffect(Design.DesignJson)(design).pipe(
          Effect.flatMap((json) =>
            client.execute(postOf(run ? '/design/run' : '/design/check', json, file)),
          ),
          Effect.flatMap(HttpClientResponse.schemaBodyJson(Diagnostics.Answered)),
          Effect.map((answer) =>
            'diagnostics' in answer ? answer : { diagnostics: answer, outputs: null },
          ),
          Effect.matchEffect({
            // Both checkers give the run of a diagram that Lean accepts, which the editor runs where the design is to run, checks against the kernel of Lean, and adds the outputs of its output boxes to those of the program, which gives a box of a diagram no stream.
            onSuccess: ({ diagnostics, outputs }) =>
              Option.match(
                Option.filter(Option.fromNullishOr(diagnostics.run), () => run),
                {
                  onNone: () =>
                    Effect.succeed(EditorMessage.SucceededCheckDesign({ diagnostics, outputs })),
                  onSome: (given) =>
                    Run.run(design, given).pipe(
                      Effect.match({
                        onSuccess: (ran) =>
                          EditorMessage.SucceededCheckDesign({
                            diagnostics,
                            outputs: { ...outputs, ...Run.outputsOf(design, ran) },
                          }),
                        onFailure: (fault) =>
                          EditorMessage.FaultedRunDesign({ diagnostics, fault: fault.reason }),
                      }),
                    ),
                },
              ),
            onFailure: (error) =>
              Effect.succeed(EditorMessage.FailedCheckDesign({ reason: error.message })),
          }),
        );
    }),
  );

  /** The Command over diagnostics and outputs given in place of the checker and the program, which it answers every design with, the outputs only where the design is run, for a test. */
  static readonly layerTest = (
    diagnostics: Diagnostics.Diagnostics,
    outputs: Diagnostics.Outputs = {},
  ) =>
    this.toLayer(({ run }) =>
      Effect.succeed(
        EditorMessage.SucceededCheckDesign({ diagnostics, outputs: run ? outputs : null }),
      ),
    );

  /** The Command over diagnostics given in place of the checker, whose every run is at fault for a reason, as a run that differs from the kernel of Lean is, for a test. */
  static readonly layerFaulted = (diagnostics: Diagnostics.Diagnostics, fault: string) =>
    this.toLayer(({ run }) =>
      Effect.succeed(
        run
          ? EditorMessage.FaultedRunDesign({ diagnostics, fault })
          : EditorMessage.SucceededCheckDesign({ diagnostics, outputs: null }),
      ),
    );
}

/** The Command that has a checker give the program of a design and the test of the program, or the package of a library: it posts the design file to `/design/program`, named as a check names it, and gives the browser the program and its test to keep as `<module>.ts` and `<module>.test.ts`, or the files of the package archived under its folder as `<Name>.zip`, which the browser saves where the person keeps downloads; or says why the checker gave none, the diagnostics where it answers 422, as Lean refuses the design. It reaches the checker through the HTTP client of Effect, so that a test gives it answers of its own. */
export class ExportProgram extends Command.Service<ExportProgram>()('editor/ExportProgram', {
  args: { design: Design.Design, file: Schema.NullOr(Schema.String) },
  success: EditorMessage,
}) {
  /** The Command over the HTTP client of Effect and the downloads of the browser. */
  static readonly layer = this.toLayer(
    Effect.gen(function* () {
      const client = yield* HttpClient.HttpClient;
      return ({ design, file }: { design: Design.Design; file: string | null }) =>
        Schema.encodeEffect(Design.DesignJson)(design).pipe(
          Effect.flatMap((json) => client.execute(postOf('/design/program', json, file))),
          Effect.flatMap((response) =>
            response.status === 422
              ? HttpClientResponse.schemaBodyJson(Diagnostics.ProgramRefused)(response).pipe(
                  Effect.map(({ diagnostics }): EditorMessage =>
                    EditorMessage.RefusedExportProgram({ diagnostics }),
                  ),
                )
              : HttpClientResponse.filterStatusOk(response).pipe(
                  Effect.flatMap(
                    HttpClientResponse.schemaBodyJson(
                      Schema.Union([Diagnostics.Program, Diagnostics.PackageFiles]),
                    ),
                  ),
                  Effect.flatMap((answer) => {
                    // The program of a design and its test, or the package of a library, archived under the folder of the package as one ZIP file, as a download is one file.
                    const files =
                      'files' in answer
                        ? [
                            new File(
                              [
                                Zip.zipOf(
                                  answer.files.map(({ path, text }) => ({
                                    path: `${answer.name}/${path}`,
                                    text,
                                  })),
                                ),
                              ],
                              `${answer.name}.zip`,
                              { type: 'application/zip' },
                            ),
                          ]
                        : [
                            new File([answer.program], `${answer.module}.ts`, {
                              type: 'text/typescript',
                            }),
                            ...(answer.test === null
                              ? []
                              : [
                                  new File([answer.test], `${answer.module}.test.ts`, {
                                    type: 'text/typescript',
                                  }),
                                ]),
                          ];
                    return Effect.forEach(files, (exported) => HtmlFiles.download(exported), {
                      discard: true,
                    }).pipe(
                      Effect.as<EditorMessage>(
                        EditorMessage.ExportedProgram({ files: files.map(({ name }) => name) }),
                      ),
                    );
                  }),
                ),
          ),
          Effect.catch((error) =>
            Effect.succeed<EditorMessage>(
              EditorMessage.FailedExportProgram({ reason: error.message }),
            ),
          ),
        );
    }),
  );

  /** The Command over a message given in place of the checker, which it answers every design with, for a test. */
  static readonly layerTest = (message: EditorMessage) =>
    this.toLayer(() => Effect.succeed(message));
}

/** The Command that has a checker give the package of a library for its preview: it posts the design file of a text to `/design/program`, as Export package does, and says what came back, the files of the package, the refusals of Lean where it answers 422, or what failed, with the text asked for, so that an answer to a design since changed is told apart. It reaches the checker through the HTTP client of Effect, so that a test gives it answers of its own. */
export class PreviewPackage extends Command.Service<PreviewPackage>()('editor/PreviewPackage', {
  args: { requested: Schema.String, file: Schema.NullOr(Schema.String) },
  success: EditorMessage,
}) {
  /** The Command over the HTTP client of Effect. */
  static readonly layer = this.toLayer(
    Effect.gen(function* () {
      const client = yield* HttpClient.HttpClient;
      return ({ requested, file }: { requested: string; file: string | null }) =>
        client.execute(postOf('/design/program', requested, file)).pipe(
          Effect.flatMap((response) =>
            response.status === 422
              ? HttpClientResponse.schemaBodyJson(Diagnostics.ProgramRefused)(response).pipe(
                  Effect.map(({ diagnostics }) =>
                    EditorMessage.AnsweredPackagePreview({
                      requested,
                      files: null,
                      refusals: diagnostics.refusals.map(({ message }) => message),
                    }),
                  ),
                )
              : HttpClientResponse.filterStatusOk(response).pipe(
                  Effect.flatMap(HttpClientResponse.schemaBodyJson(Diagnostics.PackageFiles)),
                  Effect.map(({ files }) =>
                    EditorMessage.AnsweredPackagePreview({ requested, files, refusals: [] }),
                  ),
                ),
          ),
          Effect.catch((error) =>
            Effect.succeed(
              EditorMessage.AnsweredPackagePreview({
                requested,
                files: null,
                refusals: [`The preview failed: ${error.message}`],
              }),
            ),
          ),
        );
    }),
  );

  /** The Command over a message given in place of the checker, which it answers every design with, for a test. */
  static readonly layerTest = (message: EditorMessage) =>
    this.toLayer(() => Effect.succeed(message));
}

/** How long the design rests unchanged before the open preview of its package asks Lean anew, so that a drag or a name being typed asks once, as it ends. */
export const previewRest = Duration.millis(600);

/** The text of the design file of a design, which the preview of its package asks Lean for and tells a design that changed by, none where it cannot be written. */
export const requestOf = (design: Design.Design): string | null =>
  Exit.match(Design.toJson(design), { onSuccess: (text) => text, onFailure: () => null });

/**
 * The file a preview shows of the files Lean gave: the one chosen while the package still holds it, else the first module of the source but its tests, else the first file.
 *
 * @param files The files of the package.
 * @param chosen The path of the file chosen before, if one was.
 */
export const chosenOf = (
  files: ReadonlyArray<{ readonly path: string }>,
  chosen: string | null,
): string | null =>
  files.some((file) => file.path === chosen)
    ? chosen
    : (files.find((file) => file.path.startsWith('src/') && !file.path.endsWith('.test.ts'))
        ?.path ??
      files[0]?.path ??
      null);

/** What the notification of an export that runs says. */
const exportingText = 'Exporting the program. Lean checks the design first.';

/** The model without the notification of an export that runs, which its outcome takes the place of. */
const exported = (model: EditorModel): EditorModel => ({
  ...model,
  toasts: model.toasts.filter((toast) => toast.text !== exportingText),
});

/** The update of the check: a check or a run asked for and stopped, its outcome, its problems stepped through, the program exported, and what the checker offers. */
export const checkUpdate = {
  // The run is given up: its request is interrupted, and the check it was making forgotten.
  ClickedStop: EditorDef.update('ClickedStop', ($) =>
    $.model.check?._tag !== 'Checking'
      ? $.model
      : $.evolve({ check: null, ...withToast($.model, 'success', 'Stopped the run.') }).run(
          Command.interrupt(CheckDesign),
        ),
  ),
  ClickedProblems: EditorDef.update('ClickedProblems', ($) => withProblem($.model)),
  // The design as it stands goes to the checker; a check still running is left to finish, as the button waits for it.
  ClickedCheck: EditorDef.update('ClickedCheck', ($) =>
    $.model.check?._tag === 'Checking'
      ? $.model
      : $.evolve({ check: { _tag: 'Checking', design: $.model.design, run: false } }).run(
          CheckDesign.make({
            design: $.model.design,
            run: false,
            file: $.model.file?.name ?? null,
          }),
        ),
  ),
  // The design as it stands goes to the checker and its program runs where Lean accepts it; a check still running is left to finish, as the button waits for it, and a design with no box has nothing to run.
  ClickedRun: EditorDef.update('ClickedRun', ($) =>
    $.model.check?._tag === 'Checking' || $.model.design.boxes.length === 0
      ? $.model
      : $.evolve({ check: { _tag: 'Checking', design: $.model.design, run: true } }).run(
          CheckDesign.make({
            design: $.model.design,
            run: true,
            file: $.model.file?.name ?? null,
          }),
        ),
  ),
  // The outcome belongs to the design being checked, the one check that runs at a time; no problem is stepped to yet. A run says how it went in a notification: that the program ran, or that Lean refuses the design, with the action that steps to its problems.
  SucceededCheckDesign: EditorDef.update('SucceededCheckDesign', ($, { diagnostics, outputs }) =>
    $.model.check?._tag !== 'Checking'
      ? $.model
      : $.evolve({
          check: { _tag: 'Checked', design: $.model.check.design, diagnostics, outputs },
          problem: null,
          ...(!$.model.check.run
            ? {}
            : diagnostics.accepted
              ? withToast(
                  $.model,
                  'success',
                  'Ran the design. The inspector shows what every stream gave.',
                )
              : withToast(
                  $.model,
                  'error',
                  `Lean refuses the design: ${diagnostics.refusals.length} ${diagnostics.refusals.length === 1 ? 'problem' : 'problems'}.`,
                  'problems',
                )),
        }),
  ),
  // A run that differs from the kernel of Lean is a fault of the program: the diagnostics stand, as Lean accepts the design, and no output is shown, only the fault in a notification that stays.
  FaultedRunDesign: EditorDef.update('FaultedRunDesign', ($, { diagnostics, fault }) =>
    $.model.check?._tag !== 'Checking'
      ? $.model
      : $.evolve({
          check: { _tag: 'Checked', design: $.model.check.design, diagnostics, outputs: null },
          problem: null,
          ...withToast($.model, 'error', `The program of the design is at fault: ${fault}`),
        }),
  ),
  FailedCheckDesign: EditorDef.update('FailedCheckDesign', ($, { reason }) =>
    $.model.check?._tag !== 'Checking'
      ? $.model
      : $.evolve({
          check: { _tag: 'Failed', design: $.model.check.design, reason },
          ...withToast(
            $.model,
            'error',
            `The ${$.model.check.run ? 'run' : 'check'} failed: ${reason}`,
          ),
        }),
  ),
  // The design as it stands goes to the checker for its program, or a library for its package, the menu closes, and a notification says at once that the export runs, as Lean checks the design first, which takes seconds; a design with no box that is no library has nothing to export, a checker that gives none is not asked, and an export still running is left to finish.
  ClickedExport: EditorDef.update('ClickedExport', ($) =>
    !isProgramOffered($.model) || !isExportable($.model.design) || $.model.exporting
      ? $.evolve({ fileMenu: false })
      : $.evolve({
          fileMenu: false,
          exporting: true,
          ...withToast($.model, 'success', exportingText),
        }).run(ExportProgram.make({ design: $.model.design, file: $.model.file?.name ?? null })),
  ),
  ExportedProgram: EditorDef.update('ExportedProgram', ($, { files }) =>
    $.evolve({
      exporting: false,
      ...withToast(exported($.model), 'success', `Exported ${files.join(' and ')}.`),
    }),
  ),
  // A design Lean refuses has no program: its diagnostics stand as a check of the design as it stands would give them, unless a check runs, and the notification steps to the problems.
  RefusedExportProgram: EditorDef.update('RefusedExportProgram', ($, { diagnostics }) =>
    $.evolve({
      exporting: false,
      ...($.model.check?._tag === 'Checking'
        ? {}
        : {
            check: {
              _tag: 'Checked' as const,
              design: $.model.design,
              diagnostics,
              outputs: null,
            },
            problem: null,
          }),
      ...withToast(
        exported($.model),
        'error',
        `Lean gives the design no program: ${diagnostics.refusals.length} ${diagnostics.refusals.length === 1 ? 'problem' : 'problems'}.`,
        'problems',
      ),
    }),
  ),
  FailedExportProgram: EditorDef.update('FailedExportProgram', ($, { reason }) =>
    $.evolve({
      exporting: false,
      ...withToast(exported($.model), 'error', `The export failed: ${reason}`),
    }),
  ),
  // The preview of the package opens in the inspector, unfolded, in place of the outline, nothing selected, so that it is in sight, and asks Lean for the package of the design as it stands; an open preview stays as it is, and a design that is no library, or a checker that gives no program, has none.
  ClickedViewPackage: EditorDef.update('ClickedViewPackage', ($) => {
    const requested = requestOf($.model.design);
    if (
      !isProgramOffered($.model) ||
      $.model.design.package?.kind !== 'library' ||
      requested === null
    )
      return $.evolve({ fileMenu: false });
    if ($.model.preview !== null)
      return $.evolve({ fileMenu: false, inspectorFolded: false, ...selecting(null) });
    return $.evolve({
      fileMenu: false,
      inspectorFolded: false,
      ...selecting(null),
      preview: {
        requested,
        files: [],
        changed: [],
        chosen: null,
        folded: [],
        loading: true,
        refusals: [],
      },
    }).run(PreviewPackage.make({ requested, file: $.model.file?.name ?? null }));
  }),
  // The design rested at a text the preview has not asked for: it asks anew, what it last gave staying in sight until the answer comes.
  RestedDesign: EditorDef.update('RestedDesign', ($) => {
    const preview = $.model.preview;
    const requested = requestOf($.model.design);
    if (preview === null || requested === null || requested === preview.requested) return $.model;
    return $.evolve({ preview: { ...preview, requested, loading: true } }).run(
      PreviewPackage.make({ requested, file: $.model.file?.name ?? null }),
    );
  }),
  // The answer of Lean to the text the preview last asked for: its files, those it added or whose text it changed marked, the file chosen kept where the package still holds it; or why it gave none, the files before staying in sight. An answer to a text asked for before is dropped, as another is awaited.
  AnsweredPackagePreview: EditorDef.update(
    'AnsweredPackagePreview',
    ($, { requested, files, refusals }) => {
      const preview = $.model.preview;
      if (preview === null || requested !== preview.requested) return $.model;
      if (files === null) return $.evolve({ preview: { ...preview, loading: false, refusals } });
      const before = new Map(preview.files.map(({ path, text }) => [path, text]));
      return $.evolve({
        preview: {
          ...preview,
          files,
          changed:
            preview.files.length === 0
              ? []
              : files.filter(({ path, text }) => before.get(path) !== text).map(({ path }) => path),
          chosen: chosenOf(files, preview.chosen),
          loading: false,
          refusals: [],
        },
      });
    },
  ),
  ChosePreviewFile: EditorDef.update('ChosePreviewFile', ($, { path }) =>
    $.model.preview === null
      ? $.model
      : $.evolve({ preview: { ...$.model.preview, chosen: path } }),
  ),
  ToggledPreviewFolder: EditorDef.update('ToggledPreviewFolder', ($, { path }) =>
    $.model.preview === null
      ? $.model
      : $.evolve({
          preview: {
            ...$.model.preview,
            folded: $.model.preview.folded.includes(path)
              ? $.model.preview.folded.filter((each) => each !== path)
              : [...$.model.preview.folded, path],
          },
        }),
  ),
  ClosedPreview: EditorDef.update('ClosedPreview', ($) => $.evolve({ preview: null })),
  // The editor offers what the checker offers where the checker holds the image the palette was written from; a checker of another image checks against another theory, so the editor offers nothing of it and says why in a notification that stays.
  AnsweredCapabilities: EditorDef.update('AnsweredCapabilities', ($, { offer }) =>
    offer === null
      ? $.evolve({ capabilities: null })
      : offer.image === Palette.image
        ? $.evolve({ capabilities: offer })
        : $.evolve({
            capabilities: null,
            ...withToast(
              $.model,
              'error',
              `The checker holds another image of the theory, ${offer.image}, than the palette was written from, ${Palette.image}, so the design cannot be checked until the two are deployed together.`,
            ),
          }),
  ),
};
