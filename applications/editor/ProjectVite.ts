import { NodeCrypto, NodeHttpServer, NodeServices } from '@effect/platform-node';
import * as Project from '@falkara/project';
import * as Server from '@falkara/project/Server';
import { Effect, Exit, Layer, Scope } from 'effect';
import type { Plugin } from 'vite-plus';

/**
 * Creates the plugin of the development server that creates the projects a person asks for in the editor, as the server of `falkara workspace edit` does, by the same package. The projects lie from the directory the development server runs in, and what Alchemy asks is asked in its terminal. The services of Node.js live as long as the server.
 */
export const plugin = (): Plugin => ({
  name: 'falkara-editor-project',
  // The development server alone, not the server Vitest runs the tests on, which serves no editor.
  apply: (_, { command, mode }) => command === 'serve' && mode !== 'test',
  configureServer: (server) =>
    Effect.runPromise(
      Effect.gen(function* () {
        // The scope the services of Node.js and every request run in, closed with the server.
        const scope = yield* Scope.make();
        const services = yield* Layer.buildWithScope(
          Layer.merge(NodeServices.layer, NodeCrypto.layerSecureRandom),
          scope,
        );
        // Alchemy sends no usage data from a development server, as no person was asked there.
        const { answer } = yield* Server.make({ telemetry: Effect.succeed(false) }).pipe(
          Effect.provideContext(services),
          Scope.provide(scope),
        );
        server.middlewares.use(
          Project.path,
          yield* NodeHttpServer.makeHandler(answer, { scope }).pipe(
            Effect.provideContext(services),
          ),
        );
        const context = yield* Effect.context<never>();
        server.httpServer?.once('close', () =>
          Effect.runForkWith(context)(Scope.close(scope, Exit.void)),
        );
      }),
    ),
});
