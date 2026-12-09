# Trust

Falkara Theory rests on the kernel of Lean and on assumptions about everything that the kernel never checks. This page maps the layers of the theory from the bottom up and names for each layer what is checked and what is assumed.

## Layering

Six layers make up the system. The table lists them from the bottom up, and the table of `Audit/Layering` holds the imports between their libraries.

| Layer       | Libraries                                    | Role                                                                                                          |
| ----------- | -------------------------------------------- | ------------------------------------------------------------------------------------------------------------- |
| Kernel      | The kernel of Lean                           | Checks every definition and every proof.                                                                      |
| Core        | `Translator/Core`, `Translator/Semantics`    | States the language as data and gives every term a meaning in Lean.                                           |
| Theory      | `Falkara`, `Examples`, `Operation`           | States the mathematics of the packages, the circuits of the examples, and the boxes of the editor on Mathlib. |
| Translation | `Translator`                                 | Writes the theory as TypeScript and proves that the lowering keeps the meaning.                               |
| Checking    | `Design`, `Palette`, `Elaborator`, `Checker` | Compiles a diagram of signals into a term that the kernel checks.                                             |
| Conformance | `libraries/conformance`                      | Checks the assumptions about Effect at vectors whose values the kernel of Lean computes.                      |

## Evidence

Every layer holds part of its claims by a check of the kernel and leaves the rest as an assumption. The table names both parts for each layer.

| Layer       | Checked                                                                                                                                                                                                                                      | Assumed                                                                                                                                                                                                                                                                                |
| ----------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Kernel      | The kernel checks every proof of the theory as `lake build` and `lake test` run. The workflow Theory checks by three kernels the image that the checker replays as it starts: `leanchecker`, nanoda, and the checker.                        | The kernel of Lean is correct. Only the image passes a second kernel. The checker in production runs the kernel of Lean as Emscripten compiles it to WebAssembly.                                                                                                                      |
| Core        | `TranslatorTest/Semantics/Primitive` proves that every reading rule of a primitive gives the value of `Primitive.denote`. `TranslatorTest/RoundTrip` proves that every body that the translator reads means the definition it was read from. | The reading of Lean into the core is a program that carries no proof of its own. The round trip covers the bodies that the translator reads and no others.                                                                                                                             |
| Theory      | The kernel checks every theorem. The audit of `Audit/Axioms` holds every declaration of `Falkara`, `Examples`, `Translator/Semantics`, and `Translator/Certificate` to `propext`, `Classical.choice`, and `Quot.sound`.                      | The definitions state the intended mathematics. A definition that has no theorem has only its types checked. The audit of the axioms covers these parts alone.                                                                                                                         |
| Translation | `computes_of_lowerBody` and `represents_of_implementationOf` prove that the lowering keeps the meaning of a covered term. `TranslatorTest/Certificate/Lowering` checks both theorems at every function that the certificate covers.          | The model of JavaScript in `Translator/Certificate/JavaScript` matches JavaScript. Every rule that calls a function of Effect holds as `Translator/Certificate/Assumption` states it. The printer of `Translator/TypeScript/Print` and the compiler of TypeScript keep the expression. |
| Checking    | The kernel checks the term of every diagram and computes the first outputs of the diagram.                                                                                                                                                   | The compiler of `Design/Wiring` gives the term that the diagram draws, which no theorem states. The run of the editor in `applications/editor/src/Run.ts` is written by hand and is compared with the first outputs of the kernel.                                                     |
| Conformance | The workflow Conformance runs every vector against the oldest and the newest `effect` of the peer range.                                                                                                                                     | A vector checks a rule at its own values alone, so Effect holds every rule at all other values by assumption. Node.js, workerd, the engine of WebAssembly, and the hardware run a program as it is written.                                                                            |

## Reading

The core is the layer to read first. `Translator/Core` imports no other module of the package, and the translation and the checking both build on its terms. The translation reads before the checking, as the program of a diagram takes the lowering into Effect from the translator.
