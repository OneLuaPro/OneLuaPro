# Project page

The page https://github.com/OneLuaPro is the file `profile/README.md` of the repository [OneLuaPro/.github](https://github.com/OneLuaPro/.github). It is generated here and never edited there.

## Where the content comes from

| Content | Source |
| --- | --- |
| Text | [`cmake/doc-gen/profile/README.md.in`](../cmake/doc-gen/profile/README.md.in) |
| Images | `cmake/doc-gen/profile/assets/`, in the text as `./assets/<file>` |
| Tables, licenses, number of libraries | Registration of the packages with `olp_package()`, see [packages.md](packages.md#registration) |
| "Used by" in the table of dependencies | `add_dependencies` of the package files |

The placeholders of the template are described in the header of [`cmake/ProjectPage.cmake`](../cmake/ProjectPage.cmake).

## Generating the page

In the build directory, no package has to be built for it:

```cmd
cmake --build . --target profile
```

The page is written to the folder `profile` of the build directory. To get it directly into a local clone of `OneLuaPro/.github`, name the folder `profile` of the clone once:

```cmd
cmake -DOLP_PROFILE_DIR=C:\Temp\.github\profile .
cmake --build . --target profile
```

The value is remembered in this build directory. Existing files are overwritten, but files that are no longer needed, such as a renamed image, have to be deleted by hand. Then check the result with `git diff` in the clone, commit and push.

Two things to know:

- `Warning: built from a branch` names packages whose version is a branch, such as `origin/main`. The page would show the name of the branch as version, so set a tag before publishing the page.
- A build directory with `BUILD_ONLY` cannot create the page, because it only knows some of the packages.

## Changing the text between two releases

The page describes the latest release, but the packages on `main` may already be newer. So generate it with the packages of the release and the template of `main`. This is done in a temporary working tree, so that the normal build directory stays as it is. In the *Developer Command Prompt for VS 2022*, after the change of the template is committed:

```cmd
"C:\Program Files (x86)\Intel\oneAPI\setvars.bat"
git worktree add C:\Temp\olp-page v5.5.1.1
cd /d C:\Temp\olp-page
git checkout main -- cmake/doc-gen/profile
cmake -G "Ninja" -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_C_COMPILER=icx -DCMAKE_CXX_COMPILER=icx -DOLP_PROFILE_DIR=C:\Temp\.github\profile
cmake --build build --target profile
```

Check, commit and push the page as above. Then remove the working tree, in the directory of the repository:

```cmd
git worktree remove --force C:\Temp\olp-page
```
