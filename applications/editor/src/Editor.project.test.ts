// @vitest-environment happy-dom
import { afterEach, describe, expect, it } from '@effect/vitest';
import * as Project from '@falkara/project';
import { Effect, Layer, Option, Stream } from 'effect';
import { HttpClient, HttpClientRequest, HttpClientResponse, HttpEffect } from 'effect/http';
import { RpcSerialization, RpcServer } from 'effect/rpc';
import { HtmlCommand } from 'effect/ui/html';
import { HtmlLocator, HtmlScene } from 'effect/ui/html/testing';
import { Checkbox, CheckboxEvents, RadioGroup, RadioGroupEvents } from 'effect/ui/kit';
import { Locator, Story } from 'effect/ui/testing';

import { Editor } from '#src/Editor';
import { EditorMessage } from '#src/EditorDefinition';
import { Projects, reasonOf } from '#src/Projects';
import { schemeKey } from '#src/Scheme';

/** The project that the tests write in the dialog, in the directory its name gives. */
const demo: Project.Project = {
  name: 'My.Demo',
  owner: 'me',
  directory: './My.Demo',
  kind: 'library',
  install: true,
  force: false,
};

/** An editor beside a server that creates projects, with the dialog open and the answers of the project written. */
const written = Effect.gen(function* () {
  const story = yield* Story.make(Editor, {});
  story
    .send(EditorMessage.AnsweredProjects({ directory: '/home/me' }))
    .send(EditorMessage.ClickedNewProject())
    .resolve(HtmlCommand.Focus, { found: true })
    .send(EditorMessage.UpdatedProjectText({ field: 'name', value: demo.name }))
    .send(EditorMessage.UpdatedProjectText({ field: 'owner', value: demo.owner }));
  return story;
});

afterEach(() => {
  globalThis.localStorage.clear();
});

