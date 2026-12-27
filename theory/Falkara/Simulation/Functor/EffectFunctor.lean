/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

/-!
# Effect Functor

The module defines the effect functor, the monad of the computations that read requirements of a
type {lit}`R` and either fail with a failure of a type {lit}`E` or give a value, as the monad
transformer {name}`ReaderT` of Lean over the monad of exceptions {name}`Except` states it, which a
computation means in every runtime of the target JavaScript.

## Implementation Notes

The effect functor states what the translator assumes that a computation does in the code that it
writes: it reads its requirements, and it fails or succeeds. It leaves out what an effect of Effect
does beyond that, by decision rather than by oversight, as its comment lists it, so the register of
the assumptions, which the translator writes from the comment, lists it as well. A computation of
the effect functor runs at once as a function of its requirements, whereas an effect of Effect may
also wait, as the laws of the monad hold alike.

No definition and no theorem of the theory names the effect functor, as every function on the
systems is stated for every lawful monad, and the translator finds it by its shape, a declaration
whose value is {lit}`ReaderT R (Except E)`, rather than by its name. The action of the functor on a
morphism, which the translator reads as the body of its instance, lies among the equations of
{lit}`Translation.Instances`.
-/

public section

namespace Falkara.Simulation

universe u

-- The documentation names its source in Verso, as the documentation of the theory does, so that
-- the translator reads it.
/-- An effect functor, which maps every type to the effects that need the requirements and either
fail with the failure or succeed with a value of the type.

The effect functor is the monad of the computations that read requirements of type {lit}`R` and
either fail with a failure of type {lit}`E` or give a value, which leaves out what an effect of
Effect does beyond that: fibers, interruption, concurrency, asynchrony, defects, scopes, schedules,
laziness, chunking, and the safety of the stack.

{name}`ReaderT` -/
abbrev EffectFunctor (E R : Type u) : Type u → Type u :=
  ReaderT R (Except E)

end Falkara.Simulation
