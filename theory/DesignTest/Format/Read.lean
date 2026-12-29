module

meta import Design.Format.Read

/-!
# Read

The module defines the checks of the reading of a design from the JSON text of its file: the sample
design {lit}`Twice` of the editor gives its five boxes, each with its primitive and the texts of its
parameters, and its four wires, while a text that is no JSON, a box without a position, two boxes
of one id, a wire to a box that the design lacks, and two wires into one input port refuse with the
reason, the last three with the message of the invariant of a design that each breaks, which the
schema of a design of the editor gives as well. The values of a box read from their JSON, a
rational number, a pair, and a stream, while a value of no such form and a denominator of zero
refuse with the reason. The sample library {lit}`Coalgebra` gives the declarations of its modules,
each documented or just placed, while a package that holds one declaration twice, a declaration
that takes a role of another shape than a string or two clauses for one target, and a declaration
whose position lacks a number refuse with the reason, while a declaration without a position
reads. In the order of the boxes, a box follows
every box wired into it and keeps the order of the design otherwise, the boxes on a cycle of wires
and after one take no place, and a box placed before the order cuts every cycle through it.

## Implementation Notes

The checks compare the reading and the order with the text that they print by {lit}`#guard_msgs`
on {lit}`#eval`, as {lit}`#guard` emits no message on success, which the linter
{option}`linter.hashCommand` of Mathlib refuses.
-/

/--
info: Twice
box-1 MealyMachine.make structure: fun (state input : Rat) => (state + input, state + input)
box-2 MealyMachine.make structure: fun (state input : Rat) => (state + input, state + input)
box-3 MealyMachine.mapOutput f: fun total => total * 2
box-4 MealyMachine.series
box-5 MealyMachine.behavior inputs: Stream'.cons 1 (Stream'.const 2), state: (0, 0)
box-2 machine → box-3 machine
box-1 machine → box-4 first
box-3 machine → box-4 second
box-4 machine → box-5 machine
-/
#guard_msgs in
#eval show IO Unit from do
  match Design.read "Twice"
      (include_str "../../../applications/editor/designs/Twice.design.json") with
  | .ok design =>
    IO.println design.name
    design.boxes.forM fun box ↦ IO.println (" ".intercalate ([box.id, box.primitive] ++
      [", ".intercalate (box.parameters.map fun (name, text) ↦ s!"{name}: {text}")].filter
        (!·.isEmpty)))
    design.wires.forM fun wire ↦ IO.println
      s!"{wire.from.box} {wire.from.port} → {wire.to.box} {wire.to.port}"
  | .error refusal => IO.println refusal.render

/--
info: The file is no design: the text is no JSON.
The file is no design: the box `a` takes a position of numbers.
The file is no design: two boxes share an id, while a wire names its boxes by id.
The file is no design: a wire joins a box that the design lacks.
The file is no design: two wires enter one input port, while an input takes one value.
-/
#guard_msgs in
#eval show IO Unit from do
  let box := "{\"id\":\"a\",\"primitive\":\"MealyMachine.make\",\"position\":{\"x\":0,\"y\":0},\
    \"parameters\":{}}"
  let wire := "{\"from\":{\"box\":\"a\",\"port\":\"machine\"},\"to\":{\"box\":\"b\",\
    \"port\":\"machine\"}}"
  let other := box.replace "\"a\"" "\"b\""
  [ "{\"boxes\":",
    "{\"boxes\":[{\"id\":\"a\",\"primitive\":\"MealyMachine.make\",\"parameters\":{}}],\
      \"wires\":[]}",
    s!"\{\"boxes\":[{box},{box}],\"wires\":[]}",
    s!"\{\"boxes\":[{box}],\"wires\":[{wire}]}",
    s!"\{\"boxes\":[{box},{other}],\"wires\":[{wire},{wire}]}"].forM fun text ↦
    match Design.read "Refused" text with
    | .ok _ => IO.println "a design"
    | .error refusal => IO.println refusal.render

/--
info: box-1 inputs: Design.Value.stream
  [Design.Value.rational 1 1]
  (Design.Value.pair (Design.Value.rational (-3) 2) (Design.Value.rational 0 1))
