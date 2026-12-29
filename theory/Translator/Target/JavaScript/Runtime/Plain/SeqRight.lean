/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Runtime.Monad
public import Translator.Target.JavaScript.Runtime.Plain.Computation

/-!
# SeqRight

The module defines how the runtime of plain objects writes the computation that runs a computation
and then the computation that a thunk gives, and gives the value of the second,
{name}`SeqRight.seqRight`: the function of the environment that runs the computation and, where it
succeeds, the computation that the thunk gives in the same environment.

## Implementation Notes

The outcome of the second computation is the outcome of the whole where the first succeeds, so the
runtime gives it as it is.
-/

@[expose] public section

namespace Translator.Target.JavaScript.Plain

open Translator.Target.JavaScript

/-- The computation that runs a computation and then the computation that a thunk gives, and gives
the value of the second, and fails with the first failure. -/
def monadSeqRight : Expression :=
  computationOf ["first", "thunk"] (onSuccessOf "first" "left"
    (.call (.call (.identifier "thunk") []) [.identifier "environment"]))

/-- The computation that runs a computation and then the computation that a thunk gives, and gives
the value of the second, the call of {name}`monadSeqRight` at the computation and the thunk. -/
def Monad.seqRight : Implementation where
  template := .call (.closed monadSeqRight) [.argument 0, .argument 1]
  trust := .assumption "`seqRight(c, t)` runs `c` and then the computation that `t` gives, gives \
    its outcome, and gives the failure of `c` where `c` fails"

end Translator.Target.JavaScript.Plain
