/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Lean.Message

meta import Mathlib.Init -- shake: keep

/-!
# Refusal

The module defines the refusals of the target JavaScript, a failure for every core that a runtime
cannot lower into TypeScript and for every rule of a runtime that no vector checks, each with the
message that it renders. The source refuses in {lit}`Translator/Source/Lean/Refusal` what it cannot
read, and the driver in {lit}`Translator/Driver/Refusal` holds the refusals of the target beside its
own.

## Implementation Notes

A refusal is data, which renders its message only where it is reported, so a computation that
refuses names the reason by a constructor and the message of every reason stands in one place.
-/

public section

namespace Translator.Target.JavaScript

/-- A reason why the target JavaScript lowers a core into no TypeScript, or why a rule of a runtime
fails its audit. -/
inductive Refusal where
  /-- A declaration has no comment under the role of a function that the translator derives from
  it, by the word of the role. -/
  | noDerivedComment (name : Lean.Name) (role : String)
  /-- A structure of data or a refinement holds a type that takes no schema. -/
  | noSchema (name : Lean.Name)
  /-- The template of the rule of a target names an argument that the application of its primitive
  does not give. -/
  | templateArity (primitive : String)
  /-- The rule of a target assumes a statement of its primitive that no vector checks. -/
  | unverifiedRule (primitive statement : String)
  /-- A function of the theory that a library exports and no vector checks. -/
  | vectorlessFunction (function : Lean.Name)
  /-- The template of the rule of a target takes an argument for a function that gives a function,
  and the application gives another expression. -/
  | uncurriedArgument (primitive : String) (index : Nat)
  /-- The template of the rule of a target holds an expression that names a variable it does not
  bind. -/
  | openTemplate (primitive : String)
  /-- A body applies a primitive that the runtime does not implement, for the reason that the rule
  of the runtime gives. -/
  | unimplementedPrimitive (primitive reason : String)
  /-- A declaration is of a kind that the runtime of plain objects does not write. -/
  | noPlainDeclaration (name : Lean.Name)
  /-- A pattern takes the one value of the type of one value apart as a component of a pair. -/
  | unitComponent
  /-- A function or a binding of a term binds the name {lit}`undefined`, which the one value of the
  type of one value takes in TypeScript. -/
  | undefinedBinder
  /-- The body of a declaration opens no function for every parameter of its signature. -/
  | bodyParameters (name : Lean.Name)
  /-- A function of the theory takes a stream as its last parameter and a type parameter or a
  parameter by a name that the body that passes the stream on takes for its own. -/
  | reservedName (name : Lean.Name) (reserved : String)

/-- Gives the message of a refusal. -/
def Refusal.render : Refusal → Lean.MessageData
  | .noDerivedComment name role => m!"`{name}` has no comment of its {role} in TypeScript, as its \
      command `export_api` gives none under `{role}`."
  | .noSchema name => m!"`{name}` has no schema in TypeScript, as it holds a type that is no type \
      of data."
  | .templateArity primitive => m!"The rule of the target for `{primitive}` names an argument \
      that the application of the primitive does not give."
  | .unverifiedRule primitive statement => m!"The rule of the target for `{primitive}` assumes \
      that {statement}, and no vector checks it."
  | .vectorlessFunction function => m!"A library exports the function `{function}`, and no \
      vector checks it, so the function that a target writes from its definition is checked at \
      no value."
  | .uncurriedArgument primitive index => m!"The rule of the target for `{primitive}` takes its \
      argument {index} for a function that gives a function, and the application gives another \
      expression."
  | .openTemplate primitive => m!"The rule of the target for `{primitive}` holds an expression \
      that names a variable it does not bind."
  | .unimplementedPrimitive primitive reason => m!"The runtime does not implement the primitive \
      `{primitive}`, as {reason}."
  | .noPlainDeclaration name => m!"`{name}` has no declaration in the runtime of plain objects, \
      which writes no structure of data, refinement, or value."
  | .unitComponent => m!"A pattern has no parameter in TypeScript, as it takes the one value of \
      the type of one value as a component of a pair, which a parameter binds to no name."
  | .undefinedBinder => m!"A function or a binding binds the name `undefined`, which the one value \
      of the type of one value takes in TypeScript, so the name would capture the value."
  | .bodyParameters name => m!"`{name}` has no body in TypeScript, as its definition opens no \
      function for every parameter of its signature."
  | .reservedName name reserved => m!"`{name}` has no body in TypeScript, as it takes a stream as \
      its last parameter and names a parameter `{reserved}`, which the body takes for its own."

end Translator.Target.JavaScript
