/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Refusal

/-!
# Refusal

The module defines the refusals of a primitive, a failure for every declaration of the theory that
takes no primitive, each with the message that it renders.

## Implementation Notes

A refusal is data, which renders its message only where it is reported, as a refusal of the
translator does, so the message of every reason stands in one place.
-/

public section

namespace Design.Primitive

/-- A reason why a declaration of the theory takes no primitive. -/
inductive Refusal where
  /-- A declaration takes no primitive, as no type of a primitive fits a type of its ports or its
  parameters. -/
  | untyped (name : Lean.Name) (type : String)
  /-- A declaration takes no primitive, as a type parameter occurs in the type of no port and no
  parameter, so no wire determines it. -/
  | undeterminedImplicit (name : Lean.Name) (parameter : String)
  /-- A declaration takes no primitive, as Lean holds no range of its source. -/
  | noDefinition (name : Lean.Name)
  /-- A declaration takes no primitive, as the target Effect refuses it. -/
  | translation (refusal : Translator.Target.JavaScript.Refusal)

/-- Gives the message of a refusal of a primitive. -/
def Refusal.render : Refusal → Lean.MessageData
  | .untyped name type => m!"`{name}` has no primitive in the palette, as the palette has no \
      type for {type}."
  | .undeterminedImplicit name parameter => m!"`{name}` has no primitive in the palette, as its \
      type parameter `{parameter}` occurs in the type of no port and no parameter, so no wire \
      determines it."
  | .noDefinition name => m!"`{name}` has no primitive in the palette, as Lean holds no range of \
      its source."
  | .translation refusal => refusal.render

end Design.Primitive
