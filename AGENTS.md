# Working on Vela IRC for Alfred

This repository is **Vela IRC**, the Alfred workflow for [Vela](https://velairc.app), the open-source IRC app for Mac, iPhone and iPad. It drives Vela on the Mac through Vela's AppleScript dictionary and its `vela://` links. Vela bundles a released build of it in **Settings → Integrations**, so a change here reaches people through Vela too.

This file is the short list of what's always true when you change the workflow. It's written for coding agents, most of which read `AGENTS.md` on their own, and for the people working with them or without them. The how-to lives in the [README](README.md) and in each script's header comment; this file points into them rather than repeating them.

## Layout

| Path | What's there |
| --- | --- |
| `scripts/vela.js` | Everything the workflow does: one JavaScript for Automation script that Alfred runs with `osascript` (`list`, `write`, `act`, `search`). The plain JavaScript above "JXA only" also runs in Node, for the tests |
| `info.plist` | The workflow: its objects, connections, the Workflow's Configuration, its `version` and its `readme` (the About Alfred shows) |
| `vela-terms.json` | Every term of Vela's dictionary that `vela.js` uses |
| `scripts/check-vela-terms.mjs` | Checks `vela-terms.json` against Vela's `Vela.sdef`. It and its test are shared with the Raycast extension |
| `scripts/build.sh` | Checks, tests and builds `build/Vela.alfredworkflow` |
| `scripts/release-notes.sh` | Prints a version's section of `CHANGELOG.md`: the release's notes |
| `test/` | The workflow's tests, and the AppleScript for every Apple event `vela.js` sends |
| `icons/` | The results' icons, drawn by `icons/make-icons.swift`. `icon.png` is Vela's icon |
| `.github/workflows/` | CI (`ci.yml`), the dictionary check (`vela-terms.yml`, **Vela's dictionary** in the Actions tab) and releases (`release.yml`) |
| `build/` | What the build writes. Git-ignored |

## Commands

You need macOS and Node.js 20 or later.

| To | Run |
| --- | --- |
| Run the tests | `node --test test/*.test.mjs scripts/*.test.mjs` |
| Check, test and build the workflow | `scripts/build.sh` (`--skip-tests`, `--output <file>`; `--help` prints the rest) |
| Check the terms against Vela's dictionary | `node scripts/check-vela-terms.mjs`, or `--branch <name>` for a branch of Vela on GitHub |
| Check `info.plist` | `plutil -lint info.plist` |
| Redraw the result icons | `swift icons/make-icons.swift icons` |
| Print a version's release notes | `scripts/release-notes.sh <version>` |

The tests never talk to Vela or launch an app. The dictionary checks use `VELA_SDEF`, or Vela's repository checked out beside this one (`../Vela IRC` or `../Vela-IRC`); without either, the tests skip them and `check-vela-terms.mjs` downloads Vela's `next`.

The build zips only the files the workflow needs (the list is in `scripts/build.sh`'s header), so this file and the other docs never ship in `Vela.alfredworkflow`.

## Done Means

A change is done when all of these hold. Say in the commit or pull request what you checked, and how.

1. **The tests and the build pass.** `scripts/build.sh` lints `info.plist`, compiles `vela.js` and runs the tests. New behavior gets a test, using the stand-ins in `test/vela.test.mjs`, never a real Apple event.
2. **`vela-terms.json` matches `vela.js`.** `test/dictionary.test.mjs` fails when they differ, but it only sees terms used on a variable named `app`: add any other by hand. `node scripts/check-vela-terms.mjs` passes against the Vela the change needs.
3. **It works in Alfred, when it can be checked there.** [Testing by Hand](README.md#testing-by-hand) runs through it with Vela Dev, never the Vela someone uses every day. That needs Alfred and takes the focus, so a person does it, or an agent asks first. Green tests alone aren't proof.
4. **It's documented here:**
   - `CHANGELOG.md`: the newest section, a bold lead per entry, written for the people who use the workflow. Build and test changes go under **For Developers**;
   - the README, wherever it describes what changed (Usage, How It Works, Files, Testing by Hand);
   - the About (`readme` in `info.plist`), kept in step with the README's Usage.
5. **It's documented on Vela's side when what people see changes:** keywords, modifiers, results, messages, or which Vela the workflow needs. Update velairc.app's [Alfred & Raycast guide](https://github.com/r3volution11/Vela-IRC/blob/main/website/guide/alfred-and-raycast.md) in a pull request to Vela, on a branch with the same name.

## Rules That Always Apply

- **Vela's dictionary changes first, in Vela, and only grows.** A term has to be in Vela's `Vela.sdef` before the workflow uses it. Use it here once a Vela that has it is released, and raise `REQUIRED_VELA` in `vela.js` to that Vela. A removal or a rename comes only after this workflow and the Raycast extension stop using the term, and raises Vela's `scripting version`. A workflow that needs the new dictionary raises `REQUIRED_SCRIPTING_VERSION` to match. See [Working Across Vela and This Workflow](README.md#working-across-vela-and-this-workflow).
- **One branch name in every repository** for one cross-cutting change. On a push, the dictionary check uses Vela's branch of the same name instead of `next`, and locally the tests use the Vela checked out beside this one. Merge Vela's side first.
- **`scripts/check-vela-terms.mjs` and its test are shared** with [vela-raycast-extension](https://github.com/r3volution11/vela-raycast-extension): change both copies together.
- **Private and light.** No analytics, tracking or telemetry, ever. The workflow talks only to Vela on the Mac, with Apple events and `vela://` links. It reads conversations' names, networks and counts, never messages, and listing never launches Vela. It stays one script anyone can read: no binaries, nothing downloaded, no updater of its own.
- **Capital Case** for headings and for the names of commands and buttons, as Apple writes them: "Catch Me Up", "Open Recap", "Mark All Read", "Use Vela Dev", "Search in Vela". Subtitles, messages and notifications use sentence case: "Couldn't open Catch Me Up".
- **`info.plist` stays XML,** with its comment at the top. Edit it as text, or run `plutil -convert xml1 info.plist` after copying from Alfred's editor; `plutil -replace` drops the comment. Take `vela_app` out of the workflow's environment variables before exporting it from Alfred.
- **MIT, with no license headers.** Don't carry Vela's MPL headers over with code copied from it.
- **Never put secrets or private logs** in the repository, issues or commits: tokens, passwords, or anything from someone's Alfred or Vela data.
- **No tool credits** in commits or pull requests: no co-author trailers for AI tools, no "generated with" lines. The README says once that the project was made with the help of AI.

## Git, Branches and Pull Requests

- **`main` is the only long-lived branch,** and its `v*` tags are the releases. Work on a branch and open a pull request against `main`. CI runs on pull requests to `main`, and the dictionary check on every push.
- **Commit subjects** say what changed, for a person reading the log. The body says why, and how it was checked.
- **Keep pull requests focused:** one feature or fix each.
- **Coding agents:**
  - Commit verified work in small steps.
  - Never force-push or rewrite published history. Push to `main`, or push tags, only when the maintainer asks.
  - After pushing, check that CI passed (`gh run list --branch <branch>`), and fix or explain a failure before moving on.

## Maintainer Only

Contributors and agents don't do these unless the maintainer asks: they publish.

- **Releases.** Dating the version's section of `CHANGELOG.md`, raising `version` in `info.plist`, and pushing a `v<version>` tag. `release.yml` then builds with `scripts/build.sh --release` and attaches `Vela.alfredworkflow` to the GitHub release, which Vela downloads by that name. The steps are in [Releasing](README.md#releasing).
- **The nightly schedule.** Leave the `cron` line in `.github/workflows/vela-terms.yml` alone unless asked: GitHub emails a failed scheduled run to whoever changed it last.

## Where to Read More

| For | Read |
| --- | --- |
| Installing, using, how it works, developing, testing by hand and releasing | [README.md](README.md) |
| What changed in each version | [CHANGELOG.md](CHANGELOG.md) |
| A script's options | Its header comment (`scripts/build.sh --help` prints the build's) |
| Vela's AppleScript dictionary | [Vela/Vela.sdef](https://github.com/r3volution11/Vela-IRC/blob/main/Vela/Vela.sdef) |
| Changing Vela and the extensions together | [Working across Vela and the extensions](https://github.com/r3volution11/Vela-IRC/blob/main/CONTRIBUTING.md#working-across-vela-and-the-extensions) |
| How Vela bundles this workflow | [integrations/README.md](https://github.com/r3volution11/Vela-IRC/blob/main/integrations/README.md) |
| The user guide's page for the workflow | [website/guide/alfred-and-raycast.md](https://github.com/r3volution11/Vela-IRC/blob/main/website/guide/alfred-and-raycast.md) |
| Vela's links and AppleScript, for people | [website/guide/automation.md](https://github.com/r3volution11/Vela-IRC/blob/main/website/guide/automation.md) |
| The Raycast extension | [vela-raycast-extension](https://github.com/r3volution11/vela-raycast-extension) |
