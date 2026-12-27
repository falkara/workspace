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

The module defines the refusals of the target Python, a reason for every core that the target writes
no Python for, each with the message that it renders.
-/

public section

namespace Translator.Target.Python

/-- A reason why the target Python writes no Python for a core. -/
inductive Refusal where
  /-- A declaration is no function without type parameters whose body the core holds. -/
  | unwrittenDeclaration (declaration : Lean.Name)
  /-- A signature holds a type other than the booleans, the natural numbers, the integers, and the
  rational numbers. -/
  | unwrittenType (declaration : Lean.Name)
  /-- A body applies a primitive that no rule writes. -/
  | unwrittenPrimitive (primitive : String)
  /-- A body holds a term of a form that the target does not write, such as a function or a binding
  inside an expression. -/
  | unwrittenTerm
  /-- A body names a function that the module defines nowhere before it. -/
  | undefinedFunction (function : Lean.Name)
  /-- A body calls a function with another number of arguments than it has parameters. -/
  | argumentCount (function : Lean.Name)
  /-- A body names another number of parameters than its signature. -/
  | bodyParameters (declaration : Lean.Name)
  /-- A function takes or binds a name that no binding of Python may take. -/
  | unbindableName (declaration : Lean.Name) (name : String)
  /-- A function takes two parameters by one name. -/
  | repeatedParameter (declaration : Lean.Name)
  /-- A function takes or binds the name of a function that the module defines before it. -/
  | definedName (declaration : Lean.Name) (name : String)
  /-- A function takes or binds two names that snake case writes alike. -/
  | mergedNames (declaration : Lean.Name)
  /-- A file of the name of a module would hide a module that the translator imports, or no program
  imports a module by the name. -/
  | unwrittenModule (module : Lean.Name) (name : String)
  /-- The value of a vector of a function is of a type that the target does not write. -/
  | unwrittenValue (function : Lean.Name) (vector : String)

/-- Gives the message of a refusal. -/
def Refusal.render : Refusal → Lean.MessageData
  | .unwrittenDeclaration declaration => m!"`{declaration}` has no declaration in Python, as it \
      is no function without type parameters that has a body."
  | .unwrittenType declaration => m!"`{declaration}` has no signature in Python, as the target \
      writes booleans, natural numbers, integers, and rational numbers alone."
  | .unwrittenPrimitive primitive => m!"The primitive `{primitive}` has no expression in Python, \
      as no rule of the target writes it."
  | .unwrittenTerm => m!"A term has no expression in Python, as the target writes variables, \
      primitives, and calls alone, and a binding only before the value that a function returns."
  | .undefinedFunction function => m!"A call of `{function}` has no expression in Python, as the \
      module does not define the function before the call."
  | .argumentCount function => m!"A call of `{function}` has no expression in Python, as the \
      number of its arguments differs from the number of parameters of the function."
  | .bodyParameters declaration => m!"`{declaration}` has no body in Python, as its definition \
      opens no function for every parameter of its signature."
  | .unbindableName declaration name => m!"`{declaration}` has no definition in Python, as no \
      binding of Python takes the name `{name}`."
  | .repeatedParameter declaration => m!"`{declaration}` has no definition in Python, as it takes \
      two parameters by one name."
  | .definedName declaration name => m!"`{declaration}` has no definition in Python, as the module \
      defines a function `{name}` before it, whose name the definition would hide."
  | .mergedNames declaration => m!"`{declaration}` has no definition in Python, as it takes or \
      binds two names that snake case writes alike."
  | .unwrittenModule module name => m!"`{module}` has no file in Python, as no module that the \
      translator writes takes the name `{name}`."
  | .unwrittenValue function vector => m!"The vector `{vector}` of `{function}` has no test in \
      Python, as the target writes booleans, natural numbers, integers, and rational numbers \
      alone."

end Translator.Target.Python
