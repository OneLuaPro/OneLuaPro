# Packages

How to add, update and remove a package of the OneLuaPro superbuild. The full reference of the functions used here is in the header of each file in `cmake/`; this guide shows the order of the steps and links there.

- [How a package is built](#how-a-package-is-built)
- [Adding a package](#adding-a-package)
- [Registration](#registration)
- [License texts](#license-texts)
- [Patches](#patches)
- [Building only some packages](#building-only-some-packages)
- [Updating a package](#updating-a-package)
- [Removing a package](#removing-a-package)
- [Checklist](#checklist)

## How a package is built

Every package is described by one file `packages/<name>.cmake`. The top-level `CMakeLists.txt` includes all files of this folder, so a new file needs no entry anywhere else. A package file does three things:

1. It downloads, builds and installs the package with [`ExternalProject_Add`](https://cmake.org/cmake/help/latest/module/ExternalProject.html).
2. It declares with `add_dependencies` which packages must be built before.
3. It registers the package with `olp_package()`, its license files with `olp_license_files()` (only if needed) and its Help Center cards with `olp_doc()`. Help Center, license files, [project page](project-page.md) and [`AGENTS.md`](agents-file.md) are generated from this data.

These folders exist in the build directory:

| Folder | CMake variable | Content |
| --- | --- | --- |
| `OneLuaPro-<version>-x64` | `ONELUAPRO_PREFIX` | The distribution. Everything in it is shipped. |
| `ONELUAPRO_BUILDROOT` | `ONELUAPRO_BUILDROOT` | Headers and static libraries for other packages. Not shipped. |
| `OneLuaPro/<name>` | | Working folder of a package, the sources are in `OneLuaPro/<name>/src/<name>`. |

Dependencies are normally linked statically, so that the distribution needs no additional DLLs.

## Adding a package

Create `packages/<name>.cmake`, starting from one of the two templates below or from the file of a similar package. Two rules for the spelling, because `BUILD_ONLY` reads the package files as text: `ExternalProject_Add` and `add_dependencies` must be written exactly like this, with literal package names and no variables in them.

### Lua module

Installed into the distribution (`ONELUAPRO_PREFIX`). `LUA_HINTS` tells the package where to find Lua.

```cmake
# ------------------------------------------------------------------------------
# mymodule
#set(MYMODULE_VER "origin/master")
set(MYMODULE_VER "v1.0.0")
ExternalProject_Add(mymodule
  PREFIX ${PROJECT_NAME}/mymodule
  GIT_REPOSITORY https://github.com/OneLuaPro/mymodule.git
  GIT_TAG ${MYMODULE_VER}
  GIT_PROGRESS FALSE
  CMAKE_ARGS "-DLUA_HINTS=${ONELUAPRO_BUILDROOT}"
  "-DCMAKE_INSTALL_PREFIX=${ONELUAPRO_PREFIX}"
  "-G${CMAKE_GENERATOR}"
  "-DCMAKE_C_COMPILER=${CMAKE_C_COMPILER}"
  "-DCMAKE_MSVC_RUNTIME_LIBRARY=${CMAKE_MSVC_RUNTIME_LIBRARY}"
  "-DCMAKE_C_FLAGS=${SUPERBUILD_C_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_EXE_LINKER_FLAGS=${SUPERBUILD_EXE_LINKER_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_SHARED_LINKER_FLAGS=${SUPERBUILD_SHARED_LINKER_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  ${GENERATOR_ARGS}
)
add_dependencies(mymodule lua)
# Package registration
olp_package(mymodule VERSION ${MYMODULE_VER}
  KIND COMPONENT LICENSE MIT
  CATEGORY "Data Processing & Formats"
  URL https://github.com/OneLuaPro/mymodule
  REQUIRE mymodule
  DESCRIPTION "What the module is for")
olp_doc(mymodule PATH mymodule/index.html
  LABEL "Title of the Help Center Card")
```

### Static library

Installed into `ONELUAPRO_BUILDROOT`, used by other packages, which name it in their `add_dependencies`.

```cmake
# ------------------------------------------------------------------------------
# mylib - unaltered, original
set(MYLIB_VER "v2.1.0")
ExternalProject_Add(mylib
  PREFIX ${PROJECT_NAME}/mylib
  GIT_REPOSITORY https://github.com/example/mylib.git
  GIT_TAG ${MYLIB_VER}
  GIT_SHALLOW TRUE
  GIT_PROGRESS FALSE
  CMAKE_ARGS
  "-DCMAKE_INSTALL_PREFIX=${ONELUAPRO_BUILDROOT}"
  "-DBUILD_SHARED_LIBS=OFF"
  "-DBUILD_TESTING=OFF"
  "-G${CMAKE_GENERATOR}"
  "-DCMAKE_C_COMPILER=${CMAKE_C_COMPILER}"
  "-DCMAKE_MSVC_RUNTIME_LIBRARY=${CMAKE_MSVC_RUNTIME_LIBRARY}"
  "-DCMAKE_C_FLAGS=${SUPERBUILD_C_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_EXE_LINKER_FLAGS=${SUPERBUILD_EXE_LINKER_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_STATIC_LINKER_FLAGS=${SUPERBUILD_STATIC_LINKER_FLAGS}"
  ${GENERATOR_ARGS}
)
# Package registration
olp_package(mylib VERSION ${MYLIB_VER}
  KIND DEPENDENCY LICENSE BSD-3-Clause
  URL https://github.com/example/mylib
  DESCRIPTION "What the library is for")
```

### Notes on the templates

- **Version:** one variable `<NAME>_VER` is used for `GIT_TAG` and `VERSION`. Releases use fixed tags. The commented line with a branch (`origin/master`) is handy while a fork is being developed.
- **C++:** add `"-DCMAKE_CXX_COMPILER=${CMAKE_CXX_COMPILER}"` and `CMAKE_CXX_FLAGS` with `${SUPERBUILD_CXX_FLAGS}`.
- **Compiler flags:** `SUPERBUILD_C_FLAGS` and `SUPERBUILD_CXX_FLAGS` contain automatic dispatch for AVX2 and AVX-512 with the Intel compiler. Packages that do not get along with it use `SUPERBUILD_LIGHT_C_FLAGS` and `SUPERBUILD_LIGHT_CXX_FLAGS` (gdal, libressl).
- **Strict aliasing:** all these variables contain `/Qansi-alias-`. The Intel compiler uses the strict aliasing rules of C for optimization, MSVC does not, and code that breaks them gives wrong results without a warning. A package with its own flags for icx needs `${SUPERBUILD_ALIASING_FLAG}`, too (wxWidgets).
- **Large repositories:** `GIT_SHALLOW` loads the files of all tags and branches, and submodules with their complete history. If that is too much, use [`cmake/GitDownload.cmake`](../cmake/GitDownload.cmake) as `DOWNLOAD_COMMAND`: it loads one tag and only the submodules that are needed (aws-sdk-cpp). `GIT_REPOSITORY` and `GIT_TAG` stay, `tools/update-check.lua` and the release notes read them. `GIT_SUBMODULES ""` leaves out all submodules (firebird).
- **Lists as argument:** `;` separates arguments in `CMAKE_ARGS`. Set `LIST_SEPARATOR |` and write `|` in the value (aws-sdk-cpp).
- **No CMake project:** single steps can be replaced or switched off, see `ca-bundle.cmake` for a plain download.

## Registration

Every package file must register at least one package, otherwise the configure step stops. All fields are checked there, too, and described in [`cmake/PackageRegistry.cmake`](../cmake/PackageRegistry.cmake). In short:

| Field | Value |
| --- | --- |
| Name | Key of the package, stable across releases. Display name for packages with Help Center cards (`LuaFileSystem`), otherwise the name of the package file or target (`curl`). |
| `VERSION` | `${<NAME>_VER}` |
| `KIND` | `COMPONENT`: used directly by the user (Lua modules, programs, tools). `DEPENDENCY`: linked or compiled into a component, also header-only, or a file shipped with it. `BUILD_TOOL`: only runs during the build (swig, winflexbison), has no other fields than `VERSION`. |
| `LICENSE` | [SPDX expression](https://spdx.org/licenses/) of the code the package brings into the distribution, such as `MIT` or `"BSD-3-Clause OR GPL-2.0-only"`. Without SPDX identifier: `LicenseRef-<name>`. Read the license file itself, the label on the project page of a package is sometimes wrong. |
| `CATEGORY` | Help Center category, required for a `COMPONENT` and for a `DEPENDENCY` with Help Center cards (sqlean). The table in `PackageRegistry.cmake` lists all of them. |
| `URL` | Repository the package is built from, without `.git`. |
| `DESCRIPTION` | A few words, at most 38 characters per line. |
| `TITLE` | Name on the project page, only if it differs from the package name. |
| `NOTE` | Optional paragraph below the table on the project page, only for a `COMPONENT` (luasql). |
| `REQUIRE` | Names for `require`, the main module first, or `NONE` for programs and extensions. Required for a `COMPONENT`, listed in [`AGENTS.md`](agents-file.md). |

Each `olp_doc()` adds a card to the Help Center. `PATH` is relative to `share/doc` of the distribution, `LABEL` is the title of the card. A package can have several cards.

## License texts

The original license texts of all shipped packages are collected at the end of the build, as unchanged copies in `share/licenses/<package>/` and together in `THIRD-PARTY-NOTICES.txt`. The license page of the installers, which is also `LICENSE.txt` in the distribution, is generated from the `LICENSE` field of the registration. Most packages need nothing for the texts: all files in the top folder of the source tree whose name starts with `LICENSE`, `COPYING`, `COPYRIGHT`, `NOTICE` or similar are taken.

`olp_license_files()` is needed in these cases. It replaces the default, so name the main license file as well. Wildcards are allowed:

| Case | Example |
| --- | --- |
| The license is not in the top folder. | `olp_license_files(firebird builds/install/misc/IPLicense.txt ...)` |
| The package contains third-party code with its own license files. | `olp_license_files(lua-openssl LICENSE deps/lua-compat/LICENSE)` |
| A file in the top folder does not apply. | `olp_license_files(zstd LICENSE)`, because `COPYING` is the alternative GPL text |
| Third-party sources are downloaded while the package is configured. | `<BINARY_DIR>/_deps/<name>-src/LICENSE` (duckdb) |
| There is no license file at all, or a notice is only in the header of source files. | Put the text into `packages/licenses` and give its absolute path (ca-bundle, gdal) |

To find the candidates, build the package once and run this in its source folder `OneLuaPro\<name>\src\<name>`:

```cmd
git ls-files --recurse-submodules | findstr /i "licen copying copyright notice"
```

Then decide for each hit whether its code ends up in the distribution. Tests, examples, documentation tools and parts that are switched off do not count. Two things are not found this way: sources downloaded later (look into `_deps` of the build tree) and third-party code whose license only stands in the header of its source files.

Such notices of the source files are collected in one text per package in `packages/licenses`, for example `GDAL.txt`: every notice once, unchanged except for the comment characters, with the source file it comes from. Only code that ends up in the distribution counts. Code in the public domain or under the license of the package itself needs no entry.

A pattern that matches no file stops the build with a list of everything that is missing. Third-party code that upstream *adds* is not noticed automatically, so repeat the search when such a package is updated.

The collection can be repeated without building anything, in the build directory after `cmake .`:

```cmd
cmake -DMANIFEST=license-manifest.cmake -DTARGET_DIR=OneLuaPro-<version>-x64 -P ..\cmake\CollectLicenses.cmake
```

It creates new files, so run the complete build again before packaging, to update the checksums.

## Patches

Larger changes to a package belong into a fork on https://github.com/OneLuaPro. Small ones can stay here as `packages/<name>.patch`, applied by the package file:

```cmake
  PATCH_COMMAND ${CMAKE_COMMAND} -DGIT=git "-DPATCH_FILE=${CMAKE_CURRENT_SOURCE_DIR}/packages/mylib.patch" -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/ApplyPatchOnce.cmake"
```

To create the patch, edit the files in the source folder of the package and run `git diff > <name>.patch` there. New files only appear in it after `git add -N <file>`.

DuckDB has two patches for its own sources: `duckdb-core.patch` adapts the build, `duckdb-backports.patch` contains bug fixes of later versions. They are listed at the top of the file with their commits, and the file goes away with an update to a version that has them.

A patch that has been changed does not apply on top of its old version. Delete the working folder `OneLuaPro\<name>` in the build directory then, and run `cmake .` and the build again. The same helps if a patched package has been updated and its sources are in a mixed state.

## Building only some packages

`BUILD_ONLY` builds the named packages and everything they depend on. Use a separate build directory, because Help Center and license files then only contain these packages, too. Git ignores the names `build` and `build64`:

```cmd
mkdir build && cd build
cmake -G "Ninja" -DCMAKE_BUILD_TYPE=Release -DCMAKE_C_COMPILER=icx -DCMAKE_CXX_COMPILER=icx -DBUILD_ONLY="lyaml,lcomplex" ..
cmake --build . > 00_log.txt
```

The value is remembered in this build directory. `cmake -DBUILD_ONLY="" .` switches back to all packages.

Which packages would be selected is shown by a dry run in the top-level source directory:

```cmd
cmake -DBUILD_ONLY="lyaml,lcomplex" -P cmake/PackageSelection.cmake
```

To rebuild one package in an existing build directory, use `cmake --build . --target <name>`. This does not update license files and checksums, so run the complete build before packaging.

## Updating a package

`lua tools\update-check.lua` shows which packages have updates, see [tools.md](tools.md#updates-of-the-packages).

1. Change `<NAME>_VER`. For `ca-bundle` and other downloads by `URL`, change `URL_HASH` together with the version.
2. Compare the license with the old version. If the package has an `olp_license_files()` with third-party code, repeat the [search](#license-texts). If it has its own text in `packages/licenses`, compare that with the new source files.
3. Check whether a [patch](#patches) of the package is still needed and still applies.
4. If the package has an entry in `tools/update-sources.lua`, check whether it is still right.
5. Build and test.

## Removing a package

1. Delete `packages/<name>.cmake` and its patches and texts in `packages/licenses`, if no other package uses them.
2. Remove the name from `add_dependencies` of all other packages and from `tools/update-sources.lua`.
3. Build in an empty build directory, otherwise the old files stay in the distribution.

## Checklist

- [ ] `cmake .` ends without error and `Registered packages` shows the expected numbers.
- [ ] `cmake --build .` ends with `errorlevel` 0.
- [ ] `share/licenses/<package>` contains all texts that apply.
- [ ] A Lua module can be loaded with the names in `REQUIRE`, and its Help Center card opens the right page.
- [ ] `AGENTS.md` names the package in its task list, if it opens up a new kind of task.
- [ ] `lua tests\win-dependency-check.lua <distribution folder>` ends with `0 failed`. A new DLL of Windows is added to the list `ALLOWED` in the script, a DLL that the user has to install to `ALLOWED_FOR`. All other DLLs must be linked statically. Files in `lib\3rdparty` belong to the user and are only counted.
- [ ] `lua tests\roundtrip.lua` ends with `0 failed`. A module that reads, writes, transports or computes data gets a place in a station, see [roundtrip.md](roundtrip.md#adding-a-station).
- [ ] `lua tools\update-check.lua <package>` finds the original of the package, see [tools.md](tools.md#updates-of-the-packages).
- [ ] `lua tests\modules.lua` ends with `0 failed`. It names a new package that has no test yet, see [modules.md](modules.md#adding-a-test).
