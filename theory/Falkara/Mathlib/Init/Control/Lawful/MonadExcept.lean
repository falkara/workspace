/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

import Falkara.Linter

/-!
# Lawful Monads With Exceptions

The module defines the catch of every error of a computation of a family of monads indexed by the
type of their errors, whose handler may fail with errors of another type, and the laws that relate
the failure and the catch of such a family to the laws of a monad: a failure skips every
computation that it is bound to, the catch of a failure runs the handler at its error, and the
catch of a value gives the value, for the catch that keeps the type of the errors and for the catch
of every error alike. The module proves that the monads that read an environment and may fail with
an error meet the laws.

## Implementation Notes

The core of Lean, Batteries, and Mathlib state the laws of a monad, {name}`LawfulMonad`, and the
failure and the catch of a monad with errors, {name}`MonadExceptOf`, but no law that relates the
two, beyond the run of a failure and of a catch in each monad transformer, such as
{name}`ExceptT.run_throw`, so the module states the laws in the root namespace, as the core of Lean
would take them.

The catch of {name}`MonadExceptOf` keeps the type of the errors, so a catch whose handler fails with
errors of another type relates two monads, and the laws speak of a family of monads indexed by the
type of their errors, which holds the monad of every type of errors at once.
-/

@[expose] public section

universe u v w

/-- A family of monads indexed by the type of their errors with the catch of every error of a
computation by a handler that may fail with errors of another type. -/
@[nolint sourced] -- A candidate for a contribution to the core of Lean.
class MonadCatchAll (m : Type u → Type v → Type w) where
  /-- Runs a computation, and the handler at its error where it fails. -/
  catchAll {ε ε' : Type u} {α : Type v} : m ε α → (ε → m ε' α) → m ε' α

export MonadCatchAll (catchAll)

/-- A family of lawful monads with errors, indexed by the type of their errors, in which a failure
skips every computation that it is bound to, the catch of a failure runs the handler at its error,
and the catch of a value gives the value, both for the catch that keeps the type of the errors and
for the catch of every error. -/
@[nolint sourced] -- A candidate for a contribution to the core of Lean.
class LawfulMonadExcept (m : Type u → Type v → Type w) [∀ ε, Monad (m ε)]
    [∀ ε, MonadExceptOf ε (m ε)] [MonadCatchAll m] : Prop where
  /-- The monad of every type of errors is lawful. -/
  lawfulMonad (ε : Type u) : LawfulMonad (m ε)
  /-- A failure skips every computation that it is bound to. -/
  throw_bind {ε : Type u} {α β : Type v} (e : ε) (f : α → m ε β) :
    throwThe ε e >>= f = throwThe ε e
  /-- The catch of a failure runs the handler at its error. -/
  tryCatch_throw {ε : Type u} {α : Type v} (e : ε) (handler : ε → m ε α) :
    tryCatchThe ε (throwThe ε e) handler = handler e
  /-- The catch of a value gives the value. -/
  tryCatch_pure {ε : Type u} {α : Type v} (a : α) (handler : ε → m ε α) :
    tryCatchThe ε (pure a) handler = pure a
  /-- The catch of every error of a failure runs the handler at its error. -/
  catchAll_throw {ε ε' : Type u} {α : Type v} (e : ε) (handler : ε → m ε' α) :
    catchAll (throwThe ε e : m ε α) handler = handler e
  /-- The catch of every error of a value gives the value. -/
  catchAll_pure {ε ε' : Type u} {α : Type v} (a : α) (handler : ε → m ε' α) :
    catchAll (pure a : m ε α) handler = pure a

namespace ReaderT

variable {ρ : Type u}

/-- The catch of every error of a computation that reads an environment and may fail: the value
where the computation gives one, and the handler at the error in the same environment where it
fails. -/
@[nolint sourced] -- A candidate for a contribution to the core of Lean.
instance instMonadCatchAllExcept : MonadCatchAll (fun ε ↦ ReaderT ρ (Except ε)) where
  catchAll computation handler environment :=
    match computation environment with
    | .ok a => .ok a
    | .error e => handler e environment

/-- The monads that read an environment and may fail with an error meet the laws of a family of
lawful monads with errors. -/
instance instLawfulMonadExceptExcept : LawfulMonadExcept (fun ε ↦ ReaderT ρ (Except ε)) where
  lawfulMonad _ := inferInstance
  throw_bind _ _ := rfl
  tryCatch_throw _ _ := rfl
  tryCatch_pure _ _ := rfl
  catchAll_throw _ _ := rfl
  catchAll_pure _ _ := rfl

end ReaderT
