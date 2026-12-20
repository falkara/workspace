import * as fs from 'node:fs';
import * as path from 'node:path';

// The package of a library as its design names it, with the fields that Changesets moves.
interface Package {
  readonly name: string;
  readonly kind: string;
  readonly version?: string;
  readonly changelog?: string;
}

// The root of the repository, which holds the libraries.
const root = path.resolve(import.meta.dirname, '..');

/**
 * Carries what `changeset version` writes into the package of every library made from a design back into its design, the version from `package.json` and the changes below the title of `CHANGELOG.md`, so that the design stays the source of every file of the package and the program `elaborator` writes the files as Changesets left them.
 */
for (const library of fs.readdirSync(path.join(root, 'libraries'))) {
  const directory = path.join(root, 'libraries', library);
  for (const file of fs.readdirSync(directory).filter((name) => name.endsWith('.library.json'))) {
    const designPath = path.join(directory, file);
    const design: { readonly package?: Package } = JSON.parse(fs.readFileSync(designPath, 'utf8'));
    // A design that states no version publishes no package, as that of `libraries/cli`, so Changesets writes none for it.
    if (design.package?.kind !== 'library' || design.package.version === undefined) {
      continue;
    }
    const manifest: { readonly version: string } = JSON.parse(
      fs.readFileSync(path.join(directory, 'package.json'), 'utf8'),
    );
    const changelog = fs.readFileSync(path.join(directory, 'CHANGELOG.md'), 'utf8');
    // The title that the program `elaborator` writes above the changes, which Changesets keeps.
    const title = `# ${design.package.name}\n\n`;
    if (!changelog.startsWith(title)) {
      console.error(`${path.join(directory, 'CHANGELOG.md')} opens with no title ${title.trim()}.`);
      process.exit(1);
    }
    const adopted = {
      ...design,
      package: {
        ...design.package,
        version: manifest.version,
        changelog: changelog.slice(title.length),
      },
    };
    fs.writeFileSync(designPath, `${JSON.stringify(adopted, null, 2)}\n`);
  }
}
