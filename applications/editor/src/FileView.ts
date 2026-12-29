import * as stylex from '@stylexjs/stylex';
import { Cause, Exit, Option } from 'effect';
import { Button, Checkbox, RadioGroup } from 'effect/ui/kit';

import * as Design from '#src/Design';
import * as Distribution from '#src/Distribution';
import {
  EditorDef,
  EditorMessage,
  type EditorModel,
  exportsOf,
  isExportable,
  isProgramOffered,
  isRunOffered,
  isStarting,
} from '#src/EditorDefinition';
import * as Examples from '#src/Examples';
import * as Glyph from '#src/Glyph';
import { menuItems } from '#src/MenuView';
import { draftField } from '#src/PropertiesView';
import * as Repositories from '#src/Repositories';
import { Scheme } from '#src/Scheme';
import { styled } from '#src/Styled';
import { common, icon, keysOf } from '#src/ViewParts';

/** The styles of the menu of the design file and of the dialogs. Every length and color comes from `stylex.env`, which the Vite config works out with Falkara Presentation. */
const styles = stylex.create({
  // A dialog over the editor: a raised card in the middle of the window, as tall as its content and no taller than the window, over the editor dimmed.
  dialog: {
    width: 'min(44rem, calc(100vw - 2rem))',
    maxHeight: 'calc(100vh - 4rem)',
    padding: 0,
    borderWidth: 0,
    borderRadius: stylex.env.space.oneAndHalf,
    backgroundColor: stylex.env.color.raised,
    boxShadow: `inset 0 0 0 1px color-mix(in oklch, ${stylex.env.color.border} 40%, transparent), 0 24px 64px color-mix(in oklch, black 35%, transparent)`,
    color: stylex.env.color.text,
    '::backdrop': {
      backgroundColor: 'color-mix(in oklch, black 40%, transparent)',
    },
  },
  dialogHead: {
    position: 'sticky',
    insetBlockStart: 0,
    display: 'flex',
    alignItems: 'center',
    gap: stylex.env.space.one,
    paddingBlock: stylex.env.space.oneAndHalf,
    paddingInline: stylex.env.space.two,
    backgroundColor: stylex.env.color.raised,
  },
  // The text of the design file in its dialog, as tall as the window leaves under the head of the dialog, on the raised surface of the dialog, where the colors of its syntax are verified.
  dialogCode: {
    maxBlockSize: 'calc(100vh - 12rem)',
    marginBlock: 0,
    marginInline: stylex.env.space.two,
    marginBlockEnd: stylex.env.space.two,
    backgroundColor: stylex.env.color.raised,
    boxShadow: `inset 0 0 0 1px color-mix(in oklch, ${stylex.env.color.border} 35%, transparent)`,
  },
  // A line of the text of the design file, its number in a gutter that is not selected with it.
  codeLine: {
    display: 'block',
  },
  gutter: {
    display: 'inline-block',
    width: '3ch',
    marginInlineEnd: stylex.env.space.two,
    color: stylex.env.color.mutedText,
    textAlign: 'end',
    userSelect: 'none',
  },
  syntaxKey: {
    color: stylex.env.color.text,
    fontWeight: 600,
  },
  // A string and a number of the file in ink, as the interface keeps its hues for the mathematics; a key stands apart by its weight and the punctuation by the quieter text.
  syntaxString: {
    color: stylex.env.color.text,
  },
  syntaxNumber: {
    color: stylex.env.color.text,
  },
  // The sheet of the keys in groups, side by side where the dialog is wide enough.
  sheet: {
    display: 'grid',
    gridTemplateColumns: 'repeat(auto-fit, minmax(18rem, 1fr))',
    gap: stylex.env.space.three,
    paddingBlockEnd: stylex.env.space.three,
    paddingInline: stylex.env.space.two,
  },
  sheetGroup: {
    minWidth: 0,
  },
  sheetList: {
    display: 'grid',
    gridTemplateColumns: 'auto 1fr',
    gap: `${stylex.env.space.half} ${stylex.env.space.oneAndHalf}`,
    marginBlock: stylex.env.space.one,
    fontSize: stylex.env.fontSize.small,
  },
  sheetKeys: {
    whiteSpace: 'nowrap',
  },
  sheetWhat: {
    margin: 0,
  },
  // The menu of the file, fixed under its button, its end at the end of the button, anchored to it by CSS anchor positioning, so that no panel that clips clips it; laid out and unseen while it is closed.
  fileMenu: {
    position: 'fixed',
    insetBlockStart: `calc(anchor(bottom) + ${stylex.env.space.half})`,
    insetInlineEnd: 'anchor(right)',
    zIndex: 5,
  },
  closedMenu: {
    display: 'none',
  },
  // The dialog of the package, narrower than the others, as it holds a short form.
  // The properties of the package in the inspector, its fields one under another, in the lines of every other view of the inspector.
  // The title of the properties of the package: the glyph of a package and its name on one line.
  packageTitle: {
    display: 'flex',
    alignItems: 'center',
    gap: stylex.env.space.one,
  },
  // The name in the title, cut with an ellipsis where the inspector is too narrow for it.
  packageName: {
    minWidth: 0,
    overflow: 'hidden',
    textOverflow: 'ellipsis',
    whiteSpace: 'nowrap',
  },
  packageForm: {
    display: 'grid',
    gap: stylex.env.space.two,
    marginBlockStart: stylex.env.space.two,
  },
  // The modules of a library and the declarations they export, a list that scrolls within the dialog where it outgrows a third of the window.
  exports: {
    display: 'grid',
    gap: stylex.env.space.one,
    maxHeight: '33vh',
    overflowY: 'auto',
  },
  exportModule: {
    display: 'grid',
    gap: stylex.env.space.half,
  },
  // The path of a module, in the mono, as every path is.
  exportPath: {
    marginBlock: 0,
    fontFamily: stylex.env.font.mono,
    fontSize: stylex.env.fontSize.small,
    fontWeight: 600,
  },
  exportRow: {
    display: 'grid',
    gap: stylex.env.space.half,
    paddingInlineStart: stylex.env.space.oneAndHalf,
    minWidth: 0,
  },
  // The names a package exports a declaration by, in the mono, as they are typed.
  exportNames: {
    fontFamily: stylex.env.font.mono,
    fontSize: stylex.env.fontSize.small,
  },
  // The signature of a declaration, in the quieter mono, wrapped anywhere, as it is one long line of code.
  exportSignature: {
    color: stylex.env.color.mutedText,
    fontFamily: stylex.env.font.mono,
    fontSize: stylex.env.fontSize.small,
    overflowWrap: 'anywhere',
  },
  // A field of the form, its label above it.
  packageField: {
    display: 'grid',
    gap: stylex.env.space.half,
    minWidth: 0,
    marginInline: 0,
    padding: 0,
    borderWidth: 0,
  },
  // The label of a field, quiet and small, as every label of the inspector is.
  packageLabel: {
    marginBlock: 0,
    padding: 0,
    color: stylex.env.color.mutedText,
    fontSize: stylex.env.fontSize.small,
    fontWeight: 600,
  },
  // A way to ship, a row of its radio and its words, the whole row the target, washed under the pointer.
  kindOption: {
    display: 'grid',
    gridTemplateColumns: 'auto 1fr',
    columnGap: stylex.env.space.one,
    alignItems: 'start',
    paddingBlock: stylex.env.space.half,
    paddingInline: stylex.env.space.one,
    borderRadius: stylex.env.space.one,
    backgroundColor: { default: 'transparent', ':hover': stylex.env.color.wash },
    cursor: 'pointer',
  },
  // A radio is a field: a circle sunk into the surface, edged by the border, with a ring of the accent under the keyboard's focus; picked, it is edged by the accent with its dot in the accent.
  radio: {
    display: 'grid',
    placeItems: 'center',
    boxSizing: 'border-box',
    width: 18,
    height: 18,
    marginBlockStart: 2,
    padding: 0,
    borderWidth: 1,
    borderStyle: 'solid',
    borderColor: {
      default: stylex.env.color.border,
      ':is([data-checked])': stylex.env.color.accent,
    },
    borderRadius: '50%',
    backgroundColor: stylex.env.color.ground,
    cursor: 'pointer',
    outlineColor: stylex.env.color.accent,
    outlineOffset: 2,
    outlineStyle: { default: 'none', ':focus-visible': 'solid' },
    outlineWidth: 2,
  },
  // The targets of a destination, one under another below its words, clear of its tick.
  targets: {
    display: 'grid',
    paddingInlineStart: `calc(18px + ${stylex.env.space.one})`,
  },
  // A box to tick for a destination, as a field: a square sunk into the surface, edged by the border, filled with the accent and its tick in the ground while ticked.
  checkbox: {
    display: 'grid',
    placeItems: 'center',
    boxSizing: 'border-box',
    width: 18,
    height: 18,
    marginBlockStart: 2,
    padding: 0,
    borderWidth: 1,
    borderStyle: 'solid',
    borderColor: {
      default: stylex.env.color.border,
      ':is([data-checked])': stylex.env.color.accent,
    },
    borderRadius: stylex.env.space.half,
    backgroundColor: {
      default: stylex.env.color.ground,
      ':is([data-checked])': stylex.env.color.accent,
    },
    color: stylex.env.color.ground,
    cursor: 'pointer',
    outlineColor: stylex.env.color.accent,
    outlineOffset: 2,
    outlineStyle: { default: 'none', ':focus-visible': 'solid' },
    outlineWidth: 2,
  },
  radioDot: {
    width: 8,
    height: 8,
    borderRadius: '50%',
    backgroundColor: stylex.env.color.accent,
  },
  kindWords: {
    display: 'grid',
    gap: 2,
  },
  // The actions of the dialog in a row at its end, the removal apart at its start.
  packageActions: {
    display: 'flex',
    flexWrap: 'wrap',
    gap: stylex.env.space.one,
    marginBlockStart: stylex.env.space.one,
  },
  // The removal of the package, said in the danger, on nothing until the pointer is over it.
  removal: {
    backgroundColor: { default: 'transparent', ':hover': stylex.env.color.wash },
    boxShadow: `inset 0 0 0 1px ${stylex.env.color.danger}`,
    color: stylex.env.color.danger,
  },
  // The text of the design file as it is written, every line whole: a line longer than the panel scrolls rather than break within a name or a number, and a file longer than the block scrolls within it.
  json: {
    maxBlockSize: '24rem',
    marginBlock: stylex.env.space.one,
    padding: stylex.env.space.oneAndHalf,
    overflow: 'auto',
    borderRadius: stylex.env.space.one,
    backgroundColor: stylex.env.color.ground,
    fontFamily: stylex.env.font.mono,
    fontVariantNumeric: 'tabular-nums',
    fontSize: stylex.env.fontSize.small,
    whiteSpace: 'pre',
    tabSize: 2,
  },
});

