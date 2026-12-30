---
'falkara': minor
'create-falkara': minor
---

A new project of Falkara Workspace is created on GitHub. `falkara workspace create` takes the account that owns the repository by `--owner`, and the project declares its private repository in `alchemy.run.ts`, which Alchemy creates once the dependencies are installed. The project, its repository, its package and its directory take the name exactly as it is given, and Git asks GitHub whether it takes the name before any file is written. A repository that already exists is refused rather than taken over. The editor that `falkara workspace edit` serves creates projects as well, in a dialog that takes the same answers. As it opens for the first time, an onboarding says whether the machine has Git, which the new settings of the editor say from then on.
