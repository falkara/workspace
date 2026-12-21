module

public import Correctness.Target.JavaScript.Runtime.Effect

/-!
# Effect

The module defines a host and a representation that satisfy the hypothesis of the runtime Effect,
so the theorems that rest on the hypothesis are not vacuous: a host whose functions of Effect give
an effect as an array that holds a value that tells its node apart and the values of the node, a
stream, a channel, and an exit as a value that holds what it is built from, an option and a result
as an object that tells its form, and the composite of functions as an arrow function, and a
representation whose computations read one value and may fail with a string, each represented by the
effect that runs as it, under an interpretation whose computations fail with strings, so the
hypotheses on a failure and on its handling hold of a failure that the interpretation states.

## Implementation Notes

The host tells the nodes apart by the length of the array and the value at its head, the value
{lit}`undefined`, a boolean, or a number, which the model of JavaScript compares without strings.

The functions of the host that give an effect at one argument, the success, the failure, and the
effect of a thunk, give it without an argument as well, as at {lit}`undefined`.

The functions of Effect that call a function that they are given, such as {lit}`Option.map`, are
arrow functions of the model, which evaluates the call itself, as the call of a host cannot rest on
the calls of the host.

The composite of two functions is called with one argument and with two, and an arrow function of
the model takes as many as it has parameters, so the composite takes two where its first function
does. An arrow function called with {lit}`undefined` past its arguments gives what it gives without
it, and the map of effects, which takes one argument or two, gives the map by a function at the
function and {lit}`undefined` as well.

The host makes no stream but those of the functions that the hypothesis names, so it gives no pull
of a stream of its own.
-/

@[expose] public section

namespace Translator.CorrectnessTest.Target.JavaScript.Runtime.Effect

open Translator.Correctness.Target.JavaScript Translator.Correctness.Target.JavaScript.Runtime
  Translator.Target.JavaScript

/-- The object of an option, by the value that it holds or nothing. -/
def optionOf : Option Value → Value
  | none => .object [("_tag", .string "None")]
  | some held => .object [("value", held), ("_tag", .string "Some")]

/-- The object of a result, by the failure or the success that it holds. -/
def resultOf : Value ⊕ Value → Value
  | .inl held => .object [("failure", held), ("_tag", .string "Failure")]
  | .inr held => .object [("success", held), ("_tag", .string "Success")]

/-- The parameter of an arrow function by its name. -/
def parameterOf (name : String) : Parameter :=
  .mk (.identifier name) none

/-- The condition that the form of an object bound to a name is a form. -/
def isForm (name form : String) : Expression :=
  .binary .strictEquals (.member (.identifier name) "_tag") (.literal (.string form))

/-- The arrow function that maps an option by a function. -/
def optionMap : Value :=
  .closure [] [parameterOf "option", parameterOf "f"] (.expression
    (.conditional (isForm "option" "Some")
      (.object [.mk none "_tag" (.literal (.string "Some")), .mk none "value"
        (.call (.identifier "f") [.member (.identifier "option") "value"])])
      (.identifier "option")))

/-- The arrow function that maps the success of a result by a function. -/
def resultMap : Value :=
  .closure [] [parameterOf "result", parameterOf "f"] (.expression
    (.conditional (isForm "result" "Success")
      (.object [.mk none "_tag" (.literal (.string "Success")), .mk none "success"
        (.call (.identifier "f") [.member (.identifier "result") "success"])])
      (.identifier "result")))

/-- The arrow function that gives what one of two functions gives at what a result holds. -/
def resultMatch : Value :=
  .closure [] [parameterOf "result", .mk (.object [("onFailure", .identifier "onFailure"),
      ("onSuccess", .identifier "onSuccess")]) none] (.expression
    (.conditional (isForm "result" "Failure")
      (.call (.identifier "onFailure") [.member (.identifier "result") "failure"])
      (.call (.identifier "onSuccess") [.member (.identifier "result") "success"])))