/**
 * The menu of the design file, which on the start screen lies under the button of the theme of its top row and holds the theme alone: a new design, which brings back the start screen, open a file, open from each provider of repositories offered, as its source on the start screen does, open an example, each titled by what it computes, save, copy as JSON, view JSON, the canvas cleared, the sheet of the keys, and the theme, the switch of the color scheme, a component of its own whose tick marks the scheme chosen. It lies under its button, at the end of the header of the inspector, or of the chip of the file on the canvas while the inspector is folded, anchored to it by CSS anchor positioning. It is laid out while closed, unseen, so that the switch it holds keeps setting the scheme on the document.
 */
export const fileMenu = EditorDef.fragment((h, model: EditorModel) => {
  const shortcuts = {
    label: 'Keyboard shortcuts',
    keys: '?',
    message: EditorMessage.ChoseFileItem({ item: 'shortcuts' }),
  };
  const starting = isStarting(model);
  return styled(
    h.div.attrs({ role: 'menu', 'aria-label': starting ? 'Theme' : 'File' }),
    common.menu,
    styles.fileMenu,
    !model.fileMenu && styles.closedMenu,
  )
    .style({ positionAnchor: '--file' })
    .on('pointerdown', () => undefined)
    .on('click', () => undefined)
    .on('dblclick', () => undefined)
    .children(
      menuItems(
        h,
        starting
          ? []
          : [
              {
                label: 'New design',
                keys: '',
                message: EditorMessage.ChoseFileItem({ item: 'new' }),
              },
              {
                label: 'Open…',
                keys: '⌘O',
                message: EditorMessage.ChoseFileItem({ item: 'open' }),
              },
              ...model.sources.map((provider) => ({
                label: `Open from ${Repositories.titleOf(provider)}…`,
                keys: '',
                message: EditorMessage.ClickedSource({ provider }),
              })),
              ...Examples.examples.map(({ name, title, description }, index) => ({
                label: title,
                keys: '',
                message: EditorMessage.ChoseExample({ name }),
                description,
                ...(index === 0 ? { heading: 'Open example' } : {}),
              })),
              {
                label: 'Save',
                keys: '⌘S',
                message: EditorMessage.ChoseFileItem({ item: 'save' }),
                divided: true,
              },
              {
                label: 'Package…',
                keys: '',
                message: EditorMessage.ChoseFileItem({ item: 'package' }),
              },
              ...(isProgramOffered(model)
                ? [
                    {
                      label: model.exporting
                        ? 'Exporting…'
                        : model.design.package?.kind === 'library'
                          ? 'Export package'
                          : 'Export program',
                      keys: '',
                      message: EditorMessage.ClickedExport(),
                      disabled: !isExportable(model.design) || model.exporting,
                      description:
                        model.design.package?.kind === 'library'
                          ? 'The package of the library as a ZIP file, checked by Lean'
                          : 'The program of Effect and its test, checked by Lean',
                    },
                    // The package of a library in the inspector, which Lean writes anew as the design rests.
                    ...(model.design.package?.kind === 'library'
                      ? [
                          {
                            label: 'View package',
                            keys: '',
                            message: EditorMessage.ClickedViewPackage(),
                            description: 'Its files in the inspector, written anew as you edit',
                          },
                        ]
                      : []),
                  ]
                : []),
              {
                label: 'Copy as JSON',
                keys: '',
                message: EditorMessage.ChoseFileItem({ item: 'copy' }),
              },
              {
                label: 'View JSON',
                keys: '',
                message: EditorMessage.ChoseFileItem({ item: 'json' }),
              },
              {
                label: 'Clear canvas',
                keys: '',
                message: EditorMessage.ClickedClear(),
                disabled: model.design.boxes.length === 0,
                danger: true,
              },
              shortcuts,
            ],
        true,
      ),
      Scheme(h, {
        key: 'scheme',
        props: {},
        onEmit: { ChoseScheme: () => EditorMessage.ChoseTheme() },
      }),
    );
});

