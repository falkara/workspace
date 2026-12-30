import * as Project from '@falkara/project';
import * as Naming from '@falkara/project/Naming';
import * as stylex from '@stylexjs/stylex';
import { Option, Result } from 'effect';
import { Html } from 'effect/ui/html';
import { Button, Checkbox, Field, Input, RadioGroup } from 'effect/ui/kit';

import {
  EditorDef,
  EditorMessage,
  type EditorModel,
  type NewProject,
  directoryOf,
  projectOf,
  refusalOf,
  repositoryOf,
} from '#src/EditorDefinition';
import * as Glyph from '#src/Glyph';
import { styled } from '#src/Styled';
import { common, icon } from '#src/ViewParts';

/** The field of the name of a new project, which takes the focus as the dialog opens. */
export const nameField = Html.ref('projectName', 'input');

/** The styles of the dialog of a new project. Every length and color comes from `stylex.env`, which the Vite config works out with Falkara Presentation. */
const styles = stylex.create({
  // A short form, narrower than the dialogs that hold a text.
  dialog: {
    width: 'min(34rem, calc(100vw - 2rem))',
  },
  form: {
    display: 'grid',
    gap: stylex.env.space.two,
    paddingInline: stylex.env.space.two,
    paddingBlockEnd: stylex.env.space.two,
  },
  // What is typed, a name, an account or a path, and what the server writes, in the mono.
  mono: {
    fontFamily: stylex.env.font.mono,
    fontSize: stylex.env.fontSize.small,
    overflowWrap: 'anywhere',
  },
  hint: {
    color: stylex.env.color.mutedText,
    fontSize: stylex.env.fontSize.small,
  },
  error: {
    marginBlock: 0,
    color: stylex.env.color.danger,
    fontSize: stylex.env.fontSize.small,
  },
  // What stopped the project, its lines as the program that failed wrote them, scrolling where they are many.
  failure: {
    maxHeight: '12rem',
    marginBlock: 0,
    overflowY: 'auto',
    overflowWrap: 'anywhere',
    whiteSpace: 'pre-wrap',
  },
  // The files the project would write, scrolling where they are many.
  files: {
    display: 'grid',
    gap: 2,
    maxHeight: '12rem',
    marginBlock: 0,
    padding: stylex.env.space.one,
    overflowY: 'auto',
    borderRadius: stylex.env.space.one,
    backgroundColor: stylex.env.color.ground,
    listStyle: 'none',
  },
  steps: {
    display: 'grid',
    gap: stylex.env.space.one,
    marginBlock: 0,
    padding: 0,
    listStyle: 'none',
  },
  step: {
    display: 'flex',
    alignItems: 'center',
    gap: stylex.env.space.one,
    minWidth: 0,
  },
  actions: {
    display: 'flex',
    flexWrap: 'wrap',
    justifyContent: 'flex-end',
    gap: stylex.env.space.one,
  },
});

/** A text of the form: its label above it, a hint under it, and why its text is refused, once there is one. */
const textField = EditorDef.fragment(
  (
    h,
    field: 'name' | 'owner' | 'directory',
    label: string,
    value: string,
    validate: (value: string) => Naming.Validated,
    hint: string,
    // Why GitHub takes no such text, which the check of the text alone cannot tell.
    refusal: string,
  ) => {
    // A field with nothing written yet is no mistake.
    const why =
      value === ''
        ? ''
        : Result.match(validate(value), {
            onSuccess: () => refusal,
            onFailure: (reason) => reason,
          });
    return Field(h, {
      key: field,
      props: { invalid: why !== '' },
      view: (control) =>
        styled(control.root(h.div), common.formField).children(
          styled(control.label(h.label), common.formLabel).children(label),
          styled(
            Input(h, {
              element: (field === 'name'
                ? control.control(h.input).ref(nameField)
                : control.control(h.input)
              ).attrs({ autocomplete: 'off', autocapitalize: 'off', spellcheck: 'false' }),
              props: { value },
              onUpdate: ({ value: written }) =>
                EditorMessage.UpdatedProjectText({ field, value: written }),
            }),
            common.control,
            styles.mono,
          ),
          styled(
            h.p.key('hint').attrs({ 'aria-live': 'polite' }),
            common.hintText,
            styles.hint,
          ).children(hint),
          Option.match(Option.fromNullishOr(control.error(h.p)), {
            onNone: () => [],
            onSome: (error) => [styled(error, styles.error).children(why)],
          }),
        ),
    });
  },
);

