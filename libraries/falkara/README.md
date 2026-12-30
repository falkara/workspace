# falkara

Falkara builds how brands show up, online and in the room.

The `falkara` package provides the `falkara` command, the command line for every Falkara product. The products themselves are distributed as packages under the `@falkara` scope.

## Usage

```sh
npx falkara
```

Each product is a group of commands of its own. Falkara Workspace is `falkara workspace`:

```sh
npx falkara workspace create
npx falkara workspace format
npx falkara workspace catalog [search]
npx falkara workspace check <design>
npx falkara workspace export <design>
npx falkara workspace edit
```

`create` creates a new Workspace project, `format` shows how the file of a diagram of signals is written, `catalog` searches the primitives that its boxes take, `check` has the kernel of Lean check a diagram and shows its first values, `export` writes a diagram as its program, and `edit` serves the editor and its checker on this machine.

An agent is given the same by `falkara mcp`, a server of the [Model Context Protocol](https://modelcontextprotocol.io) over standard input and output, which an agent takes in its configuration:

```json
{
  "mcpServers": {
    "falkara": { "command": "npx", "args": ["-y", "falkara", "mcp"] }
  }
}
```

Its tools are `search_catalog`, `read_format`, `check_design`, `export_design`, `plan_project`, and `create_project`. An agent is asked no question, so it gives every answer that `create` would ask for, and a person signs in to GitHub before it creates a project.

A new project is created on GitHub as well, as a private repository of the owner that you name. The repository takes the name of the project as you write it, and Git asks GitHub over SSH whether the name is free. The project declares its repository in `alchemy.run.ts`, and [Alchemy](https://alchemy.run) creates it from there and asks you to sign in to GitHub. `--no-install` writes the files alone, and `--dry-run` shows them. The editor that `edit` serves creates a project in the same way, with New project on its start screen.

A diagram that names a package, a library or a private one, is exported as that package: a directory named after it beside the diagram, or the one `-d` gives, with the program, its test and the root of the package in `src/`, written anew on every export, and the files of a fresh project of its kind, written once, its `package.json` depending on `@falkara/simulation`.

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

The `falkara` package is licensed under [Apache 2.0](LICENSE).
