import * as fs from 'node:fs';
import { stripTypeScriptTypes } from 'node:module';
import * as path from 'node:path';

import { format } from 'vite-plus/fmt';

/**
 * Compares the JavaScript that the translator erases from its TypeScript with what the type stripper of Node.js gives of the same TypeScript, after formatting both, and exits with 1 at the first file that differs.
 *
 * @param typedDirectory The directory of the TypeScript that the translator writes, such as `libraries/presentation/src`.
 * @param javascriptDirectory The directory of the JavaScript that the translator erases from it.
 */
const compare = async (typedDirectory: string, javascriptDirectory: string): Promise<void> => {
  // The comments go before the comparison, as the erasure drops the comment of every declaration of a type with the declaration, where the type stripper keeps it, and the blank lines go after the formatting, as the two leave a declaration of a type behind as a blank line or as nothing.
  const normalized = async (fileName: string, code: string): Promise<string> => {
    const formatted = await format(
      fileName,
      code.replace(/\/\*\*[\s\S]*?\*\//g, '').replace(/^\s*\/\/.*$/gm, ''),
      {
        singleQuote: true,
      },
    );
    if (formatted.errors.length > 0) {
      throw new Error(`${fileName} does not parse: ${JSON.stringify(formatted.errors)}`);
    }
    return formatted.code
      .split('\n')
      .filter((line) => line.trim() !== '')
      .join('\n');
  };

  // The modules that the translator writes, without their tests, which it never erases.
  const typedFiles = fs
    .readdirSync(typedDirectory, { recursive: true, encoding: 'utf8' })
    .filter((file) => file.endsWith('.ts') && !file.endsWith('.test.ts'))
    .filter((file) =>
      fs
        .readFileSync(path.join(typedDirectory, file), 'utf8')
        .startsWith('// Written by the translator'),
    );

  if (typedFiles.length === 0) {
    console.error(`${typedDirectory} holds no module that the translator writes.`);
    process.exit(1);
  }

  for (const file of typedFiles) {
    const javascriptFile = path.join(javascriptDirectory, file.replace(/\.ts$/, '.js'));
    if (!fs.existsSync(javascriptFile)) {
      console.error(`${javascriptFile} is missing.`);
      process.exit(1);
    }
    const stripped = await normalized(
      file.replace(/\.ts$/, '.js'),
      stripTypeScriptTypes(fs.readFileSync(path.join(typedDirectory, file), 'utf8')),
    );
    const erased = await normalized(javascriptFile, fs.readFileSync(javascriptFile, 'utf8'));
    if (stripped !== erased) {
      console.error(
        `${javascriptFile} differs from the type stripper:\n\n${erased}\n\n${stripped}`,
      );
      process.exit(1);
    }
  }
  console.log(
    `${typedFiles.length} files of ${typedDirectory} erase as the type stripper strips them.`,
  );
};

const [typedDirectory, javascriptDirectory] = process.argv.slice(2);
if (typedDirectory === undefined || javascriptDirectory === undefined) {
  console.error('Usage: node scripts/compare-erasure.ts <typed directory> <JavaScript directory>');
  process.exit(1);
}
await compare(typedDirectory, javascriptDirectory);
