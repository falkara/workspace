import * as Project from '@falkara/project';
import { Context, Effect, Exit, Layer, type Option, Stream } from 'effect';
import { HttpClient } from 'effect/http';
import { RpcClient, type RpcClientError, RpcSerialization } from 'effect/rpc';

/** Everything that stops a request for a project: what went wrong as it was created, or no answer of the server. */
export type Failure = Project.CreationError | RpcClientError.RpcClientError;

/** The projects that the server beside the editor creates on the machine of the person, as the command `falkara workspace create` does, by the same package. The page offers them by observation, as it offers what the checker can do. */
export class Projects extends Context.Service<
  Projects,
  {
    /** The directory the server runs in, or nothing where no server creates projects, as on a site. */
    readonly location: Effect.Effect<Option.Option<string>>;
    /** The tools of the machine the server runs on, or nothing where no server works on one, as on a site. */
    readonly tools: Effect.Effect<Option.Option<Project.Tools>>;
    /** Whether GitHub would take a repository, which fails where it refuses the name or already holds it. */
    readonly check: (
      repository: Pick<Project.Project, 'owner' | 'name'>,
    ) => Effect.Effect<void, Failure>;
    /** The files that creating a project would write. */
    readonly plan: (
      project: Project.Project,
    ) => Effect.Effect<ReadonlyArray<Project.PlannedFile>, Failure>;
    /** Creates a project, and gives every step as it starts and as it is done. */
    readonly create: (project: Project.Project) => Stream.Stream<Project.Step, Failure>;
  }
>()('editor/Projects') {
  /** The projects of the server of the same origin, asked by RPC over the HTTP client of Effect. */
  static readonly layer = Layer.effect(
    Projects,
    Effect.gen(function* () {
      const client = yield* RpcClient.make(Project.Projects);
      return Projects.of({
        // Whatever a site answers in place of the server is no answer of it.
        location: client.Location().pipe(
          Effect.map(({ directory }) => directory),
          Effect.exit,
          Effect.map(Exit.getSuccess),
        ),
        tools: client.Tools().pipe(Effect.exit, Effect.map(Exit.getSuccess)),
        check: (repository) => client.Check(repository),
        plan: (project) => client.Plan(project),
        create: (project) => client.Create(project),
      });
    }),
  ).pipe(
    Layer.provide(
      RpcClient.layerProtocolHttp({ url: Project.path }).pipe(
        Layer.provide(RpcSerialization.layerNdjson),
        // A site answers a request for a project with a page of its own and a status that says there is none.
        Layer.provide(
          Layer.effect(
            HttpClient.HttpClient,
            Effect.map(HttpClient.HttpClient, HttpClient.filterStatusOk),
          ),
        ),
      ),
    ),
  );

  /** What a test gives in place of the server, none of whose parts it needs unless it says so. */
  static readonly layerTest = (projects: Partial<Projects['Service']> = {}) =>
    Layer.succeed(Projects)(
      Projects.of({
        location: Effect.succeedNone,
        tools: Effect.succeedNone,
        check: () => Effect.void,
        plan: () => Effect.succeed([]),
        create: () => Stream.empty,
        ...projects,
      }),
    );
}

/**
 * Says what stopped a request for a project, and how to go on in the dialog where a choice there gets past it.
 *
 * @param failure What stopped it.
 */
export const reasonOf = (failure: Failure): string => {
  switch (failure._tag) {
    case 'Occupied':
      return `${failure.message} Tick Replace files, or choose an empty directory.`;
    case 'NameRefused':
    case 'RepositoryExists':
      return `${failure.message} Choose another name or owner.`;
    default:
      return failure.message;
  }
};
