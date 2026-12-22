# Release notes

The text of a [GitHub release](https://github.com/OneLuaPro/OneLuaPro/releases) is generated. It compares the versions of all packages with those of the last release, so no version has to be copied by hand.

## Generating the text

In the build directory, no package has to be built for it:

```cmd
git fetch --tags
cmake --build . --target release-notes
```

The first command gets the tags that GitHub creates when a release is published. The text is written to `release-notes\release-notes.md` in the build directory. The last line of the output names the release it was compared with.

Then create the release on GitHub:

1. Copy the text into the description of a new draft.
2. Replace the comment at the top by the highlights of the release, in a few sentences. Write them on GitHub and not in the generated file, which is overwritten with every run.
3. Fill in versions marked with `TODO`, if there are any.

## Where the content comes from

| Content | Source |
| --- | --- |
| Fixed text | [`cmake/doc-gen/release-notes.md.in`](../cmake/doc-gen/release-notes.md.in) |
| New versions, names and descriptions | Registration of the packages with `olp_package()`, see [packages.md](packages.md#registration) |
| Old versions | Package files of the last release, read from git |
| Compiler | The compiler of this build directory |
| Visual Studio | `vswhere`, otherwise the variable `VSCMD_VER` of the developer command prompt |
| NI-488.2 and NI-DAQmx | List of installed packages of the NI Package Manager. Version 26.5 is shown as `2026 Q3`. |

Build tools such as swig are not listed. The details and the placeholders of the template are described in the header of [`cmake/ReleaseNotes.cmake`](../cmake/ReleaseNotes.cmake).

## Notes

- `Warning: built from a branch` names packages whose version is a branch, such as `origin/main`. Set a tag before the release.
- To compare with another release, name its tag once: `cmake -DOLP_RELEASE_BASE=v5.5.0.2 .` The value is remembered in this build directory, `cmake -DOLP_RELEASE_BASE= .` switches back to the last release.
- If a package gets a new name in `olp_package()`, it is listed as removed and as new, unless its old name is still the name of its target.
- A build directory with `BUILD_ONLY` cannot create the text, because it only knows some of the packages.
