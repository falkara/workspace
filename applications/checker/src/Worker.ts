import { ByteSize, Effect, Layer, Schema } from 'effect';
import { HttpIncomingMessage, HttpRouter, HttpServer } from 'effect/http';
import { HttpApiBuilder } from 'effect/http-api';

import { Api } from './Api';
import { Checker as Kernel } from './Checker';

/** A schema of a design file of a library of declarations, as far as the Worker reads the file, which the checker reads whole: its package ships as a library and it holds no box, as a diagram of signals may ship as a library too, such as `Accumulator.wiring.json`. */
const Library = Schema.fromJsonString(
  Schema.Struct({
    boxes: Schema.Array(Schema.Json).check(Schema.isMaxLength(0)),
    package: Schema.Struct({ kind: Schema.Literal('library') }),
  }),
);

/** Tells whether a design file holds a library of declarations; every other file is a diagram of signals, which the checker refuses where it is none. */
const isLibrary = (design: Uint8Array) =>
  Schema.decodeEffect(Library)(new TextDecoder().decode(design)).pipe(Effect.isSuccess);

/** The handlers of the paths of the checker: the capabilities with the identity of the image the checker holds, the diagnostics of a design for a check and for a run alike, as the diagnostics give the run, and the program of a diagram of signals with its test, at the path `<Name>.wiring` that the test imports it by, or the files of the package of a library. */
const Handlers = HttpApiBuilder.group(
  Api,
  'design',
  Effect.fn(function* (handlers) {
    const kernel = yield* Kernel;
    const check = (name: string, design: Uint8Array) =>
      isLibrary(design).pipe(
        Effect.flatMap((library) =>
          library ? kernel.checkLibrary(name, design) : kernel.check(name, design),
        ),
      );
    return handlers
      .handle('capabilities', () =>
        kernel.image.pipe(
          Effect.map(
            (image) => ({ check: true, run: true, program: true, expert: false, image }) as const,
          ),
        ),
      )
      .handle('check', ({ query, payload }) => check(query.name, payload))
      .handle('run', ({ query, payload }) => check(query.name, payload))
      .handle(
        'program',
        Effect.fnUntraced(function* ({ query: { name }, payload }) {
          return (yield* isLibrary(payload))
            ? { name, files: yield* kernel.packageLibrary(name, payload) }
            : { module: `${name}.wiring`, ...(yield* kernel.program(name, payload)) };
        }),
      );
  }),
);

/** The application a Durable Object serves: the API of the checker with its handlers and the checker, and a body of 256 KiB at most, as a design file is a few KiB and a library with the texts of its readme, its license and its changelog some 60 KiB, which Effect answers with 413 beyond. */
const Application = Layer.mergeAll(
  HttpApiBuilder.layer(Api).pipe(
    Layer.provide(Handlers),
    Layer.provide(Kernel.layer),
    Layer.provide(HttpServer.layerServices),
  ),
  Layer.succeed(HttpIncomingMessage.MaxBodySize)(ByteSize.kibibytes(256)),
);

/** The Durable Object that holds the checker: the application, built by the first request to the object, which instantiates the checker in turn, and kept with the object, so that the kernel of Lean checks the image once per object. */
export class Checker {
  readonly fetch = HttpRouter.toWebHandler(Application).handler;
}

/** The binding of the Worker to the namespace of its Durable Object, as far as the Worker uses it. */
interface Env {
  readonly Checker: {
    readonly getByName: (name: string) => {
      readonly fetch: (request: Request) => Promise<Response>;
    };
  };
}

/**
 * The Worker, served under `/design/` beside the editor: every request goes to the one Durable Object named `checker`, which holds the checker warm between requests.
 *
 * A body of another type than JSON, which the checker answers with 415 before it reads a byte, goes to the object without its body, the body cancelled here, as workerd fails a Worker whose request is still being read once its response has been sent; the object answers by the type that the headers still name.
 */
export default {
  fetch: (request: Request, env: Env) =>
    request.body === null ||
    (request.headers.get('content-type') ?? '').startsWith('application/json')
      ? env.Checker.getByName('checker').fetch(request)
      : request.body
          .cancel()
          .then(() => env.Checker.getByName('checker').fetch(new Request(request, { body: null }))),
};