/** An option of the form, a box to tick with what it does. */
const optionField = EditorDef.fragment(
  (h, option: 'install' | 'force', checked: boolean, title: string, description: string) =>
    styled(h.label.key(option), common.option).children(
      Checkbox(h, {
        key: option,
        props: { checked },
        onEmit: {
          Toggled: ({ checked: ticked }) =>
            EditorMessage.ToggledProjectOption({ option, checked: ticked }),
        },
        view: (checkbox) =>
          styled(
            checkbox.root(h.button).attrs({
              'aria-labelledby': `project-${option}-title`,
              'aria-describedby': `project-${option}`,
            }),
            common.checkbox,
          ).children(checkbox.checked ? icon(h, Glyph.controls.check) : []),
      }),
      styled(h.span, common.optionWords).children(
        h.span.attr('id', `project-${option}-title`).children(title),
        styled(h.span.attr('id', `project-${option}`), common.hintText, styles.hint).children(
          description,
        ),
      ),
    ),
);

/** How the project ships, a radio for every kind, as the command line offers them. */
const kindField = EditorDef.fragment((h, picked: Project.Kind) =>
  RadioGroup(h, {
    key: 'project-kind',
    props: { value: picked, items: Project.kindChoices.map(({ value }) => ({ value })) },
    onEmit: {
      Picked: ({ value }) =>
        EditorMessage.PickedProjectKind({
          kind: Project.kinds.find((kind) => kind === value) ?? picked,
        }),
    },
    view: (group) =>
      styled(h.fieldset, common.formField).children(
        styled(h.legend, common.formLabel).children('How it ships'),
        group.root(h.div.attr('aria-label', 'How it ships')).children(
          Project.kindChoices.map(({ value, title, description }) =>
            styled(h.label.key(value), common.option).children(
              styled(group.radio({ element: h.button.key(`${value}:radio`), value }), common.radio)
                .attrs({
                  'aria-labelledby': `project-${value}-title`,
                  'aria-describedby': `project-${value}`,
                })
                .children(
                  Option.match(
                    Option.fromNullishOr(
                      group.indicator({ element: h.span.key(`${value}:dot`), value }),
                    ),
                    { onNone: () => [], onSome: (dot) => [styled(dot, common.radioDot)] },
                  ),
                ),
              styled(h.span, common.optionWords).children(
                h.span.attr('id', `project-${value}-title`).children(title),
                styled(
                  h.span.attr('id', `project-${value}`),
                  common.hintText,
                  styles.hint,
                ).children(description),
              ),
            ),
          ),
        ),
      ),
  }),
);

/** The steps of creating the project so far, the one under way with a turning ring, or with a warning where it was stopped. */
const stepList = EditorDef.fragment((h, steps: ReadonlyArray<Project.Step>, working: boolean) =>
  styled(h.ul.key('steps').attrs({ role: 'status', 'aria-label': 'Steps' }), styles.steps).children(
    steps.map(({ label, state }) =>
      styled(h.li.key(label), styles.step).children(
        state === 'done'
          ? icon(h, Glyph.controls.check)
          : working
            ? styled(h.span.attr('aria-hidden', 'true'), common.spinner)
            : icon(h, Glyph.controls.warning),
        h.span.children(label),
      ),
    ),
  ),
);

/** What the dialog says under the name: what the name is for, and once GitHub is asked, how it answers. */
const nameHint = (written: NewProject): string => {
  if (Option.isNone(repositoryOf(written))) return 'The repository takes the same name.';
  if (written.repository === null) return 'Asking GitHub about the name…';
  switch (written.repository._tag) {
    case 'Free':
      return 'Free on GitHub, as far as Git can see.';
    case 'Unanswered':
      return 'Git could not ask GitHub, and creating the project asks again.';
    default:
      return 'The repository takes the same name.';
  }
};