describe('new project', () => {
  it.effect('is offered only where a server beside the editor creates projects', () =>
    Effect.gen(function* () {
      const scene = yield* HtmlScene.make(Editor, {});
      const button = HtmlLocator.role('button', { name: 'New project' });

      scene
        .subscription('projects', EditorMessage.AnsweredProjects({ directory: null }))
        .expect(button)
        .toHaveCount(0)
        .subscription('projects', EditorMessage.AnsweredProjects({ directory: '/home/me' }))
        .expect(button)
        .toExist();
    }),
  );

  it.effect.each([{ scheme: 'light' }, { scheme: 'dark' }])(
    'takes every answer of the command line in its dialog, in the $scheme scheme',
    ({ scheme }) =>
      Effect.gen(function* () {
        globalThis.localStorage.setItem(schemeKey, scheme);
        const scene = yield* HtmlScene.make(Editor, {});
        const create = HtmlLocator.role('button', { name: 'Create project' });
        const directory = HtmlLocator.role('textbox', { name: 'Directory' });

        scene
          .subscription('projects', EditorMessage.AnsweredProjects({ directory: '/home/me' }))
          .click(HtmlLocator.role('button', { name: 'New project' }))
          .resolve(HtmlCommand.Focus, { found: true })
          .expect(HtmlLocator.role('dialog', { name: 'New project' }))
          .toExist()
          .expect(create)
          .toHaveAttribute('aria-disabled', 'true')
          .type(HtmlLocator.role('textbox', { name: 'Name' }), demo.name)
          .expect(directory)
          .toHaveValue(demo.directory)
          .type(HtmlLocator.role('textbox', { name: 'Owner' }), demo.owner)
          .expect(create)
          .toHaveAttribute('aria-disabled', false)
          .childEmit(RadioGroup, 'project-kind', RadioGroupEvents.Picked({ value: 'application' }))
          .expect(HtmlLocator.role('radio', { name: 'Application' }))
          .toBeChecked()
          .childEmit(Checkbox, 'install', CheckboxEvents.Toggled({ checked: false }))
          .expect(HtmlLocator.role('checkbox', { name: 'Install and create on GitHub' }))
          .toBeChecked(false)
          .type(directory, '')
          .expect(create)
          .toHaveAttribute('aria-disabled', 'true');
      }),
  );

  it.effect.each([{ scheme: 'light' }, { scheme: 'dark' }])(
    'says under the name what GitHub answers, and creates nothing it refuses, in the $scheme scheme',
    ({ scheme }) =>
      Effect.gen(function* () {
        globalThis.localStorage.setItem(schemeKey, scheme);
        const scene = yield* HtmlScene.make(Editor, {});
        const create = HtmlLocator.role('button', { name: 'Create project' });
        const name = HtmlLocator.role('textbox', { name: 'Name' });
        const reason = 'GitHub refused the name: me/a b is not a valid repository name.';
        const answered = (
          called: string,
          answer: Parameters<typeof EditorMessage.AnsweredRepository>[0]['answer'],
        ) => EditorMessage.AnsweredRepository({ owner: 'me', name: called, answer });

        scene
          .subscription('projects', EditorMessage.AnsweredProjects({ directory: '/home/me' }))
          .click(HtmlLocator.role('button', { name: 'New project' }))
          .resolve(HtmlCommand.Focus, { found: true })
          .type(HtmlLocator.role('textbox', { name: 'Owner' }), 'me')
          .type(name, 'a b')
          .expect(Locator.text('Asking GitHub about the name…'))
          .toExist()
          .subscription('repository:"me","a b"', answered('a b', { _tag: 'Refused', reason }))
          .expect(Locator.text(reason))
          .toExist()
          .expect(create)
          .toHaveAttribute('aria-disabled', 'true')
          .childEmit(Checkbox, 'install', CheckboxEvents.Toggled({ checked: false }))
          .expect(create)
          .toHaveAttribute('aria-disabled', false)
          .childEmit(Checkbox, 'install', CheckboxEvents.Toggled({ checked: true }))
          .type(name, 'demo')
          .expect(Locator.text(reason))
          .toHaveCount(0)
          .subscription('repository:"me","demo"', answered('demo', { _tag: 'Unanswered' }))
          .expect(create)
          .toHaveAttribute('aria-disabled', false);
      }),
  );

  it.effect('takes no answer of GitHub on a name that changed meanwhile', () =>
    Effect.gen(function* () {
      const story = yield* written;
      const answer = { _tag: 'Refused', reason: 'Taken.' } as const;
      story.send(EditorMessage.AnsweredRepository({ owner: 'me', name: 'other', answer }));
      expect(story.model.newProject?.repository).toBeNull();

      story
        .send(EditorMessage.AnsweredRepository({ owner: 'me', name: demo.name, answer }))
        .send(EditorMessage.ClickedCreateProject());
      expect(story.model.newProject?.repository).toStrictEqual(answer);
      expect(story.model.newProject?.work._tag).toBe('Writing');
    }),
  );

  it.effect('lists the files, and forgets them once an answer changes', () =>
    Effect.gen(function* () {
      const story = yield* written;
      const files = [{ path: 'package.json', replaces: false }];

      story.send(EditorMessage.ClickedPlanProject());
      expect(story.model.newProject?.work).toStrictEqual({ _tag: 'Planning', project: demo });

      story.send(EditorMessage.SucceededPlanProject({ files }));
      expect(story.model.newProject?.planned).toStrictEqual(files);

      story.send(EditorMessage.PickedProjectKind({ kind: 'private' }));
      expect(story.model.newProject?.planned).toBeNull();
    }),
  );

  it.effect('takes no list of files for answers that changed meanwhile', () =>
    Effect.gen(function* () {
      const story = yield* written;
      story
        .send(EditorMessage.ClickedPlanProject())
        .send(EditorMessage.UpdatedProjectText({ field: 'name', value: 'other' }))
        .send(EditorMessage.SucceededPlanProject({ files: [] }));

      expect(story.model.newProject?.planned).toBeNull();
    }),
  );

  it.effect('shows every step once, and closes only when the project is created', () =>
    Effect.gen(function* () {
      const story = yield* written;
      story
        .send(EditorMessage.ClickedCreateProject())
        .send(
          EditorMessage.ReachedProjectStep({ step: { label: 'Write files', state: 'started' } }),
        )
        .send(EditorMessage.ReachedProjectStep({ step: { label: 'Write files', state: 'done' } }))
        .send(EditorMessage.ClosedProject());
      expect(story.model.newProject?.work).toStrictEqual({
        _tag: 'Creating',
        project: demo,
        steps: [{ label: 'Write files', state: 'done' }],
      });

      story.send(EditorMessage.SucceededCreateProject());
      expect(story.model.newProject?.work._tag).toBe('Created');

      story.send(EditorMessage.ClosedProject());
      expect(story.model.newProject).toBeNull();
    }),
  );

  it.effect('stops, says that what was done stays, and keeps the answers', () =>
    Effect.gen(function* () {
      const story = yield* written;
      const step = { label: 'Install', state: 'started' } as const;
      story
        .send(EditorMessage.ClickedCreateProject())
        .send(EditorMessage.ReachedProjectStep({ step }))
        .send(EditorMessage.ClickedStopProject());

      expect(story.model.newProject?.work).toStrictEqual({
        _tag: 'Failed',
        reason: 'Stopped. What was done until then stays.',
        steps: [step],
      });
      expect(story.model.newProject?.name).toBe(demo.name);
    }),
  );
});