/-- The value of the function of a module of Effect of a name, an arrow function or a number of its
own for every function that the hypothesis names. -/
def functionOf : String → String → Value
  | "Effect", "succeed" => .number 0
  | "Effect", "fail" => .number 1
  | "Effect", "map" => .number 2
  | "Effect", "flatMap" => .number 3
  | "Effect", "zipWith" => .number 4
  | "Stream", "unfold" => .number 5
  | "Function", "flow" => .number 6
  | "Option", "getOrUndefined" => .number 7
  | "Stream", "mapAccum" => .number 8
  | "Stream", "scan" => .number 9
  | "Function", "constant" => .number 10
  | "Stream", "map" => .number 11
  | "Stream", "mapAccumEffect" => .number 12
  | "Stream", "scanEffect" => .number 13
  | "Stream", "paginate" => .number 14
  | "Stream", "toChannel" => .number 15
  | "Channel", "flattenArray" => .number 16
  | "Channel", "flattenTake" => .number 17
  | "Exit", "succeed" => .number 18
  | "Array", "of" => .number 19
  | "Function", "dual" => .number 20
  | "Result", "getSuccess" => .number 21
  | "Effect", "as" => .number 22
  | "Effect", "suspend" => .number 23
  | "Effect", "catch" => .number 24
  | "Option", "map" => optionMap
  | "Result", "map" => resultMap
  | "Result", "match" => resultMatch
  | _, _ => .undefined

/-- Tells whether a call may give a function two arguments, an arrow function or a function of the
host of two arguments. -/
def takesTwo : Value → Bool
  | .closure .. | .number 2 | .number 3 | .number 5 | .number 6 | .number 11 | .number 14
  | .number 20 | .number 22 | .number 24 => true
  | _ => false

/-- The composite of two functions, the arrow function that calls the second at what the first
gives, of two parameters where the first takes two arguments. -/
def compositeOf (first second : Value) : Value :=
  if takesTwo first then
    .closure [("first", first), ("second", second)] [parameterOf "held", parameterOf "other"]
      (.expression (.call (.identifier "second")
        [.call (.identifier "first") [.identifier "held", .identifier "other"]]))
  else
    .closure [("first", first), ("second", second)] [parameterOf "held"]
      (.expression (.call (.identifier "second")
        [.call (.identifier "first") [.identifier "held"]]))

/-- The map of effects by a function, the arrow function that maps an effect by it. -/
def mapByOf (f : Value) : Value :=
  .closure [("f", f)] [parameterOf "self"] (.expression
    (.call (.symbol (.effect "Effect" "map")) [.identifier "self", .identifier "f"]))

