/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

import Falkara.Cli.Filename
import Falkara.Presentation.Colorimetry.Chromaticity
import Falkara.Simulation.Coalgebra.DeterministicAutomaton
import Falkara.Simulation.Coalgebra.ResumptionCoalgebra
import Falkara.Simulation.Coalgebra.StreamCoalgebra
import Falkara.Simulation.Functor.EffectFunctor
import Translator.Source.Lean.Export.Command

/-!
# Effect

The module gives the comments that the functions of the packages of the target Effect take where
the theory declares no such function, such as a function in a monad at the monad of Effect.

## Implementation Notes

A declaration of the theory says in its documentation what it is in every monad, so a comment here
says only what the declaration is at the monad of Effect, such as that a run fails where a step
fails.

TypeScript writes both streams of the behavior of a system with inputs as streams of Effect, which
takes a stream of inputs that may fail or need services and passes both on to the outputs, the
behavior of a deterministic automaton by the scan of Effect, and the behavior and the steps of a
Mealy machine by the accumulating map of Effect. A stream of Effect may end, and the translator
assumes that either function gives upon inputs that end what it gives upon every stream that opens
with them, as many outputs as the inputs open, and ends after them, which no test of a rule checks,
as no test draws inputs that fail or need services. For the scan,
{name}`Falkara.Simulation.DeterministicAutomaton.take_behavior_append` states that prefix.

The translator writes every machine that a machine maps into, that two machines compose into, or
that a function gives at the identity monad and at the monad of Effect, and a function that applies
no operation of the monad, such as the map of the inputs, for every monad. TypeScript takes every
one of them with its machine last, so that a machine pipes into it, and the identity machine as a
function without parameters, as a constant of TypeScript takes no type parameters. The laws of the
machine of a function and of the identity machine in a monad, whose right sides are the computation
of a prefix rather than a stream in the monad, and the laws of the feedback, which speak of a stream
that solves an equation or of a machine upon pairs, which no test draws, take no test.

TypeScript writes the sequence of the behavior of a sequence coalgebra as a stream of Effect, which
ends where the sequence does.

The result of a resumption coalgebra takes the type parameter {lit}`Done` in TypeScript, as Effect
names the value that a channel ends with, and the step takes {lit}`Result.Result` of Effect, which
succeeds with an output and the next state and fails with the result, as a coalgebra of the functor
either goes on or ends. The channel takes its name from the channel of Effect, which emits the
outputs and ends with the result.

A functor of binary coproducts takes in TypeScript the type lambda whose type is
{lit}`Result.Result` of Effect, a success of a value of the type or a failure of a value of the
summand. An effect functor takes the type lambda whose type is {lit}`Effect.Effect`, whose failure
and requirements take the type parameters {lit}`E` and {lit}`R`, as Effect names them, and vary in
TypeScript with the effect, whereas the model reads its requirements.
-/

comment_api Falkara.Cli.Filename for effect
  schema
    r"A schema that decodes a filename from a string, failing where the string would name a file or
    a directory differently on some system."

comment_api Falkara.Presentation.Chromaticity for effect
  schema
    r"A schema that decodes a chromaticity from its coordinates $x$ and $y$."

comment_api Falkara.Presentation.Tristimulus for effect
  schema
    r"A schema that decodes tristimulus values from their amounts $X$, $Y$, and $Z$."

comment_api CategoryTheory.Limits.Types.binaryProductFunctor for effect
  instance
    r"Gives the instance of a functor of binary products, which maps the next state of a product."

comment_api CategoryTheory.binaryCoproductFunctor for effect
  instance
    r"Gives the instance of a functor of binary coproducts, which maps the value of a success."

comment_api CategoryTheory.coyoneda for effect
  instance
    r"Gives the instance of an exponent functor, which maps the result of a function."

comment_api Falkara.Simulation.EffectFunctor for effect
  instance
    r"Gives the instance of an effect functor, which maps the value that an effect succeeds with."

comment_api Falkara.Simulation.StreamCoalgebra.mapOutput for effect
  effect
    r"The coalgebra that maps every output of a stream coalgebra whose every step is an effect by
    a function, upon the state space of the coalgebra."

comment_api Falkara.Simulation.StreamCoalgebra.behaviorM for effect
  effect
    r"The behavior of a stream coalgebra whose every step is an effect, which gives from every
    state the stream of the outputs that the coalgebra gives from the state on, and fails where a
    step fails."

comment_api Falkara.Simulation.StreamCoalgebra.stepsM for effect
  effect
    r"The steps of a stream coalgebra whose every step is an effect, which gives from every state
    the stream of the steps that the coalgebra takes from the state on, each an output with the
    next state, and fails where a step fails."

