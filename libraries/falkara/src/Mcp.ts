/**
 * The server of the Model Context Protocol, by which an agent does what a person does with the commands of Falkara Workspace. Every tool calls the function that its command calls, so the two answer alike.
 */
import { CheckerUnavailable, ImageRejected, Kernel } from '@falkara/kernel';
import * as Project from '@falkara/project';
import * as Creation from '@falkara/project/Creation';
import * as Repository from '@falkara/project/Repository';
import {
  Context,
  Duration,
  Effect,
  type FileSystem,
  Layer,
  Logger,
  Option,
  Path,
  type PlatformError,
  Predicate,
  Ref,
  References,
  Schema,
} from 'effect';
import { McpProtocol, McpSchema, McpServer, Tool, Toolkit } from 'effect/ai';
import type { UserDirectories } from 'effect/persistence';

import type { Manifest } from '#src/Binary';
import * as Catalog from '#src/Catalog';
import * as Check from '#src/Check';
import * as Consent from '#src/Consent';
import * as Diagram from '#src/Diagram';
import * as Export from '#src/Export';
import * as Format from '#src/Format';

/** What the command says it is for, wherever it is mounted. */
export const description =
  'Serve the tools of Falkara Workspace to an agent, by the Model Context Protocol over standard input and output.';

const instructions = `\
Falkara Workspace makes software from designs that the kernel of Lean checks. A design is a diagram of signals, a file <Name>${Diagram.extension} of boxes and the wires between them, which you write and change as any other file.

1. Call read_format once, for the rules of the file, its JSON Schema, and an example.
2. Call search_catalog for the primitives that a box may be, with their ports and their parameters.
3. Write the file, and call check_design. Repair every refusal at the box that it names, and check again until the design is accepted.
4. Compare the outputs of the answer with what the design is to compute, as the kernel accepts every design that is well formed.
5. Call export_design for the program of Effect and its test. Never change the program by hand, as every export writes it anew.

create_project starts a project with a repository on GitHub. Paths are taken from the directory that the server runs in.`;

const design = Schema.String.annotate({
  description: `The path of the diagram of signals, a file <Name>${Diagram.extension}.`,
});

const Unavailable = Schema.Union([CheckerUnavailable, ImageRejected]);

const SearchCatalog = Tool.make('search_catalog', {
  description:
    'Gives the primitives that a box of a design may be, each with its ports, its parameters and what it makes. A type after a question mark is any type, the same wherever it stands in one primitive.',
  parameters: Schema.Struct({
    search: Schema.optionalKey(
      Schema.String.annotate({
        description:
          'A text that the name, the title, the category or the description of a primitive holds. Every primitive is given where it is left out.',
      }),
    ),
  }),
  success: Schema.Struct({ primitives: Schema.Array(Catalog.Entry) }),
})
  .annotate(Tool.Title, 'Search the catalog')
  .annotate(Tool.Readonly, true)
  .annotate(Tool.Idempotent, true)
  .annotate(Tool.OpenWorld, false);

const ReadFormat = Tool.make('read_format', {
  description:
    'Gives how the file of a design is written: its rules, its JSON Schema, and an example that the kernel of Lean accepts.',
  success: Format.Format,
})
  .annotate(Tool.Title, 'Read the format of a design')
  .annotate(Tool.Readonly, true)
  .annotate(Tool.Idempotent, true)
  .annotate(Tool.OpenWorld, false);

const CheckDesign = Tool.make('check_design', {
  description:
    'Has the kernel of Lean check a design and run it on the values of its input boxes. Gives whether the design is accepted, every refusal with the box, the port and the parameter that it names, and the first values of every output by the id of its box. Writes nothing.',
  parameters: Schema.Struct({ design }),
  success: Check.Answer,
  failure: Schema.Union([Diagram.NotADiagram, Project.SystemFailed, Unavailable]),
})
  .annotate(Tool.Title, 'Check a design')
  .annotate(Tool.Readonly, true)
  .annotate(Tool.Idempotent, true)
  .annotate(Tool.OpenWorld, false);

const ExportDesign = Tool.make('export_design', {
  description:
    'Writes the program of Effect of a design and the test of the program, or the package that the design names, over what an earlier export wrote. Writes nothing where the kernel of Lean refuses the design.',
  parameters: Schema.Struct({
    design,
    directory: Schema.optionalKey(
      Schema.String.annotate({
        description:
          'The directory to write into. Where it is left out, the program lies beside the design, and a package in a directory named after it there.',
      }),
    ),
  }),
  success: Schema.Struct({ written: Schema.Array(Schema.String) }),
  failure: Schema.Union([
    Diagram.NotADiagram,
    Export.ExportRefused,
    Export.ApplicationUnsupported,
    Project.SystemFailed,
    Unavailable,
  ]),
})
  .annotate(Tool.Title, 'Export a design')
  .annotate(Tool.Idempotent, true)
  .annotate(Tool.OpenWorld, false);

const PlanProject = Tool.make('plan_project', {
  description:
    'Gives the files that create_project would write with the same answers, and writes none of them. Where the project is to be installed, also asks GitHub whether it takes the repository.',
  parameters: Project.Project,
  success: Schema.Struct({ files: Schema.Array(Project.PlannedFile) }),
  failure: Project.CreationError,
})
  .annotate(Tool.Title, 'Plan a project')
  .annotate(Tool.Readonly, true)
  .annotate(Tool.Idempotent, true);

