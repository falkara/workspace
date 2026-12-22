---
'falkara': minor
'create-falkara': minor
---

`--install` installs the dependencies of a new project with npm, shows its output, and exits with its code where it fails; before, it did nothing. `--name` and the last part of `--directory` take only names that every system can hold, so `CON`, which Windows reserves, and names with spaces are refused, and a project goes into a directory with exactly its name. A directory that already holds files of the project is refused with the list of all of them. `--force` replaces them without a way back if a write fails. A run without a terminal reports the first missing flag with the help of the command.
