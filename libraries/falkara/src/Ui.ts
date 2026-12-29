import {
  Effect,
  Exit,
  Fiber,
  Inspectable,
  Layer,
  Logger,
  type LogLevel,
  References,
  Schedule,
  Terminal,
} from 'effect';
import { CliOutput, Prompt, TerminalCapabilities } from 'effect/cli';

/** Ways to set off a piece of text, each of which leaves the text plain where the terminal takes no color. */
export interface Ink {
  readonly strong: (text: string) => string;
  readonly subtle: (text: string) => string;
  readonly accent: (text: string) => string;
  readonly good: (text: string) => string;
  readonly bad: (text: string) => string;
  readonly warning: (text: string) => string;
}

// The theme of the prompts holds every color, so all output changes with it.
const inkOf = (theme: Prompt.Theme): Ink => {
  const paint = (color: string) => (text: string) =>
    theme.colors ? `${color}${text}\x1b[0m` : text;
  return {
    strong: paint(theme.submittedColor),
    subtle: paint(theme.mutedColor),
    accent: paint(theme.primaryColor),
    good: paint(theme.successColor),
    bad: paint(theme.errorColor),
    warning: paint('\x1b[33m'),
  };
};

const theme = Layer.effect(Prompt.Theme)(
  Effect.map(TerminalCapabilities.TerminalCapabilities, ({ canColor }) =>
    Prompt.makeTheme({
      prefix: '',
      pointer: '•',
      pointerSmall: '',
      descriptionSeparator: '',
      ellipsis: '',
      colors: canColor,
      primaryColor: '\x1b[36m',
      mutedColor: '\x1b[2m',
      successColor: '\x1b[32m',
      errorColor: '\x1b[31m',
      submittedColor: '\x1b[1m',
    }),
  ),
);

const markOf = (ink: Ink, level: LogLevel.LogLevel): string => {
  switch (level) {
    case 'Fatal':
    case 'Error':
      return ink.bad('✖');
    case 'Warn':
      return ink.warning('!');
    case 'Info':
      return ink.accent('·');
    default:
      return ink.subtle('·');
  }
};

// Writes an entry as its mark, its message, and what it is about, which the annotation `subject` names.
const logger = Logger.withConsoleLog(
  Logger.make(({ logLevel, message, fiber }) => {
    const ink = inkOf(fiber.getRef(Prompt.Theme));
    const { subject } = fiber.getRef(References.CurrentLogAnnotations);
    return [
      `  ${markOf(ink, logLevel)}`,
      ...[message].flat().map((part) => Inspectable.toStringUnknown(part)),
      ...(subject === undefined ? [] : [ink.subtle(Inspectable.toStringUnknown(subject))]),
    ].join(' ');
  }),
);

/** The look of prompts and log entries, in the colors that the terminal takes. */
export const layer = Layer.merge(theme, Logger.layer([logger]));

// No command can go on where the terminal takes no text.
const display = (text: string) =>
  Effect.flatMap(Terminal.Terminal, (terminal) => Effect.orDie(terminal.display(text)));

/**
 * Prints text and ends its line.
 *
 * @param text Gives the text, set off by the ink it takes.
 */
export const print = (text: (ink: Ink) => string) =>
  Effect.flatMap(Prompt.Theme, (current) => display(`${text(inkOf(current))}\n`));

/**
 * Greets a person with the owl of Falkara, and says how to get help and how to leave.
 *
 * @param command The command that runs, as a person types it.
 */
export const splash = Effect.fnUntraced(function* (command: string) {
  const { canAnimate } = yield* TerminalCapabilities.TerminalCapabilities;
  const { accent, strong, subtle } = inkOf(yield* Prompt.Theme);
  const rows = [
    accent('   ___  '),
    `${accent('  (o o) ')}   ${strong('Falkara CLI')} `,
    `${accent(' (  V  )')}   Where do we go from here? `,
    accent('  -m-m- '),
    '',
    ` ${subtle('Run ')}${accent(`${command} --help`)}${subtle(' for usage. Press ')}${accent('Control+C')}${subtle(' to exit.')} `,
  ];
  const width = Math.max(...rows.map((row) => CliOutput.displayWidth(row)));
  const rule = '─'.repeat(width);
  const lines = [
    accent(`╭${rule}╮`),
    ...rows.map((row) => {
      const space = ' '.repeat(width - CliOutput.displayWidth(row));
      return `${accent('│')}${row}${space}${accent('│')}`;
    }),
    accent(`╰${rule}╯`),
    '',
  ];
  yield* Effect.forEach(
    lines,
    (line) =>
      Effect.andThen(display(`${line}\n`), canAnimate ? Effect.sleep('60 millis') : Effect.void),
    { discard: true },
  );
});

const frames = ['⠋', '⠙', '⠹', '⠸', '⠼', '⠴', '⠦', '⠧', '⠇', '⠏'];

/**
 * Runs work as a step with a label, which turns while the work runs and then says how it ended.
 *
 * @param label What the work does.
 * @param work The work.
 */
export const step = Effect.fnUntraced(function* <A, E, R>(
  label: string,
  work: Effect.Effect<A, E, R>,
) {
  const { canAnimate } = yield* TerminalCapabilities.TerminalCapabilities;
  const ink = inkOf(yield* Prompt.Theme);
  const redraw = canAnimate ? '\r\x1b[2K' : '';
  const ended = (exit: Exit.Exit<A, E>) =>
    display(`${redraw}  ${Exit.isSuccess(exit) ? ink.good('✔') : ink.bad('✖')} ${label}\n`);
  if (!canAnimate) {
    yield* display(`  ${ink.subtle('…')} ${label}\n`);
    return yield* Effect.onExit(work, ended);
  }
  let frame = 0;
  const spinner = yield* Effect.suspend(() =>
    display(`${redraw}  ${ink.accent(frames[frame++ % frames.length] ?? '')} ${label}`),
  ).pipe(Effect.repeat(Schedule.spaced('80 millis')), Effect.forkChild);
  // The spinner stops before the last line is drawn, so that no frame covers it.
  return yield* Effect.onExit(work, (exit) =>
    Effect.andThen(Fiber.interrupt(spinner), ended(exit)),
  );
});
