/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Design.Native.Compile
public import Design.Native.Interface

/-!
# Header

The module defines the package of C of a library: its functions as Lean compiles them,
{lit}`<Name>.c`, their prototypes, {lit}`<Name>.h`, a {lit}`Makefile` that builds them into a static
library, and the version of Lean that they need, {lit}`lean-toolchain`.

## Implementation Notes

The functions call the runtime and the library of Lean, which the package does not hold: whoever
links them links with {lit}`leanc`, the compiler of C of the toolchain, which adds both.

Every type of the interface takes a name of its own in the header, although Lean gives most of them
as one type of C, so that a prototype says what every argument is.
-/

public section

namespace Design.Native

open Translator.Core (Documentation)

/-- Gives the name of a type of an interface in C. -/
def Interface.typeOf (interface : Interface) (type : Crossing) : String :=
  s!"{interface.library}_{type.name}"

/-- Gives the function of C that starts a library. -/
def startOf (library : String) : String :=
  s!"{library}_start"

/-- Gives a comment of C on what follows it. -/
def commentOf (documentation : Documentation) : String :=
  let see := documentation.addresses.map (s!" * @see {·}\n")
  let text := documentation.text.replace "*/" "* /"
  if see.isEmpty then s!"/** {text} */\n"
  else s!"/**\n * {text}\n *\n{String.join see} */\n"

/-- Gives the documentation of a function of C, which says what the function takes where it takes the
unit alone. -/
private def documentationOf (documentation : Documentation) (isOfUnit : Bool) : Documentation :=
  if isOfUnit then { documentation with
    text := s!"{documentation.text} The function takes `lean_box(0)`." }
  else documentation

/-- The words that C or C++ reserves, which no parameter takes as its name. -/
private def reservedWords : List String :=
  ["alignas", "alignof", "and", "asm", "auto", "bitand", "bitor", "bool", "break", "case",
    "catch", "char", "class", "compl", "concept", "const", "constexpr", "continue", "decltype",
    "default", "delete", "do", "double", "else", "enum", "explicit", "export", "extern", "false",
    "float", "for", "friend", "goto", "if", "inline", "int", "long", "mutable", "namespace", "new",
    "noexcept", "not", "nullptr", "operator", "or", "private", "protected", "public", "register",
    "requires", "restrict", "return", "short", "signed", "sizeof", "static", "struct", "switch",
    "template", "this", "throw", "true", "try", "typedef", "typeid", "typename", "typeof", "union",
    "unsigned", "using", "virtual", "void", "volatile", "while", "xor"]

/-- The types of an interface that Lean gives, each with what it holds. -/
private def givenTypes : List (Crossing × String) := [
  (.natural, "A natural number of any size, which `lean_unsigned_to_nat` and `lean_cstr_to_nat` \
    make."),
  (.integer, "An integer of any size, which `lean_int64_to_int` and `lean_cstr_to_int` make."),
  (.boolean, "A boolean, 0 or 1."),
  (.string, "A string of UTF-8, which `lean_mk_string` makes and `lean_string_cstr` reads.")]

/-- Tells whether a function or a type of an interface names a type. -/
def Interface.names (interface : Interface) (type : Crossing) : Bool :=
  interface.functions.any (fun function ↦
    function.result == type || function.parameters.any (·.2 == type)) ||
  interface.definitions.any (·.constructors.any (·.fields.any (·.type == type)))

