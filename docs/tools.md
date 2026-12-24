# Development tools

The scripts in `tools/` help to maintain the packages. They work with every repository on GitHub, only read, and are not shipped.

- [Preparation](#preparation)
- [New commits in forks](#new-commits-in-forks)
- [Issues of a repository](#issues-of-a-repository)
- [Adding a tool](#adding-a-tool)

## Preparation

The scripts run with the `lua.exe` of a OneLuaPro distribution and need a GitHub token in the environment variable `GITHUB_TOKEN`. The token needs no permissions, because the scripts only read public data:

```cmd
set GITHUB_TOKEN=<token>
```

The token is sent to `api.github.com` only, and the certificate of the server is checked.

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

## Adding a tool

`tools/github.lua` contains the access to GitHub with token, certificate check, pages and error messages. A new script that reads from GitHub uses it instead of its own requests. Its functions are described in the file.
