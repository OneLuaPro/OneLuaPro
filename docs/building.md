# Building

How to build OneLuaPro and its installers from source. The steps for publishing a release are in [release.md](release.md).

- [Prerequisites](#prerequisites)
- [Building the distribution](#building-the-distribution)
- [Creating the installers](#creating-the-installers)
- [Signing](#signing)
- [Building again](#building-again)
- [Problems](#problems)

## Prerequisites

The distribution is built on 64-bit Windows with the Intel compiler. The Microsoft compiler alone is not enough, because the package firebird needs the LLVM tools of the Intel compiler. It is needed as well, though, because some packages are built with it. A complete Visual Studio is not necessary, the Build Tools are enough.

| Needed for | Install |
| --- | --- |
| All packages | [Build Tools for Visual Studio 2022](https://visualstudio.microsoft.com/de/downloads/#build-tools-for-visual-studio-2022) with the components *Git for Windows*, *MSVC v143 - VS 2022 C++ x64/x86 build tools*, *C++ CMake tools for Windows* (contains Ninja) and *Windows 11 SDK (10.0.22621.0)* |
| All packages | [Intel C++ Essentials](https://www.intel.com/content/www/us/en/developer/tools/oneapi/base-toolkit-download.html) |
| Documentation | [pandoc](https://github.com/jgm/pandoc/releases) and [Doxygen](https://www.doxygen.nl/download.html) |
| lua4882, luadaqmx | National Instruments [NI-488.2](https://www.ni.com/en/support/downloads/drivers/download.ni-488-2.html) and [NI-DAQmx](https://www.ni.com/en/support/downloads/drivers/download.ni-daq-mx.html), both with support for C/C++ and all dependencies |
| VS Code extensions | [Node.js](https://nodejs.org/en/download) without *Tools for Native Modules*, then `npm install -g @vscode/vsce` |
| VS Code extensions | [.NET SDK](https://dotnet.microsoft.com/en-us/download), then `dotnet tool install --global sign --prerelease`. Also needed without signing. |
| Setup program (`.exe`) | [NSIS 3](https://nsis.sourceforge.io/Download) |
| MSI | [WiX Toolset v3](https://github.com/wixtoolset/wix3/releases). The files in `wix/` are written for this version, the newer `wix` tool for .NET cannot read them. |

Internet access is needed for every build, because the sources of all packages are downloaded.

## Building the distribution

Open the *Developer Command Prompt for VS 2022* and load the settings of the Intel compiler. All commands in this guide are run in this window:

```cmd
"C:\Program Files (x86)\Intel\oneAPI\setvars.bat"
```

Get the sources and create a build directory. Its name does not matter, but Git only ignores `build` and `build64`:

```cmd
cd /d C:\Temp
git clone https://github.com/OneLuaPro/OneLuaPro.git
cd OneLuaPro
mkdir build64 && cd build64
cmake -G "Ninja" -DCMAKE_BUILD_TYPE=Release -DCMAKE_C_COMPILER=icx -DCMAKE_CXX_COMPILER=icx ..
cmake --build . > 00_log.txt
echo %errorlevel%
```

`cmake` ends with the number of registered packages. The build takes a long time and has succeeded if `errorlevel` is `0`. Otherwise search `00_log.txt` for `FAILED`, `fatal` and `error `.

The result is the folder `OneLuaPro-<version>-x64` in the build directory. It is complete and can be used directly, for example `OneLuaPro-<version>-x64\bin\lua.exe -v`. What the other folders contain is described in [packages.md](packages.md#how-a-package-is-built).

These options are given to the first `cmake` command or changed later with `cmake -D<option>=<value> .`:

| Option | Meaning |
| --- | --- |
| `CODE_SIGN_ID` | Name of the certificate, turns on [signing](#signing). |
| `BUILD_ONLY` | Build only some packages, see [packages.md](packages.md#building-only-some-packages). |
| `WITH_IPO` | `ON` turns on interprocedural optimization for all packages. The build then takes extremely long. Lua itself is always built with it. |
| `OLP_PROFILE_DIR` | See [project-page.md](project-page.md#generating-the-page). |
| `OLP_RELEASE_BASE` | See [release-notes.md](release-notes.md#notes). |

## Creating the installers

After a successful build, in the build directory:

```cmd
cpack
```

This creates the setup program (`.exe`), the ZIP archive and the MSI. A single one is created with `cpack -G NSIS64`, `cpack -G ZIP` or `cpack -G WIX`. All of them contain exactly the folder `OneLuaPro-<version>-x64`.

Do not change this folder between build and `cpack`: the build has stored the checksums of all files in `chksum.dll`, and DistroCheck reports every difference. If something in it has changed, run the complete build again.

Without signing, every file gets a second file `.sha256` with its checksum.

The setup program and the MSI add the `bin` folder to `PATH`. With the ZIP archive this has to be done by hand: open *Edit environment variables for your account* from the Start menu and add for example `C:\Apps\OneLuaPro-<version>-x64\bin` to `Path`. Then `lua -v` works in a new command prompt.

## Signing

The certificate has to be available in Windows, so connect the smart card or token first. Its PIN is asked for several times, during the build and during `cpack`. Stay at the computer, because the build waits for it.

Name the certificate when the build directory is created. `signtool` looks for a certificate whose name contains this text:

```cmd
cmake -G "Ninja" -DCMAKE_BUILD_TYPE=Release -DCMAKE_C_COMPILER=icx -DCMAKE_CXX_COMPILER=icx -DCODE_SIGN_ID="<name of the certificate>" ..
```

`signtool` is part of the Windows SDK and is found automatically. The other parameters, such as the time stamp server, are in [`cmake/CodeSignParams.cmake`](../cmake/CodeSignParams.cmake). These files are signed:

| When | What |
| --- | --- |
| `cmake --build .` | VS Code extensions, then all `.exe` and `.dll` files of the distribution, at the end `chksum.dll` |
| `cpack` | Setup program, its uninstaller and the MSI. A ZIP archive cannot be signed. |

A failed signature does not always stop the build: only the VS Code extensions and the MSI do that. So check the result before publishing it. This lists all files without a valid signature, and must print nothing:

```cmd
for /r OneLuaPro-<version>-x64 %f in (*.exe *.dll) do @(signtool verify /pa /q "%f" >nul 2>&1 || echo NOT SIGNED: %f)
for %f in (OneLuaPro-<version>-x64.exe OneLuaPro-<version>-x64.msi) do @(signtool verify /pa /q %f >nul 2>&1 || echo NOT SIGNED: %f)
```

`cpack` creates no checksum files when signing is on. For the ZIP archive, which has no signature, create one with:

```cmd
cpack -G ZIP -D CPACK_PACKAGE_CHECKSUM=SHA256
```

## Building again

`cmake --build .` goes through all packages again, but only compiles what has changed, and always repeats the last steps (signing, licenses, checksums). If the version of a package has changed, its new sources are fetched.

### Emptying the distribution folder

Files that a package no longer installs, or that were copied there by hand, stay in `OneLuaPro-<version>-x64` and would be shipped. To fill the folder again without compiling everything:

```cmd
rmdir /s /q OneLuaPro-<version>-x64
rmdir /s /q OneLuaPro\ca-bundle
cmake .
cmake --build . > 00_log.txt
```

- `OneLuaPro\ca-bundle` has to be deleted, too. This package is only a download and would not be installed again, so `etc\ssl\cert.pem` would be missing.
- `cmake .` creates the start page of the Help Center, `LICENSE.txt` and `AGENTS.md`.

### Building a single package again

Delete its folder `OneLuaPro\<name>`, then run `cmake .` and the build.

This is also necessary for a package that links a static library from another package, if only the version of the library has changed. Example: after a new version of `Savitzky-Golay-Filter`, delete `OneLuaPro\luaSGF`. Otherwise `luaSGF.dll` keeps the old library.

## Problems

| Problem | Solution |
| --- | --- |
| `Permission denied` while a package is installed (seen with winflexbison) | Another process, often a virus scanner, still had the file open. Run the build again. If it happens again, restart Windows. |
| A patch does not apply after it has been changed | See [packages.md](packages.md#patches). |
| `No signtool-executable found` | The Windows SDK is missing. |
| `llvm-ar.exe not found` in the package firebird | The build directory was not created with `icx`. |
| `... does not register a package` or a missing license file | See [packages.md](packages.md#registration). |
| DistroCheck reports changed files | The distribution folder was changed after the build. Run the complete build again, then `cpack`. |
