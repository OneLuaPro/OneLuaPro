# OneLuaPro

This is the head repository of [OneLuaPro](https://github.com/OneLuaPro). For more information on the **OneLuaPro** distribution visit https://github.com/OneLuaPro.

## Installation

On Windows 10 and 11, install the latest release with the Windows Package Manager:

```cmd
winget install OneLuaPro
```

This installs the MSI package and asks for admin rights. Setup program and ZIP archive, which do not need them, are on the [releases page](https://github.com/OneLuaPro/OneLuaPro/releases/latest).

## Change Log

The changes of every release are described in its [release notes](https://github.com/OneLuaPro/OneLuaPro/releases). The old change log up to release 5.5.1.0 is in [CHANGELOG-legacy.md](CHANGELOG-legacy.md).

## Building from Source

OneLuaPro is a CMake superbuild: it downloads, patches, builds and installs all packages and creates the installers. With all [prerequisites](docs/building.md#prerequisites) installed, in the *Developer Command Prompt for VS 2022*:

```cmd
"C:\Program Files (x86)\Intel\oneAPI\setvars.bat"
git clone https://github.com/OneLuaPro/OneLuaPro.git
cd OneLuaPro
mkdir build64 && cd build64
cmake -G "Ninja" -DCMAKE_BUILD_TYPE=Release -DCMAKE_C_COMPILER=icx -DCMAKE_CXX_COMPILER=icx ..
cmake --build . > 00_log.txt
cpack
```

The details, signing and known problems are in [docs/building.md](docs/building.md).

### Packages

Every package of the distribution is described by one file `packages/<name>.cmake`. See [docs/packages.md](docs/packages.md) for how to add, update and remove packages, how their license texts are collected and how to build only some of them.

### Guide for AI Assistants

The distribution contains the file `AGENTS.md`, which tells AI assistants how to write programs for OneLuaPro. It is generated from the registered packages, see [docs/agents-file.md](docs/agents-file.md).

### Publishing a Release

[docs/release.md](docs/release.md) lists all steps of a release in the right order.

### Project Page

The page https://github.com/OneLuaPro is generated from the registered packages with `cmake --build . --target profile`, see [docs/project-page.md](docs/project-page.md).

### Release Notes

The text of a GitHub release, with all changed package versions, is generated with `cmake --build . --target release-notes`, see [docs/release-notes.md](docs/release-notes.md).

### Development Tools

The scripts in `tools/` check all packages for updates, list new commits in the forks of a repository, download its issues and show the downloads of the releases, see [docs/tools.md](docs/tools.md).

## License

OneLuaPro itself is under the MIT license, see [LICENSE.txt](LICENSE.txt). The packages of the distribution have their own licenses. `LICENSE.txt` in the distribution, which the installers also show, lists them, and the original license texts are in `THIRD-PARTY-NOTICES.txt` and `share/licenses` there.
