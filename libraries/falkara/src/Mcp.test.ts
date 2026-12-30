import { NodeCrypto, NodeServices } from '@effect/platform-node';
import { describe, expect, it } from '@effect/vitest';
import { CheckerUnavailable, Kernel, ProgramRefused } from '@falkara/kernel';
import {
  ConfigProvider,
  Effect,
  FileSystem,
  Layer,
  Path,
  Predicate,
  Queue,
  Ref,
  Schema,
} from 'effect';
import { McpTest } from 'effect/ai';
import { UserDirectories } from 'effect/persistence';

import * as Mcp from '#src/Mcp';

import * as Programs from '../../project/test/Programs';

const refused = {
  design: 'Sum',
  accepted: false,
  refusals: [{ kind: 'missingInput', box: 'sum', port: 'first', message: 'No wire.' }],
};

const diagnostics = { ...refused, types: {}, terms: {} };

/** A kernel that refuses every diagram. */
const kernel = Kernel.of({
  image: 'image',
  check: () => Effect.succeed(diagnostics),
  program: () => Effect.fail(new ProgramRefused({ diagnostics })),
  checkLibrary: () => Effect.die('The server checks no library.'),
  packageLibrary: () => Effect.die('The server exports no library.'),
});

/** Connects an agent to the server, on a machine whose programs all end as they are told and whose configuration is empty. */
const agent = Effect.fnUntraced(function* (
  instantiate: Mcp.Instantiate = Effect.succeed(kernel),
  programs: (line: string) => Programs.Ended = Programs.free,
) {
  const fileSystem = yield* FileSystem.FileSystem;
  const path = yield* Path.Path;
  const home = yield* fileSystem.makeTempDirectoryScoped({ prefix: 'falkara-test-' });
  const { ran, layer } = Programs.make(programs);
  const client = yield* McpTest.makeClient(
    Mcp.registrations(instantiate).pipe(
      Layer.provide([layer, UserDirectories.layer, NodeCrypto.layerSecureRandom]),
      Layer.provide(
        ConfigProvider.layer(
          ConfigProvider.fromEnv({ env: { XDG_CONFIG_HOME: path.join(home, 'config') } }),
        ),
      ),
    ),
    { protocols: Mcp.protocols, protocolVersion: '2025-11-25' },
  );
  /** Writes a design into the home of the machine, giving its path. */
  const design = Effect.fnUntraced(function* (name: string) {
    const file = path.join(home, name);
    yield* fileSystem.writeFileString(file, '{}');
    return file;
  });
  return { client, ran, home, design };
});

const demo = (directory: string, install: boolean) => ({
  name: 'demo',
  owner: 'me',
  directory,
  kind: 'private',
  install,
  force: false,
});

/** The text of an answer. */
const textOf = (answer: { readonly content: ReadonlyArray<unknown> }) =>
  answer.content.map((part) => (Predicate.hasProperty(part, 'text') ? part.text : '')).join('\n');