/-- Gives the header of a library, given the text of the comment that opens the file and what the
compiler of Lean gives of the library. -/
def headerOf (header : String) (interface : Interface) (compiled : Compiled) : String :=
  let signatureOf := fun (symbol : String) ↦ (compiled.signatures.lookup
    (`Design.Native.Bridge |>.str symbol)).getD ("lean_object*", [])
  let prototype := fun (symbol : String) (result : Crossing) (parameters : List (String × Crossing)) ↦
    let given := parameters.map fun (name, type) ↦
      s!"{interface.typeOf type} {if reservedWords.contains name then s!"{name}_" else name}"
    -- A value of the library is a function of the unit in C, as Lean computes it upon the call.
    let given := if given.isEmpty then
        (signatureOf symbol).2.map fun type ↦ s!"{type} unit"
      else given
    s!"{interface.typeOf result} {symbol}({
      if given.isEmpty then "void" else ", ".intercalate given});\n\n"
  let typedef := fun (documentation : Documentation) (type : Crossing) (representation : String) ↦
    s!"{commentOf documentation}typedef {representation} {interface.typeOf type};\n\n"
  let given := givenTypes.filter (interface.names ·.1) |>.map fun (type, text) ↦
    typedef (.ofText text []) type (if type == .boolean then "uint8_t" else "lean_object*")
  let defined := interface.definitions.map fun definition ↦
    let type := Crossing.defined definition.name
    let representation := match definition.constructors with
      | first :: _ => (signatureOf first.symbol).1
      | [] => "lean_object*"
    let tag := match definition.tag? with
      | none => ""
      | some symbol =>
        let numbered := definition.constructors.mapIdx fun index (constructor : Constructor) ↦
          s!"{index} for `{constructor.name}`"
        s!"{commentOf (.ofText s!"Gives the number of the constructor of a value: {
          ", ".intercalate numbered}." [])}uint8_t {symbol}({interface.typeOf type} value);\n\n"
    let constructors := definition.constructors.map fun constructor ↦
      let documentation := constructor.documentation.getD
        (.ofText s!"Makes a value of `{definition.name}`." [])
      let fields := constructor.fields.map fun field ↦
        let read := field.documentation.getD (.ofText s!"The field `{field.name}`." [])
        -- Lean checks no constructor there.
        let read := if definition.tag?.isNone then read else { read with
          text := s!"{read.text} The value has the constructor `{constructor.name}`." }
        s!"{commentOf read}{prototype field.symbol field.type [("value", type)]}"
      s!"{commentOf (documentationOf documentation constructor.fields.isEmpty)}{
        prototype constructor.symbol type (constructor.fields.map fun field ↦
          (field.name, field.type))}{String.join fields}"
    s!"{typedef definition.documentation type representation}{tag}{String.join constructors}"
  let functions := interface.functions.map fun function ↦
    s!"{commentOf (documentationOf function.documentation function.parameters.isEmpty)}{prototype function.symbol function.result function.parameters}"
  let guard := s!"{interface.library.toUpper}_H"
  s!"// {header}
#ifndef {guard}
#define {guard}

#include <lean/lean.h>

#ifdef __cplusplus
extern \"C\" \{
#endif

/**
 * Starts Lean and the values of the library, and gives 1 where both started. The caller calls it before every other function.
 *
 * Every other function takes over the objects that it is given and gives an object of the caller. A caller keeps an object that it passes on by `lean_inc` and releases one by `lean_dec`.
 */
uint8_t {startOf interface.library}(void);

{String.join given}{String.join defined}{String.join functions}#ifdef __cplusplus
}
#endif

#endif
"

/-- Gives the file that builds the C of a library. -/
def makefileOf (header library : String) : String :=
  s!"# {header}
#
#   make
#   cc $(leanc --print-cflags) -c main.c -o main.o
#   leanc main.o lib{library}.a -o main
#
# elan takes the version of Lean from `lean-toolchain`, which the C was compiled by.

lib{library}.a: {library}.o
\t$(AR) rcs $@ $^

{library}.o: {library}.c
\tleanc -O3 -DNDEBUG -c $< -o $@

.PHONY: clean
clean:
\trm -f lib{library}.a {library}.o
"

/-- Gives the files of the package of C of a library, each by its path and its text. -/
def filesOfC (header : String) (interface : Interface) (compiled : Compiled) :
    List (String × String) := [
  (s!"{interface.library}.c", compiled.source),
  (s!"{interface.library}.h", headerOf header interface compiled),
  ("Makefile", makefileOf header interface.library),
  ("lean-toolchain", s!"leanprover/lean4:v{Lean.versionString}\n")]

end Design.Native