const CreateProject = Tool.make('create_project', {
  description:
    'Creates a project of Falkara Workspace: writes its files and, with `install`, installs its dependencies, creates its private repository on GitHub with Alchemy, and pushes the first commit. It may take minutes. Nothing is written where GitHub refuses the repository or already holds it. A later step that fails leaves the project as far as it got. Where Alchemy is not signed in to GitHub, the person runs `npm run deploy` in the project themself, as only a person signs in.',
  parameters: Project.Project,
  success: Schema.Struct({
    directory: Schema.String,
    /** The repository on GitHub, or none where the files were written alone. */
    repository: Schema.NullOr(Schema.String),
  }),
  failure: Project.CreationError,
  dependencies: [McpSchema.McpRequestContext],
}).annotate(Tool.Title, 'Create a project');

/** The tools that an agent is given, one to each command that ends with an answer. */
export const tools = Toolkit.make(
  SearchCatalog,
  ReadFormat,
  CheckDesign,
  ExportDesign,
  PlanProject,
  CreateProject,
);

const systemFailed = (error: PlatformError.PlatformError) =>
  Effect.fail(new Project.SystemFailed({ reason: error.message }));

/** An effect that instantiates the kernel of Lean from the files of the system. */
export type Instantiate = Effect.Effect<
  Kernel['Service'],
  CheckerUnavailable | ImageRejected,
  FileSystem.FileSystem | Path.Path
>;

const handlers = (instantiate: Instantiate) =>
  tools.toLayer(
    Effect.gen(function* () {
      const server = yield* McpServer.McpServer;
      const services = Context.add(
        yield* Effect.context<Creation.Services | UserDirectories.UserDirectories>(),
        // The standard input and output carry the protocol, so no program of a tool may read or write them.
        Repository.Attended,
        false,
      );
      // Instantiated by the first design, as an agent that waits for the server to start gives up on it, and anew after a crash, as nobody knows the state it left.
      const [kernel, invalidate] = yield* Effect.cachedInvalidateWithTTL(
        Effect.uninterruptible(instantiate),
        Duration.infinity,
      );
      const checked = <A, E2, R2>(self: Effect.Effect<A, E2, R2>) =>
        self.pipe(
          Effect.provideServiceEffect(Kernel, kernel),
          Effect.tapError((error) =>
            Predicate.isTagged(error, 'CheckerUnavailable') ? invalidate : Effect.void,
          ),
        );

      return {
        search_catalog: ({ search = '' }) => Effect.succeed({ primitives: Catalog.search(search) }),
        read_format: () => Effect.succeed(Format.format),
        check_design: ({ design }) =>
          Check.check(design).pipe(
            checked,
            Effect.catchTag('PlatformError', systemFailed),
            Effect.provideContext(services),
          ),
        export_design: ({ design, directory }) =>
          Export.write({ design, directory: Option.fromUndefinedOr(directory) }).pipe(
            checked,
            Effect.map((written) => ({ written })),
            Effect.catchTag('PlatformError', systemFailed),
            Effect.provideContext(services),
          ),
        plan_project: (project) =>
          (project.install ? Repository.ensureFree(project) : Effect.void).pipe(
            Effect.andThen(Creation.plan(project)),
            Effect.map(({ files }) => ({
              files: files.map(({ path, replaces }) => ({ path, replaces })),
            })),
            Effect.catchTag('PlatformError', systemFailed),
            Effect.provideContext(services),
          ),
        create_project: Effect.fnUntraced(
          function* (project) {
            const path = yield* Path.Path;
            const { requestMetadata } = yield* McpSchema.McpRequestContext;
            const token = requestMetadata?.['progressToken'];
            const steps = yield* Ref.make(0);
            // Says which step starts, where the agent asked to hear of it, as some give up on a tool that stays silent.
            const step = <A, E, R>(message: string, work: Effect.Effect<A, E, R>) =>
              Ref.updateAndGet(steps, (count) => count + 1).pipe(
                Effect.tap((progress) =>
                  isToken(token)
                    ? server.notifications['notifications/progress']({
                        progressToken: token,
                        progress,
                        message,
                      })
                    : Effect.void,
                ),
                Effect.andThen(work),
              );
            yield* Creation.create<never>(project, {
              step,
              talking: step,
              telemetry: yield* Consent.granted,
            });
            return {
              directory: path.resolve(project.directory),
              repository: project.install ? `${project.owner}/${project.name}` : null,
            };
          },
          Effect.catchTag('PlatformError', systemFailed),
          Effect.provideContext(services),
        ),
      };
    }),
  );

const isToken = Schema.is(McpSchema.ProgressToken);

/**
 * Registers the tools with the server of the Model Context Protocol that it is given.
 *
 * @param instantiate Instantiates the kernel of Lean, which the first design asks for.
 */
export const registrations = (instantiate: Instantiate) =>
  McpServer.toolkit(tools).pipe(Layer.provide(handlers(instantiate)));

/** Every version of the protocol that an agent may speak, the latest first. */
export const protocols = [
  McpProtocol.v2026_07_28,
  McpProtocol.v2025_11_25,
  McpProtocol.v2025_06_18,
  McpProtocol.v2025_03_26,
  McpProtocol.v2024_11_05,
] as const;

/**
 * Serves the tools until the agent closes the standard input of the process, whose standard output carries the protocol alone.
 *
 * @param manifest The `package.json` of the binary.
 * @param instantiate Instantiates the kernel of Lean, which the first design asks for.
 */
export const serve = (manifest: Manifest, instantiate: Instantiate) =>
  Layer.launch(
    McpServer.layerStdio({
      name: manifest.name,
      version: manifest.version,
      instructions,
      protocols,
      registrations: registrations(instantiate),
    }),
  ).pipe(
    Effect.provide(Logger.layer([Logger.withConsoleError(Logger.formatLogFmt)])),
    // The spans of the server hold what the agent sent, which the question on telemetry promises never to send on.
    Effect.provideService(References.TracerEnabled, false),
  );
