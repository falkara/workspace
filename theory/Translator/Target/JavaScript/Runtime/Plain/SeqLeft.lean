/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Runtime.Monad
public import Translator.Target.JavaScript.Runtime.Plain.Computation

/-!
# SeqLeft

The module defines how the runtime of plain objects writes the computation that runs a computation
and then the computation that a thunk gives, and gives the value of the first,
{name}`SeqLeft.seqLeft`: the function of the environment that runs the computation, calls the thunk
where it succeeds, runs the computation of the thunk, and gives the outcome of the first where the
second succeeds, or the first failure.

## Implementation Notes

The outcome of the first computation is the object of the success of its value, so the runtime gives
that object itself where the second computation succeeds.
-/

@[expose] public section

namespace Translator.Target.JavaScript.Plain

open Translator.Target.JavaScript

/-- The computation that runs a computation and then the computation that a thunk gives, and gives
the value of the first, and fails with the first failure. -/
def monadSeqLeft : Expression :=
  computationOf ["first", "thunk"] (onSuccessOf "first" "left"
    (forcedOf "thunk" "second" (onSuccessOf "second" "right" (.identifier "left"))))

/-- The computation that runs a computation and then the computation that a thunk gives, and gives
the value of the first, the call of {name}`monadSeqLeft` at the computation and the thunk. -/
def Monad.seqLeft : Implementation where
  template := .call (.closed monadSeqLeft) [.argument 0, .argument 1]
  trust := .assumption "`seqLeft(c, t)` runs `c` and then the computation that `t` gives, gives \
    the success of the value of `c`, and gives the first failure"

end Translator.Target.JavaScript.Plain