/** The answers of the dialog, the files the project would write once asked for, what stopped the last work, and the buttons that ask for the files and create the project, each dead until every answer is taken. */
const form = EditorDef.fragment((h, written: NewProject, location: string) => {
  const planning = written.work._tag === 'Planning';
  const idle = Option.isNone(projectOf(written)) || planning;
  const refused = idle || refusalOf(written) !== '';
  return [
    textField(
      h,
      'name',
      'Name',
      written.name,
      Naming.validateName,
      nameHint(written),
      refusalOf(written),
    ),
    textField(
      h,
      'owner',
      'Owner',
      written.owner,
      Naming.validateOwner,
      'The account of GitHub, a person or an organization.',
      '',
    ),
    textField(
      h,
      'directory',
      'Directory',
      directoryOf(written),
      Naming.validateDirectory,
      `From ${location}`,
      '',
    ),
    kindField(h, written.kind),
    styled(h.div.key('options'), common.formField).children(
      optionField(
        h,
        'install',
        written.install,
        'Install and create on GitHub',
        'Alchemy creates a private repository, and asks for the sign-in in the terminal that serves the editor.',
      ),
      optionField(
        h,
        'force',
        written.force,
        'Replace files',
        'Replaces files that are already in the directory.',
      ),
    ),
    written.planned === null
      ? []
      : [
          styled(
            h.ul.key('files').attrs({ 'aria-label': 'Files', tabindex: '0' }),
            styles.files,
            styles.mono,
          ).children(
            written.planned.map(({ path, replaces }) =>
              h.li.key(path).children(replaces ? `${path} (replaced)` : path),
            ),
          ),
        ],
    written.work._tag === 'Failed'
      ? [
          ...(written.work.steps.length === 0 ? [] : [stepList(h, written.work.steps, false)]),
          styled(
            h.p.key('failure').attrs({ role: 'alert' }),
            common.problem,
            styles.failure,
          ).children(written.work.reason),
        ]
      : [],
    styled(h.div.key('actions'), styles.actions).children(
      styled(
        Button(h, {
          element: h.button.key('plan'),
          props: { disabled: idle, focusableWhenDisabled: true },
          onPress: EditorMessage.ClickedPlanProject(),
        }).attrs({ title: 'Show the files it would write, and write none' }),
        common.button,
        common.flat,
        idle && common.inert,
      ).children(planning ? 'Listing files…' : 'Show files'),
      styled(
        Button(h, {
          element: h.button.key('create'),
          props: { disabled: refused, focusableWhenDisabled: true },
          onPress: EditorMessage.ClickedCreateProject(),
        }),
        common.button,
        refused && common.inert,
      ).children('Create project'),
    ),
  ];
});

/** The project as it is created and once it is: its steps, where Alchemy asks for the sign-in, and then where it lies and how to go on. */
const progress = EditorDef.fragment(
  (h, project: Project.Project, steps: ReadonlyArray<Project.Step>, working: boolean) => {
    const repository = `https://github.com/${project.owner}/${project.name}`;
    return [
      stepList(h, steps, working),
      working
        ? project.install
          ? [
              styled(h.p.key('terminal'), common.hintText, styles.hint).children(
                'Alchemy asks for the sign-in to GitHub in the terminal that serves the editor.',
              ),
            ]
          : []
        : [
            h.p
              .key('ready')
              .children(
                'Ready in ',
                styled(h.code, styles.mono).children(project.directory),
                '. ',
                project.install
                  ? h.a
                      .attrs({ href: repository, target: '_blank', rel: 'noreferrer' })
                      .children('Open it on GitHub')
                  : 'It is not on GitHub yet: run npm install there, then npm run deploy.',
              ),
          ],
      styled(h.div.key('actions'), styles.actions).children(
        styled(
          Button(h, {
            element: h.button.key('end'),
            onPress: working ? EditorMessage.ClickedStopProject() : EditorMessage.ClosedProject(),
          }),
          common.button,
        ).children(working ? 'Stop' : 'Done'),
      ),
    ];
  },
);

/** The dialog of a new project, a modal dialog with every answer of the command `falkara workspace create`, which Escape closes, as its button does, but while the project is being created. */
export const projectDialog = EditorDef.fragment((h, model: EditorModel) => {
  const written = model.newProject;
  const work = written?.work;
  return styled(
    h.dialog
      .key('project')
      .attrs({ 'aria-label': 'New project' })
      .modal(written !== null),
    common.dialog,
    styles.dialog,
  )
    .on('cancel', EditorMessage.ClosedProject(), { preventDefault: true })
    .children(
      written === null
        ? []
        : [
            styled(h.div.key('head'), common.dialogHead).children(
              styled(h.h2, common.title).children('New project'),
              styled(h.span, common.pushEnd),
              work?._tag === 'Creating'
                ? []
                : [
                    styled(
                      Button(h, {
                        element: h.button.key('close'),
                        onPress: EditorMessage.ClosedProject(),
                      }).attrs({ 'aria-label': 'Close', title: 'Close (Esc)' }),
                      common.button,
                      common.square,
                      common.flat,
                    ).children(icon(h, Glyph.controls.clear)),
                  ],
            ),
            styled(h.div.key('body'), styles.form).children(
              ...(work?._tag === 'Creating' || work?._tag === 'Created'
                ? progress(h, work.project, work.steps, work._tag === 'Creating')
                : form(h, written, model.projects ?? '')),
            ),
          ],
    );
});