/** The server beside the editor, reached without a network, which creates a project in one step and refuses one that files are in the way of. */
const server = Layer.effect(
  HttpClient.HttpClient,
  Effect.gen(function* () {
    const services = yield* Layer.build(
      Layer.merge(
        Project.Projects.toLayer({
          Location: () => Effect.succeed({ directory: '/home/me' }),
          Tools: () => Effect.succeed({ git: '2.50.1' }),
          Check: ({ name }) =>
            name === demo.name
              ? Effect.void
              : Effect.fail(new Project.NameRefused({ reason: `${name} is not valid` })),
          Plan: () => Effect.succeed([{ path: 'package.json', replaces: false }]),
          Create: ({ force }) =>
            force
              ? Stream.make({ label: 'Write files', state: 'done' } as const)
              : Stream.fail(new Project.Occupied({ path: 'package.json', root: '/home/me/demo' })),
        }),
        RpcSerialization.layerNdjson,
      ),
    );
    const answer = yield* RpcServer.toHttpEffect(Project.Projects).pipe(
      Effect.provideContext(services),
    );
    const handle = HttpEffect.toWebHandler(answer);
    return HttpClient.make((request, url) =>
      url.pathname === Project.path
        ? HttpClientRequest.toWeb(request).pipe(
            Effect.flatMap((asked) => Effect.promise(() => handle(asked))),
            Effect.map((response) => HttpClientResponse.fromWeb(request, response)),
            Effect.orDie,
          )
        : Effect.die(`Nothing is served at ${url.pathname}.`),
    );
  }),
);

describe('projects', () => {
  it.effect('reaches the server beside the editor by the contract of the package', () =>
    Effect.gen(function* () {
      const projects = yield* Projects;

      expect(yield* projects.location).toStrictEqual(Option.some('/home/me'));
      expect(yield* projects.tools).toStrictEqual(Option.some({ git: '2.50.1' }));
      yield* projects.check(demo);
      expect(yield* Effect.flip(projects.check({ owner: demo.owner, name: 'a b' }))).toBeInstanceOf(
        Project.NameRefused,
      );
      expect(yield* projects.plan(demo)).toStrictEqual([{ path: 'package.json', replaces: false }]);
      expect(yield* Stream.runCollect(projects.create({ ...demo, force: true }))).toStrictEqual([
        { label: 'Write files', state: 'done' },
      ]);
      expect(yield* Effect.flip(Stream.runCollect(projects.create(demo)))).toBeInstanceOf(
        Project.Occupied,
      );
    }).pipe(Effect.provide(Projects.layer.pipe(Layer.provide(server)))),
  );

  it.effect.each([
    { answer: 'no page', status: 404, body: 'Not found' },
    { answer: 'a page of its own', status: 200, body: '<!doctype html><title>Editor</title>' },
  ])('finds no server where a site answers with $answer', ({ status, body }) =>
    Effect.gen(function* () {
      const site = Layer.succeed(HttpClient.HttpClient)(
        HttpClient.make((request) =>
          Effect.succeed(HttpClientResponse.fromWeb(request, new Response(body, { status }))),
        ),
      );
      const location = yield* Projects.use((projects) => projects.location).pipe(
        Effect.provide(Projects.layer.pipe(Layer.provide(site))),
      );

      expect(Option.isNone(location)).toBe(true);
    }),
  );

  it('says how to go on past what is already there', () => {
    expect(reasonOf(new Project.Occupied({ path: 'package.json', root: '/home/me/demo' }))).toBe(
      'package.json already exists in /home/me/demo. Tick Replace files, or choose an empty directory.',
    );
    expect(reasonOf(new Project.RepositoryExists({ repository: 'me/demo' }))).toBe(
      'me/demo already exists on GitHub. Choose another name or owner.',
    );
  });
});
