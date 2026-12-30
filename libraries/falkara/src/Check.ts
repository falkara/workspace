import * as Design from '@falkara/editor/Design';
import * as Diagnostics from '@falkara/editor/Diagnostics';
import * as Palette from '@falkara/editor/Palette';
import * as Value from '@falkara/editor/Value';
import { Kernel } from '@falkara/kernel';
import { Console, Effect, Option, Predicate, Rational, Record, Runtime, Schema } from 'effect';

import * as Diagram from '#src/Diagram';

/** What the command says it is for, wherever it is mounted. */
export const description =
  'Check a diagram of signals with the kernel of Lean, and show the first values of its outputs.';

/** Every argument that the command accepts. */
export const flags = { design: Diagram.argument };

/** What the invocation said. */
export interface Inputs {
  readonly design: string;
}

/** A schema of what the kernel of Lean says of a diagram of signals. */
export const Answer = Schema.Struct({
  /** The name of the diagram, which the name of its file gives. */
  design: Schema.String,
  /** Whether the kernel accepts the diagram, which it does where it refuses no part of it. */
  accepted: Schema.Boolean,
  /** Why the kernel refuses the diagram, each with the box, the port and the parameter that it names. */
  refusals: Schema.Array(Diagnostics.Refusal),
  /** The first values of every output of an accepted diagram, one to a step, by the id of its output box, as the kernel computes them. */
  outputs: Schema.Record(Schema.String, Schema.Array(Value.Value)),
});

/** What the kernel of Lean says of a diagram of signals. */
export type Answer = typeof Answer.Type;

/** The kernel of Lean refuses the diagram. */
export class CheckRefused extends Schema.TaggedError<
  CheckRefused,
  { readonly brand: unique symbol }
>()('CheckRefused', {
  /** The name of the diagram. */
  design: Schema.String,
  /** Why the kernel refuses the diagram, each with the box it concerns where it names one. */
  refusals: Schema.Array(Schema.String),
}) {
  /** Reported by the handler, which says what went wrong. */
  override readonly [Runtime.errorReported] = false;

  override get message() {
    return [`${this.design} is refused:`, ...this.refusals.map((refusal) => `  ${refusal}`)].join(
      '\n',
    );
  }
}

// The value of one output box among several, whose values a step gives as pairs nested to the right.
const componentOf = (value: Value.Value, index: number, count: number): Value.Value =>
  count === 1 || !Value.isPair(value)
    ? value
    : index === 0
      ? value.first
      : componentOf(value.second, index - 1, count - 1);

// The values of a run by its output boxes, which are those of the one primitive that gives no output.
const outputsOf = (design: Design.Design, values: ReadonlyArray<Value.Value>) => {
  const boxes = design.boxes.filter((box) =>
    Option.exists(Palette.find(box.primitive), ({ outputs }) => outputs.length === 0),
  );
  return Record.fromEntries(
    boxes.map(({ id }, index) => [
      id,
      values.map((value) => componentOf(value, index, boxes.length)),
    ]),
  );
};

/**
 * Has the kernel of Lean check a diagram of signals. A refused diagram is an answer, not a failure.
 *
 * @param file The path of the file of the diagram.
 */
export const check = Effect.fnUntraced(function* (file: string) {
  const kernel = yield* Kernel;
  const { name, bytes } = yield* Diagram.read(file);
  const { accepted, refusals, run } = yield* kernel
    .check(name, bytes)
    .pipe(Effect.flatMap((json) => Effect.orDie(decodeDiagnostics(json))));
  // The kernel ran the diagram, so its file is a design.
  const outputs =
    run === undefined
      ? {}
      : outputsOf(yield* Effect.orDie(decodeDesign(new TextDecoder().decode(bytes))), run.outputs);
  return { design: name, accepted, refusals, outputs } satisfies Answer;
});

const decodeDiagnostics = Schema.decodeUnknownEffect(Diagnostics.Diagnostics);
const decodeDesign = Schema.decodeEffect(Design.DesignJson);

// The words of a refusal, after the box that it names and the port or the parameter of the box.
const wordsOf = ({ box, port, parameter, message }: Diagnostics.Refusal): string => {
  const place = [box, port ?? parameter].filter(Predicate.isNotUndefined).join('.');
  return place === '' ? message : `${place}: ${message}`;
};

// A value as a person reads it, an ordering as the sign of the relation it stands for.
const textOf = (value: Value.Value): string => {
  if (Rational.isRational(value)) {
    return value.denominator === 1n ? String(value.numerator) : Rational.format(value);
  }
  if (Predicate.isNumber(value)) {
    return value < 0 ? '<' : value > 0 ? '>' : '=';
  }
  if (Predicate.isBigInt(value) || Predicate.isBoolean(value)) {
    return String(value);
  }
  return Value.isPair(value)
    ? `(${textOf(value.first)}, ${textOf(value.second)})`
    : [...value.opening.map(textOf), `${textOf(value.rest)}…`].join(', ');
};

/**
 * Checks a diagram of signals, and shows the first values of its outputs, or fails with every refusal.
 *
 * @param inputs What the invocation said.
 */
export const handler = Effect.fnUntraced(
  function* (inputs: Inputs) {
    const { design, accepted, refusals, outputs } = yield* check(inputs.design);
    if (!accepted) {
      return yield* new CheckRefused({ design, refusals: refusals.map(wordsOf) });
    }
    return yield* Console.log(
      [
        `${design} is accepted.`,
        ...Object.entries(outputs).map(
          ([box, values]) => `  ${box}: ${values.map(textOf).join(', ')}`,
        ),
      ].join('\n'),
    );
  },
  Effect.tapError((error) =>
    // The errors the command reports itself, which the runtime then leaves unlogged.
    error instanceof Diagram.NotADiagram || error instanceof CheckRefused
      ? Console.error(error.message)
      : Effect.void,
  ),
);
