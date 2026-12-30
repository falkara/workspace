import { Effect, Layer, Option, Path, Queue, Stream } from 'effect';
import { HttpServerRequest, HttpServerResponse } from 'effect/http';
import { RpcSerialization, RpcServer } from 'effect/rpc';

import * as Creation from '#src/Creation';
import { type CreationError, Projects, type Step, SystemFailed } from '#src/Project';
import * as Repository from '#src/Repository';

// The names that a browser reaches this machine by, with any port.
const local = /^(?:localhost|127\.0\.0\.1|\[::1\])(?::\d+)?$/;

/**
 * Tells whether a request comes from a page that this machine serves itself. A page of another site sends its own origin, and one that points a name of its own at this machine sends that name as the host.
 *
 * @param headers The headers of the request.
 */
export const isLocal = (headers: Readonly<Record<string, string | undefined>>): boolean => {
  const { host, origin } = headers;
  return host !== undefined && local.test(host) && origin === `http://${host}`;
};

const systemFailed = (error: { readonly message: string }) =>
  Effect.fail(new SystemFailed({ reason: error.message }));

// The steps go to the editor as they come, and what Alchemy writes and asks goes to the terminal that the server runs in.
const handlers = (telemetry: Effect.Effect<boolean>) =>
  Projects.toLayer({
    Location: () => Effect.map(Path.Path, (path) => ({ directory: path.resolve('.') })),
    Tools: () => Effect.map(Repository.gitVersion, (git) => ({ git: Option.getOrNull(git) })),
    Check: (repository) =>
      Repository.ensureFree(repository).pipe(Effect.catchTag('PlatformError', systemFailed)),
    Plan: (project) =>
      Creation.plan(project).pipe(
        Effect.map(({ files }) => files.map(({ path, replaces }) => ({ path, replaces }))),
        Effect.catchTag('PlatformError', systemFailed),
      ),
    Create: (project) =>
      Stream.callback<Step, CreationError, Creation.Services>((queue) => {
        const step = <A, E, R>(label: string, work: Effect.Effect<A, E, R>) =>
          Queue.offer(queue, { label, state: 'started' }).pipe(
            Effect.andThen(work),
            Effect.tap(() => Queue.offer(queue, { label, state: 'done' })),
          );
        return Effect.flatMap(telemetry, (allowed) =>
          Creation.create<never>(project, { step, talking: step, telemetry: allowed }),
        ).pipe(Effect.catchTag('PlatformError', systemFailed), Effect.andThen(Queue.end(queue)));
      }),
  });

/**
 * Gives the answer to every request of the editor for a project, for as long as the scope is open. Refuses every request that comes from no page of this machine, as the answer writes files and starts programs.
 *
 * @param options Whether Alchemy may send usage data of its own, asked anew for every project.
 */
export const make = (options: { readonly telemetry: Effect.Effect<boolean> }) =>
  Effect.gen(function* () {
    const services = yield* Layer.build(
      Layer.merge(handlers(options.telemetry), RpcSerialization.layerNdjson),
    );
    const answer = yield* RpcServer.toHttpEffect(Projects).pipe(Effect.provideContext(services));
    // Held in a record, as an Effect that gives an Effect is easily run once too few.
    return {
      answer: Effect.flatMap(HttpServerRequest.HttpServerRequest, (request) =>
        isLocal(request.headers)
          ? answer
          : Effect.succeed(
              HttpServerResponse.text('Expected a page of this machine.', { status: 403 }),
            ),
      ),
    };
  });
