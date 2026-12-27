/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Syntax

meta import Mathlib.Init -- shake: keep

/-!
# Type

The module defines the realization of the types by a runtime of the target JavaScript: the one
record of how a runtime writes every type of the core that JavaScript has no type of its own for,
a rational number, an ordering, an option, a stream, a sum, a computation, a resumption, and the
functors on types.

## Implementation Notes

A string, a boolean, a number, an array, a tuple, an object, and a function are types of JavaScript,
which every runtime writes alike, so the lowering of a type writes them and the record leaves them
out.

A field takes the types of the parts already written, so a runtime states the shape of a type alone,
and the lowering goes through the parts once for every runtime.
-/

@[expose] public section

namespace Translator.Target.JavaScript

/-- The realization of the types by a runtime: the type of TypeScript that it writes for every type
of the core that JavaScript has no type of its own for, given the types of its parts. -/
structure TypeRealization where
  /-- The type of a rational number. -/
  rational : TypeExpression
  /-- The type of an ordering. -/
  ordering : TypeExpression
  /-- The type of an option of an element. -/
  option (element : TypeExpression) : TypeExpression
  /-- The type of a stream or a sequence of an element, with the types of the failure and of the
  requirements that it carries, where it carries any. -/
  stream (element : TypeExpression) (channels : Option (TypeExpression × TypeExpression)) :
    TypeExpression
  /-- The type of a sum of a left and a right summand. -/
  sum (left right : TypeExpression) : TypeExpression
  /-- The type of a computation that gives a success, may fail, and reads requirements. -/
  computation (success failure requirements : TypeExpression) : TypeExpression
  /-- The type of a stream of the computations of an element. -/
  computationStream (element failure requirements : TypeExpression) : TypeExpression
  /-- The type of a resumption that gives elements and ends with a result. -/
  resumption (element result : TypeExpression) : TypeExpression
  /-- The type of a resumption of computations. -/
  computationResumption (element result failure requirements : TypeExpression) : TypeExpression
  /-- The constraint of a type parameter that is a functor or a type constructor. -/
  typeConstructor : TypeExpression
  /-- The type class that a class of functors extends at its functor. -/
  typeClass (functor : TypeExpression) : TypeExpression
  /-- The type constructor of the options. -/
  optionConstructor : TypeExpression
  /-- The type that a type constructor gives at an argument. -/
  object (constructor argument : TypeExpression) : TypeExpression
  /-- The argument of the type constructor whose declaration names it. -/
  lambdaParameter : TypeExpression

end Translator.Target.JavaScript