describe('mcp', () => {
  it.effect('describes every tool, and every answer that a tool takes', () =>
    Effect.gen(function* () {
      const { client } = yield* agent();
      const { tools } = yield* client.listTools();

      expect(tools.map(({ name }) => name)).toEqual([
        'search_catalog',
        'read_format',
        'check_design',
        'export_design',
        'plan_project',
        'create_project',
      ]);
      const Described = Schema.Struct({
        properties: Schema.optionalKey(
          Schema.Record(Schema.String, Schema.Struct({ description: Schema.NonEmptyString })),
        ),
      });
      for (const { description, inputSchema } of tools) {
        expect(description).not.toBe('');
        yield* Schema.decodeUnknownEffect(Described)(inputSchema);
      }
    }).pipe(Effect.scoped, Effect.provide(NodeServices.layer)),
  );

  it.effect('gives the catalog and the format without the kernel', () =>
    Effect.gen(function* () {
      const { client } = yield* agent(Effect.die('No design asked for the kernel.'));
      const found = yield* client.callTool({
        name: 'search_catalog',
        arguments: { search: 'DELAY' },
      });
      const format = yield* client.callTool({ name: 'read_format', arguments: {} });

      expect(found.structuredContent).toMatchObject({
        primitives: [{ primitive: 'Wiring.delay', parameters: [{ name: 'initial' }] }],
      });
      expect(format.structuredContent).toMatchObject({
        example: { boxes: expect.anything() },
        schema: { type: 'object' },
      });
    }).pipe(Effect.scoped, Effect.provide(NodeServices.layer)),
  );

  it.effect('answers with the refusals of a design, and fails to export it', () =>
    Effect.gen(function* () {
      const { client, design } = yield* agent();
      const file = yield* design('Sum.wiring.json');
      const checked = yield* client.callTool({ name: 'check_design', arguments: { design: file } });
      const exported = yield* client.callTool({
        name: 'export_design',
        arguments: { design: file },
      });

      expect(checked.isError).toBe(false);
      expect(checked.structuredContent).toEqual({ ...refused, outputs: {} });
      expect(exported.isError).toBe(true);
      expect(textOf(exported)).toContain('sum: No wire.');
    }).pipe(Effect.scoped, Effect.provide(NodeServices.layer)),
  );

  it.effect('says what is wrong with the file of a design', () =>
    Effect.gen(function* () {
      const { client, design } = yield* agent();
      const check = (file: string) =>
        client.callTool({ name: 'check_design', arguments: { design: file } });
      const other = yield* check(yield* design('Sum.design.json'));
      const missing = yield* check('Missing.wiring.json');

      expect([other.isError, missing.isError]).toEqual([true, true]);
      expect(textOf(other)).toContain('does not end in .wiring.json');
      expect(textOf(missing)).toContain('Missing.wiring.json');
    }).pipe(Effect.scoped, Effect.provide(NodeServices.layer)),
  );

  it.effect('instantiates the kernel once, and anew after a crash', () =>
    Effect.gen(function* () {
      const instantiated = yield* Ref.make(0);
      const { client, design } = yield* agent(
        Ref.updateAndGet(instantiated, (count) => count + 1).pipe(
          Effect.map((count) =>
            count === 1
              ? Kernel.of({
                  ...kernel,
                  check: () => Effect.fail(new CheckerUnavailable({ reason: 'It crashed.' })),
                })
              : kernel,
          ),
        ),
      );
      const file = yield* design('Sum.wiring.json');
      const check = client.callTool({ name: 'check_design', arguments: { design: file } });

      expect(yield* Ref.get(instantiated)).toBe(0);
      expect((yield* check).isError).toBe(true);
      expect((yield* check).isError).toBe(false);
      expect((yield* check).isError).toBe(false);
      expect(yield* Ref.get(instantiated)).toBe(2);
    }).pipe(Effect.scoped, Effect.provide(NodeServices.layer)),
  );

  it.effect('plans a project, asks GitHub for its name, and writes nothing', () =>
    Effect.gen(function* () {
      const fileSystem = yield* FileSystem.FileSystem;
      const path = yield* Path.Path;
      const { client, ran, home } = yield* agent();
      const root = path.join(home, 'demo');
      const planned = yield* client.callTool({
        name: 'plan_project',
        arguments: demo(root, true),
      });

      expect(planned.structuredContent).toMatchObject({
        files: expect.arrayContaining([{ path: 'alchemy.run.ts', replaces: false }]),
      });
      expect(ran.map(({ line }) => line)).toEqual(['git ls-remote git@github.com:me/demo.git']);
      expect(yield* fileSystem.exists(root)).toBe(false);
    }).pipe(Effect.scoped, Effect.provide(NodeServices.layer)),
  );

  it.effect('creates a project, says every step, and keeps its programs off the protocol', () =>
    Effect.gen(function* () {
      const fileSystem = yield* FileSystem.FileSystem;
      const path = yield* Path.Path;
      const { client, ran, home } = yield* agent();
      const root = path.join(home, 'demo');
      const created = yield* client.callTool({
        name: 'create_project',
        arguments: demo(root, true),
        _meta: { progressToken: 'token' },
      });
      const heard = yield* Queue.takeN(client.notifications, 4);

      expect(created.structuredContent).toEqual({ directory: root, repository: 'me/demo' });
      expect(yield* fileSystem.exists(path.join(root, 'alchemy.run.ts'))).toBe(true);
      expect(heard).toMatchObject(
        [
          `Creating demo in ${root}`,
          'Installing dependencies',
          'Creating me/demo on GitHub with Alchemy',
          'Pushing the first commit to me/demo',
        ].map((message, index) => ({
          payload: { progressToken: 'token', progress: index + 1, message },
        })),
      );
      expect(ran.map(({ line }) => line)).toContain('npm run deploy -- --yes');
      expect(ran.filter(({ attached }) => attached)).toEqual([]);
      // Nobody said yes to telemetry, so Alchemy sends none either.
      expect(ran.find(({ line }) => line.startsWith('npm run'))?.environment).toEqual({
        DO_NOT_TRACK: '1',
      });
    }).pipe(Effect.scoped, Effect.provide(NodeServices.layer)),
  );

  it.effect('says why a project cannot be created', () =>
    Effect.gen(function* () {
      const fileSystem = yield* FileSystem.FileSystem;
      const path = yield* Path.Path;
      const { client, home } = yield* agent(undefined, Programs.refusing);
      const root = path.join(home, 'demo');
      const { name: _, ...unnamed } = demo(root, true);
      const refusal = yield* client.callTool({
        name: 'create_project',
        arguments: demo(root, true),
      });
      const missing = yield* client.callTool({ name: 'create_project', arguments: unnamed });

      expect([refusal.isError, missing.isError]).toEqual([true, true]);
      expect(textOf(refusal)).toContain('me/demo is not a valid repository name');
      expect(textOf(missing)).toContain('name');
      expect(yield* fileSystem.exists(root)).toBe(false);
    }).pipe(Effect.scoped, Effect.provide(NodeServices.layer)),
  );
});