/-- The value that the call of a function of the host gives. -/
inductive Gives : Value → List Value → Value → Prop
  /-- The effect of a success. -/
  | succeed (held : Value) : Gives (.number 0) [held] (.array [.undefined, held])
  /-- The effect of a failure. -/
  | fail (held : Value) : Gives (.number 1) [held] (.array [.boolean false, held])
  /-- The effect of a map. -/
  | map (self f : Value) : Gives (.number 2) [self, f] (.array [.boolean true, self, f])
  /-- The map of effects by a function. -/
  | mapBy (f : Value) : Gives (.number 2) [f] (mapByOf f)
  /-- The map of effects by a function before {lit}`undefined`. -/
  | mapByUndefined (f : Value) : Gives (.number 2) [f, .undefined] (mapByOf f)
  /-- The effect of a bind. -/
  | flatMap (self f : Value) : Gives (.number 3) [self, f] (.array [.undefined, self, f])
  /-- The effect of a binary map. -/
  | zipWith (self that f : Value) :
    Gives (.number 4) [self, that, f] (.array [.undefined, self, that, f])
  /-- The effect of a value in place of another. -/
  | as (self held : Value) : Gives (.number 22) [self, held] (.array [.boolean false, self, held])
  /-- The effect of a thunk. -/
  | suspend (thunk : Value) : Gives (.number 23) [thunk] (.array [.boolean true, thunk])
  /-- The effect of a catch. -/
  | «catch» (self handler : Value) :
    Gives (.number 24) [self, handler] (.array [.number 0, self, handler])
  /-- The effect of a success without an argument. -/
  | succeedOmitted : Gives (.number 0) [] (.array [.undefined, .undefined])
  /-- The effect of a failure without an argument. -/
  | failOmitted : Gives (.number 1) [] (.array [.boolean false, .undefined])
  /-- The effect of a thunk without an argument. -/
  | suspendOmitted : Gives (.number 23) [] (.array [.boolean true, .undefined])
  /-- The stream of an unfold, which holds its state and its step. -/
  | unfold (state step : Value) : Gives (.number 5) [state, step] (.host 0 [state, step])
  /-- The stream of an accumulating map, which holds its arguments. -/
  | mapAccum (inputs initial step : Value) :
    Gives (.number 8) [inputs, initial, step] (.host 2 [inputs, initial, step])
  /-- The stream of a scan, which holds its arguments. -/
  | scan (inputs initial step : Value) :
    Gives (.number 9) [inputs, initial, step] (.host 3 [inputs, initial, step])
  /-- The stream of a map, which holds its arguments. -/
  | streamMap (inputs f : Value) : Gives (.number 11) [inputs, f] (.host 4 [inputs, f])
  /-- The stream of an accumulating map whose step gives an effect, which holds its arguments. -/
  | mapAccumEffect (inputs initial step : Value) :
    Gives (.number 12) [inputs, initial, step] (.host 5 [inputs, initial, step])
  /-- The stream of a scan whose step gives an effect, which holds its arguments. -/
  | scanEffect (inputs initial step : Value) :
    Gives (.number 13) [inputs, initial, step] (.host 6 [inputs, initial, step])
  /-- The stream of the pages of a step, which holds its state and its step. -/
  | paginate (state step : Value) : Gives (.number 14) [state, step] (.host 7 [state, step])
  /-- The channel of a stream, which holds the stream. -/
  | toChannel (stream : Value) : Gives (.number 15) [stream] (.host 8 [stream])
  /-- The channel of the elements of arrays, which holds the channel of the arrays. -/
  | flattenArray (inputs : Value) : Gives (.number 16) [inputs] (.host 9 [inputs])
  /-- The channel of the chunks of takes, which holds the channel of the takes. -/
  | flattenTake (inputs : Value) : Gives (.number 17) [inputs] (.host 10 [inputs])
  /-- The exit of a success, which holds its value. -/
  | exitSucceed (held : Value) : Gives (.number 18) [held] (.host 11 [held])
  /-- The array of a value. -/
  | arrayOf (held : Value) : Gives (.number 19) [held] (.array [held])
  /-- The function that {lit}`Function.dual` gives, the function itself. -/
  | dual (arity f : Value) : Gives (.number 20) [arity, f] f
  /-- The option of the success of a result. -/
  | getSuccess (held : Value ⊕ Value) :
    Gives (.number 21) [resultOf held] (optionOf held.getRight?)
  /-- The function that gives a value. -/
  | constant (held : Value) :
    Gives (.number 10) [held] (.closure [("held", held)] [] (.expression (.identifier "held")))
  /-- The composite of two functions. -/
  | flow (first second : Value) : Gives (.number 6) [first, second] (compositeOf first second)
  /-- The composite of three functions. -/
  | flow₃ (first second third : Value) :
    Gives (.number 6) [first, second, third] (compositeOf (compositeOf first second) third)
  /-- The value of an option. -/
  | getOrUndefined (held : Option Value) :
    Gives (.number 7) [optionOf held] (held.getD .undefined)

/-- The host whose functions of Effect give the arrays of the nodes that the model builds and the
streams and the channels that hold their sources. -/
def host : Host where
  symbol
    | .effect module member => functionOf module member
    | _ => .undefined
  call function _ arguments result := Gives function arguments result
  member _ _ _ := False

