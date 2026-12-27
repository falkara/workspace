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

The module defines the refusals of the reading of Lean, a failure for every declaration, type,
value, theorem, and rule of the theory that the reading cannot take into the core, each with the
message that it renders. The target refuses in {lit}`Translator/Target/JavaScript/Refusal` what it
cannot lower, and the driver in {lit}`Translator/Driver/Refusal` what it cannot link or write,
holding the refusals of the source and of the target beside its own.

## Implementation Notes

A refusal is data, which renders its message only where it is reported, so a computation that
refuses names the reason by a constructor and the message of every reason stands in one place.

A refusal that names an expression of Lean renders it as a message of Lean, which prints the
expression in the context where the refusal is reported, so a local variable keeps its name and a
long expression breaks over lines as Lean breaks it.
-/

public section

namespace Translator.Source.Lean

/-- A reason why the reading of Lean takes a declaration, a type, a value, or a theorem of the
theory into no core. -/
inductive Refusal where
  /-- A declaration has no documentation comment, as the theory never gives it a counterpart. -/
  | noComment (name : Lean.Name)
  /-- A field of a structure has no documentation comment, as no clause of the command
  {lit}`export_api` gives it one. -/
  | noFieldComment (structureName field : Lean.Name)
  /-- A declaration takes a category that is not the category of types. -/
  | foreignCategory (type : Lean.Expr)
  /-- An expression is no binder that a telescope opens. -/
  | noBinder (binder : Lean.Expr)
  /-- The type of a field of a structure depends on the structure. -/
  | dependentField (field : Lean.Name)
  /-- A name is no field of a structure. -/
  | noField (field : Lean.Name)
  /-- A type applies no structure. -/
  | typeAppliesNoStructure (type : Lean.Expr)
  /-- The value of a declaration applies no structure. -/
  | appliesNoStructure (name : Lean.Name)
  /-- The type of a field of a bundled structure depends on a field whose value is no type. -/
  | fieldDependsOnField (field : Lean.Name)
  /-- A type has no type in TypeScript. -/
  | noType (type : Lean.Expr)
  /-- A declaration has no declaration in TypeScript, as the theory never gives it a
  counterpart. -/
  | notExported (name : Lean.Name)
  /-- The identity monad has no type lambda, as the theory labels no identity functor. -/
  | noIdentityLabel (constructor : Lean.Expr)
  /-- A type constructor or a functor has no type lambda, as the theory never gives its declaration
  a counterpart. -/
  | unexportedTypeLambda (constructor : Lean.Expr) (name : Lean.Name)
  /-- A type constructor or a functor has no type lambda. -/
  | noTypeLambda (constructor : Lean.Expr)
  /-- A stream in a monad takes a monad other than the monad of Effect. -/
  | foreignMonadicStream (monad : Lean.Expr)
  /-- A resumption in a monad takes a monad other than the monad of Effect. -/
  | foreignMonadicResumption (monad : Lean.Expr)
  /-- The instance of a functor takes its body from the theory, and the rules of the translator
  give the functor no equation. -/
  | noInstanceEquation (functor : Lean.Name)
  /-- The equation of an instance is no equality of the action of a functor on a morphism at a
  value. -/
  | noInstanceEquality (equation : Lean.Name)
  /-- The equation of a value is no equality of the value and a closed term. -/
  | noValueEquality (equation : Lean.Name)
  /-- The instance of a functor that takes functors has no sample at which a test checks its
  laws. -/
  | noInstanceSample (functor : Lean.Name)
  /-- Two values of a functor have no comparison in a target, such as two computations of
  functions. -/
  | noEquivalence (type : Lean.Expr)
  /-- The result of a function type depends on its parameter. -/
  | dependentResult (type : Lean.Expr) (parameter : Lean.Name)
  /-- A function type leaves a parameter unnamed. -/
  | unnamedParameter (type : Lean.Expr)
  /-- A function type takes a parameter that is not explicit. -/
  | implicitParameter (type : Lean.Expr) (parameter : Lean.Name)
  /-- An expression is no type of a functor. -/
  | noFunctorType (type : Lean.Expr)
  /-- The definition of a curried functor names no object. -/
  | noObject (functor : Lean.Expr)
  /-- A function type is no type of data. -/
  | functionNotData (type : Lean.Expr)
  /-- A declaration is neither a structure whose every field is of a type of data nor a
  refinement. -/
  | declarationNotData (name : Lean.Name)
  /-- A type is no type of data. -/
  | notData (type : Lean.Expr)
  /-- An expression reduces to no natural number. -/
  | noNatural (expression reduced : Lean.Expr)
  /-- An expression reduces to no integer. -/
  | noInteger (expression reduced : Lean.Expr)
  /-- An expression reduces to no boolean. -/
  | noBoolean (expression reduced : Lean.Expr)
  /-- An expression reduces to no ordering. -/
  | noOrdering (expression reduced : Lean.Expr)
  /-- A computation reduces to no result. -/
  | noResult (expression reduced : Lean.Expr)
  /-- A value takes a structure that the theory never gives a counterpart. -/
  | unexportedStructureValue (name structureName : Lean.Name)
  /-- A value takes a structure that takes parameters. -/
  | parametricStructureValue (structureName : Lean.Name)
  /-- A value takes a type that has no value in TypeScript. -/
  | noValue (name : Lean.Name) (type : Lean.Expr)
  /-- A value takes a structure of another module, whose constructor the file never imports. -/
  | foreignStructureValue (name structureName : Lean.Name)
  /-- A value is no closed expression, as it holds a free variable or a metavariable. -/
  | openValue (name : Lean.Name) (expression : Lean.Expr)
  /-- The kernel of Lean fails to reduce an expression. -/
  | irreducible (expression : Lean.Expr)
  /-- The rules of the translator give no constant a structural part. -/
  | missingRule (part : String)
  /-- A rule of the translator, by the text of the command that gives it, that no expression that
  the translator reads meets. -/
  | unreadRule (rule : String)
  /-- A word of a vocabulary of the core that no rule of the translator gives a constant. -/
  | ruleless (vocabulary word : String)
  /-- A step of an accumulating map gives the object of a functor whose declaration names its
  fields, where the map takes a pair. -/
  | recordStep (expression : Lean.Expr)
  /-- A morphism of an axiom of a functor has no expression. -/
  | noMorphism (morphism : Lean.Expr)
  /-- An axiom of a functor is no equality. -/
  | noEquality (statement : Lean.Expr)
  /-- An axiom of a functor equates no morphisms. -/
  | noMorphismEquality (statement : Lean.Expr)
  /-- A functor has no instance, as the theory gives no class of functors a counterpart. -/
  | noInstanceClass (name : Lean.Name)
  /-- A type has no declaration, as the theory gives it no value. -/
  | valuelessType (name : Lean.Name)
  /-- A functor has no declaration, as the theory gives it no value. -/
  | valuelessFunctor (name : Lean.Name)
  /-- A type constructor has no declaration, as the theory gives it no value. -/
  | valuelessTypeConstructor (name : Lean.Name)
  /-- A bundled structure has no constructor, as the theory gives no class of functors a
  counterpart. -/
  | noConstructorClass (name : Lean.Name)
  /-- A declaration is no type constructor. -/
  | noTypeConstructor (name : Lean.Name)
  /-- A declaration is no curried functor. -/
  | noCurriedFunctor (name : Lean.Name)
  /-- A field of the structure of a curried functor takes no argument of the structure as its
  type. -/
  | unnamedFieldType (name structureName : Lean.Name)
  /-- A field of the structure of a curried functor has no documentation comment, as no clause of
  the attribute on the functor gives it one. -/
  | noClauseFieldComment (field structureName declaration : Lean.Name)
  /-- The structure of a curried functor has no documentation comment, as its clause of the
  attribute on the functor gives none. -/
  | noClauseComment (structureName declaration : Lean.Name)
  /-- A declaration lies in no module of the theory that a test can import. -/
  | noTestModule (name : Lean.Name)
  /-- A test applies an expression that is no morphism. -/
  | noApplicableMorphism (morphism shape : Lean.Expr)
  /-- A test takes apart an expression that is no pair. -/
  | noPair (pair shape : Lean.Expr)
  /-- An expression of a theorem has no expression in a test. -/
  | noTestExpression (expression : Lean.Expr)
  /-- A test zips two streams by a function that is no {name}`Prod.mk`. -/
  | zipWithoutPairs (expression function : Lean.Expr)
  /-- A test takes the first element of a stream that it does not draw. -/
  | undrawnHead (expression : Lean.Expr)
  /-- A test applies a primitive that the target does not implement, for the reason that the rule
  of the target gives. -/
  | unavailablePrimitive (expression : Lean.Expr) (reason : String)
  /-- A function or a binding binds a name that Lean makes up in place of the theory. -/
  | unnamedBinder (expression : Lean.Expr)
  /-- A term takes apart a pair other than the parameter of the function that it opens. -/
  | unboundPattern (expression : Lean.Expr)
  /-- A structure takes a carrier other than the carrier of a structure that a local binds. -/
  | unreadCarrier (expression : Lean.Expr)
  /-- A call of a function of the theory takes a type, by the name of the type parameter or of the
  carrier, that has no type of the core. -/
  | unreadInstantiation (expression : Lean.Expr) (name : String)
  /-- A test draws data that hold a function. -/
  | drawnFunctionInData (type : Lean.Expr)
  /-- A test draws a function from another type than a type variable. -/
  | drawnFunction (type : Lean.Expr)
  /-- A test draws a declaration that is no structure of data. -/
  | undrawnDeclaration (name : Lean.Name)
  /-- A test draws a system in another monad than the identity monad. -/
  | drawnMonadicSystem (type : Lean.Expr)
  /-- A test draws a type that has no schema. -/
  | undrawnType (type : Lean.Expr)
  /-- A hypothesis of a theorem is neither an equation nor an inequation. -/
  | noHypothesis (type : Lean.Expr)
  /-- A theorem names a variable that the test takes for a side of the conclusion. -/
  | sideVariable (name : Lean.Name) (binder : String)
  /-- A test draws a system whose structure has several fields that are no types. -/
  | drawnSystemFields (declaration : Lean.Name)
  /-- The conclusion of a theorem is no equation. -/
  | noEquation (equation : Lean.Expr)
  /-- The conclusion of a theorem equates streams of streams. -/
  | streamOfStreams (equation : Lean.Expr)
  /-- The conclusion of a theorem equates streams and the theorem takes several streams. -/
  | severalStreams (equation : Lean.Expr) (name : Lean.Name)
  /-- A function of the theory has no value in the environment. -/
  | noBody (name : Lean.Name)
  /-- The definition of a function of the theory opens no function for every parameter of its
  signature. -/
  | bodyParameters (name : Lean.Name)
  /-- Reading an expression takes more steps than its fuel allows. -/
  | fuel (expression : Lean.Expr)
  /-- Erasing the operations of the identity monad from the body of a function takes more steps
  than its fuel allows. -/
  | identityFuel (name : Lean.Name)
  /-- Lean synthesizes no instance that a function in a monad takes at a monad it is written at. -/
  | noMonadInstance (name : Lean.Name) (instance_ : Lean.Expr)
  /-- A function in a monad applies an operation of the monad, while the theory gives the monad of
  Effect no counterpart. -/
  | noEffectMonad (name : Lean.Name)