/** The button of the menu of the design file, the anchor the menu lies under but while the start screen shows, whose own button the menu lies under then. */
export const fileMenuButton = EditorDef.fragment((h, model: EditorModel) =>
  styled(
    Button(h, { element: h.button.key('menu'), onPress: EditorMessage.ClickedFileMenu() })
      .attrs({
        'aria-label': 'File',
        'aria-haspopup': 'menu',
        'aria-expanded': model.fileMenu ? 'true' : 'false',
        title: 'File and theme',
      })
      .style({ anchorName: isStarting(model) ? 'none' : '--file' }),
    common.button,
    common.square,
    common.flat,
  ).children(icon(h, Glyph.controls.more)),
);

/** The text of a design file as it is written, a line at a time, each token in the color of its kind: a key in the text, a string in its green, a number or a literal in its amber, and the punctuation quieter. */
const highlighted = EditorDef.fragment((h, line: string) =>
  [
    ...line.matchAll(
      /("(?:[^"\\]|\\.)*")(\s*:)?|(-?\d+(?:\.\d+)?(?:[eE][+-]?\d+)?|true|false|null)|([{}[\],:])|(\s+)/g,
    ),
  ].flatMap(([token, string, colon, literal, punctuation], index) =>
    string !== undefined
      ? colon !== undefined
        ? [
            styled(h.span.key(`${index}`), styles.syntaxKey).children(string),
            styled(h.span.key(`${index}:`), common.quiet).children(colon),
          ]
        : [styled(h.span.key(`${index}`), styles.syntaxString).children(string)]
      : literal !== undefined
        ? [styled(h.span.key(`${index}`), styles.syntaxNumber).children(literal)]
        : punctuation !== undefined
          ? [styled(h.span.key(`${index}`), common.quiet).children(punctuation)]
          : [styled(h.span.key(`${index}`), common.keep).children(token)],
  ),
);

