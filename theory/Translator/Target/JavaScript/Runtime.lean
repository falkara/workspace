/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Runtime.Monad
public import Translator.Target.JavaScript.Runtime.Type

/-!
# Runtime

The module defines what a runtime of the target JavaScript gives, a library that the expressions of
a program call beside the operators and the literals of JavaScript: the realization of the monad of
the computations and of the types, the word that names a function at that monad, whether a pipe
applies its functions, whether it gives a type to every type of the core, the identity and the
composite of morphisms, the rule by which it implements every primitive of the translator, and the
language that these rules give, which the lowering of a term writes.

## Implementation Notes

The target is one, JavaScript, as every runtime writes the same syntax and runs in the same model,
so a runtime chooses the rules of the primitives alone, and every lowering, assumption, and status
takes the runtime as a parameter.

A runtime is a record rather than one of a list, so the lowering names no runtime, and every runtime
is a value that its own module defines, such as {lit}`Runtime.effect`, beside the rules that it
gives.

The operations of the monad of the computations take the rule that the realization of the monad
gives, whatever the rule of the runtime gives them, so the two never disagree.
-/

@[expose] public section

namespace Translator.Target.JavaScript

/-- A runtime of the target JavaScript: what it gives the lowering of a program. -/
structure Runtime where
  /-- The realization of the monad of the computations, which every runtime has, as every runtime
  writes computations. -/
  monad : MonadRealization
  /-- The realization of the types. -/
  types : TypeRealization
  /-- The word that names a function and a constructor at the monad of the computations, after the
  words of the function, as Effect names the functions of its effects, such as
  {lit}`behaviorEffect`. -/
  computationWord : String
  /-- Whether a pipe applies the functions of the runtime, as {lit}`pipe` of Effect does, so that a
  function takes a second signature without one of its parameters, while a function of any other
  runtime takes every argument in one call. -/
  pipes : Bool
  /-- Whether the runtime gives a type to every type of the core, so that its modules may keep their
  types, while the modules of any other runtime are JavaScript alone. -/
  typed : Bool
  /-- The expression of the identity morphism at a type, which the law of a class of functors
  applies. -/
  identity : TypeExpression → Expression
  /-- The expression of the composite of two morphisms, which applies the first and then the
  second, as the law of a class of functors applies it. -/
  compose : Expression → Expression → Expression
  /-- The rule by which the runtime implements every primitive that is no operation of the monad of
  the computations. -/
  primitives : Core.Primitive → Realization

/-- Gives the rule by which a runtime implements a primitive: that of the realization of its monad
for an operation of the monad of the computations, and that of its primitives otherwise. -/
def Runtime.rule (runtime : Runtime) : Core.Primitive → Realization
  | .monadPure => runtime.monad.pure.realization
  | .monadMap => runtime.monad.map.realization
  | .monadBind => runtime.monad.bind.realization
  | .monadMap₂ => runtime.monad.map₂.realization
  | .computationFail => runtime.monad.fail.realization
  | .monadMapConst => runtime.monad.mapConst.realization
  | .monadSeq => runtime.monad.seq.realization
  | .monadSeqLeft => runtime.monad.seqLeft.realization
  | .monadSeqRight => runtime.monad.seqRight.realization
  | .computationTryCatch => runtime.monad.tryCatch.realization
  | primitive => runtime.primitives primitive

/-- Gives the language that a runtime writes, JavaScript with the rules of the runtime. -/
abbrev Runtime.language (runtime : Runtime) : Language where
  Expression := JavaScript.Expression
  Failure := Template.Failure
  rule primitive := (runtime.rule primitive).rule

end Translator.Target.JavaScript
