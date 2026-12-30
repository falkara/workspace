import { Effect, FileSystem, Path, PathFilter } from 'effect';

import type { File } from '#src/Files';
import * as Package from '#src/Package';
import type { Repository } from '#src/Repository';

// npm leaves a `.gitignore` out of a package, so the template holds it under another name.
const renamed: Readonly<Record<string, string>> = { gitignore: '.gitignore' };

/**
 * Gives the files of a new project of its kind, with the `alchemy.run.ts` that declares its repository on GitHub.
 *
 * @param project The project, whose repository is named as it is.
 */
export const forWorkspace = (project: Package.Project & Repository) =>
  filesOf(project, 'empty', ['common', 'repository', project.kind], {
    name: project.name,
    owner: project.owner,
  });

/**
 * Gives the files of a new package for the program of a design, which takes the place of the starter code.
 *
 * @param project The package that the design names.
 */
export const forDesign = (project: Package.Project) =>
  filesOf(project, 'design', ['common', project.kind], { name: project.name });

// A text as it stands between the single quotes of TypeScript, as no rule keeps a quote out of a name before GitHub is asked.
const quoted = (value: string): string =>
  JSON.stringify(value)
    .slice(1, -1)
    .replaceAll("'", String.raw`\'`);

const filesOf = Effect.fnUntraced(function* (
  project: Package.Project,
  origin: 'empty' | 'design',
  templates: ReadonlyArray<string>,
  // What takes the place of each `{{key}}` in a template.
  values: Readonly<Record<string, string>>,
) {
  const fileSystem = yield* FileSystem.FileSystem;
  const path = yield* Path.Path;

  // The binary ships its templates, so one that is missing is a fault in the pack.
  return yield* Effect.orDie(
    Effect.gen(function* () {
      const files: Array<File> = [];
      for (const template of templates) {
        const root = yield* path.fromFileUrl(new URL(`templates/${template}/`, import.meta.url));
        const entries = yield* fileSystem.glob(PathFilter.select('**', { dot: true }), { root });
        for (const entry of entries) {
          const absolute = path.join(root, entry);
          const info = yield* fileSystem.stat(absolute);
          if (info.type !== 'File' || (origin === 'design' && entry.startsWith('src/'))) {
            continue;
          }
          files.push({
            path: renamed[entry] ?? entry,
            contents: (yield* fileSystem.readFileString(absolute)).replace(
              /\{\{(\w+)\}\}/g,
              (placeholder, key: string) => {
                const value = values[key];
                if (value === undefined) return placeholder;
                return entry.endsWith('.ts') ? quoted(value) : value;
              },
            ),
          });
        }
      }
      files.push({ path: 'package.json', contents: Package.manifestOf(project, origin) });
      return files;
    }),
  );
});