/-- The parameters of a function bind one argument as they bind it before {lit}`undefined`. -/
theorem bindParameters?_undefined (parameters : List Parameter) (held : Value) :
    bindParameters? parameters [held, .undefined] = bindParameters? parameters [held] := by
  match parameters with
  | [] | [.mk _ _] | .mk _ _ :: .mk _ _ :: _ => rfl

/-- The call of the composite of two functions at one argument gives what the second gives at what
the first gives. -/
theorem calls_compositeOf {first second held middle result : Value}
    (firstCalls : Calls host first .undefined [held] middle)
    (secondCalls : Calls host second .undefined [middle] result) :
    Calls host (compositeOf first second) .undefined [held] result := by
  by_cases two : takesTwo first = true
  · have firstCalls : Calls host first .undefined [held, .undefined] middle := by
      cases firstCalls with
      | closure binds gives => exact .closure ((bindParameters?_undefined _ _).trans binds) gives
      | host notClosure gives =>
        cases gives with
        | mapBy => exact .host notClosure (Gives.mapByUndefined _)
        | _ => cases two
    rw [compositeOf, ite_eq_left two]
    exact .closure rfl (.expression (.call (by simp) (by simp) (.identifier rfl)
      (.cons (.call (by simp) (by simp) (.identifier rfl)
        (.cons (.identifier rfl) (.cons (.identifier rfl) .nil)) firstCalls) .nil) secondCalls))
  · rw [compositeOf, ite_eq_right two]
    exact .closure rfl (.expression (.call (by simp) (by simp) (.identifier rfl)
      (.cons (.call (by simp) (by simp) (.identifier rfl) (.cons (.identifier rfl) .nil)
        firstCalls) .nil) secondCalls))

/-- The call of the composite of two functions at two arguments gives what the second gives at what
the first gives. -/
theorem calls_compositeOf_two {first second held other middle result : Value}
    (firstCalls : Calls host first .undefined [held, other] middle)
    (secondCalls : Calls host second .undefined [middle] result) :
    Calls host (compositeOf first second) .undefined [held, other] result := by
  have two : takesTwo first = true := by
    cases firstCalls with
    | closure _ _ => rfl
    | host _ gives => cases gives <;> rfl
  rw [compositeOf, ite_eq_left two]
  exact .closure rfl (.expression (.call (by simp) (by simp) (.identifier rfl)
    (.cons (.call (by simp) (by simp) (.identifier rfl)
      (.cons (.identifier rfl) (.cons (.identifier rfl) .nil)) firstCalls) .nil) secondCalls))

/-- The map of an option by a function gives the option of what the function gives. -/
theorem calls_optionMap {f : Value} {held mapped : Option Value}
    (gives : Option.Rel (fun held mapped ↦ Calls host f .undefined [held] mapped) held mapped) :
    Calls host optionMap .undefined [optionOf held, f] (optionOf mapped) := by
  cases gives with
  | none =>
    exact .closure rfl (.expression (.conditionalFalse
      (.compare (.member (.identifier rfl) rfl) .literal rfl) (.identifier rfl)))
  | @some held mapped calls =>
    have property : host.Property (optionOf (some held)) "value" held := rfl
    exact .closure rfl (.expression (.conditionalTrue
      (.compare (.member (.identifier rfl) rfl) .literal rfl)
      (.object (.cons .literal (.cons (.call (by simp) (by simp) (.identifier rfl)
        (.cons (.member (.identifier rfl) property) .nil) calls) .nil)))))

/-- The map of a result by a function gives the result of what the function gives at its success. -/
theorem calls_resultMap {f : Value} {held mapped : Value ⊕ Value}
    (gives : Sum.LiftRel Eq (fun held mapped ↦ Calls host f .undefined [held] mapped) held
      mapped) :
    Calls host resultMap .undefined [resultOf held, f] (resultOf mapped) := by
  cases gives with
  | inl equal =>
    subst equal
    exact .closure rfl (.expression (.conditionalFalse
      (.compare (.member (.identifier rfl) rfl) .literal rfl) (.identifier rfl)))
  | @inr held mapped calls =>
    have property : host.Property (resultOf (.inr held)) "success" held := rfl
    exact .closure rfl (.expression (.conditionalTrue
      (.compare (.member (.identifier rfl) rfl) .literal rfl)
      (.object (.cons .literal (.cons (.call (by simp) (by simp) (.identifier rfl)
        (.cons (.member (.identifier rfl) property) .nil) calls) .nil)))))

