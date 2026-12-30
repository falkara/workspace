import { createServer } from 'node:http';

import { NodeHttpClient, NodeHttpServer } from '@effect/platform-node';
import * as Project from '@falkara/project';
import * as Server from '@falkara/project/Server';
import { Console, Context, Effect, FileSystem, Layer, Path, Schedule } from 'effect';
import { Flag } from 'effect/cli';
import {
  Headers,
  HttpClient,
  HttpServer,
  HttpServerRequest,
  HttpServerResponse,
} from 'effect/http';
import { ChildProcess } from 'effect/process';

import * as Consent from '#src/Consent';

/** The version of workerd, the open-source runtime of Cloudflare, that serves the editor, the first that serves a Worker by its `wrangler.json` with Durable Objects and static assets. */
export const workerdVersion = '1.20261202.1';

/**
 * Where the editor that runs on one machine lies: the directory that `applications/checker/scripts/SelfHosted.ts` writes, with the Worker of the checker, the files of the editor, and the `wrangler.json` that workerd serves them by, which a binary ships beside its bundle.
 */
export class SelfHosted extends Context.Service<SelfHosted, { readonly directory: URL }>()(
  'falkara/Edit/SelfHosted',
) {}

const port = Flag.Int('port').pipe(
  Flag.withAlias('p'),
  Flag.withDescription('The port of localhost the editor is served on.'),
  Flag.withDefault(8787),
);

/**
 * Every flag that the command accepts.
 *
 * Exported for the binaries that put a name to them, as the name a command answers to differs by binary.
 */
export const flags = { port };

/** What the invocation said. */
export interface Inputs {
  readonly port: number;
}

const listening = (at: number) =>
  NodeHttpServer.layerServer(createServer, { port: at, host: 'localhost' });

// A port that nothing listens on, which the system gives and which is free again once the scope closes.
const freePort = Effect.scoped(
  Effect.gen(function* () {
    const { address } = Context.get(yield* Layer.build(listening(0)), HttpServer.HttpServer);
    return 'port' in address
      ? address.port
      : yield* Effect.die('A server of localhost has no port.');
  }),
);

// The headers that hold for one connection alone.
const ownHeaders = ['connection', 'keep-alive', 'transfer-encoding', 'upgrade'];

// Answers a request as the server behind this one does.
const forward = Effect.fnUntraced(function* (
  request: HttpServerRequest.HttpServerRequest,
  behind: string,
) {
  const client = yield* HttpClient.HttpClient;
  const headers = Headers.set(
    Headers.removeMany(request.headers, ownHeaders),
    'host',
    new URL(behind).host,
  );
  const response = yield* client.execute(
    HttpServerRequest.toClientRequest(request.modify({ headers })),
  );
  return HttpServerResponse.fromClientResponse(response);
});

/**
 * Answers the requests of the editor for a project, and has the server behind it answer every other one.
 *
 * @param projects The answer to a request for a project.
 * @param behind The origin of the server that holds the editor and its checker.
 */
export const front = <E, R>(
  projects: Effect.Effect<HttpServerResponse.HttpServerResponse, E, R>,
  behind: string,
) =>
  Effect.gen(function* () {
    const request = yield* HttpServerRequest.HttpServerRequest;
    return new URL(request.url, behind).pathname === Project.path
      ? yield* projects
      : yield* forward(request, behind).pipe(
          Effect.catch((error) =>
            Effect.succeed(HttpServerResponse.text(error.message, { status: 502 })),
          ),
        );
  });

// Waits until the server answers, however long `npx` takes to fetch it.
const answering = (origin: string) =>
  HttpClient.get(origin).pipe(
    Effect.asVoid,
    Effect.retry(Schedule.spaced('200 millis')),
    Effect.scoped,
  );

/**
 * Serves the editor on this machine until the process is stopped, and creates the projects that a person asks for in it. The editor and its checker are served by workerd, which `npx` fetches at the version the command names, the checker under `/design/` and every other path from the files of the editor, as Cloudflare serves them. Workerd starts no program, so this process answers before it, creates the projects itself, and has workerd answer the rest. The state of the Durable Object of the checker lies in a directory of the system of its own, removed when the command ends, as the checker keeps nothing. A proof of concept, until Alchemy runs the stack on workerd itself.
 *
 * @param inputs What the invocation said.
 */
export const handler = Effect.fnUntraced(function* (inputs: Inputs) {
  const fileSystem = yield* FileSystem.FileSystem;
  const path = yield* Path.Path;
  const { directory } = yield* SelfHosted;
  const root = yield* path.fromFileUrl(directory);
  const state = yield* fileSystem.makeTempDirectoryScoped({ prefix: 'falkara-edit-' });
  const behind = yield* freePort;
  const workerd = yield* ChildProcess.make(
    'npx',
    [
      '--yes',
      `workerd@${workerdVersion}`,
      'serve',
      path.join(root, 'wrangler.json'),
      '--experimental',
      '--socket-addr',
      `http=localhost:${behind}`,
      '--data-dir',
      state,
    ],
    { stdout: 'inherit', stderr: 'inherit' },
  );
  const services = yield* Effect.context<Effect.Services<typeof Consent.granted>>();
  const serve = Effect.gen(function* () {
    const origin = `http://localhost:${behind}`;
    yield* answering(origin);
    const { answer } = yield* Server.make({
      telemetry: Effect.provideContext(Consent.granted, services),
    });
    yield* HttpServer.serveEffect(front(answer, origin));
    yield* Console.log(
      `Serving the editor on http://localhost:${inputs.port} with workerd ${workerdVersion}. Stop it with Ctrl-C.`,
    );
    return yield* Effect.never;
  }).pipe(Effect.provide(Layer.merge(listening(inputs.port), NodeHttpClient.layerNodeHttp)));
  return yield* Effect.raceFirst(workerd.exitCode, serve);
}, Effect.scoped);

/** What the command says it is for, wherever it is mounted. */
export const description =
  'Serve the editor and the kernel of Lean that checks it on this machine, with workerd, and create the projects asked for in it.';
