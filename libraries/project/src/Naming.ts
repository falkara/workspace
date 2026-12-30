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

// The only place where a path of Windows holds a colon, as in `C:\` or `d:/`.
const drivePrefix = /^[a-zA-Z]:(?=[\\/])/u;

/** An answer without the space around it, or why it is refused. */
export type Validated = Result.Result<string, string>;

/**
 * Checks that the name of a project is given. Which names a repository takes is for its host to say, which `Repository.ensureFree` asks through Git, so no rule of a host is stated here.
 *
 * @param value The name as a person gave it.
 */
export const validateName = (value: string): Validated => {
  const trimmed = value.trim();
  return trimmed === '' ? Result.fail('Name cannot be empty.') : Result.succeed(trimmed);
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
 * Checks that the account that owns the repository of a project is given, whose name is for the host of the repository to judge as well.
 *
 * @param value The name of the account as a person gave it.
 */
export const validateOwner = (value: string): Validated => {
  const trimmed = value.trim();
  return trimmed === '' ? Result.fail('Owner cannot be empty.') : Result.succeed(trimmed);
};

/**
 * Gives the directory that a project goes into where none is given, named as the project is, as Git names the directory of a clone.
 *
 * @param name The name of the project.
 */
export const toDirectory = (name: string): string => `./${name.trim()}`;
