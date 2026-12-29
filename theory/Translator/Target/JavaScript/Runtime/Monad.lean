/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Runtime.Realization

/-!
# Monad

The module defines the realization of the monad of the computations by a runtime of the target
JavaScript: the one record of the operations that a runtime gives to write a computation, every
operation of the classes {name}`Monad` and {name}`MonadExcept` of Lean, the computation of a value,
the map and the map to a constant value, the bind, the sequential application and its two halves,
the failure and its handling, and the binary map of the theory.

## Implementation Notes

The operations are those of the classes {name}`Monad` and {name}`MonadExcept` of Lean, which state
what they mean, so the record declares no class of its own and holds only how a runtime writes them.
Which operation of Lean the template of each field computes is stated beside the record, by
{lit}`MonadRealization.Correct` of {lit}`Correctness.Target.JavaScript.Runtime.Monad`, which the
certificate proves of every runtime, as the translator rests on no proof.

The map, the map to a constant value, the sequential application and its halves, and the binary map
follow from the value and the bind, and the record still takes them, as a runtime has functions of
its own for them, which its users expect in the code, and the record takes every operation of the
classes, whether or not the theory applies it, so a function of the theory that applies one
translates.

An operation takes a template and its trust and no reason to be unavailable, so a runtime that
writes computations writes every operation of them, and one that leaves an operation out fails to
compile.
-/

@[expose] public section

namespace Translator.Target.JavaScript

/-- The implementation of an operation by a runtime: the template of the expression of an
application and the trust that the rule earns. -/
structure Implementation where
  /-- The template of the expression of an application. -/
  template : JavaScript.Template
  /-- The trust that the rule earns. -/
  trust : Trust
  deriving Repr, BEq

/-- Gives the realization of a primitive that an implementation gives. -/
def Implementation.realization (implementation : Implementation) : Realization :=
  .implemented implementation.template implementation.trust

/-- The realization of the monad of the computations by a runtime, the implementation of every
operation that a computation is built by, each on the arguments in the order of Lean. -/
structure MonadRealization where
  /-- The computation that gives a value, {name}`Pure.pure`, on the value. -/
  pure : Implementation
  /-- The computation that gives the value of a function at the value of a computation,
  {name}`Functor.map`, on the function and the computation. -/
  map : Implementation
  /-- The computation that runs a computation and then the computation that a function gives at its
  value, {name}`Bind.bind`, on the computation and the function. -/
  bind : Implementation
  /-- The computation that runs two computations one after the other and gives the value of a
  function at their values, {lit}`Applicative.map₂`, on the function and the two computations. -/
  map₂ : Implementation
  /-- The computation that fails with an error, {name}`MonadExcept.throw`, on the error. -/
  fail : Implementation
  /-- The computation that runs a computation and gives a value in place of its value,
  {name}`Functor.mapConst`, on the value and the computation. -/
  mapConst : Implementation
  /-- The computation that runs a computation of a function and then the computation that a thunk
  gives, and gives the value of the function at its value, {name}`Seq.seq`, on the computation and
  the thunk. -/
  seq : Implementation
  /-- The computation that runs a computation and then the computation that a thunk gives, and
  gives the value of the first, {name}`SeqLeft.seqLeft`, on the computation and the thunk. -/
  seqLeft : Implementation
  /-- The computation that runs a computation and then the computation that a thunk gives, and
  gives the value of the second, {name}`SeqRight.seqRight`, on the computation and the thunk. -/
  seqRight : Implementation
  /-- The computation that runs a computation and, where it fails, the computation that a handler
  gives at its error, {name}`MonadExcept.tryCatch`, on the computation and the handler. -/
  tryCatch : Implementation
  deriving Repr, BEq

end Translator.Target.JavaScript
