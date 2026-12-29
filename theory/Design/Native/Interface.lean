/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Core.Declaration

/-!
# Interface

The module defines the interface of a library that the compiler of Lean compiles: every function
that the library exports and every type whose values its functions take or give, each with the
functions of C that make and read a value of the type.

## Implementation Notes

A value of a type of the library crosses by functions of C alone, one that makes the value of each
constructor, one that tells the constructor of a value, and one that reads each field, all of which
Lean compiles. How Lean lays a value out in memory, such as a structure of one field as that field
alone, therefore stays with Lean, and no program beside it holds the layout.

An application of a type constructor, such as {lit}`Option ℚ`, is a type of its own, so a function
of C takes and gives every value in the form that Lean gives it there, never as a boxed value.
-/

public section

namespace Design.Native

open Translator.Core (Documentation)

/-- A type whose values a library takes or gives. -/
inductive Crossing where
  /-- The natural numbers. -/
  | natural
  /-- The integers. -/
  | integer
  /-- The booleans. -/
  | boolean
  /-- The strings. -/
  | string
  /-- A type that the interface defines, by its name. -/
  | defined (name : String)
  deriving Repr, BEq

/-- Gives the name of a type in C, which the name of the library precedes there. -/
def Crossing.name : Crossing → String
  | .natural => "Natural"
  | .integer => "Integer"
  | .boolean => "Boolean"
  | .string => "String"
  | .defined name => name

/-- A field of a constructor. -/
structure Field where
  /-- The name of the field. -/
  name : String
  /-- The documentation of the field, where the theory gives one. -/
  documentation : Option Documentation
  /-- The type of the field. -/
  type : Crossing
  /-- The function of C that reads the field. -/
  symbol : String
  deriving Repr, BEq

/-- A constructor of a type. -/
structure Constructor where
  /-- The name of the constructor. -/
  name : String
  /-- The documentation of the constructor, where the theory gives one. -/
  documentation : Option Documentation
  /-- The fields of the constructor in order. -/
  fields : List Field
  /-- The function of C that makes a value of the fields. -/
  symbol : String
  deriving Repr, BEq

/-- What a type is to a language beside Lean, which holds its values in a form of its own. -/
inductive Form where
  /-- The rational numbers. -/
  | rational
  /-- A structure. -/
  | record
  /-- A type of several constructors. -/
  | union
  /-- The lists over a type. -/
  | list
  /-- The optional values of a type. -/
  | option
  /-- The pairs of two types. -/
  | pair
  deriving Repr, BEq

/-- A type that an interface defines. -/
structure Definition where
  /-- The name of the type. -/
  name : String
  /-- What the type is to a language beside Lean. -/
  form : Form
  /-- The path of the module that exports the type, where a module of the library does. -/
  module? : Option String
  /-- The documentation of the type. -/
  documentation : Documentation
  /-- The constructors of the type in the order in which Lean numbers them. -/
  constructors : List Constructor
  /-- The function of C that gives the number of the constructor of a value, where the type has
  several. -/
  tag? : Option String
  deriving Repr, BEq

/-- A function that a library exports. -/
structure Function where
  /-- The path of the module that exports the function. -/
  module : String
  /-- The name of the function. -/
  name : String
  /-- The documentation of the function. -/
  documentation : Documentation
  /-- The parameters of the function in order, each by its name and its type. -/
  parameters : List (String × Crossing)
  /-- The type of the result. -/
  result : Crossing
  /-- The function of C. -/
  symbol : String
  deriving Repr, BEq

/-- The interface of a library. -/
structure Interface where
  /-- The name of the library. -/
  library : String
  /-- The types of the interface, each after the types of its fields beside itself, as the rest of a
  list is a list. -/
  definitions : List Definition
  /-- The functions of the library in the order of its design. -/
  functions : List Function
  deriving Repr, BEq

/-- Gives the functions of C that make and read the values of a type. -/
def Definition.symbols (definition : Definition) : List String :=
  definition.tag?.toList ++ definition.constructors.flatMap fun constructor ↦
    constructor.symbol :: constructor.fields.map (·.symbol)

/-- Gives every function of C of an interface. -/
def Interface.symbols (interface : Interface) : List String :=
  interface.definitions.flatMap (·.symbols) ++ interface.functions.map (·.symbol)

/-- Gives a type of an interface by its name. -/
def Interface.definition? (interface : Interface) (name : String) : Option Definition :=
  interface.definitions.find? (·.name == name)

end Design.Native
