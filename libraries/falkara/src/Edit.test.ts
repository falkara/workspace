import { createServer } from 'node:http';

import { NodeHttpClient, NodeHttpServer } from '@effect/platform-node';
import { describe, expect, it } from '@effect/vitest';
import * as Project from '@falkara/project';
import { Context, Effect, Layer } from 'effect';
import {
  HttpClient,
  HttpClientRequest,
  HttpServer,
  HttpServerRequest,
  HttpServerResponse,
} from 'effect/http';

import * as Edit from '#src/Edit';

// Serves an answer on a port that the system gives, for as long as the scope is open.
const serve = Effect.fnUntraced(function* <E, R>(
  answer: Effect.Effect<HttpServerResponse.HttpServerResponse, E, R>,
) {
  const context = yield* Layer.build(
    NodeHttpServer.layerServer(createServer, { port: 0, host: 'localhost' }),
  );
  yield* HttpServer.serveEffect(answer).pipe(Effect.provideContext(context));
  const { address } = Context.get(context, HttpServer.HttpServer);
  return `http://localhost:${'port' in address ? address.port : 0}`;
});

// Answers with the request as it arrived.
const echo = Effect.gen(function* () {
  const request = yield* HttpServerRequest.HttpServerRequest;
  const heard = `${request.method} ${request.headers['host']} ${request.url} ${yield* request.text}`;
  return HttpServerResponse.text(heard, { status: 422, headers: { 'x-kept': 'yes' } });
});

const projects = Effect.succeed(HttpServerResponse.text('projects'));

describe('front', () => {
  it.effect('answers for the projects itself, and has the server behind it answer the rest', () =>
    Effect.gen(function* () {
      const behind = yield* serve(echo);
      const origin = yield* serve(Edit.front(projects, behind));
      const http = yield* HttpClient.HttpClient;
      const { host } = new URL(behind);

      expect(yield* (yield* http.post(`${origin}${Project.path}`)).text).toBe('projects');

      const read = yield* http.get(`${origin}/design/program?name=demo&name=twice`);

      expect(read.status).toBe(422);
      expect(read.headers['x-kept']).toBe('yes');
      expect(yield* read.text).toBe(`GET ${host} /design/program?name=demo&name=twice `);

      const posted = yield* http.execute(
        HttpClientRequest.post(`${origin}/design/check`).pipe(
          HttpClientRequest.bodyText('{"boxes":[]}'),
        ),
      );

      expect(yield* posted.text).toBe(`POST ${host} /design/check {"boxes":[]}`);
    }).pipe(Effect.provide(NodeHttpClient.layerNodeHttp)),
  );

  it.effect('says that the server behind it does not answer', () =>
    Effect.gen(function* () {
      const gone = yield* Effect.scoped(serve(projects));
      const origin = yield* serve(Edit.front(projects, gone));

      expect((yield* HttpClient.get(origin)).status).toBe(502);
    }).pipe(Effect.provide(NodeHttpClient.layerNodeHttp)),
  );
});
