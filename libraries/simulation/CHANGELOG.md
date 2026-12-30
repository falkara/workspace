# @falkara/simulation

## 0.1.0

### Minor Changes

- [#126](https://github.com/falkara/workspace/pull/126) [`5c2c2ff`](https://github.com/falkara/workspace/commit/5c2c2ffd97034a7ba208daa0a901b6a7629ab551) Thanks [@filipfalcon](https://github.com/filipfalcon)! - `DeterministicAutomaton` is now `MooreMachine`, at the root of the package and at `@falkara/simulation/Coalgebra/MooreMachine`, the common name of the system beside `MealyMachine`. Every function of the module keeps its name.

### Patch Changes

- [#114](https://github.com/falkara/workspace/pull/114) [`8148f5c`](https://github.com/falkara/workspace/commit/8148f5ca99f6baacd888aeac275cdb2ff9c92fc6) Thanks [@filipfalcon](https://github.com/filipfalcon)! - The package is licensed under the Apache License 2.0 in place of the MIT License. Every version released before stays under the MIT License.

- [`52354bc`](https://github.com/falkara/workspace/commit/52354bc2f767c7c32a7daf97bf8e90b8d4258075) Thanks [@filipfalcon](https://github.com/filipfalcon)! - Export a design that names a package as that package.

  `falkara workspace export` writes a diagram of signals whose design file names a library or a private package as the package itself: a directory named after it beside the diagram, or the one `-d` gives, with the program, its test and the root of the package in `src/`, written anew on every export, and the files of a fresh project of its kind, written once, its `package.json` depending on `@falkara/simulation`. A design that ships as an application is refused for now.

  The configuration of `@falkara/workspace` allows the rational numbers of Effect, which every program of a design computes in, and leaves the program and the test that the export writes into `src/` as the kernel of Lean gives them, unformatted.

  `@falkara/simulation` gives its `package.json`, whose version a package made from a design depends on.

- [#81](https://github.com/falkara/workspace/pull/81) [`c569ad0`](https://github.com/falkara/workspace/commit/c569ad0e80aed45180858ca89269022bee846ecc) Thanks [@filipfalcon](https://github.com/filipfalcon)! - The package is written from its design, `Simulation.library.json`, by the program `elaborator` of the theory: the manifests of npm and JSR, the entry point, the configurations, the tests of the exports and of the provenance, the readme, the license and the changelog. Every other module stays written by the translator from the theory, which now publishes the coalgebras and the functors of Mathlib as Mathlib states them rather than under names of its own. The exports, the names and the types stay the same.
