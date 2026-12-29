import type * as Project from '@falkara/project';
import { Effect, Option, Stream } from 'effect';
import { Command, Subscription } from 'effect/ui';
import { HtmlCommand } from 'effect/ui/html';

import {
  EditorDef,
  EditorMessage,
  type EditorModel,
  type NewProject,
  projectOf,
} from '#src/EditorDefinition';
import { Projects, reasonOf } from '#src/Projects';
import { nameField } from '#src/ProjectView';

/** The dialog as it opens: no answer written, and the options as the command line asks for them. */
const blank: NewProject = {
  name: '',
  owner: '',
  directory: null,
  kind: 'library',
  install: true,
  force: false,
  planned: null,
  work: { _tag: 'Writing' },
};

/** The change that an answer of the dialog makes, which forgets the files listed for the answers before and what stopped them; nothing while the project is being created or once it is. */
const answering = (
  model: EditorModel,
  answer: (written: NewProject) => Partial<NewProject>,
): Pick<EditorModel, 'newProject'> => {
  const written = model.newProject;
  return written === null || written.work._tag === 'Creating' || written.work._tag === 'Created'
    ? { newProject: written }
    : {
        newProject: { ...written, ...answer(written), planned: null, work: { _tag: 'Writing' } },
      };
};

/** The change that starts a work of the project that the answers give, nothing while they give none or a work is under way. */
const starting = (
  model: EditorModel,
  work: (project: Project.Project) => NewProject['work'],
): Pick<EditorModel, 'newProject'> => {
  const written = model.newProject;
  if (written === null || (written.work._tag !== 'Writing' && written.work._tag !== 'Failed'))
    return { newProject: written };
  return Option.match(projectOf(written), {
    onNone: () => ({ newProject: written }),
    onSome: (project) => ({ newProject: { ...written, work: work(project) } }),
  });
};

/** The steps so far with a step that started or is done, a step done in the place of its start. */
const reached = (
  steps: ReadonlyArray<Project.Step>,
  step: Project.Step,
): ReadonlyArray<Project.Step> =>
  steps.some(({ label }) => label === step.label)
    ? steps.map((before) => (before.label === step.label ? step : before))
    : [...steps, step];

/** The change that stops a work of the dialog for a reason, its steps so far staying in sight. */
const stopped = (model: EditorModel, reason: string): Pick<EditorModel, 'newProject'> => {
  const written = model.newProject;
  return written === null || (written.work._tag !== 'Planning' && written.work._tag !== 'Creating')
    ? { newProject: written }
    : {
        newProject: {
          ...written,
          work: {
            _tag: 'Failed',
            reason,
            steps: written.work._tag === 'Creating' ? written.work.steps : [],
          },
        },
      };
};