-- One message for every refusal, as long as the refusals are many.
set_option linter.longDeclaration false in
/-- Gives the message of a refusal. -/
def Refusal.render : Refusal → Lean.MessageData
  | .noComment name => m!"`{name}` has no documentation comment in TypeScript, as the theory \
      never gives it a counterpart in TypeScript."
  | .noFieldComment structureName field => m!"The field `{field}` of `{structureName}` has no \
      documentation comment in TypeScript, as no clause of the command `export_api` gives \
      it one."
  | .foreignCategory type => m!"`{type}` takes a category that is not the category of types, the \
      one category of TypeScript."
  | .noBinder binder => m!"`{binder}` is no binder."
  | .dependentField field => m!"`{field}` has no field in TypeScript, as its type depends on the \
      structure."
  | .noField field => m!"`{field}` is no field of a structure."
  | .typeAppliesNoStructure type => m!"`{type}` applies no structure."
  | .appliesNoStructure name => m!"`{name}` applies no structure."
  | .fieldDependsOnField field => m!"`{field}` has no field in TypeScript, as its type depends on \
      a field whose value is no type."
  | .noType type => m!"`{type}` has no type in TypeScript."
  | .notExported name => m!"`{name}` has no declaration in TypeScript, as the theory never gives \
      it a counterpart in TypeScript."
  | .noIdentityLabel constructor => m!"`{constructor}` has no type lambda in TypeScript, as the \
      theory labels no identity functor."
  | .unexportedTypeLambda constructor name => m!"`{constructor}` has no type lambda in \
      TypeScript, as the theory never gives `{name}` a counterpart in TypeScript."
  | .noTypeLambda constructor => m!"`{constructor}` has no type lambda in TypeScript."
  | .foreignMonadicStream monad => m!"A stream in the monad `{monad}` has no type in TypeScript, \
      as a stream in a monad takes one at the monad of Effect alone."
  | .foreignMonadicResumption monad => m!"A resumption in the monad `{monad}` has no type in \
      TypeScript, as a resumption in a monad takes one at the monad of Effect alone."
  | .noInstanceEquation functor => m!"The instance of `{functor}` has no body in TypeScript, as \
      the rules of the translator give its functor no equation of its action on a morphism."
  | .noInstanceEquality equation => m!"`{equation}` gives no body of an instance, as it is no \
      equality of the action of a functor on a morphism at a value."
  | .noValueEquality equation => m!"`{equation}` gives no value, as it is no equality of a value \
      and a closed term."
  | .noInstanceSample functor => m!"The instance of `{functor}` has no test of its laws, as the \
      rules of the translator give its functor, which takes functors, no sample."
  | .noEquivalence type => m!"`{type}` has no test of the laws of its functor, as two of its \
      values have no comparison in TypeScript."
  | .dependentResult type parameter => m!"`{type}` has no type in TypeScript, as its result \
      depends on its parameter `{parameter}`."
  | .unnamedParameter type => m!"`{type}` has no type in TypeScript, as TypeScript names every \
      parameter and the theory names none."
  | .implicitParameter type parameter => m!"`{type}` has no type in TypeScript, as its parameter \
      `{parameter}` is not explicit."
  | .noFunctorType type => m!"`{type}` is no type of a functor."
  | .noObject functor => m!"`{functor}` has no type in TypeScript, as its definition names no \
      object."
  | .functionNotData type => m!"`{type}` is no type of data, as the type is a function."
  | .declarationNotData name => m!"`{name}` is no type of data, as it is neither a structure \
      whose every field is of a type of data nor a refinement."
  | .notData type => m!"`{type}` is no type of data."
  | .noNatural expression reduced => m!"`{expression}` reduces to `{reduced}`, which is no \
      natural number."
  | .noInteger expression reduced => m!"`{expression}` reduces to `{reduced}`, which is no \
      integer."
  | .noBoolean expression reduced => m!"`{expression}` reduces to `{reduced}`, which is no \
      boolean."
  | .noOrdering expression reduced => m!"`{expression}` reduces to `{reduced}`, which is no \
      ordering."
  | .noResult expression reduced => m!"`{expression}` reduces to `{reduced}`, which is no \
      result of a computation."
  | .unexportedStructureValue name structureName => m!"`{name}` has no value in TypeScript, as \
      `{structureName}` is no structure that the theory gives a counterpart in TypeScript."
  | .parametricStructureValue structureName => m!"`{structureName}` has no value in TypeScript, \
      as it takes parameters."
  | .noValue name type => m!"`{name}` has no value in TypeScript, as `{type}` has none."
  | .foreignStructureValue name structureName => m!"`{name}` has no value in TypeScript, as \
      `{structureName}` lies in another module, whose constructor the file never imports."
  | .openValue name expression => m!"`{name}` has no value in TypeScript, as `{expression}` holds \
      a variable or a metavariable, which the kernel of Lean never reduces."
  | .irreducible expression => m!"`{expression}` has no value in TypeScript, as the kernel of Lean \
      fails to reduce it."
  | .missingRule part => m!"The rules of the translator give no constant the structural part \
      `{part}`, so the module `Translation.Rules` is missing from the environment."
  | .unreadRule rule => m!"The rule `{rule}` meets no expression that the translator reads of the \
      theories and the vectors, so it is used nowhere."
  | .ruleless vocabulary word => m!"No rule of the translator gives a constant the {vocabulary} \
      `{word}`, so it is used nowhere."
  | .recordStep expression => m!"`{expression}` has no expression in TypeScript, as its step gives \
      the object of a functor whose declaration names its fields, where the map takes a pair."
  | .noMorphism morphism => m!"`{morphism}` has no expression in TypeScript."
  | .noEquality statement => m!"`{statement}` has no predicate in TypeScript, as it is no \
      equality."
  | .noMorphismEquality statement => m!"`{statement}` has no predicate in TypeScript, as it \
      equates no morphisms."
  | .noInstanceClass name => m!"`{name}` has no instance in TypeScript, as the theory gives no \
      class of functors a counterpart in TypeScript."
  | .valuelessType name => m!"`{name}` has no declaration in TypeScript, as the theory gives the \
      type no value."
  | .valuelessFunctor name => m!"`{name}` has no declaration in TypeScript, as the theory gives \
      the functor no value."
  | .valuelessTypeConstructor name => m!"`{name}` has no declaration in TypeScript, as the theory \
      gives the type constructor no value."
  | .noConstructorClass name => m!"`{name}` has no constructor in TypeScript, as the theory gives \
      no class of functors a counterpart in TypeScript."
  | .noTypeConstructor name => m!"`{name}` is no type constructor."
  | .noCurriedFunctor name => m!"`{name}` is no curried functor."
  | .unnamedFieldType name structureName => m!"`{name}` has no type in TypeScript, as a field of \
      `{structureName}` takes no argument of the structure as its type."
  | .noClauseFieldComment field structureName declaration => m!"The field `{field}` of \
      `{structureName}` has no documentation comment in TypeScript, as no clause of the command \
      `export_api` of `{declaration}` gives it one."
  | .noClauseComment structureName declaration => m!"`{structureName}` has no documentation \
      comment in TypeScript, as its clause of the command `export_api` of `{declaration}` \
      gives none."
  | .noTestModule name => m!"`{name}` lies in no module of the theory that a test can import."
  | .noApplicableMorphism morphism shape => m!"`{morphism}` is no morphism that a test can apply, \
      as its type reads as `{shape}`."
  | .noPair pair shape => m!"`{pair}` is no pair that a test can take apart, as its type reads as \
      `{shape}`."
  | .noTestExpression expression => m!"`{expression}` has no expression in a test of TypeScript."
  | .zipWithoutPairs expression function => m!"`{expression}` has no expression in a test of \
      TypeScript, as a test zips two streams into pairs alone and `{function}` is no `Prod.mk`."
  | .undrawnHead expression => m!"`{expression}` has no expression in a test of TypeScript, as \
      the first element of a stream that the test does not draw takes an effect."
  | .unavailablePrimitive expression reason => m!"`{expression}` has no expression in a test of \
      TypeScript, as {reason}."
  | .unnamedBinder expression => m!"`{expression}` has no expression in TypeScript, as it binds a \
      name that Lean makes up in place of the theory."
  | .unboundPattern expression => m!"`{expression}` has no expression in TypeScript, as it takes \
      apart a pair other than the parameter of the function that it opens."
  | .unreadCarrier expression => m!"`{expression}` has no expression in TypeScript, as its carrier \
      is no carrier of a structure that a local binds."
  | .unreadInstantiation expression name => m!"`{expression}` has no term of the core, as the type \
      that it takes at `{name}` has no type of the core."
  | .drawnFunctionInData type => m!"`{type}` has no schema that a test can draw from, as it holds \
      a function where a test draws data alone."
  | .drawnFunction type => m!"`{type}` has no schema that a test can draw from, as a test draws a \
      function from a type variable alone."
  | .undrawnDeclaration name => m!"`{name}` has no schema that a test can draw from."
  | .drawnMonadicSystem type => m!"`{type}` has no schema that a test can draw from, as a test \
      draws a system in the identity monad alone."
  | .undrawnType type => m!"`{type}` has no schema that a test can draw from."
  | .noHypothesis type => m!"`{type}` is no hypothesis that a test can skip the values of."
  | .sideVariable name binder => m!"`{name}` names a variable `{binder}`, which the test takes for \
      a side of the conclusion."
  | .drawnSystemFields declaration => m!"`{declaration}` has no schema that a test can draw from, \
      as a test draws a system of one field that is no type alone."
  | .noEquation equation => m!"`{equation}` is no equation that a test can check."
  | .streamOfStreams equation => m!"`{equation}` is no equation that a test can check, as a test \
      compares a prefix of a stream and no stream of streams."
  | .severalStreams equation name => m!"`{equation}` is no equation that a test can check, as a \
      test compares a prefix as long as the one stream it draws and `{name}` takes several."
  | .noBody name => m!"`{name}` has no body in TypeScript, as it has no value in the environment."
  | .bodyParameters name => m!"`{name}` has no body in TypeScript, as its definition opens no \
      function for every parameter of its signature."
  | .fuel expression => m!"`{expression}` has no translation, as reading it takes more steps than \
      its depth and the unfoldings of the translator allow."
  | .identityFuel name => m!"`{name}` has no body at the identity monad, as erasing the \
      operations of the monad takes more steps than the depth of the body allows."
  | .noMonadInstance name instance_ => m!"`{name}` has no declaration at a monad it is written \
      at, as Lean synthesizes no instance of `{instance_}`."
  | .noEffectMonad name => m!"`{name}` has no declaration at the monad of Effect, as the theory \
      gives no type constructor of the computations that read requirements and may fail a \
      counterpart."

end Translator.Source.Lean