comment_api Falkara.Simulation.DeterministicAutomaton.toMealyMachine for effect
  effect
    r"The Mealy machine that a deterministic automaton whose every transition is an effect runs as,
    which gives upon every input the output of the state and the state that the input leads to,
    upon the state space of the automaton."

comment_api Falkara.Simulation.DeterministicAutomaton.behaviorM for effect
  effect
    r"The behavior of a deterministic automaton whose every transition is an effect, which gives
    from every state upon a stream of inputs the stream of the outputs of the state and of every
    state that the inputs lead to one after another, and fails where a transition or the inputs
    fail."

comment_api Falkara.Simulation.MealyMachine.mapOutput for effect
  effect
    r"The machine that maps every output of a Mealy machine whose every step is an effect by a
    function, upon the state space of the machine."

comment_api Falkara.Simulation.MealyMachine.series for effect
  effect
    r"The machine that feeds every output of a Mealy machine whose every step is an effect into
    another as its input, upon the pairs of the states of the two machines, running the effect of
    the first machine before the effect of the second."

comment_api Falkara.Simulation.MealyMachine.parallel for effect
  effect
    r"The machine that runs two Mealy machines whose every step is an effect side by side, each
    upon its part of every input, upon the pairs of the states of the two machines, running the
    effect of the first machine before the effect of the second."

comment_api Falkara.Simulation.MealyMachine.ofFunction for effect
  effect
    r"The machine whose every step is an effect that gives upon every input the value of a function
    at the input and fails with nothing, upon a state that holds nothing."

comment_api Falkara.Simulation.MealyMachine.identity for effect
  effect
    r"The machine whose every step is an effect that gives every input as its output and fails with
    nothing, upon a state that holds nothing."

comment_api Falkara.Simulation.MealyMachine.feedback for effect
  effect
    r"The machine that feeds the second part of every output of a Mealy machine whose every step is
    an effect back as the second part of its next input, upon the pairs of a state of the machine
    and the value fed back, so the first value fed back is a part of the state that it starts from."

comment_api Falkara.Simulation.MealyMachine.behaviorM for effect
  effect
    r"The behavior of a Mealy machine whose every step is an effect, which gives from every state
    upon a stream of inputs the stream of the outputs that the machine gives upon the inputs one
    after another, and fails where a step or the inputs fail."

comment_api Falkara.Simulation.MealyMachine.stepsM for effect
  effect
    r"The steps of a Mealy machine whose every step is an effect, which gives from every state upon
    a stream of inputs the stream of the steps that the machine takes upon the inputs one after
    another, each an output with the next state, and fails where a step or the inputs fail."

comment_api Falkara.Simulation.ResumptionCoalgebra.toSequenceCoalgebra for effect
  effect
    r"The sequence coalgebra that a resumption coalgebra whose every step is an effect runs as
    without its result, which gives nothing where the resumption coalgebra gives a result, upon the
    state space of the coalgebra."

comment_api Falkara.Simulation.ResumptionCoalgebra.behaviorM for effect
  effect
    r"The behavior of a resumption coalgebra whose every step is an effect, which gives from every
    state the sequence of the outputs that the coalgebra gives from the state on until it gives a
    result, and fails where a step fails."

comment_api Falkara.Simulation.ResumptionCoalgebra.stepsM for effect
  effect
    r"The steps of a resumption coalgebra whose every step is an effect, which gives from every
    state the sequence of the steps that the coalgebra takes from the state on until it gives a
    result, each an output with the next state, and fails where a step fails."

comment_api Falkara.Simulation.ResumptionCoalgebra.channelM for effect
  effect
    r"The channel of a resumption coalgebra whose every step is an effect, which emits from every
    state the outputs that the coalgebra gives from the state on, ends with the result that the
    coalgebra gives at last, and fails where a step fails."

comment_api Falkara.Simulation.SequenceCoalgebra.mapOutput for effect
  effect
    r"The coalgebra that maps every output of a sequence coalgebra whose every step is an effect by
    a function, upon the state space of the coalgebra."

comment_api Falkara.Simulation.SequenceCoalgebra.behaviorM for effect
  effect
    r"The behavior of a sequence coalgebra whose every step is an effect, which gives from every
    state the sequence of the outputs that the coalgebra gives from the state on until it gives
    nothing, and fails where a step fails."

comment_api Falkara.Simulation.SequenceCoalgebra.stepsM for effect
  effect
    r"The steps of a sequence coalgebra whose every step is an effect, which gives from every state
    the sequence of the steps that the coalgebra takes from the state on until it gives nothing,
    each an output with the next state, and fails where a step fails."
