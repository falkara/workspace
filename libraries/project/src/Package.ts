import simulationPackage from '@falkara/simulation/package.json' with { type: 'json' };
import workspacePackage from '@falkara/workspace/package.json' with { type: 'json' };
import { Match, Record } from 'effect';
import vitePlusPackage from 'vite-plus/package.json' with { type: 'json' };

import packageJson from '#package.json' with { type: 'json' };
import type { Kind } from '#src/Project';

/**
 * The version of the skeleton that a project starts from, which its
 * `package.json` records under `falkara.skeleton`, so that a later version of
 * the command line knows which migrations the project still lacks.
 */
export const skeleton = 1;

/**
 * What a project is, as far as its `package.json` tells.
 */
export interface Project {
  readonly name: string;
  readonly kind: Kind;
}

// The versions a new project takes are those this package declares, so the bot that moves the dependencies of the repository moves those of every new project with them.
const effect = packageJson.dependencies.effect;
const platformNode = packageJson.devDependencies['@effect/platform-node'];
const workspace = `^${workspacePackage.version}`;

/**
 * What the program of a design imports as it runs besides Effect, which a package made from the design depends on: Falkara Simulation, whose machines its boxes are, at the version this command line is released with.
 */
const designDependencies = {
  '@falkara/simulation': `^${simulationPackage.version}`,
};

// The tools that every project checks and tests itself with, at the versions this package checks and tests its templates with.
const tools = {
  '@effect/tsgo': packageJson.devDependencies['@effect/tsgo'],
  '@effect/vitest': packageJson.devDependencies['@effect/vitest'],
  '@falkara/workspace': workspace,
  '@types/node': packageJson.devDependencies['@types/node'],
  typescript: packageJson.devDependencies.typescript,
  'vite-plus': packageJson.devDependencies['vite-plus'],
};

// What `alchemy.run.ts` runs on: Alchemy, its provider of GitHub, and the platform that its command takes from the project.
const deployment = {
  '@alchemy.run/github': packageJson.devDependencies['@alchemy.run/github'],
  '@effect/platform-node': platformNode,
  alchemy: packageJson.devDependencies.alchemy,
};

// Vitest comes with Vite+, pinned to the version it bundles, so that `@effect/vitest` and `vp test` share one copy of it.
const overrides = { vitest: vitePlusPackage.dependencies.vitest };

// The name of the command of an application: its name without the scope, as npm installs it.
const commandOf = (name: string): string => name.replace(/^@[^/]+\//, '');

// The fields that only some kinds of project take.
interface Shipping {
  readonly private?: true;
  readonly files?: ReadonlyArray<string>;
  readonly sideEffects?: false;
  readonly exports?: Readonly<Record<string, { readonly types: string; readonly default: string }>>;
  readonly bin?: Readonly<Record<string, string>>;
  readonly scripts: Readonly<Record<string, string>>;
  readonly dependencies?: Readonly<Record<string, string>>;
  readonly peerDependencies?: Readonly<Record<string, string>>;
  readonly devDependencies: Readonly<Record<string, string>>;
}

// The fields that only one kind of project takes: what it exports and depends on, or that it is never published.
const shippingOf = (project: Project): Shipping =>
  Match.value(project.kind).pipe(
    Match.when('library', (): Shipping => ({
      files: ['dist'],
      sideEffects: false,
      exports: { '.': { types: './dist/Entrypoint.d.mts', default: './dist/Entrypoint.mjs' } },
      scripts: { prepack: 'vp pack' },
      peerDependencies: { effect: `^${effect}` },
      devDependencies: { effect },
    })),
    Match.when('application', (): Shipping => ({
      files: ['dist'],
      bin: { [commandOf(project.name)]: './dist/Entrypoint.mjs' },
      scripts: { prepack: 'vp pack' },
      dependencies: { '@effect/platform-node': platformNode, effect },
      devDependencies: {},
    })),
    Match.when('private', (): Shipping => ({
      private: true,
      scripts: {},
      dependencies: { effect },
      devDependencies: {},
    })),
    Match.exhaustive,
  );

/**
 * Gives the `package.json` of a new project, with the fields that its kind
 * takes and the version of the skeleton it starts from.
 *
 * @param project The name and the kind of the project.
 * @param origin Whether the project starts empty, with a repository of its own that `alchemy.run.ts` declares, or from a design, whose program imports `designDependencies` as it runs.
 */
export const manifestOf = (project: Project, origin: 'empty' | 'design'): string => {
  const kind: Shipping = shippingOf(project);
  const shipping: Shipping =
    origin === 'design'
      ? { ...kind, dependencies: { ...kind.dependencies, ...designDependencies } }
      : {
          ...kind,
          scripts: { ...kind.scripts, deploy: 'alchemy deploy --stage production' },
          // Everything of the deployment that the project does not depend on as it runs already.
          devDependencies: {
            ...kind.devDependencies,
            ...Record.filter(deployment, (_, name) => kind.dependencies?.[name] === undefined),
          },
        };
  // The fields in the order that oxfmt sorts a `package.json` into, every field that a kind leaves out undefined, which the JSON leaves out in turn, so a new project passes its own check.
  const manifest = {
    name: project.name,
    version: '0.0.0',
    private: shipping.private,
    bin: shipping.bin,
    files: shipping.files,
    type: 'module',
    sideEffects: shipping.sideEffects,
    exports: shipping.exports,
    scripts: sorted({
      check: 'vp check',
      // The rules of Effect, which the configuration of Falkara Workspace lints with, patched into TypeScript and oxlint as every install of the project ends.
      prepare: 'effect-tsgo patch --typescript --oxlint --tsrs',
      test: 'vp test',
      ...shipping.scripts,
    }),
    dependencies: shipping.dependencies && sorted(shipping.dependencies),
    devDependencies: sorted({ ...shipping.devDependencies, ...tools }),
    peerDependencies: shipping.peerDependencies && sorted(shipping.peerDependencies),
    overrides,
    falkara: { skeleton },
  };
  return `${JSON.stringify(manifest, null, 2)}\n`;
};

// A record with its keys in the order of their names, as oxfmt sorts the dependencies of a `package.json`.
const sorted = (record: Readonly<Record<string, string>>): Record<string, string> =>
  Object.fromEntries(
    Object.entries(record).sort(([first], [second]) => first.localeCompare(second)),
  );
