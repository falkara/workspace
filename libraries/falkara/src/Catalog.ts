import * as Palette from '@falkara/editor/Palette';
import * as Typing from '@falkara/editor/Typing';
import { Console, Effect, Option, Schema } from 'effect';
import { Argument } from 'effect/cli';

/** What the command says it is for, wherever it is mounted. */
export const description = 'Search the primitives that the boxes of a diagram of signals take.';

/** Every argument that the command accepts. */
export const flags = {
  search: Argument.String('search').pipe(
    Argument.withDescription(
      'A text that the name, the title, the category or the description of a primitive holds; every primitive where left out.',
    ),
    Argument.optional,
  ),
};

/** What the invocation said. */
export interface Inputs {
  readonly search: Option.Option<string>;
}

/** A schema of a port or a parameter of a primitive, with its type as a person reads it. */
const Port = Schema.Struct({ name: Schema.String, type: Schema.String });

/** A schema of a primitive that a box of a diagram of signals may be. */
export const Entry = Schema.Struct({
  /** The name that a box names the primitive by. */
  primitive: Schema.String,
  /** What the editor calls the primitive. */
  title: Schema.String,
  /** The category that the primitive belongs to. */
  category: Schema.String,
  /** What the primitive makes, in a sentence. */
  description: Schema.String,
  /** The input ports, each of which takes one wire. */
  inputs: Schema.Array(Port),
  /** The output ports, each of which any number of wires leave. */
  outputs: Schema.Array(Port),
  /** The parameters, which a box gives in its `values`. */
  parameters: Schema.Array(Port),
});

/** A primitive that a box of a diagram of signals may be. */
export type Entry = typeof Entry.Type;

const portsOf = (ports: ReadonlyArray<Palette.Port>) =>
  ports.map(({ name, type }) => ({ name, type: Typing.format(type) }));

/** Every primitive that a box of a diagram of signals may be, those that the palette of the editor leaves out among them. */
export const entries: ReadonlyArray<Entry> = Palette.ofSignals.map((primitive) => ({
  primitive: primitive.name,
  title: primitive.title,
  category: Palette.categoryTitleOf(primitive),
  description: primitive.description,
  inputs: portsOf(primitive.inputs),
  outputs: portsOf(primitive.outputs),
  parameters: portsOf(primitive.parameters),
}));

/**
 * Finds the primitives whose name, title, category or description holds a text, in any case.
 *
 * @param text The text, which every primitive holds where it is blank.
 */
export const search = (text: string): ReadonlyArray<Entry> => {
  const sought = text.trim().toLowerCase();
  return entries.filter(({ primitive, title, category, description }) =>
    [primitive, title, category, description].some((held) => held.toLowerCase().includes(sought)),
  );
};

const listOf = (ports: Entry['inputs']): string =>
  ports.map(({ name, type }) => `${name}: ${type}`).join(', ');

/**
 * Shows the primitives that hold a text, each with its parameters, its ports and what it makes.
 *
 * @param inputs What the invocation said.
 */
export const handler = Effect.fnUntraced(function* (inputs: Inputs) {
  const found = search(Option.getOrElse(inputs.search, () => ''));
  yield* Console.log(
    found.length === 0
      ? 'No primitive holds the text.'
      : found
          .map(({ primitive, description, inputs, outputs, parameters }) =>
            [
              `${primitive}${parameters.length === 0 ? '' : ` { ${listOf(parameters)} }`}`,
              `  (${listOf(inputs)}) → (${listOf(outputs)})`,
              `  ${description}`,
            ].join('\n'),
          )
          .join('\n\n'),
  );
});
