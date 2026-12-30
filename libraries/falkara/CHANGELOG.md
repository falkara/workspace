# falkara

## 0.1.0

### Minor Changes

- [`52354bc`](https://github.com/falkara/workspace/commit/52354bc2f767c7c32a7daf97bf8e90b8d4258075) Thanks [@filipfalcon](https://github.com/filipfalcon)! - Export a design that names a package as that package.

  `falkara workspace export` writes a diagram of signals whose design file names a library or a private package as the package itself: a directory named after it beside the diagram, or the one `-d` gives, with the program, its test and the root of the package in `src/`, written anew on every export, and the files of a fresh project of its kind, written once, its `package.json` depending on `@falkara/simulation`. A design that ships as an application is refused for now.

  The configuration of `@falkara/workspace` allows the rational numbers of Effect, which every program of a design computes in, and leaves the program and the test that the export writes into `src/` as the kernel of Lean gives them, unformatted.

  `@falkara/simulation` gives its `package.json`, whose version a package made from a design depends on.

- [`f9d8b73`](https://github.com/falkara/workspace/commit/f9d8b735dd985cc508874c808796485e66748d89) Thanks [@filipfalcon](https://github.com/filipfalcon)! - Every product is a command of its own. `falkara workspace` groups `create`, `export` and `edit` of Falkara Workspace, and `npm create falkara` asks which product to create, or takes it at once as `npm create falkara workspace`, which replaces `@falkara/create-workspace`.

- [#132](https://github.com/falkara/workspace/pull/132) [`36dd8c4`](https://github.com/falkara/workspace/commit/36dd8c49e5c266b7c0d5f02a0afb5e640bf54bd0) Thanks [@filipfalcon](https://github.com/filipfalcon)! - A new project of Falkara Workspace is created on GitHub. `falkara workspace create` takes the account that owns the repository by `--owner`, and the project declares its private repository in `alchemy.run.ts`, which Alchemy creates once the dependencies are installed. The project, its repository, its package and its directory take the name exactly as it is given, and Git asks GitHub whether it takes the name before any file is written. A repository that already exists is refused rather than taken over. The editor that `falkara workspace edit` serves creates projects as well, in a dialog that takes the same answers. As it opens for the first time, an onboarding says whether the machine has Git, which the new settings of the editor say from then on.

- [#132](https://github.com/falkara/workspace/pull/132) [`36dd8c4`](https://github.com/falkara/workspace/commit/36dd8c49e5c266b7c0d5f02a0afb5e640bf54bd0) Thanks [@filipfalcon](https://github.com/filipfalcon)! - An agent works with Falkara Workspace by `falkara mcp`, a server of the Model Context Protocol over standard input and output. Its tools search the catalog of primitives, give the format of a design, check a design with the kernel of Lean, export a design, and plan and create a project. The command line gains the same as `falkara workspace catalog`, `falkara workspace format` and `falkara workspace check`.

### Patch Changes

- [#114](https://github.com/falkara/workspace/pull/114) [`8148f5c`](https://github.com/falkara/workspace/commit/8148f5ca99f6baacd888aeac275cdb2ff9c92fc6) Thanks [@filipfalcon](https://github.com/filipfalcon)! - The package is licensed under the Apache License 2.0 in place of the MIT License. Every version released before stays under the MIT License.

- [`5143469`](https://github.com/falkara/workspace/commit/5143469991e11d17aee60c2006fb7068eb42c78b) Thanks [@filipfalcon](https://github.com/filipfalcon)! - Built on Effect 4.2.0 and `@effect/platform-node` 4.2.0, the latest release of Effect.

## 0.0.3

### Patch Changes

- [`23fa443`](https://github.com/falkara/workspace/commit/23fa4433e633dfb789df4a4b05f70cf236ef8f00) Thanks [@filipfalcon](https://github.com/filipfalcon)! - Built on Effect 4.1.3, the first release with `Rational` and `Schema.Rational`, on which every exact value of `@falkara/presentation` rests. `@falkara/presentation` asks for Effect `^4.1.3` as its peer, where it accepted any Effect from 4.1.0 before, which has no `Rational`.

## 0.0.2

### Patch Changes

- [`6675760`](https://github.com/falkara/workspace/commit/6675760c4561882d72225f61890a98a33cec4fc4) Thanks [@filipfalcon](https://github.com/filipfalcon)! - Built on Effect 4.1.0. `@falkara/presentation` asks for Effect `~4.1.0` as its peer, the 4.1 line it is built and tested against, where it accepted any Effect 4 from 4.0.7 before.

- [`e898c54`](https://github.com/falkara/workspace/commit/e898c54a03b7da9ef3066db6cbdaef6600f51076) Thanks [@filipfalcon](https://github.com/filipfalcon)! - Run on every Node.js LTS line while it is LTS: 22 from 22.11.0, 24 from 24.11.0 and 26 from 26.13.0, the first LTS release of each, where only Node.js 24.15.0 and later were accepted before.