/** The ways a package ships, each with its title and a sentence of what it means, as the dialog of the package offers them. */
const packageKinds: ReadonlyArray<{
  readonly value: (typeof Design.packageKinds)[number];
  readonly title: string;
  readonly description: string;
}> = [
  { value: 'library', title: 'Library', description: 'Other packages import it.' },
  {
    value: 'application',
    title: 'Application',
    description: 'It is installed and run as a command.',
  },
];

/** The exports of a library in the dialog of its package, which the theory states and the dialog shows alone: the target whose package they are shown in, one of its targets, and every module with the declarations it exports, each by the names its package exports it by and its signature there; nothing where the diagnostics of the design give no export. */
const exportsSection = EditorDef.fragment((h, model: EditorModel) => {
  const modules = Object.entries(exportsOf(model));
  if (modules.length === 0) return [];
  return [
    styled(h.fieldset.key('exports'), styles.packageField).children(
      styled(h.legend, styles.packageLabel).children('Exports'),
      RadioGroup(h, {
        key: 'target',
        props: {
          value: model.exportTarget,
          items: Distribution.exportTargets.map(({ kind }) => ({ value: kind })),
        },
        onEmit: {
          Picked: ({ value }) =>
            EditorMessage.PickedExportTarget({
              target:
                Distribution.exportTargets.find((target) => target.kind === value)?.kind ??
                'effect',
            }),
        },
        view: (group) =>
          group.root(h.div.attr('aria-label', 'Exports in')).children(
            Distribution.exportTargets.map(({ kind, title }) =>
              styled(h.label.key(kind), styles.kindOption).children(
                styled(
                  group.radio({ element: h.button.key(`${kind}:radio`), value: kind }),
                  styles.radio,
                )
                  .attrs({ 'aria-labelledby': `target-${kind}` })
                  .children(
                    Option.match(
                      Option.fromNullishOr(
                        group.indicator({ element: h.span.key(`${kind}:dot`), value: kind }),
                      ),
                      { onNone: () => [], onSome: (dot) => [styled(dot, styles.radioDot)] },
                    ),
                  ),
                h.span.attr('id', `target-${kind}`).children(title),
              ),
            ),
          ),
      }),
      styled(h.div, styles.exports).children(
        modules.map(([path, declarations]) =>
          styled(h.section.key(`module:${path}`), styles.exportModule).children(
            styled(h.h3, styles.exportPath).children(path),
            declarations.flatMap((declaration) =>
              Option.toArray(
                Option.map(
                  Option.fromNullishOr(Distribution.counterpartOf(declaration, model.exportTarget)),
                  (counterpart) =>
                    styled(h.div.key(`declaration:${declaration.declaration}`), styles.exportRow)
                      .attr('title', declaration.declaration)
                      .children(
                        styled(h.span, styles.exportNames).children(counterpart.names.join(', ')),
                        styled(h.code, styles.exportSignature).children(counterpart.signature),
                      ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  ];
});

/** The targets a place takes, one of which the package is written in there, a radio each. */
const targetsOfPlace = EditorDef.fragment((h, place: Design.Place, picked: Design.PackageTarget) =>
  RadioGroup(h, {
    key: `destination-target:${place}`,
    props: { value: picked, items: Design.targetsOf(place).map((value) => ({ value })) },
    onEmit: {
      Picked: ({ value }) =>
        EditorMessage.PickedDestinationTarget({
          place,
          target: Design.targetsOf(place).find((target) => target === value) ?? picked,
        }),
    },
    view: (group) =>
      styled(
        group.root(h.div.attr('aria-label', `Written for ${Distribution.placeTitles[place]} in`)),
        styles.targets,
      ).children(
        Design.targetsOf(place).map((target) =>
          styled(h.label.key(target), styles.kindOption).children(
            styled(
              group.radio({ element: h.button.key(`${target}:radio`), value: target }),
              styles.radio,
            )
              .attrs({ 'aria-labelledby': `destination-${place}-${target}` })
              .children(
                Option.match(
                  Option.fromNullishOr(
                    group.indicator({ element: h.span.key(`${target}:dot`), value: target }),
                  ),
                  { onNone: () => [], onSome: (dot) => [styled(dot, styles.radioDot)] },
                ),
              ),
            h.span
              .attr('id', `destination-${place}-${target}`)
              .children(Distribution.targetTitles[target]),
          ),
        ),
      ),
  }),
);

/** The properties of the package of the design, which the inspector shows while it is selected, each taken by the design as it changes, one step of the history, as every property is: the name of the package, a field taken by Enter or by focus leaving it, of any words, as it is the name of its node and what a registry takes for a name is a rule of its target; how the package ships, one of its ways; the places it goes to, each ticked or not and, while ticked, with the target it is written in there; the exports of a library in the target picked; and its removal. */
export const packageProperties = EditorDef.fragment(
  (h, model: EditorModel, chosen: Design.Package) => [
    // The glyph of a package before its name, as the header of its node on the canvas has it.
    styled(h.h2.key('title'), common.title, styles.packageTitle).children(
      icon(h, Glyph.controls.package),
      styled(h.span, styles.packageName).children(chosen.name),
    ),
    styled(h.p.key('kind'), common.kind).children(
      chosen.kind === 'library' ? 'Package, a library' : 'Package, an application',
    ),
    styled(h.div.key('package'), styles.packageForm).children(
      draftField(h, model, 'package:name', 'Name', chosen.name, { name: true }),
      RadioGroup(h, {
        key: 'kind',
        props: { value: chosen.kind, items: packageKinds.map(({ value }) => ({ value })) },
        onEmit: {
          Picked: ({ value }) =>
            EditorMessage.PickedPackageKind({
              kind: packageKinds.find((kind) => kind.value === value)?.value ?? 'library',
            }),
        },
        view: (group) =>
          styled(h.fieldset, styles.packageField).children(
            styled(h.legend, styles.packageLabel).children('Ships as'),
            group.root(h.div.attr('aria-label', 'Ships as')).children(
              packageKinds.map(({ value, title, description }) =>
                styled(h.label.key(value), styles.kindOption).children(
                  styled(
                    group.radio({ element: h.button.key(`${value}:radio`), value }),
                    styles.radio,
                  )
                    // Named by its title alone and described by its sentence, rather than named by the whole row.
                    .attrs({
                      'aria-labelledby': `package-${value}-title`,
                      'aria-describedby': `package-${value}`,
                    })
                    .children(
                      // The dot is drawn only in the radio picked, as the group mounts it there alone.
                      Option.match(
                        Option.fromNullishOr(
                          group.indicator({ element: h.span.key(`${value}:dot`), value }),
                        ),
                        { onNone: () => [], onSome: (dot) => [styled(dot, styles.radioDot)] },
                      ),
                    ),
                  styled(h.span, styles.kindWords).children(
                    h.span.attr('id', `package-${value}-title`).children(title),
                    styled(h.span.attr('id', `package-${value}`), common.hintText).children(
                      description,
                    ),
                  ),
                ),
              ),
            ),
          ),
      }),
      styled(h.fieldset, styles.packageField).children(
        styled(h.legend, styles.packageLabel).children('Goes to'),
        Design.Place.literals.flatMap((place) => {
          const taken = (chosen.destinations ?? []).find(
            (destination) => Design.placeOf(destination) === place,
          );
          return [
            styled(h.label.key(`destination:${place}`), styles.kindOption).children(
              Checkbox(h, {
                key: `destination:${place}`,
                props: { checked: taken !== undefined },
                onEmit: {
                  Toggled: ({ checked }) => EditorMessage.ToggledDestination({ place, checked }),
                },
                view: (checkbox) =>
                  styled(
                    checkbox.root(h.button).attrs({
                      'aria-labelledby': `destination-${place}-title`,
                      'aria-describedby': `destination-${place}`,
                    }),
                    styles.checkbox,
                  ).children(checkbox.checked ? icon(h, Glyph.controls.check) : []),
              }),
              styled(h.span, styles.kindWords).children(
                h.span
                  .attr('id', `destination-${place}-title`)
                  .children(Distribution.placeTitles[place]),
                styled(h.span.attr('id', `destination-${place}`), common.hintText).children(
                  place === 'files'
                    ? 'The package is written and published nowhere.'
                    : 'The registry publishes the package.',
                ),
              ),
            ),
            ...(taken === undefined ? [] : [targetsOfPlace(h, place, taken.target)]),
          ];
        }),
        (chosen.destinations ?? []).every((destination) => destination._tag === 'Files')
          ? [
              styled(h.p.key('unpublished'), common.hintText).children(
                'The package is never published.',
              ),
            ]
          : [],
      ),
      exportsSection(h, model),
      styled(h.div, styles.packageActions).children(
        styled(
          Button(h, {
            element: h.button.key('remove'),
            onPress: EditorMessage.RemovedPackage(),
          }),
          common.button,
          styles.removal,
        ).children('Remove package'),
      ),
    ),
  ],
);

/** The dialogs over the editor: the text of the design file, every line numbered and highlighted, with its copy; and the sheet of every key of the editor, by where it works. Each is a modal dialog, which Escape closes, as its button does. */
export const dialogs = EditorDef.fragment((h, model: EditorModel) => {
  const close = styled(
    Button(h, { element: h.button.key('close'), onPress: EditorMessage.ClosedDialog() }).attrs({
      'aria-label': 'Close',
      title: 'Close (Esc)',
    }),
    common.button,
    common.square,
    common.flat,
  ).children(icon(h, Glyph.controls.clear));
  const json = Exit.match(Design.toJson(model.design), {
    onSuccess: (text) => text,
    onFailure: (cause) => Cause.pretty(cause),
  });
  return [
    styled(
      h.dialog
        .key('json')
        .attrs({ 'aria-label': 'Design file as JSON' })
        .modal(model.dialog === 'json'),
      styles.dialog,
    )
      .on('cancel', EditorMessage.ClosedDialog())
      .children(
        styled(h.div, styles.dialogHead).children(
          styled(h.h2, common.title).children('Design file'),
          styled(h.span, common.kind, common.cut).children(model.file?.name ?? 'Untitled design'),
          styled(
            Button(h, { element: h.button.key('copy'), onPress: EditorMessage.ClickedCopy() }),
            common.button,
            common.pushEnd,
          ).children('Copy'),
          close,
        ),
        styled(
          h.pre.attrs({ role: 'group', tabindex: '0', 'aria-label': 'Design file' }),
          styles.json,
          styles.dialogCode,
        ).children(
          json
            .split('\n')
            .map((line, index) =>
              styled(h.span.key(`${index}`), styles.codeLine).children(
                styled(h.span.attr('aria-hidden', 'true'), styles.gutter).children(
                  String(index + 1),
                ),
                highlighted(h, line),
              ),
            ),
        ),
      ),
    styled(
      h.dialog
        .key('shortcuts')
        .attrs({ 'aria-label': 'Keyboard shortcuts' })
        .modal(model.dialog === 'shortcuts'),
      styles.dialog,
    )
      .on('cancel', EditorMessage.ClosedDialog())
      .children(
        styled(h.div, styles.dialogHead).children(
          styled(h.h2, common.title).children('Keyboard shortcuts'),
          styled(h.span, common.pushEnd),
          close,
        ),
        styled(h.div, styles.sheet).children(
          shortcutGroups.map(({ title, rows }) =>
            styled(h.section.key(title), styles.sheetGroup).children(
              styled(h.h3, common.subheading, common.hintText).children(title),
              styled(h.dl, styles.sheetList).children(
                // The keys of the check and of the run only where the canvas offers them.
                rows
                  .filter(
                    ([keys]) =>
                      (keys !== keysOf.check || model.capabilities?.check === true) &&
                      (keys !== keysOf.run || isRunOffered(model)),
                  )
                  .flatMap(([keys, what]) => [
                    styled(h.dt.key(`${keys}:keys`), styles.sheetKeys).children(
                      styled(h.kbd, common.keys).children(keys),
                    ),
                    styled(h.dd.key(`${keys}:what`), styles.sheetWhat).children(what),
                  ]),
              ),
            ),
          ),
        ),
      ),
  ];
});

/** Every key of the editor, by where it works, as the sheet of the keys lists them: the keys and what they do. */
const shortcutGroups: ReadonlyArray<{
  readonly title: string;
  readonly rows: ReadonlyArray<readonly [string, string]>;
}> = [
  {
    title: 'Palette',
    rows: [
      ['/  ⌘K', 'Search the primitives'],
      ['↑ ↓  Home End', 'Move between the groups and the rows'],
      ['← →', 'Fold and unfold a group'],
      ['Enter', 'Place the primitive in the middle of the view'],
      ['A–Z', 'Go to the next primitive of the letter'],
      ['P', 'Pin or unpin the primitive'],
      ['⌘B', 'Fold the palette'],
    ],
  },
  {
    title: 'Canvas',
    rows: [
      [keysOf.run, 'Run the design'],
      [keysOf.check, 'Check the design with Lean'],
      [`${keysOf.undo}  ${keysOf.redo}`, 'Undo and redo'],
      ['⌘C  ⌘V  ⌘D', 'Copy, paste at the pointer, duplicate'],
      ['⌘A', 'Select every box'],
      ['⌫', 'Delete what is selected'],
      ['Tab  ⇧Tab', 'Step through the boxes; with none selected, search to add one'],
      ['↑ ↓ ← →  ⇧', 'Move the selected boxes, by four steps with Shift'],
      ['Enter', 'Go into the ports of a box'],
      ['⇧F10', 'Open the menu of what is selected'],
      ['Esc', 'Close what is open, then clear the selection'],
      ['Space + drag', 'Pan the view'],
      [`${keysOf.zoomIn}  ${keysOf.zoomOut}  ${keysOf.actual}`, 'Zoom in, out, to 100%'],
      [`${keysOf.fit}  ${keysOf.selection}`, 'Fit the view to every box, to the selection'],
    ],
  },
  {
    title: 'Panel',
    rows: [
      ['⌘O', 'Open a design file'],
      ['⌘S', 'Save the design file'],
      ['?', 'Show these shortcuts'],
      ['⇧⌘B', 'Fold the inspector'],
      ['↑ ↓  Home End', 'Move between the rows of the outline'],
      ['← →', 'Fold and unfold the wires of a box'],
      ['Enter', 'Select the row on the canvas'],
      ['F2', 'Rename the box'],
      ['⌫', 'Delete the box or the wire'],
      ['Esc', 'Back to the outline'],
    ],
  },
];
