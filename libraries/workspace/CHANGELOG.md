# @falkara/workspace

## 0.1.0

### Minor Changes

- [`52354bc`](https://github.com/falkara/workspace/commit/52354bc2f767c7c32a7daf97bf8e90b8d4258075) Thanks [@filipfalcon](https://github.com/filipfalcon)! - Export a design that names a package as that package.

  `falkara workspace export` writes a diagram of signals whose design file names a library or a private package as the package itself: a directory named after it beside the diagram, or the one `-d` gives, with the program, its test and the root of the package in `src/`, written anew on every export, and the files of a fresh project of its kind, written once, its `package.json` depending on `@falkara/simulation`. A design that ships as an application is refused for now.

  The configuration of `@falkara/workspace` allows the rational numbers of Effect, which every program of a design computes in, and leaves the program and the test that the export writes into `src/` as the kernel of Lean gives them, unformatted.

  `@falkara/simulation` gives its `package.json`, whose version a package made from a design depends on.

### Patch Changes

- [#114](https://github.com/falkara/workspace/pull/114) [`8148f5c`](https://github.com/falkara/workspace/commit/8148f5ca99f6baacd888aeac275cdb2ff9c92fc6) Thanks [@filipfalcon](https://github.com/filipfalcon)! - The package is licensed under the Apache License 2.0 in place of the MIT License. Every version released before stays under the MIT License.