/-- The node of an effect of the host, by its array. -/
def node? : Value → Option Fiber.Node
  | .array [.undefined, held] => some (Fiber.succeed held)
  | .array [.boolean false, held] => some (Fiber.fail held)
  | .array [.boolean true, self, f] => some (Fiber.map self f)
  | .array [.undefined, self, f] => some (Fiber.flatMap self f)
  | .array [.undefined, self, that, f] => some (Fiber.zipWith self that f)
  | .array [.boolean false, self, held] => some (Fiber.as self held)
  | .array [.boolean true, thunk] => some (Fiber.suspend thunk)
  | .array [.number 0, self, handler] => some (Fiber.catch self handler)
  | _ => none

/-- The source of a stream of the host, by the values that it holds. -/
def source? : Value → Option Stream.Source
  | .host 0 [state, step] => some (.unfold state step)
  | .host 2 [inputs, initial, step] => (source? inputs).map (.mapAccum · initial step)
  | .host 3 [inputs, initial, step] => (source? inputs).map (.scan · initial step)
  | .host 4 [inputs, f] => (source? inputs).map (.map · f 0)
  | .host 5 [inputs, initial, step] => (source? inputs).map (.mapAccumEffect · initial step)
  | .host 6 [inputs, initial, step] => (source? inputs).map (.scanEffect · initial step)
  | .host 7 [state, step] => some (.paginate (some state) step)
  | _ => none

/-- The source of a channel of the host, by the value that it holds. -/
def channel? : Value → Option Channel.Source
  | .host 8 [stream] => (source? stream).map .stream
  | .host 9 [inputs] => (channel? inputs).map (.flattenArray [])
  | .host 10 [inputs] => (channel? inputs).map .flattenTake
  | _ => none

/-- What the host tells of its values. -/
def observation : Stream.Observation where
  node? := node?
  pulled _ _ := False
  option value held := value = optionOf held
  exit value outcome := ∃ held, value = .host 11 [held] ∧ outcome = .ok held

/-- Tells whether a value of JavaScript is the string of an error. -/
def isError (held : Value) (error : String) : Prop :=
  held = .string error

/-- The failure with a string of the computations that read one value and may fail with a
string. -/
@[instance_reducible]
def failing : MonadExceptOf String (ReaderT Unit (Except String)) :=
  inferInstance

/-- The interpretation whose computations read one value and may fail with a string, and that
interprets no structure and no declaration. -/
def interpretation : Core.Interpretation where
  types := ⟨fun _ ↦ Unit, fun _ ↦ Unit, ReaderT Unit (Except String)⟩
  monadInstance := inferInstance
  structures := []
  bundles := []
  globals := []
  failure := some ⟨.string, failing⟩

/-- The representation whose computations are the effects that run as them, whose options and
results are their objects, and whose streams and resumptions are the values of the host whose
sources represent them, and that represents nothing else. -/
def representation : Representation interpretation where
  rational _ _ := False
  option value held := value = optionOf held
  result value held := value = resultOf held
  structures _ _ _ := False
  parameters _ _ _ := False
  monadic value effect c := Fiber.Agrees host node? isError value effect c
  stream value stream xs := ∃ source, source? stream = some source ∧
    Stream.RepresentsStream host observation value source xs
  sequence value stream xs := ∃ source, source? stream = some source ∧
    Stream.RepresentsSequence host observation value source xs
  resumption value result channel x := ∃ source, channel? channel = some source ∧
    Channel.RepresentsResumption host observation value result source x
  monadicStream value stream x := ∃ source, source? stream = some source ∧
    Stream.RepresentsMonadic (Environment := Unit) host observation isError value source x
  monadicResumption value result channel x := ∃ source, channel? channel = some source ∧
    Channel.RepresentsMonadicResumption (Environment := Unit) host observation isError value result
      source x

