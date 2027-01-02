# Publishing a release

The steps from the last package update to the published release, in this order. `5.5.1.1` stands for the version of the release.

- [ ] [1. Set tags and version](#1-set-tags-and-version)
- [ ] [2. Build and sign](#2-build-and-sign)
- [ ] [3. Test](#3-test)
- [ ] [4. Set the tag](#4-set-the-tag)
- [ ] [5. Publish on GitHub](#5-publish-on-github)
- [ ] [6. Update the project page](#6-update-the-project-page)
- [ ] [7. Update the winget package](#7-update-the-winget-package)
- [ ] [8. Prepare the next version](#8-prepare-the-next-version)

## 1. Set tags and version

1. Every package must be built from a tag or a commit, never from a branch. This shows the packages that still use a branch, and must print nothing:

   ```cmd
   git grep -n "^set.*origin/" packages
   ```

2. Set the version in [`CMakeLists.txt`](../CMakeLists.txt) and leave `ONELUAPRO_CANDIDATE` empty:

   | Variable | Meaning |
   | --- | --- |
   | `LUA_VERSION_MAJOR`, `_MINOR`, `_PATCH` | Version of Lua, the first three numbers |
   | `ONELUAPRO_RELEASE` | Fourth number. Starts at 0 for every new version of Lua. |
   | `ONELUAPRO_CANDIDATE` | `"-RC1"` while testing, `""` for the release |

3. Commit and push. The release is built from exactly this commit.

## 2. Build and sign

Always build a release in a new, empty build directory, so that nothing from earlier builds gets into the release. The commands are in [building.md](building.md#building-the-distribution). Turn on [signing](building.md#signing).

1. `cmake` must show the expected number of packages, and the build must end with `errorlevel` 0.
2. Run `cpack`. It packs everything in the folder of the distribution, so `lib\3rdparty` must contain nothing but its README file. Copy the Oracle Instant Client for the tests there only afterwards.
3. Check all [signatures](building.md#signing).

## 3. Test

All of these tests must pass before a release. They run on Windows 10, in the build directory of the release.

1. Check that all programs and modules are linked statically, so that they need no DLLs except those of Windows. The script must end with `0 failed`; `-v` shows the DLLs of every file. Files that you copied to `lib\3rdparty` are skipped:

   ```cmd
   OneLuaPro-5.5.1.1-x64\bin\lua.exe ..\tests\win-dependency-check.lua OneLuaPro-5.5.1.1-x64
   ```

2. Send a packet of data through the modules, see [roundtrip.md](roundtrip.md). For a release no station may be skipped, so the script must end with `0 skipped, 0 failed`. The line of `cloud` must also show `(S3 - Azure - Google)`, because a missing service is not counted as skipped. This needs Microsoft Office, Internet, two connected serial ports, the four database servers and accounts for the three cloud services; the environment variables for servers and cloud must be set in the same command prompt:

   ```cmd
   OneLuaPro-5.5.1.1-x64\bin\lua.exe ..\tests\roundtrip.lua --rs232 COM3 COM4 --servers --cloud
   ```

3. Test the other modules and the programs, see [modules.md](modules.md). The script must end with `0 failed`:

   ```cmd
   OneLuaPro-5.5.1.1-x64\bin\lua.exe ..\tests\modules.lua
   ```

4. Install the setup program and the MSI one after the other. After each, in a new command prompt:
   - `lua -v` shows the right version.
   - DistroCheck in the Start menu reports no differences.
   - The Help Center in the Start menu opens, and its version is right.
   - The uninstaller removes the program and its entry in `PATH`.
5. Unpack the ZIP archive and start `bin\lua.exe` and DistroCheck.

If something has to be changed, commit it and start again with step 2.

## 4. Set the tag

Only when all tests have passed, and on the commit that was built:

```cmd
git tag -a v5.5.1.1 -m "OneLuaPro v5.5.1.1"
git push origin v5.5.1.1
```

## 5. Publish on GitHub

1. Generate the text of the release, see [release-notes.md](release-notes.md).
2. Create a [new release](https://github.com/OneLuaPro/OneLuaPro/releases/new) as a draft: choose the tag, enter the title `OneLuaPro Release 5.5.1.1`, copy the text and write the highlights.
3. Add these files from the build directory:
   - `OneLuaPro-5.5.1.1-x64.exe`
   - `OneLuaPro-5.5.1.1-x64.msi`
   - `OneLuaPro-5.5.1.1-x64.zip`
4. Read the preview and publish. Then download one of the files once and check that it opens.
5. Bring the extensions for Visual Studio Code up to date in the VS Code Marketplace. Users who installed them from there get updates, such as security fixes, only this way. Compare the versions of the signed `.vsix` files in `OneLuaPro-5.5.1.1-x64\opt\vscode` with those in the [publisher management](https://marketplace.visualstudio.com/manage). Upload each file with a higher version there:
   - `oneluapro-lua-language-server-<version>.vsix`
   - `oneluapro-local-lua-debugger-<version>.vsix`

The numbers of downloads are shown later by `lua tools\downloads.lua`, see [tools.md](tools.md#downloads-of-the-releases).

## 6. Update the project page

Do this after the release is online, because the page describes the new version. Generate it into the clone of `OneLuaPro/.github`, check it, commit and push, see [project-page.md](project-page.md).

## 7. Update the winget package

`winget install OneLuaPro` installs the MSI from the release on GitHub. The package `OneLuaPro.OneLuaPro` is described by three files in [microsoft/winget-pkgs](https://github.com/microsoft/winget-pkgs/tree/master/manifests/o/OneLuaPro/OneLuaPro), and every new version needs a pull request there. Until it is merged, winget installs the previous version.

This needs the tool [Winget-Create](https://github.com/microsoft/winget-create), installed with `winget install wingetcreate`. Never replace the MSI of a release afterwards, because then its checksum no longer matches and winget refuses to install it.

1. Create the files for the new version from those of the previous one, in one line:

   ```cmd
   wingetcreate update OneLuaPro.OneLuaPro -v 5.5.1.1 -u https://github.com/OneLuaPro/OneLuaPro/releases/download/v5.5.1.1/OneLuaPro-5.5.1.1-x64.msi --release-notes-url https://github.com/OneLuaPro/OneLuaPro/releases/tag/v5.5.1.1 -o C:\Temp\winget
   ```

2. The files are in `C:\Temp\winget\manifests\o\OneLuaPro\OneLuaPro\5.5.1.1`. Go to this folder and check these fields, all others stay as they are:

   | File | Field | Value |
   | --- | --- | --- |
   | all three | `PackageVersion` | New version |
   | `.installer.yaml` | `InstallerUrl`, `InstallerSha256` | The new MSI. GitHub shows the SHA256 on the page of the release. |
   | `.installer.yaml` | `ProductCode` (twice) | Different from the previous version, the same in both places |
   | `.installer.yaml` | `DisplayName` | `OneLuaPro-5.5.1.1-x64` |
   | `.installer.yaml` | `UpgradeCode` | Never changes, `CPACK_WIX_UPGRADE_GUID` in `CMakeLists.txt` |
   | `.locale.en-US.yaml` | `ReleaseNotesUrl` | New version |
   | `.locale.en-US.yaml` | `LicenseUrl` | New version. Winget-Create does not change it, so edit it by hand. |

3. Check the files and install from them. The first line is needed only once, in a command prompt with admin rights:

   ```cmd
   winget settings --enable LocalManifestFiles
   winget validate .
   winget install --manifest .
   ```

   Then `lua -v` in a new command prompt must show the new version.

4. Submit the files. The first command opens GitHub in the browser to sign in:

   ```cmd
   wingetcreate token -s
   wingetcreate submit .
   ```

   Winget-Create asks for access to all repositories. Do not grant it access to organizations. After the submission, delete the token with `wingetcreate token -c` and revoke the access on GitHub under *Settings > Applications > Authorized OAuth Apps*.

5. Watch the pull request until it is merged, which took about a day for 5.5.1.1. Microsoft tests the package and a moderator approves it; questions must be answered within a few days. If the label `Needs-CLA` appears, post the comment that the bot asks for. Keep the fork `winget-pkgs` in your account until the merge, then it can be deleted.

6. Some time after the merge, this must show the new version:

   ```cmd
   winget source update
   winget show OneLuaPro
   ```

## 8. Prepare the next version

Increase `ONELUAPRO_RELEASE` in `CMakeLists.txt`, set `ONELUAPRO_CANDIDATE` to `"-RC1"` and commit. This way a test build can never be mistaken for the published release.
