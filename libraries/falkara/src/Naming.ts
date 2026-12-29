import { Effect, Random, Result } from 'effect';
import { CliError, Flag } from 'effect/cli';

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

/**
 * Checks the value of a flag, and reports a refused one as every other flag that is wrong.
 *
 * @param flag The name of the flag.
 * @param validate The check.
 */
export const validatedBy = (
  flag: string,
  validate: (value: string) => Validated,
): ((self: Flag.Flag<string>) => Flag.Flag<string>) =>
  Flag.mapEffect((value: string) =>
    Effect.mapError(
      Effect.fromResult(validate(value)),
      (expected) => new CliError.InvalidValue({ option: flag, value, expected, kind: 'flag' }),
    ),
  );

/**
 * Gives the directory that a project goes into where none is given: its name in lowercase, without accents, and with hyphens for all but letters from `a` to `z` and digits, or `workspace` where that leaves nothing.
 *
 * @param name The name of the project.
 */
export const toDirectory = (name: string): string => {
  const slug = name
    .normalize('NFKD')
    .replace(/\p{Diacritic}/gu, '')
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-+|-+$/g, '');
  return `./${slug === '' ? 'workspace' : slug}`;
};
