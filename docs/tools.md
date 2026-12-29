# Development tools

The scripts in `tools/` help to maintain the packages and to look after the releases. They only read from GitHub and are not shipped.

- [Preparation](#preparation)
- [Updates of the packages](#updates-of-the-packages)
- [New commits in forks](#new-commits-in-forks)
- [Issues of a repository](#issues-of-a-repository)
- [Downloads of the releases](#downloads-of-the-releases)
- [Adding a tool](#adding-a-tool)

## Preparation

The scripts run with the `lua.exe` of a OneLuaPro distribution. All except `downloads.lua` need a GitHub token in the environment variable `GITHUB_TOKEN`. The token needs no permissions, because the scripts only read public data:

```cmd
set GITHUB_TOKEN=<token>
```

The token is sent to `api.github.com` only, and the certificate of the server is checked.

## Updates of the packages

`update-check.lua` compares the versions in `packages/*.cmake` with the originals of all packages. This takes about a minute:

```cmd
lua tools\update-check.lua
```

With names, only these packages are checked, and `-v` also lists the new commits:

```cmd
lua tools\update-check.lua -v luasystem luv
```

| Section | Meaning |
| --- | --- |
| `NEW RELEASES` | The original has a newer release. Release candidates and other previews are not listed. If there is also a newer version in our own series, for example 3.9.4 for 3.9.3, it is named, too. |
| `NEW COMMITS IN THE ORIGINALS OF OUR FORKS` | The original repository has commits that the version we build does not have. Commits from before the last review in `tools/fork-reviews.lua` are left out. |
| `POSTPONED` | There is a newer series of versions, but we stay with ours for the reason shown. A newer version of our own series is still listed under `NEW RELEASES`. |
| `PLEASE CHECK BY HAND` | The original is not on GitHub. Compare our version with the page. |
| `COULD NOT BE CHECKED` | GitHub refused the request, or the script does not know the original. The exit code is then 1. |

An update that is listed is not always necessary. The link shows all changes since our version.

Lua follows the official releases only. Commits of its repository without a release are not listed.

A fork is compared with the repository it was forked from, any other package with the tags of its repository. All exceptions are in `tools/update-sources.lua`, where the fields are described: packages without an original, originals that are not on GitHub, reasons for postponed updates, and software without a package file of its own, such as SQLite in sqlean. When LPeg is updated, the commit in this file must be changed, too.

## New commits in forks

`fork-tracker.lua` lists the commits that a repository does not have, but the original repository or any other fork of it:

```cmd
lua tools\fork-tracker.lua OneLuaPro/moonusb
```

- The file `tools/fork-reviews.lua` contains the date of the last review of each repository. Only changes since this date are listed, older commits are counted. For a repository that is not in the file, all commits are listed.
- `--since 2026-12-01` uses another date, `--since all` lists all commits.
- A commit that several forks have is listed only once, for the first of them. The original repository comes first.
- Only the default branch of each fork is examined. `no new commit in the branch master` means that the fork was changed, but in another branch or only with commits that are already listed.
- Every changed fork costs at least one request. GitHub allows 5000 requests per hour, and a network with thousands of forks takes many minutes without a date.

After the review, enter the current date in `tools/fork-reviews.lua` and commit it.

## Issues of a repository

`issue-download.lua` saves all open issues and pull requests of a repository, with their comments, in one text file:

```cmd
lua tools\issue-download.lua lunarmodules/luafilesystem
```

The result is `luafilesystem-issues.md` in the current directory. Git ignores these files in the base directory of the repository.

## Downloads of the releases

`downloads.lua` shows a table with the number of downloads of all OneLuaPro releases. It needs no token:

```cmd
lua tools\downloads.lua
```

If a release has several ZIP archives, for example for Windows 7 and Windows 10, the table shows their sum. Checksum files are not counted. With a version, the script shows every file of this release:

```cmd
lua tools\downloads.lua 5.5.1.0
```

## Adding a tool

`tools/github.lua` contains the access to GitHub with token, certificate check, pages and error messages. A new script that reads from GitHub uses it instead of its own requests. Its functions are described in the file.
