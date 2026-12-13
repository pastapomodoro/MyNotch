# Continuous integration

**Every push to any branch runs CI**, and so does every pull request. A green check on a commit means that commit builds and passes the tests, whether the change came from MyNotch or from upstream.

## What runs

Both jobs are in [`ci.yml`](../.github/workflows/ci.yml).

| Job | Runner | Steps |
| --- | --- | --- |
| Swift 6.0.3 compatibility | macOS 15, Xcode 16.2 | Build, selftest, unit tests |
| Build & selftest | macOS 26 | Build, selftest, disk image packaging, unit tests |

The disk image is built only to prove that packaging works. CI never signs, uploads or publishes anything, and pushing a tag does nothing.

A new push to a branch cancels the run still going for the previous one. On `main`, a run that has started always finishes.

## Telling MyNotch's changes apart

- The `mynotch` test suite covers only what this fork adds, so a failure there points to MyNotch's own code.
- [MYNOTCH.md](MYNOTCH.md) lists every difference from upstream.
- `git log upstream/main..main` lists MyNotch's commits, once [upstream is set up](MYNOTCH.md#following-upstream).

## Before pushing

```sh
./build.sh --dev
./build/VorssaintDeveloper --selftest
./build.sh --test
```

A few upstream tests drive real scrolling and can fail on a Mac while they pass on the runners. If one fails locally in code you did not touch, let CI decide.

## Removed from upstream

`release.yml` signs and publishes official Vorssaint builds with credentials this fork does not have. `issue-fix-status.yml` manages upstream's issue tracker.
