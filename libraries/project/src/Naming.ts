import { Effect, Random, Result } from 'effect';

const adjectives = [
  'spectacular',
  'unstoppable',
  'hyped',
  'motivated',
  'winning',
  'admirable',
  'confident',
  'creative',
  'loved',
] as const;

const nouns = [
  'celin',
  'layla',
  'melvine',
  'fridolina',
  'lea',
  'elisabeth',
  'ellen',
  'jessica',
  'simi',
  'mared',
  'hinata',
  'jess',
  'ella',
  'emma',
  'julia',
  'gabby',
  'scarlett',
  'dominique',
  'maya',
  'hanna',
  'andrea',
  'lucy',
  'jayde',
  'anna',
  'safia',
  'kayla',
  'phallon',
] as const;

/** A random name for a project that a person has not named yet. */
export const suggestName = Effect.zipWith(
  Random.choice(adjectives),
  Random.choice(nouns),
  (adjective, noun) => `${adjective}-${noun}`,
);

// Windows refuses `<>:"|?*` in a path, so they are refused on every system, as a project may move to another one.
// eslint-disable-next-line no-control-regex -- rejecting control characters is the intent
const pathHostile = /[<>:"|?*\u0000-\u001F]/u;

// A letter or a number of any script, as `Проект` is as good a name as `Project`.
const hasWordCharacter = /[\p{L}\p{N}]/u;

// The only place where a path of Windows holds a colon, as in `C:\` or `d:/`.
const drivePrefix = /^[a-zA-Z]:(?=[\\/])/u;

/** An answer without the space around it, or why it is refused. */
export type Validated = Result.Result<string, string>;

/**
 * Checks the name of a project.
 *
 * @param value The name as a person gave it.
 */
export const validateName = (value: string): Validated => {
  const trimmed = value.trim();
  if (trimmed === '') {
    return Result.fail('Name cannot be empty.');
  }
  if (pathHostile.test(trimmed)) {
    return Result.fail('Name cannot contain < > : " | ? * or control characters.');
  }
  if (!hasWordCharacter.test(trimmed)) {
    return Result.fail('Name needs at least one letter or number.');
  }
  return Result.succeed(trimmed);
};

/**
 * Checks the directory of a project, which may be a path.
 *
 * @param value The directory as a person gave it.
 */
export const validateDirectory = (value: string): Validated => {
  const trimmed = value.trim();
  if (trimmed === '') {
    return Result.fail('Directory cannot be empty.');
  }
  if (pathHostile.test(trimmed.replace(drivePrefix, ''))) {
    return Result.fail('Directory cannot contain < > : " | ? * or control characters.');
  }
  // Windows drops the dot, and would write into another directory.
  if (trimmed.endsWith('.')) {
    return Result.fail('Directory cannot end with a dot.');
  }
  return Result.succeed(trimmed);
};

// Letters, digits, and single hyphens between them, 39 at most, as GitHub takes the name of an account.
const account = /^[a-z\d](?:-?[a-z\d]){0,38}$/iu;

/**
 * Checks the account of GitHub that owns the repository of a project.
 *
 * @param value The name of the account as a person gave it.
 */
export const validateOwner = (value: string): Validated => {
  const trimmed = value.trim();
  return trimmed.length <= 39 && account.test(trimmed)
    ? Result.succeed(trimmed)
    : Result.fail(
        'Owner is an account of GitHub: letters, numbers, and single hyphens between them.',
      );
};

// A name in lowercase, without accents, and with hyphens for all but letters from `a` to `z` and digits, or `workspace` where that leaves nothing.
const slugOf = (name: string): string => {
  const slug = name
    .normalize('NFKD')
    .replace(/\p{Diacritic}/gu, '')
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-+|-+$/g, '');
  return slug === '' ? 'workspace' : slug;
};

/**
 * Gives the repository of a project: its name without the scope of npm, as an account of GitHub takes the place of the scope, in lowercase, without accents, and with hyphens for all but letters from `a` to `z` and digits, or `workspace` where that leaves nothing.
 *
 * @param name The name of the project.
 */
export const toRepository = (name: string): string => slugOf(name.replace(/^@[^/]+\//, ''));

/**
 * Gives the directory that a project goes into where none is given: its name in lowercase, without accents, and with hyphens for all but letters from `a` to `z` and digits, or `workspace` where that leaves nothing.
 *
 * @param name The name of the project.
 */
export const toDirectory = (name: string): string => `./${slugOf(name)}`;
