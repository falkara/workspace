import { Effect, Random, Schema } from 'effect';
import { Command } from 'effect/ui';

import { EditorMessage } from '#src/EditorDefinition';

/** The first words of a drawn name, each a plain word that says how a thing is. */
export const qualities = [
  'amber',
  'ancient',
  'bold',
  'brave',
  'bright',
  'calm',
  'clever',
  'copper',
  'crisp',
  'deep',
  'eager',
  'early',
  'even',
  'fair',
  'gentle',
  'golden',
  'hidden',
  'humble',
  'ivory',
  'keen',
  'kind',
  'lively',
  'lucid',
  'mellow',
  'noble',
  'patient',
  'quiet',
  'rapid',
  'silver',
  'steady',
  'vivid',
  'wise',
] as const;

/** The second words of a drawn name, each a plain word for a thing. */
export const things = [
  'anchor',
  'beacon',
  'bridge',
  'canyon',
  'cedar',
  'comet',
  'delta',
  'ember',
  'falcon',
  'forest',
  'garden',
  'harbor',
  'island',
  'lantern',
  'meadow',
  'mirror',
  'orbit',
  'otter',
  'pebble',
  'prairie',
  'quartz',
  'river',
  'summit',
  'thicket',
  'timber',
  'valley',
  'violet',
  'willow',
  'window',
  'winter',
  'zenith',
  'zephyr',
] as const;

/** A name drawn for a package that has none yet: a quality and a thing in lowercase, joined by `-`, one of 1,024, by the random numbers of Effect, so that a seed gives the same name again. */
export const drawn: Effect.Effect<string> = Effect.gen(function* () {
  const quality = yield* Random.choice(qualities);
  const thing = yield* Random.choice(things);
  return `${quality}-${thing}`;
});

/** The Command that draws the name of a package the design is to start, and says the name, with whether the start screen is left for it. */
export const NamePackage = Command.make(
  'editor/NamePackage',
  { args: { start: Schema.Boolean } },
  ({ start }) => Effect.map(drawn, (name) => EditorMessage.NamedPackage({ name, start })),
);
