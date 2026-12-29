---
'falkara': minor
'create-falkara': minor
---

A new project of Falkara Workspace is created on GitHub. `falkara workspace create` takes the account that owns the repository by `--owner`, and the project declares its private repository in `alchemy.run.ts`, which Alchemy creates once the dependencies are installed. A repository that already exists is refused rather than taken over. The editor that `falkara workspace edit` serves creates projects as well, in a dialog that takes the same answers.
