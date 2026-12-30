# create-falkara

Falkara builds how brands show up, online and in the room.

The `create-falkara` package powers `npm create falkara`, the starting point for new projects on Falkara products. The products themselves are distributed as packages under the `@falkara` scope.

## Usage

```sh
npm create falkara
```

It asks which product to create, then everything the product needs to know. A product can be named at once, with its flags after `--`:

```sh
npm create falkara workspace -- --owner my-account --name my-project --kind library
```

The owner is the account of GitHub that the repository of the project is created in, under the name of the project as you write it. [Alchemy](https://alchemy.run) creates it, private, and asks you to sign in to GitHub; `--no-install` writes the files alone.

## Requirements

| Requirement      | Supported                              |
| ---------------- | -------------------------------------- |
| Operating system | macOS, Linux, or Windows               |
| Node.js          | `^22.11.0 \|\| ^24.11.0 \|\| ^26.13.0` |

## Links

- [Website](https://falkara.com): the home of Falkara.
- [Source](https://github.com/falkara/workspace): the repository of Falkara, with source code and issues.
- [Packages](https://npmjs.com/org/falkara): the npm organization of Falkara, with every published package.

## License

The `create-falkara` package is licensed under [Apache 2.0](LICENSE).
