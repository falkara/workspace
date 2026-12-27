/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Runtime.Monad
public import Translator.Target.JavaScript.Runtime.Plain.Computation

/-!
# MapConst

The module defines how the runtime of plain objects writes the computation that runs a computation
and gives a value in place of its value, {name}`Functor.mapConst`: the function of the environment
that runs the computation and gives the object of the success of the value, or its failure.

## Implementation Notes

The runtime runs the computation for its failure alone, as its value is replaced, so the map to a
constant value fails where the computation fails, as Lean maps a failure to itself.
-/

@[expose] public section

namespace Translator.Target.JavaScript.Plain

open Translator.Target.JavaScript

/-- The computation that runs a computation and gives a value in place of its value, and fails where
the computation fails. -/
def monadMapConst : Expression :=
  computationOf ["value", "computation"] (onSuccessOf "computation" "result"
    (successOf (.identifier "value")))

/-- The computation that runs a computation and gives a value in place of its value, the call of
{name}`monadMapConst` at the value and the computation. -/
def Monad.mapConst : Implementation where
  template := .call (.closed monadMapConst) [.argument 0, .argument 1]
  trust := .assumption "`mapConst(x, c)` gives the success of `x` where `c` succeeds, and the \
    failure of `c` where `c` fails"

end Translator.Target.JavaScript.Plain
