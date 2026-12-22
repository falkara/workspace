import {
  Cause,
  Config,
  Effect,
  Exit,
  FileSystem,
  Layer,
  Option,
  Path,
  Predicate,
  References,
  Schema,
} from 'effect';
import { FetchHttpClient } from 'effect/http';
import { OtlpSerialization, OtlpTracer } from 'effect/observability';
import { UserDirectories } from 'effect/persistence';

import * as Consent from '#src/Consent';

/** The binary that every trace names. */
export interface Service {
  readonly name: string;
  readonly version: string;
}

const decodeUrl = Schema.decodeUnknownEffect(Schema.URLFromString);

// Nothing is sent where the variable of OpenTelemetry names no collector, and a warning says so where it holds no URL.
const endpoint = Effect.gen(function* () {
  const configured = yield* Effect.orDie(
    Config.option(Config.String('OTEL_EXPORTER_OTLP_TRACES_ENDPOINT')),
  );
  if (Option.isNone(configured)) {
    return Option.none();
  }

  const parsed = yield* Effect.result(decodeUrl(configured.value));
  if (parsed._tag === 'Failure') {
    yield* Effect.logWarning(
      'OTEL_EXPORTER_OTLP_TRACES_ENDPOINT is not a URL, so no telemetry is being sent.',
    ).pipe(Effect.annotateLogs('subject', configured.value));
    return Option.none();
  }

  return Option.some(parsed.success.href);
});

const silent = Layer.succeed(References.TracerEnabled, false);

const exporting = (service: Service, url: string) =>
  OtlpTracer.layer({
    url,
    resource: { serviceName: service.name, serviceVersion: service.version },
    // Everything is sent at once as the run ends.
    exportInterval: '1 hour',
    shutdownTimeout: '2 seconds',
    compression: 'gzip',
  }).pipe(Layer.provide(OtlpSerialization.layerJson), Layer.provide(FetchHttpClient.layer));

/**
 * Traces a run where a person allowed it in an earlier one, and never fails.
 *
 * @param service The binary.
 */
export const layer = (
  service: Service,
): Layer.Layer<never, never, FileSystem.FileSystem | Path.Path | UserDirectories.UserDirectories> =>
  Layer.unwrap(
    Effect.gen(function* () {
      const decision = yield* Consent.recorded;
      if (Option.isNone(decision) || !decision.value.granted) {
        return silent;
      }

      return Option.match(yield* endpoint, {
        onNone: () => silent,
        onSome: (url) => exporting(service, url),
      });
    }).pipe(Effect.catchCause(() => Effect.succeed(silent))),
  );

// The tag of an error alone, as its message may hold a path or a name.
const outcomeTag = (cause: Cause.Cause<unknown>): string => {
  if (Cause.hasInterruptsOnly(cause)) {
    return 'Interrupted';
  }

  const error = Cause.findErrorOption(cause);
  if (Option.isSome(error)) {
    const failure = error.value;
    if (Predicate.hasProperty(failure, '_tag') && typeof failure._tag === 'string') {
      return failure._tag;
    }
    return 'Error';
  }
  return 'Defect';
};

const annotateHost = Effect.suspend(() =>
  Effect.annotateCurrentSpan({
    'process.runtime.version': process.versions.node,
    'os.type': process.platform,
    'host.arch': process.arch,
  }),
);

const annotateOutcome = (exit: Exit.Exit<unknown, unknown>) =>
  Exit.isSuccess(exit)
    ? Effect.annotateCurrentSpan('falkara.outcome', 'success')
    : Effect.annotateCurrentSpan({
        'falkara.outcome': 'failure',
        'falkara.error': outcomeTag(exit.cause),
      });

// The span never sees a failure, as the tracer would send its message and its stack trace, which hold paths. The failure goes on outside the span.
// `onExit` also marks a span that Ctrl-C ends, where a step after the work would not run.
const traced =
  (name: string, describe: Effect.Effect<void>) =>
  <A, E, R>(effect: Effect.Effect<A, E, R>): Effect.Effect<A, E, R> =>
    Effect.exit(effect).pipe(
      Effect.onExit((outer) =>
        Effect.andThen(describe, annotateOutcome(Exit.isSuccess(outer) ? outer.value : outer)),
      ),
      Effect.withSpan(name),
      Effect.flatten,
    );

/**
 * Traces a command as the root span of its run, with the machine it runs on.
 *
 * @param name The name of the span.
 */
export const operation = (name: string) => traced(name, annotateHost);

/**
 * Traces a part of a command within its {@link operation}.
 *
 * @param name The name of the span.
 */
export const measured = (name: string) => traced(name, Effect.void);