The file is no design: the value of `factor` of the box `a` is no value: a value is a rational number, an integer, a boolean, an ordering, a pair, or a stream.
The file is no design: the value of `factor` of the box `a` is no value: a rational number takes an integer numerator and a positive denominator, each as a string of decimal digits.
-/
#guard_msgs in
#eval show IO Unit from do
  let boxOf := fun (values : String) ↦ s!"\{\"boxes\":[\{\"id\":\"a\",\"primitive\":\"Box.scale\",\
    \"position\":\{\"x\":0,\"y\":0},\"parameters\":\{},\"values\":\{{values}}}],\"wires\":[]}"
  let rational := fun (numerator denominator : String) ↦
    s!"\{\"numerator\":\"{numerator}\",\"denominator\":\"{denominator}\"}"
  [ boxOf s!"\"inputs\":\{\"opening\":[{rational "1" "1"}],\"rest\":\{\"first\":\
      {rational "-3" "2"},\"second\":{rational "0" "1"}}}",
    boxOf "\"factor\":{\"numerator\":1}",
    boxOf s!"\"factor\":{rational "1" "0"}"].forM fun text ↦
    match Design.read "Valued" text with
    | .ok design => design.boxes.forM fun box ↦ box.values.forM fun (name, value) ↦
      IO.println s!"box-1 {name}: {repr value}"
    | .error refusal => IO.println refusal.render

/--
info: destinations: npm in typescript, jsr in webassembly, files in c
destinations: none
The file is no design: the package of the design is published to no registry `cargo`.
The file is no design: the destination `files` takes no package of the target `python`.
The file is no design: the destination `npm` takes no package of the target `c`.
The file is no design: the package of the design goes twice to one destination.
The file is no design: the destination `files` takes its target as a string.
The file is no design: the destination `files` takes a position of numbers.
The file is no design: a destination of the package names its case, `Registry` or `Files`, by `_tag`.
The file is no design: the package of the design names its `registries`, while it goes to `destinations`.
The file is no design: the package of the design ships as no kind `private`.
-/
#guard_msgs in
#eval show IO Unit from do
  let registry := fun (name target : String) ↦
    s!"\{\"_tag\":\"Registry\",\"registry\":\"{name}\",\"target\":\"{target}\",\
      \"position\":\{\"x\":0,\"y\":0}}"
  let files := fun (target : String) ↦
    s!"\{\"_tag\":\"Files\",\"target\":\"{target}\",\"position\":\{\"x\":0,\"y\":0}}"
  let designOf := fun (kind field destinations : String) ↦ s!"\{\"boxes\":[],\"wires\":[],\
    \"package\":\{\"name\":\"p\",\"kind\":\"{kind}\",\"position\":\{\"x\":0,\"y\":0},\
    \"{field}\":[{destinations}]}}"
  let libraryOf := designOf "library" "destinations"
  [ libraryOf s!"{registry "npm" "typescript"},{registry "jsr" "webassembly"},{files "c"}",
    libraryOf "",
    libraryOf (registry "cargo" "typescript"),
    libraryOf (files "python"),
    libraryOf (registry "npm" "c"),
    libraryOf s!"{registry "npm" "typescript"},{registry "npm" "webassembly"}",
    libraryOf "{\"_tag\":\"Files\",\"position\":{\"x\":0,\"y\":0}}",
    libraryOf "{\"_tag\":\"Files\",\"target\":\"c\"}",
    libraryOf "{\"registry\":\"npm\",\"position\":{\"x\":0,\"y\":0}}",
    designOf "library" "registries" "{\"registry\":\"npm\",\"position\":{\"x\":0,\"y\":0}}",
    designOf "private" "destinations" ""].forM fun text ↦
    match Design.read "Published" text with
    | .ok design =>
      let destinations := ((design.package.map (·.destinations)).getD []).map fun placed ↦
        s!"{placed.place} in {placed.target}"
      let named := if destinations.isEmpty then "none" else ", ".intercalate destinations
      IO.println s!"destinations: {named}"
    | .error refusal => IO.println refusal.render

