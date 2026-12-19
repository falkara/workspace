# @falkara/simulation

## 0.0.1

### Patch Changes

- [`52354bc`](https://github.com/falkara/workspace/commit/52354bc2f767c7c32a7daf97bf8e90b8d4258075) Thanks [@filipfalcon](https://github.com/filipfalcon)! - Export a design that names a package as that package.

  `falkara workspace export` writes a diagram of signals whose design file names a library or a private package as the package itself: a directory named after it beside the diagram, or the one `-d` gives, with the program, its test and the root of the package in `src/`, written anew on every export, and the files of a fresh project of its kind, written once, its `package.json` depending on `@falkara/simulation`. A design that ships as an application is refused for now.

  The configuration of `@falkara/workspace` allows the rational numbers of Effect, which every program of a design computes in, and leaves the program and the test that the export writes into `src/` as the kernel of Lean gives them, unformatted.

  `@falkara/simulation` gives its `package.json`, whose version a package made from a design depends on.

- [#81](https://github.com/falkara/workspace/pull/81) [`c569ad0`](https://github.com/falkara/workspace/commit/c569ad0e80aed45180858ca89269022bee846ecc) Thanks [@filipfalcon](https://github.com/filipfalcon)! - The package is written from its design, `Simulation.library.json`, by the program `elaborator` of the theory: the manifests of npm and JSR, the entry point, the configurations, the tests of the exports and of the provenance, the readme, the license and the changelog. Every other module stays written by the translator from the theory, which now publishes the coalgebras and the functors of Mathlib as Mathlib states them rather than under names of its own. The exports, the names and the types stay the same.
