import { createServer } from 'node:http';

import {
  NodeCrypto,
  NodeFileSystem,
  NodeHttpClient,
  NodeHttpServer,
  NodePath,
} from '@effect/platform-node';
import { describe, expect, it } from '@effect/vitest';
import { Context, Effect, Exit, FileSystem, Layer, Path, Stream } from 'effect';
import { HttpClient, HttpClientRequest, HttpServer } from 'effect/http';
import { RpcClient, RpcSerialization } from 'effect/rpc';

import * as Project from '#src/Project';
import * as Server from '#src/Server';

import * as Programs from '../test/Programs';

// Serves the projects on this machine and reaches them as the editor does, from a page of the server.
const editor = Effect.fnUntraced(function* (ends: (line: string) => Programs.Ended) {
  const { ran, layer } = Programs.make(ends);
  const context = yield* Layer.build(
    NodeHttpServer.layerServer(createServer, { port: 0, host: 'localhost' }),
  );
  const { address } = Context.get(context, HttpServer.HttpServer);
  const origin = `http://localhost:${'port' in address ? address.port : 0}`;
  const services = yield* Layer.build(
    Layer.mergeAll(layer, NodeCrypto.layerSecureRandom, NodeFileSystem.layer, NodePath.layer),
  );
  const { answer } = yield* Server.make({ telemetry: Effect.succeed(false) }).pipe(
    Effect.provideContext(services),
  );
  yield* HttpServer.serveEffect(answer).pipe(Effect.provideContext(context));

  const http = yield* HttpClient.HttpClient;
  const page = HttpClient.mapRequest(http, HttpClientRequest.setHeader('origin', origin));
  const client = yield* RpcClient.make(Project.Projects).pipe(
    Effect.provide(
      RpcClient.layerProtocolHttp({ url: `${origin}${Project.path}` }).pipe(
        Layer.provide([Layer.succeed(HttpClient.HttpClient)(page), RpcSerialization.layerNdjson]),
      ),
    ),
  );
  return { client, origin, ran };
});

const demo = (directory: string, install: boolean): Project.Project => ({
  name: 'demo',
  owner: 'me',
  directory,
  kind: 'private',
  install,
  force: false,
});

// Never the services of Node.js as a whole, whose spawner would start the programs, as the services of a request win over those that the server was made with.
const services = Layer.mergeAll(NodeFileSystem.layer, NodePath.layer, NodeHttpClient.layerNodeHttp);

