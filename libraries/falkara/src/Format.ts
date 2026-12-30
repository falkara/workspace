import * as Design from '@falkara/editor/Design';
import accumulator from '@falkara/editor/designs/Accumulator.wiring.json' with { type: 'json' };
import { Console, Schema } from 'effect';

import * as Diagram from '#src/Diagram';

/** What the command says it is for, wherever it is mounted. */
export const description =
  'Show how the file of a diagram of signals is written: its rules, its JSON Schema, and an example.';

/** A schema of how the file of a diagram of signals is written. */
export const Format = Schema.Struct({
  /** What the JSON Schema cannot say of the file. */
  rules: Schema.Array(Schema.String),
  /** The JSON Schema of the file, as the theory states its form. */
  schema: Schema.Json,
  /** A diagram that the kernel of Lean accepts, the running sum of its input. */
  example: Schema.Json,
});

const { schema, definitions } = Schema.toJsonSchemaDocument(Design.Design);

/** How the file of a diagram of signals is written, whose form the theory states and whose example the editor offers. */
export const format: typeof Format.Type = {
  rules: [
    `The file is named <Name>${Diagram.extension}, where the name is a letter and then letters, digits and underscores.`,
    'Every box has an id of its own, and names its primitive as the catalog does.',
    'A wire leaves an output port and enters an input port of the same type. Every input port takes exactly one wire.',
    'The values of the parameters of a box stand in `values`, by the names of the parameters. `parameters` stays empty, as it holds texts of Lean, which the kernel does not elaborate.',
    'An input box gives the values that the kernel runs the diagram on: those that the stream opens with, and the one it goes on with forever.',
    'A loop of wires goes through a box of `Wiring.delay`, which gives at every step what it took at the step before.',
    'Positions are in pixels and only place the boxes for a person who opens the file in the editor.',
    '`package` is left out, or names the package that the export writes, with its kind.',
  ],
  schema: Schema.decodeUnknownSync(Schema.Json)({ ...schema, $defs: definitions }),
  example: accumulator,
};

/** Shows how the file of a diagram of signals is written, as JSON. */
export const handler = Console.log(JSON.stringify(format, null, 2));
