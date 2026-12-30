/**
 * What a new project is, what can go wrong as it is created, and how the editor asks for it. The command line and the server create a project by these, and the editor in the browser reads this module alone, so it imports nothing that needs Node.js.
 */
import { Result, Schema } from 'effect';
import { Rpc, RpcGroup } from 'effect/rpc';

import * as Naming from '#src/Naming';

/**
 * How a project ships: as a library that other packages import, as an
 * application that npm installs as a command, or not at all.
 */
export const kinds = ['library', 'application', 'private'] as const;

/**
 * How a project ships, one of {@link kinds}.
 */
export type Kind = (typeof kinds)[number];

/** The kinds as a person chooses among them, each with its title and what it means. */
export const kindChoices = [
  { value: 'library', title: 'Library', description: 'Other packages import it.' },
  { value: 'application', title: 'Application', description: 'npm installs it as a command.' },
  { value: 'private', title: 'Private', description: 'It is never published.' },
] as const satisfies ReadonlyArray<{
  readonly value: Kind;
  readonly title: string;
  readonly description: string;
}>;

// A text that a check of `Naming` takes, refused for the reason that the check gives. The text holds the description, as JSON Schema has no word for the check and leaves out what stands on it.
const checked = (description: string, validate: (value: string) => Naming.Validated) =>
  Schema.String.annotate({ description }).check(
    Schema.makeFilter((value: string) =>
      Result.match(validate(value), { onFailure: (reason) => reason, onSuccess: () => true }),
    ),
  );

/** A schema of everything that creating a project takes, every answer given and described to an agent that gives it. */
export const Project = Schema.Struct({
  name: checked(
    'The name of the project, which its repository and its package take exactly as it is. GitHub decides whether it takes the name.',
    Naming.validateName,
  ),
  owner: checked(
    'The account of GitHub that owns the repository, a person or an organization. Ask the person rather than guess it.',
    Naming.validateOwner,
  ),
  directory: checked(
    'The directory of the project, from the one that the program runs in, such as `./` and the name of the project.',
    Naming.validateDirectory,
  ),
  kind: Schema.Literals(kinds).annotate({
    description: `How the project ships. ${kindChoices
      .map(({ value, description }) => `${value}: ${description}`)
      .join(' ')}`,
  }),
  install: Schema.Boolean.annotate({
    description:
      'Whether the dependencies are installed and the private repository is created on GitHub, rather than the files written alone.',
  }),
  force: Schema.Boolean.annotate({
    description: 'Whether files that are already there are replaced.',
  }),
});

/** Everything that creating a project takes. */
export type Project = typeof Project.Type;

/** A schema of a file that creating a project writes, and whether it replaces one that is already there. */
export const PlannedFile = Schema.Struct({ path: Schema.String, replaces: Schema.Boolean });

/** A file that creating a project writes. */
export type PlannedFile = typeof PlannedFile.Type;

/** A schema of a step of creating a project as it starts and as it is done. */
export const Step = Schema.Struct({
  label: Schema.String,
  state: Schema.Literals(['started', 'done']),
});

/** A step of creating a project as it starts or is done. */
export type Step = typeof Step.Type;

/** The directory already holds a file that would be written. */
export class Occupied extends Schema.TaggedError<Occupied, { readonly brand: unique symbol }>()(
  'Occupied',
  { path: Schema.String, root: Schema.String },
) {
  override get message(): string {
    return `${this.path} already exists in ${this.root}.`;
  }
}

/** GitHub already holds a repository of that name, whose settings a deployment would replace. */
export class RepositoryExists extends Schema.TaggedError<
  RepositoryExists,
  { readonly brand: unique symbol }
>()('RepositoryExists', { repository: Schema.String }) {
  override get message(): string {
    return `${this.repository} already exists on GitHub.`;
  }
}

/** GitHub takes no repository of that name, for the reason it gives in its own words. */
export class NameRefused extends Schema.TaggedError<
  NameRefused,
  { readonly brand: unique symbol }
>()('NameRefused', { reason: Schema.String }) {
  override get message(): string {
    return `GitHub refused the name: ${this.reason}.`;
  }
}

/** A program that creating a project runs ended with a failure. */
export class ProgramFailed extends Schema.TaggedError<
  ProgramFailed,
  { readonly brand: unique symbol }
>()('ProgramFailed', { program: Schema.String, output: Schema.String }) {
  override get message(): string {
    return `\`${this.program}\` failed.${this.output === '' ? '' : `\n\n${this.output}`}`;
  }
}

/** The system refused to read or write a file, or to start a program. */
export class SystemFailed extends Schema.TaggedError<
  SystemFailed,
  { readonly brand: unique symbol }
>()('SystemFailed', { reason: Schema.String }) {
  override get message(): string {
    return this.reason;
  }
}

/** A schema of everything that can go wrong as a project is created. */
export const CreationError = Schema.Union([
  Occupied,
  RepositoryExists,
  NameRefused,
  ProgramFailed,
  SystemFailed,
]);

/** Everything that can go wrong as a project is created. */
export type CreationError = typeof CreationError.Type;

/** A schema of the tools that a machine has of those that Falkara Workspace works with. */
export const Tools = Schema.Struct({
  /** The version of Git, or none where Git does not run. */
  git: Schema.NullOr(Schema.String),
});

/** The tools that a machine has of those that Falkara Workspace works with. */
export type Tools = typeof Tools.Type;

/** The path that the server beside the editor answers the requests of {@link Projects} at, with the slash at its end that the client of Effect asks with. */
export const path = '/project/';

/** What the editor asks the server beside it, which runs on the machine of the person. */
export class Projects extends RpcGroup.make(
  /** Where the server runs, which the directory of a project is taken from. */
  Rpc.make('Location', { success: Schema.Struct({ directory: Schema.String }) }),
  /** Which tools the machine has. */
  Rpc.make('Tools', { success: Tools }),
  /** Whether GitHub would take the repository, which fails where it refuses the name or already holds it. */
  Rpc.make('Check', {
    payload: { owner: Project.fields.owner, name: Project.fields.name },
    error: CreationError,
  }),
  /** Which files creating the project would write, as `--dry-run` shows them. */
  Rpc.make('Plan', {
    payload: Project,
    success: Schema.Array(PlannedFile),
    error: CreationError,
  }),
  /** Creates the project, giving every step as it starts and as it is done. */
  Rpc.make('Create', { payload: Project, success: Step, error: CreationError, stream: true }),
) {}