describe('server', () => {
  it.effect('says where it runs', () =>
    Effect.gen(function* () {
      const { client } = yield* editor(Programs.free);

      expect(yield* client.Location()).toEqual({ directory: process.cwd() });
    }).pipe(Effect.provide(services)),
  );

  it.effect('says which Git the machine has, or that it has none', () =>
    Effect.gen(function* () {
      const present = yield* editor(() => ({
        exitCode: 0,
        output: 'git version 2.50.1 (Apple Git-155)\n',
      }));
      const absent = yield* editor(() => ({ exitCode: 1, output: 'xcrun: error' }));

      expect(yield* present.client.Tools()).toEqual({ git: '2.50.1' });
      expect(present.ran.map(({ line }) => line)).toEqual(['git --version']);
      expect(yield* absent.client.Tools()).toEqual({ git: null });
    }).pipe(Effect.provide(services)),
  );

  it.effect('creates a project step by step, and shows its files before', () =>
    Effect.gen(function* () {
      const fileSystem = yield* FileSystem.FileSystem;
      const path = yield* Path.Path;
      const root = path.join(yield* fileSystem.makeTempDirectoryScoped(), 'demo');
      const { client, ran } = yield* editor(Programs.free);
      const planned = yield* client.Plan(demo(root, true));

      expect(planned).toContainEqual({ path: 'alchemy.run.ts', replaces: false });
      expect(yield* fileSystem.exists(root)).toBe(false);

      const steps = yield* Stream.runCollect(client.Create(demo(root, true)));

      expect(steps.map(({ label, state }) => `${state}: ${label}`)).toEqual([
        `started: Creating demo in ${root}`,
        `done: Creating demo in ${root}`,
        'started: Installing dependencies',
        'done: Installing dependencies',
        'started: Creating me/demo on GitHub with Alchemy',
        'done: Creating me/demo on GitHub with Alchemy',
        'started: Pushing the first commit to me/demo',
        'done: Pushing the first commit to me/demo',
      ]);
      expect(yield* fileSystem.exists(path.join(root, 'alchemy.run.ts'))).toBe(true);
      expect(ran.find(({ line }) => line.startsWith('npm run deploy'))?.environment).toEqual({
        DO_NOT_TRACK: '1',
      });
    }).pipe(Effect.provide(services)),
  );

  it.effect('gives the error that stopped it as a value of its own', () =>
    Effect.gen(function* () {
      const fileSystem = yield* FileSystem.FileSystem;
      const path = yield* Path.Path;
      const root = yield* fileSystem.makeTempDirectoryScoped();
      yield* fileSystem.writeFileString(path.join(root, 'package.json'), 'mine');
      const { client } = yield* editor(() => ({ exitCode: 0, output: '' }));

      expect(yield* Effect.flip(client.Plan(demo(root, false)))).toBeInstanceOf(Project.Occupied);
      expect(yield* Effect.flip(Stream.runDrain(client.Create(demo(root, true))))).toBeInstanceOf(
        Project.RepositoryExists,
      );
    }).pipe(Effect.provide(services)),
  );

  it.effect('says whether GitHub would take a repository', () =>
    Effect.gen(function* () {
      const repository = { owner: 'me', name: 'demo' };
      const free = yield* editor(Programs.free);
      yield* free.client.Check(repository);
      const refusing = yield* editor(Programs.refusing);
      const taken = yield* editor(() => ({ exitCode: 0, output: '' }));
      const unreachable = yield* editor(() => ({ exitCode: 128, output: 'Permission denied.' }));

      expect(yield* Effect.flip(refusing.client.Check(repository))).toMatchObject({
        _tag: 'NameRefused',
        reason: 'me/demo is not a valid repository name',
      });
      expect(yield* Effect.flip(taken.client.Check(repository))).toBeInstanceOf(
        Project.RepositoryExists,
      );
      expect(yield* Effect.flip(unreachable.client.Check(repository))).toBeInstanceOf(
        Project.ProgramFailed,
      );
    }).pipe(Effect.provide(services)),
  );

  it.effect('refuses a page of another site', () =>
    Effect.gen(function* () {
      const { origin, ran } = yield* editor(Programs.free);
      const statusFrom = (headers: Readonly<Record<string, string>>) =>
        HttpClientRequest.post(`${origin}${Project.path}`).pipe(
          HttpClientRequest.setHeaders(headers),
          HttpClient.execute,
          Effect.map(({ status }) => status),
          Effect.scoped,
        );

      expect(yield* statusFrom({ origin: 'https://example.com' })).toBe(403);
      expect(yield* statusFrom({})).toBe(403);
      expect(yield* statusFrom({ host: 'example.com', origin: 'http://example.com' })).toBe(403);
      expect(ran).toEqual([]);
    }).pipe(Effect.provide(services)),
  );

  it('takes the names of this machine alone', () => {
    const from = (host: string) => Server.isLocal({ host, origin: `http://${host}` });

    expect(['localhost:8787', '127.0.0.1', '[::1]:80'].every(from)).toBe(true);
    expect(['localhost.example.com', 'example.com:8787', ''].some(from)).toBe(false);
  });

  it.effect('takes no project without an owner', () =>
    Effect.gen(function* () {
      const { client, ran } = yield* editor(Programs.free);
      const asked = client.Plan({ ...demo('./demo', false), owner: ' ' });

      expect(Exit.isFailure(yield* Effect.exit(asked))).toBe(true);
      expect(ran).toEqual([]);
    }).pipe(Effect.provide(services)),
  );
});