/--
info: Coalgebra: CategoryTheory.Endofunctor.Coalgebra documented, clauses F V str, derived constructor primitiveConstructor guard
Functor: CategoryTheory.Functor documented, clauses obj map, derived constructor axioms, effect omits axioms
Functor: CategoryTheory.coyoneda documented as exponentFunctor, clauses k, derived instance, effect as exponent
Functor: CategoryTheory.Functor.const undocumented
The file is no design: the package of the design holds one declaration twice.
The file is no design: the declaration `D` takes every role as a string.
The file is no design: the declaration `D` takes two clauses for one target.
The file is no design: the declaration `D` takes a position of numbers.
a design
-/
#guard_msgs in
#eval show IO Unit from do
  let declarationOf := fun (fields : String) ↦
    s!"\{\"declaration\":\"D\",\"position\":\{\"x\":0,\"y\":0}{fields}}"
  let designOf := fun (declarations : String) ↦ s!"\{\"boxes\":[],\"wires\":[],\
    \"package\":\{\"name\":\"p\",\"kind\":\"library\",\"modules\":[\{\"path\":\"M\",\
    \"declarations\":[{declarations}]}]}}"
  let effect := "{\"target\":\"effect\"}"
  match Design.read "Coalgebra" (include_str "../Coalgebra.library.json") with
  | .ok design => ((design.package.map (·.modules)).getD []).forM fun (module : Design.Module) ↦
    (module.declarations.getD []).forM fun (declaration : Design.Declaration) ↦ do
      -- The name of a declaration or of a clause of a target after `as`, where it gives one.
      let renamed := fun (name : Option String) ↦ (name.map (" as " ++ ·)).getD ""
      -- A clause of a target by its target, its name, and the roles that it omits.
      let targetOf := fun (clause : Design.TargetClause) ↦
        s!"{clause.target}{renamed clause.name}" ++
          if clause.omitted.isEmpty then "" else s!" omits {" ".intercalate clause.omitted}"
      -- A list of words after its label, none where it holds no word.
      let listOf := fun (label : String) (words : List String) ↦
        if words.isEmpty then [] else [s!"{label} {" ".intercalate words}"]
      let documented := if declaration.documentation.isSome then "documented" else "undocumented"
      let described := ", ".intercalate ([s!"{documented}{renamed declaration.name}"] ++
        listOf "clauses" (declaration.clauses.map Design.Clause.binder) ++
        listOf "derived" (declaration.derived.map Prod.fst) ++ declaration.targets.map targetOf)
      IO.println s!"{module.path}: {declaration.declaration} {described}"
  | .error refusal => IO.println refusal.render
  [ designOf s!"{declarationOf ""},{declarationOf ""}",
    designOf (declarationOf ",\"derived\":[{\"role\":0,\"documentation\":\"G.\"}]"),
    designOf (declarationOf s!",\"targets\":[{effect},{effect}]"),
    designOf "{\"declaration\":\"D\",\"position\":{\"x\":0}}",
    designOf "{\"declaration\":\"D\"}"].forM fun text ↦
    match Design.read "Declared" text with
    | .ok _ => IO.println "a design"
    | .error refusal => IO.println refusal.render

/--
info: placed: box-1, box-2, box-3; on or after a cycle: none
placed: box-1; on or after a cycle: box-2, box-3, box-4
placed: box-2, box-1, box-3, box-4; on or after a cycle: none
-/
#guard_msgs in
#eval show IO Unit from do
  let boxOf := fun (id : String) ↦
    ({ id, primitive := "", parameters := [] } : Design.Box)
  let wireOf := fun (source target : String) ↦ ({
    «from» := { box := source, port := "machine" }
    to := { box := target, port := "machine" } } : Design.Wire)
  let cyclic : Design.Diagram := {
    name := "Cyclic"
    boxes := ["box-1", "box-2", "box-3", "box-4"].map boxOf
    wires := [wireOf "box-2" "box-3", wireOf "box-3" "box-2", wireOf "box-3" "box-4"] }
  let ordered : Design.Diagram := {
    name := "Ordered"
    boxes := ["box-3", "box-1", "box-2"].map boxOf
    wires := [wireOf "box-2" "box-3", wireOf "box-1" "box-2"] }
  -- A box placed before the first round cuts the cycle through it.
  [(ordered, []), (cyclic, []), (cyclic, [boxOf "box-2"])].forM
    fun (design, sources) ↦ do
      let (placed, cyclic) := design.orderOf sources
      let namesOf := fun (boxes : List Design.Box) ↦
        if boxes.isEmpty then "none" else ", ".intercalate (boxes.map (·.id))
      IO.println s!"placed: {namesOf placed}; on or after a cycle: {namesOf cyclic}"
