# OneLuaPro

This is the head repository of [OneLuaPro](https://github.com/OneLuaPro). For more information on the **OneLuaPro** distribution visit https://github.com/OneLuaPro.

## Change Log

The changes of every release are described in its [release notes](https://github.com/OneLuaPro/OneLuaPro/releases). The old change log up to release 5.5.1.0 is in [CHANGELOG-legacy.md](CHANGELOG-legacy.md).

## Building and Installing OneLuaPro from Source Code

A complete Microsoft Visual Studio Installation is optional but not strictly necessary. Simply install **Buildtools for Visual Studio 2022** from https://visualstudio.microsoft.com/de/downloads/#build-tools-for-visual-studio-2022 and select  the following suggested components for download and installation:

- git for Windows
- MSVC v143 - VS 2022 C++-x64/x86-Buildtools
- C++-CMake-Tools for Windows
- Windows 11-SDK (10.0.22621.0) 
- Intel C++ Essentials (https://www.intel.com/content/www/us/en/developer/tools/oneapi/base-toolkit-download.html)
- pandoc (https://github.com/jgm/pandoc/releases)
- doxygen (https://www.doxygen.nl/download.html)

For creating MSI-installer packages the WIX-installer framework for `CPack` is necessary:

- .NET (https://dotnet.microsoft.com/en-us/download)
- WiX Toolset. Install with `dotnet tool install --global wix`

For building, packaging and signing of the supplied [VSCode](https://code.visualstudio.com/) extensions the following tools are necessary:

- Node.js (https://nodejs.org/en/download), without "Tools for Native Modules"
- VS Code Extensions Manager. Install globally with `npm install -g @vscode/vsce`
- Code Signing CLI. Install with `dotnet tool install --global sign --prerelease`

In addition install the following prerequisites:

- National Instruments [NI-488.2](https://www.ni.com/en/support/downloads/drivers/download.ni-488-2.html) (Support for C/C++, with all dependencies)
- National Instruments [NI-DAQmx](https://www.ni.com/en/support/downloads/drivers/download.ni-daq-mx.html) (Support for C/C++, with all dependencies)

Open `Developer Command Prompt for VS 2022`, source the Intel oneAPI compiler settings, change drive and directory. Download and unpack sources or simply clone this repository:

```cmd
**********************************************************************
** Visual Studio 2022 Developer Command Prompt v17.14.29
** Copyright (c) 2025 Microsoft Corporation
**********************************************************************
[vcvarsall.bat] Environment initialized for: 'x64'

[C:\...\BuildTools]> "C:\Program Files (x86)\Intel\oneAPI\setvars.bat"
:: initializing oneAPI environment...
   Initializing Visual Studio command-line environment...
   Visual Studio version 17.14.29 environment configured.
   "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\"
   Visual Studio command-line environment initialized for: 'x64'
:  compiler -- latest
:  dev-utilities -- latest
:  dpcpp-ct -- latest
:  dpl -- latest
:  mkl -- latest
:  ocloc -- latest
:  tbb -- latest
:  umf -- latest
:: oneAPI environment initialized ::

[C:\...\BuildTools]> cd c:\Temp
git clone https://github.com/OneLuaPro/OneLuaPro.git
cd OneLuaPro
```

CMake strongly encourages out-of-source builds. **OneLuaPro** is an CMake super-build for automatic download, update/patch, configure, build and install.

```cmd
mkdir build64 && cd build64
cmake -G "Ninja" -DCMAKE_BUILD_TYPE=Release -DCMAKE_C_COMPILER=icx -DCMAKE_CXX_COMPILER=icx ..
cmake --build . > 00_log.txt
```

Building takes some time, all terminal output is redirected into file `00_log.txt` for later inspection. A successful build is indicated by an `errorlevel` return value of `0` of the last `cmake` command.

```cmd
[C:\...\John Doe]> echo %errorlevel%
0
```

The (unsigned) installer and the zip-archive are created with the following commands. Results are placed into the current build directory.

```cmd
cpack -G NSIS64
cpack -G ZIP
cpack -G WIX
```

The installer offers the choice to update the `PATH`-variable according to the chosen installation directory. For a manual installation using the ZIP-archive the `PATH` environment variable has to be extended by the user in order to make `lua` callable from any Windows command prompt. For the current Windows user and without administrative privileges permanently extend the <u>user-specific</u> part of the `PATH` variable by executing the following [two commands](https://stackoverflow.com/questions/19287379/) in the given order:

```cmd
for /f "usebackq tokens=2,*" %A in (`reg query HKCU\Environment /v PATH`) do set my_user_path=%B

setx PATH "%my_user_path%;c:\Apps\OneLuaPro-<VERSION>-Win-x64\bin"
```

Open a new Windows command prompt and verify if Lua is available:

```cmd
C:\Users\John Doe>lua -v
Lua 5.5.0  Copyright (C) 1994-2025 Lua.org, PUC-Rio
OneLuaPro  Copyright (C) 2023-2026 The OneLuaPro project authors

C:\Users\John Doe>
```

### Packages

Every package of the distribution is described by one file `packages/<name>.cmake`. See [docs/packages.md](docs/packages.md) for how to add, update and remove packages, how their license texts are collected and how to build only some of them.

### Guide for AI Assistants

The distribution contains the file `AGENTS.md`, which tells AI assistants how to write programs for OneLuaPro. It is generated from the registered packages, see [docs/agents-file.md](docs/agents-file.md).

### Project Page

The page https://github.com/OneLuaPro is generated from the registered packages with `cmake --build . --target profile`, see [docs/project-page.md](docs/project-page.md).

### Release Notes

The text of a GitHub release, with all changed package versions, is generated with `cmake --build . --target release-notes`, see [docs/release-notes.md](docs/release-notes.md).

## License

OneLuaPro itself is under the MIT license, see [LICENSE.txt](LICENSE.txt). The packages of the distribution have their own licenses. `LICENSE.txt` in the distribution, which the installers also show, lists them, and the original license texts are in `THIRD-PARTY-NOTICES.txt` and `share/licenses` there.
