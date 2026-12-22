# Guide for AI assistants

The distribution contains `AGENTS.md`, a guide for AI assistants. A user copies it into the project folder or attaches it to a chat and describes the problem; the assistant then knows which libraries are installed, how to use them and how to start a program. The file is created in the distribution folder when the build directory is configured, so it is part of the installers and the ZIP archive. A build directory with `BUILD_ONLY` does not create it.

It is not a guide for work on this repository. That is why only the template is kept here, and not in the top folder, where AI tools would read it.

## Where the content comes from

| Content | Source |
| --- | --- |
| Rules, notes on Lua, task list, examples | [`cmake/doc-gen/AGENTS.md.in`](../cmake/doc-gen/AGENTS.md.in) |
| Names for `require`, purpose, version and manual of all packages | Registration of the packages with `olp_package()` and `olp_doc()`, see [packages.md](packages.md#registration) |

The placeholders of the template are described in the header of [`cmake/AgentsFile.cmake`](../cmake/AgentsFile.cmake).

## Changing the template

- Keep it short. Assistants read the whole file for every question, so details belong into the manual of the package.
- Only write what has been checked with the version that is shipped. An assistant copies examples without doubting them, so run every new or changed example.
- Look through the task list and the examples when a package gets a new API, and through the section on Lua when the version of Lua changes.
- Say what does *not* work, such as a missing module or a function of older Lua versions. This prevents more mistakes than long descriptions.