/-- Every function of the host that gives an effect at {lit}`undefined` gives it without an
argument. -/
theorem omitsUndefined : OmitsUndefined host representation := by
  intro α value function result c gives ⟨node, found, _⟩
  change Gives function [.undefined] result at gives
  change Gives function [] result
  generalize arguments : [Value.undefined] = given at gives
  cases gives <;> first
    | cases arguments
    | rename_i held; cases held <;> cases arguments
  all_goals first
    | exact .succeedOmitted
    | exact .failOmitted
    | exact .suspendOmitted
    | cases found

/-- The host and the representation satisfy the hypothesis of the runtime Effect. -/
def hypothesis : Runtime.Effect.Hypothesis host representation where
  Environment := Unit
  Error := String
  run c := c
  run_pure _ := rfl
  run_map _ _ := rfl
  run_seq _ _ := rfl
  run_bind _ _ := rfl
  run_mapConst _ _ := rfl
  run_seqLeft _ _ := rfl
  run_seqRight _ _ := rfl
  node? := node?
  succeed held := ⟨_, .host (fun _ _ _ ↦ nofun) (Gives.succeed held), rfl⟩
  fail held := ⟨_, .host (fun _ _ _ ↦ nofun) (Gives.fail held), rfl⟩
  map self f := ⟨_, .host (fun _ _ _ ↦ nofun) (Gives.map self f), rfl⟩
  flatMap self f := ⟨_, .host (fun _ _ _ ↦ nofun) (Gives.flatMap self f), rfl⟩
  zipWith self that f := ⟨_, .host (fun _ _ _ ↦ nofun) (Gives.zipWith self that f), rfl⟩
  as self held := ⟨_, .host (fun _ _ _ ↦ nofun) (Gives.as self held), rfl⟩
  suspend thunk := ⟨_, .host (fun _ _ _ ↦ nofun) (Gives.suspend thunk), rfl⟩
  «catch» self handler := ⟨_, .host (fun _ _ _ ↦ nofun) (Gives.catch self handler), rfl⟩
  omits := omitsUndefined
  source? := source?
  unfold state step := ⟨_, _, .host (fun _ _ _ ↦ nofun) (Gives.unfold state step), by
    simp [source?]⟩
  mapAccum {inputs _} found initial step :=
    ⟨_, _, .host (fun _ _ _ ↦ nofun) (Gives.mapAccum inputs initial step), by
      simp [source?, found]⟩
  scan {inputs _} found initial step :=
    ⟨_, _, .host (fun _ _ _ ↦ nofun) (Gives.scan inputs initial step), by simp [source?, found]⟩
  streamMap {inputs _} found f :=
    ⟨_, _, .host (fun _ _ _ ↦ nofun) (Gives.streamMap inputs f), by simp [source?, found]⟩
  mapAccumEffect {inputs _} found initial step :=
    ⟨_, .host (fun _ _ _ ↦ nofun) (Gives.mapAccumEffect inputs initial step), by
      simp [source?, found]⟩
  scanEffect {inputs _} found initial step :=
    ⟨_, .host (fun _ _ _ ↦ nofun) (Gives.scanEffect inputs initial step), by
      simp [source?, found]⟩
  paginate state step :=
    ⟨_, .host (fun _ _ _ ↦ nofun) (Gives.paginate state step), by simp [source?]⟩
  pulled := observation.pulled
  exit := observation.exit
  stream_iff _ _ _ := Iff.rfl
  sequence_iff _ _ _ := Iff.rfl
  channel? := channel?
  toChannel {stream _} found :=
    ⟨_, .host (fun _ _ _ ↦ nofun) (Gives.toChannel stream), by simp [channel?, found]⟩
  flattenArray {inputs _} found :=
    ⟨_, .host (fun _ _ _ ↦ nofun) (Gives.flattenArray inputs), by simp [channel?, found]⟩
  flattenTake {inputs _} found :=
    ⟨_, .host (fun _ _ _ ↦ nofun) (Gives.flattenTake inputs), by simp [channel?, found]⟩
  resumption_iff _ _ _ _ := Iff.rfl
  exitSucceed held :=
    ⟨_, .host (fun _ _ _ ↦ nofun) (Gives.exitSucceed held), held, rfl, rfl⟩
  arrayOf held := .host (fun _ _ _ ↦ nofun) (Gives.arrayOf held)
  optionMap holds gives := by
    subst holds
    exact ⟨_, calls_optionMap gives, rfl⟩
  resultMap holds gives := by
    subst holds
    exact ⟨_, calls_resultMap gives, rfl⟩
  getSuccess {_ held} holds := by
    subst holds
    exact ⟨_, .host (fun _ _ _ ↦ nofun) (Gives.getSuccess held), rfl⟩
  matchFailure holds gives := by
    subst holds
    exact .closure rfl (.expression (.conditionalTrue
      (.compare (.member (.identifier rfl) rfl) .literal rfl) (.call (by simp) (by simp)
        (.identifier rfl) (.cons (.member (.identifier rfl) rfl) .nil) gives)))
  matchSuccess holds gives := by
    subst holds
    exact .closure rfl (.expression (.conditionalFalse
      (.compare (.member (.identifier rfl) rfl) .literal rfl) (.call (by simp) (by simp)
        (.identifier rfl) (.cons (.member (.identifier rfl) rfl) .nil) gives)))
  dual arity f :=
    ⟨f, .host (fun _ _ _ ↦ nofun) (Gives.dual (.number arity) f), fun _ _ _ _ calls ↦ calls⟩
  mapBy f := ⟨_, .host (fun _ _ _ ↦ nofun) (Gives.mapBy f), fun self ↦
    ⟨_, .closure rfl (.expression (.call (by simp) (by simp) .symbol
      (.cons (.identifier rfl) (.cons (.identifier rfl) .nil))
      (.host (fun _ _ _ ↦ nofun) (Gives.map self f)))), rfl⟩⟩
  constant held := ⟨_, .host (fun _ _ _ ↦ nofun) (Gives.constant held),
    .closure rfl (.expression (.identifier rfl))⟩
  flow first second := ⟨_, .host (fun _ _ _ ↦ nofun) (Gives.flow first second),
    fun _ _ _ ↦ calls_compositeOf, fun _ _ _ _ ↦ calls_compositeOf_two⟩
  flow₃ first second third := ⟨_, .host (fun _ _ _ ↦ nofun) (Gives.flow₃ first second third),
    fun _ _ _ _ firstCalls secondCalls ↦ calls_compositeOf
      (calls_compositeOf firstCalls secondCalls)⟩
  getOrUndefined {_ held} holds := by
    subst holds
    exact .host (fun _ _ _ ↦ nofun) (Gives.getOrUndefined held)
  error := isError
  monadic_iff _ _ _ := Iff.rfl
  monadicStream_iff _ _ _ := Iff.rfl
  monadicResumption_iff _ _ _ _ := Iff.rfl
  run_throw failure := by
    cases failure
    exact fun represents ↦ ⟨_, rfl, represents⟩
  run_tryCatch failure _ h := by
    cases failure
    exact ⟨h, rfl, fun _ raised represents ↦ ⟨raised, represents, rfl⟩⟩

/-- The hypothesis of the runtime Effect holds of a host and a representation. -/
theorem nonempty_hypothesis :
    ∃ (interpretation : Core.Interpretation) (host : Host)
      (representation : Representation interpretation),
      Nonempty (Runtime.Effect.Hypothesis host representation) :=
  ⟨_, _, _, ⟨hypothesis⟩⟩

end Translator.CorrectnessTest.Target.JavaScript.Runtime.Effect