/** The update of the dialog of a new project: its answers, the files it would write, and the project created step by step. */
export const projectUpdate = {
  AnsweredProjects: EditorDef.update('AnsweredProjects', ($, { directory }) =>
    $.evolve({ projects: () => directory }),
  ),
  ClickedNewProject: EditorDef.update('ClickedNewProject', ($) =>
    $.evolve({ fileMenu: false, newProject: () => blank }).run(
      HtmlCommand.Focus.make({ ref: nameField }).pipe(Command.asNoop),
    ),
  ),
  UpdatedProjectText: EditorDef.update('UpdatedProjectText', ($, { field, value }) =>
    $.set({ ...$.model, ...answering($.model, () => ({ [field]: value })) }),
  ),
  PickedProjectKind: EditorDef.update('PickedProjectKind', ($, { kind }) =>
    $.set({ ...$.model, ...answering($.model, () => ({ kind })) }),
  ),
  ToggledProjectOption: EditorDef.update('ToggledProjectOption', ($, { option, checked }) =>
    $.set({ ...$.model, ...answering($.model, () => ({ [option]: checked })) }),
  ),
  ClickedPlanProject: EditorDef.update('ClickedPlanProject', ($) =>
    $.set({ ...$.model, ...starting($.model, (project) => ({ _tag: 'Planning', project })) }),
  ),
  SucceededPlanProject: EditorDef.update('SucceededPlanProject', ($, { files }) =>
    $.model.newProject?.work._tag === 'Planning'
      ? $.set({
          ...$.model,
          newProject: { ...$.model.newProject, planned: files, work: { _tag: 'Writing' } },
        })
      : $.model,
  ),
  ClickedCreateProject: EditorDef.update('ClickedCreateProject', ($) =>
    $.set({
      ...$.model,
      ...starting($.model, (project) => ({ _tag: 'Creating', project, steps: [] })),
    }),
  ),
  ReachedProjectStep: EditorDef.update('ReachedProjectStep', ($, { step }) => {
    const written = $.model.newProject;
    return written?.work._tag === 'Creating'
      ? $.set({
          ...$.model,
          newProject: {
            ...written,
            work: { ...written.work, steps: reached(written.work.steps, step) },
          },
        })
      : $.model;
  }),
  SucceededCreateProject: EditorDef.update('SucceededCreateProject', ($) => {
    const written = $.model.newProject;
    return written?.work._tag === 'Creating'
      ? $.set({
          ...$.model,
          newProject: { ...written, work: { ...written.work, _tag: 'Created' } },
        })
      : $.model;
  }),
  FailedProject: EditorDef.update('FailedProject', ($, { reason }) =>
    $.set({ ...$.model, ...stopped($.model, reason) }),
  ),
  // The Subscription that creates the project ends with the work, and the server stops with it.
  ClickedStopProject: EditorDef.update('ClickedStopProject', ($) =>
    $.set({ ...$.model, ...stopped($.model, 'Stopped. What was done until then stays.') }),
  ),
  // The dialog stays while the project is being created, as closing it would stop the work; Stop says so.
  ClosedProject: EditorDef.update('ClosedProject', ($) =>
    $.model.newProject?.work._tag === 'Creating' ? $.model : $.evolve({ newProject: () => null }),
  ),
};

/** The answers that a work of the dialog is keyed on, as a Subscription takes plain values alone. */
const answersOf = ({ name, owner, directory, kind, install, force }: Project.Project) =>
  [name, owner, directory, kind, install, force] as const;

/** The project of the answers that a work of the dialog is keyed on. */
const projectOfAnswers = ([name, owner, directory, kind, install, force]: ReturnType<
  typeof answersOf
>): Project.Project => ({ name, owner, directory, kind, install, force });

/** The Subscriptions of the projects: what the server beside the editor offers, asked once as the editor starts, and the work that the dialog waits for, which ends as the dialog leaves it. A Story or a Scene runs no Subscription, so a test gives the answers itself. */
export const projectSubscriptions = (model: EditorModel) => {
  const work = model.newProject?.work;
  return [
    Subscription.make(
      'projects',
      Stream.fromEffect(
        Projects.use((projects) => projects.location).pipe(
          Effect.map((directory) =>
            EditorMessage.AnsweredProjects({ directory: Option.getOrNull(directory) }),
          ),
        ),
      ),
    ),
    ...(work?._tag === 'Planning'
      ? [
          Subscription.make('plan', answersOf(work.project), (answers) =>
            Stream.fromEffect(
              Projects.use((projects) => projects.plan(projectOfAnswers(answers))).pipe(
                Effect.match({
                  onSuccess: (files) => EditorMessage.SucceededPlanProject({ files }),
                  onFailure: (failure) =>
                    EditorMessage.FailedProject({ reason: reasonOf(failure) }),
                }),
              ),
            ),
          ),
        ]
      : []),
    ...(work?._tag === 'Creating'
      ? [
          Subscription.make('create', answersOf(work.project), (answers) =>
            Stream.unwrap(
              Projects.use((projects) =>
                Effect.succeed(projects.create(projectOfAnswers(answers))),
              ),
            ).pipe(
              Stream.map((step) => EditorMessage.ReachedProjectStep({ step })),
              Stream.concat(Stream.succeed(EditorMessage.SucceededCreateProject())),
              Stream.catch((failure) =>
                Stream.succeed(EditorMessage.FailedProject({ reason: reasonOf(failure) })),
              ),
            ),
          ),
        ]
      : []),
  ];
};
