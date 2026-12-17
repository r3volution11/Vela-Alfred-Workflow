# Vela IRC for Alfred

**Vela IRC**, an Alfred workflow for [Vela](https://velairc.app), the free IRC app for Mac, iPhone and iPad: jump to a channel or private conversation, send a message, and open Catch Me Up or a Recap, from Alfred. Needs Vela 1.5 or later on the Mac, from the [Mac App Store](https://apps.apple.com/app/id6844703471) or [velairc.app](https://velairc.app), and Alfred 5 or later with the Powerpack.

## Setup

The first time the workflow lists your conversations, macOS asks: “Alfred wants access to control Vela.” Click **Allow**. If you clicked **Don't Allow**, the workflow offers to open **System Settings → Privacy & Security → Automation**, where you turn on **Vela** under **Alfred**.

## Usage

Search your channels and private conversations via the `vela` keyword. Mentions come first, then what's unread, then the rest, with each one's network and unread and mention counts. Type to filter by name or network, or `vela unread` for what's waiting.

* <kbd>↩</kbd> Show it in Vela.
* <kbd>⌘</kbd><kbd>↩</kbd> Catch Me Up on it.
* <kbd>⌥</kbd><kbd>↩</kbd> Open a Recap of it.
* <kbd>⌃</kbd><kbd>↩</kbd> Write a message to it. Type the message, then <kbd>↩</kbd> sends it, or <kbd>⌘</kbd><kbd>↩</kbd> puts it in Vela's message box instead, without sending it.
* <kbd>⇧</kbd><kbd>↩</kbd> Mark it read.
* <kbd>⌘</kbd><kbd>C</kbd> Copy its `vela://` link.

Type `vela catch`, `vela recap` or `vela mark` for **Catch Me Up** (the unmuted conversation with the most unread messages), **Open Recap** (every network, since you last read) and **Mark All Read**.

Search your messages in Vela via the `vsearch` keyword.

Alternatively, search for selected text via the Universal Action.

The keywords are in the [Workflow's Configuration](https://www.alfredapp.com/help/workflows/user-configuration/).

The About Alfred shows, which is also the Alfred Gallery's page, is `readme` in `info.plist`, written in the Gallery's style (no Setup section, keys in `<kbd>`). Keep it and this section in step.

## Install

Download **Vela.alfredworkflow** from the [latest release](https://github.com/r3volution11/vela-alfred-workflow/releases/latest) and double-click it. Or install it from Vela, in **Settings → Integrations**. Alfred asks for the keywords; the defaults are `vela` and `vsearch`. The [Alfred & Raycast guide](https://velairc.app/guide/alfred-and-raycast) has the details.

To update it, do the same with a newer release.

## How It Works

Every step runs `scripts/vela.js`, one JavaScript for Automation script, with `/usr/bin/osascript`:

| Step | Command | What it does |
| --- | --- | --- |
| `vela` keyword (Script Filter) | `vela.js list` | Asks macOS whether Vela is running (which sends Vela nothing), then Vela's `scripting version`, then reads every conversation's `id`, `name`, `network name`, `kind`, `unread count`, `mention count`, `joined` and `muted`: one Apple event per property, however many conversations you have. Alfred filters the results as you type, and shows the last list at once while it reads a new one (`cache`, 5 seconds, loose reload). |
| ⌃↩, then typing (Script Filter) | `vela.js write "<text>"` | Shows the message you're typing. Doesn't talk to Vela. |
| Every action (Run Script) | `vela.js act` | Asks for Vela's `scripting version`, then sends what the result asked for, from the `vela_action` variable: `show`, `catch up`, `open recap`, `mark read`, `mark all read`, `send message … to …` or `draft message … to …`, each to `conversation id "…"`. Then Alfred posts a notification, only when there's something to say: what was sent, what was marked read, or what went wrong. |
| `vsearch` keyword, Universal Action (Run Script) | `vela.js search "<text>"` | Opens `vela://search?q=…`. Links need no permission and open Vela if it's closed. |

It never launches Vela to list things: if Vela isn't running, the list says so, and ↩ opens it. Errors from Vela's dictionary (velairc.app/guide/automation#errors) become a result or a notification in words: not connected, not in that channel, Catch Me Up turned off, Apple Intelligence unavailable, still starting (the list asks again every second), and macOS's own (Automation not allowed, no answer).

Vela raises its `scripting version` only for changes that could break workflows and extensions. A Vela without one (older than 1.5), or with a lower one than the workflow needs (`REQUIRED_SCRIPTING_VERSION` in `vela.js`, now 1), gets “This workflow needs Vela 1.5 or later” instead of an error.

### Vela Dev

Vela Dev is Vela's development build (`io.github.r3volution11.Vela.dev`, which answers `vela-dev://` links), for working on Vela itself. The workflow offers it only on a Mac that has it, so nobody else ever sees it:

- **When it's offered:** macOS knows Vela Dev (`NSWorkspace`'s `URLForApplicationWithBundleIdentifier` finds it), and the workflow has seen it running at least once. Every run of the workflow checks whether Vela Dev is running (`NSRunningApplication`, which sends it nothing) until it has seen it once. After that, the `vela` list ends with **Use Vela Dev**, after Mark All Read, and `vela dev` finds it.
- **Switching:** **Use Vela Dev** makes every step talk to Vela Dev: the list, the actions, writing and `vsearch`. While it does, each conversation's subtitle starts with “Vela Dev”, and the list ends with **Use Vela**, which switches back. Vela's own list never mentions Vela Dev. When Vela Dev is chosen but isn't running or is too old, **Use Vela** follows the result that says so.
- **If Vela Dev goes away:** chosen but no longer installed, the workflow talks to Vela and doesn't offer the switch. The choice is kept, so building Vela Dev again brings it back.
- **What it remembers** is `state.json` in the workflow's data folder (`$alfred_workflow_data`: `~/Library/Application Support/Alfred/Workflow Data/io.github.r3volution11.Vela.alfred/`), such as `{"devSeen":true,"useDev":false}`. It's written only when that changes, and the folder is made then: on a Mac that has never run Vela Dev, nothing is written. Delete it to forget Vela Dev.
- **The `vela_app` environment variable overrides all this,** for working on the workflow and for the tests: set it to `io.github.r3volution11.Vela.dev` or `dev`. With it set, the workflow talks to Vela Dev, doesn't offer the switch, and doesn't read or write `state.json`. Set it among the workflow's environment variables in Alfred's workflow editor, and take it out again before you export the workflow. Any other value is ignored, including the plain Vela that 1.0.0's App setting saved, which Alfred may still pass along after an update.

## Files

| Path | What it is |
| --- | --- |
| `info.plist` | The workflow: its name (**Vela IRC**), objects, connections, the Workflow's Configuration, its `version`, and its `readme`: the About Alfred shows, and the Gallery's `readme.md`. |
| `scripts/vela.js` | Everything the workflow does. |
| `icon.png` | Vela's icon (512 × 512). The build makes the Gallery's 256 × 256 copy. |
| `images/*.png` | The screenshots the About shows (`![…](images/….png)`). They go in the workflow and the Gallery. |
| `icons/*.png` | The results' icons, drawn by `icons/make-icons.swift`. |
| `vela-terms.json` | Every term of Vela's AppleScript dictionary `vela.js` uses. |
| `scripts/build.sh` | Checks, tests and builds `build/Vela.alfredworkflow`, and `build/gallery` for the Alfred Gallery. |
| `scripts/release-notes.sh` | Prints a version's section of `CHANGELOG.md`: the release's notes. |
| `CHANGELOG.md` | What changed in each version. |
| `scripts/check-vela-terms.mjs` | Checks the terms in `vela-terms.json` against Vela's dictionary. The same script is in [vela-raycast-extension](https://github.com/r3volution11/vela-raycast-extension). |
| `test/vela.test.mjs` | The workflow's tests. |
| `test/dictionary.test.mjs`, `test/dictionary-terms.applescript` | The tests of the terms `vela.js` uses, and the AppleScript for each Apple event it sends. |
| `.github/workflows/` | CI, releases (with their notes from `CHANGELOG.md`), and the nightly check against Vela's dictionary. |

## Development

[AGENTS.md](AGENTS.md) has the short list of rules that always apply here, for coding agents and for people.

You need macOS, Node.js 20 or later (`brew install node`) and, to try it, Alfred 5 with the Powerpack.

```sh
node --test test/*.test.mjs scripts/*.test.mjs   # the tests: never talk to Vela
scripts/build.sh                                 # checks, tests, and writes build/Vela.alfredworkflow and build/gallery
node scripts/check-vela-terms.mjs                # the terms vela.js uses, against Vela's dictionary
swift icons/make-icons.swift icons               # redraw the result icons
```

`scripts/build.sh --output <file>` writes the workflow somewhere else, and `--skip-tests` skips the tests. The same sources always make the same file.

Every image the About shows must be in `images/`. Until it is, the build warns (on GitHub too, as an annotation) and builds anyway; `--release`, which the release workflow uses, stops instead.

### Testing

The tests run `vela.js` in Node with stand-ins for JXA's `$`, `ObjC` and `Application`: the sorting, the results and their modifiers, subtitles, problems and notifications, the scripting version check, every Apple event each action sends, and that nothing launches Vela. They check the plist's connections and configuration. On macOS they also run the plain functions under `osascript`.

`test/dictionary.test.mjs` keeps `vela-terms.json` honest: it reads `vela.js` for the terms it uses (`app.sendMessage(…, { to: … })`, `app.conversations`, the `COLUMNS` it reads, and so on) and fails if one isn't in `vela-terms.json`, or if `vela-terms.json` lists one `vela.js` no longer mentions. That's a heuristic, not a parser: it only sees terms used on a variable named `app`, and the comments in `termsInJXA` (in `scripts/check-vela-terms.mjs`) list what it misses. Add a term to `vela-terms.json` by hand when you use it some other way.

When there's a Vela.sdef on your Mac, two more tests check against it: every term in `vela-terms.json` is in it, and `test/dictionary-terms.applescript` compiles against a throwaway stand-in app that carries a copy of it (never against Vela, so nothing asks for permission). They find it like `scripts/check-vela-terms.mjs` does: `VELA_SDEF`, or Vela's repository checked out beside this one (`../Vela IRC` or `../Vela-IRC`). Without one, they're skipped, and CI checks the terms against Vela's `next` instead.

### In Alfred

To work on the workflow in Alfred, build it, double-click `build/Vela.alfredworkflow`, and use Vela Dev, so your everyday Vela is never involved: with Vela Dev running, type `vela`, then choose **Use Vela Dev** at the end of the list. Alfred keeps its own copy: after a change, build and import it again, or copy your edits from Alfred's workflow editor back into `info.plist` (keep it XML: `plutil -convert xml1 info.plist`).

### Testing by Hand

With Vela Dev running (`scripts/run.sh --dev` in Vela's repository):

1. Import `build/Vela.alfredworkflow`. Alfred asks for the configuration: keep the keywords.
2. Type `vela`: the list ends with **Use Vela Dev**. Choose it (a notification says so), and type `vela` again. macOS asks whether Alfred may control Vela Dev: **Allow**. The list shows mentions, then unread, then the rest, with networks and counts, each subtitle starting with “Vela Dev”, and ends with **Use Vela**.
3. Type a few letters of a channel and of a network; then `vela unread`.
4. On a channel: ↩ shows it; ⌘↩ opens Catch Me Up; ⌥↩ opens a Recap; ⇧↩ marks it read (a notification says so); ⌘C copies its `vela-dev://` link.
5. ⌃↩ on a channel you're in, type a message, ↩: it's sent, and a notification shows it. Again with ⌘↩: it's in the message box, not sent. ⌃↩ on a channel you've left says you're not in it.
6. `vela catch`, `vela recap`, `vela mark`: Catch Me Up, Open Recap, Mark All Read.
7. `vsearch release notes`, and the **Search in Vela** Universal Action on selected text: message search opens.
8. Errors: send to a channel on a network you've disconnected (a notification says you're not connected); turn off Catch Me Up in **Settings → Intelligence** and try ⌘↩; quit Vela Dev and type `vela` (“Vela Dev isn't running”, ↩ opens it); while it starts, the list says so and fills in.
9. In **System Settings → Privacy & Security → Automation**, turn off Vela Dev under Alfred, and type `vela`: the result offers to open those settings.
10. With a Vela Dev built from before `scripting version` (or `REQUIRED_SCRIPTING_VERSION` raised in `vela.js`), type `vela`: “This workflow needs Vela 1.5 or later”.
11. Choose **Use Vela** at the end of the list (with Vela Dev closed, it follows “Vela Dev isn't running”): the list is Vela's again, with no “Vela Dev” in it, and ends with **Use Vela Dev**. Repeat 4 with your everyday Vela, if you like.
12. On a Mac or user account that has never run Vela Dev, `vela` never shows **Use Vela Dev**, and `~/Library/Application Support/Alfred/Workflow Data/io.github.r3volution11.Vela.alfred/` isn't made.

## Releasing

The workflow has its own version, `version` in `info.plist`, apart from Vela's, and its own [CHANGELOG.md](CHANGELOG.md).

1. **Write down what changed** in `CHANGELOG.md`, for the people who use the workflow, under `## <version> - <date>`, such as `## 1.1.1 - 2026-12-01`. That section becomes the GitHub release's notes and the Gallery update's list of changes. A release build stops without it, or while it still says “Unreleased”.
2. **Raise `version`** in `info.plist` (the `<string>` after `<key>version</key>`, near the end; edit it as text, since `plutil -replace` drops the comment at the top), and commit both.
3. **Try the release build:** `scripts/build.sh --release`. It also stops when a screenshot the About shows isn't in `images/`, and it writes `build/gallery`, the folder for the Gallery (step 6).
4. **Tag the commit** with the same version, and push both:

   ```sh
   git tag v1.1.1
   git push origin main v1.1.1
   ```

   The release workflow (`.github/workflows/release.yml`) checks that the tag matches `info.plist`, builds `Vela.alfredworkflow` with `scripts/build.sh --release`, and attaches it to the tag's GitHub release. When there's no release yet, it makes one, with the version's section of `CHANGELOG.md` as its notes (`scripts/release-notes.sh 1.1.1` prints them); a release that's already there keeps its notes. Every release has exactly one `Vela.alfredworkflow`, which Vela downloads by that name.
5. **Bundle the new release in Vela:** in Vela's repository, `scripts/update-alfred-workflow.sh --release v1.1.1`.
6. **Tell the Alfred Gallery,** once it lists the workflow: **the Gallery doesn't pull from GitHub releases**, so its users get a new version only after an **Update Existing Workflow** issue on [alfredapp/gallery-edits](https://github.com/alfredapp/gallery-edits), with the workflow's Gallery page, the version and the list of changes (`scripts/release-notes.sh 1.1.1`). When the About or the screenshots changed, also open a pull request that replaces `workflows/r3volution11/vela/` with the contents of `build/gallery` from step 3: `readme.md` (the About, from `info.plist`), `icon.png` (256 × 256, made with `sips`) and `images/`. See [Alfred Gallery](#alfred-gallery).

## Working Across Vela and This Workflow

The workflow talks to Vela only through Vela's AppleScript dictionary ([`Vela/Vela.sdef`](https://github.com/r3volution11/Vela-IRC/blob/next/Vela/Vela.sdef) in Vela's repository) and its `vela://` links. `vela-terms.json` lists every term it uses.

- **Change Vela's dictionary first.** A term has to be in Vela before the workflow can use it.
- **Adding a term is safe**: nothing uses it yet. Use it here once a Vela that has it is released, and say which Vela the workflow then needs (`REQUIRED_VELA` in `vela.js`).
- **Removing or renaming a term breaks released workflows.** Do it only after this workflow and the Raycast extension no longer use it (it's out of their `vela-terms.json`, and they're released), and raise Vela's `scripting version` in the same change. A workflow that needs the new dictionary raises `REQUIRED_SCRIPTING_VERSION` to match, so an older Vela says which Vela it needs instead of failing.
- **Use the same branch name in both repositories** for a change on both sides. Locally, check out that branch in Vela beside this repository: the tests and `scripts/check-vela-terms.mjs` use its Vela.sdef. On GitHub, the dictionary check on a push here uses Vela's branch of the same name when there is one, instead of `next`.
- **The dictionary check** (`.github/workflows/vela-terms.yml`, **Vela's dictionary** in the Actions tab) runs on every push and every night. It checks `vela-terms.json` against Vela.sdef on Vela's `next`, which must pass, and on `main`, which only reports (`--soft`), since the released Vela can predate terms the workflow already uses. So when a change to Vela's dictionary would break the workflow, the check here fails within a day. When a scheduled run fails, GitHub emails whoever last changed its schedule. GitHub turns scheduled runs off after 60 days without commits; turn it back on in the Actions tab.

## Alfred Gallery

The [Alfred Gallery](https://alfred.app) lists workflows by invitation. Nothing has been submitted yet.

**How It Works:**

1. **The forum first.** Post the workflow, with the screenshots, on the Alfred forum's [Share your Workflows](https://www.alfredforum.com/forum/3-share-your-workflows/) board. If the Alfred team wants it in the Gallery, they invite you; submit only when invited.
2. **When invited,** two things on [alfredapp/gallery-edits](https://github.com/alfredapp/gallery-edits):
   - a pull request, “Add r3volution11/vela”, adding `workflows/r3volution11/vela/`: copy `build/gallery` from a release build (`scripts/build.sh --release`), which is exactly that folder: `readme.md` (the About), `icon.png` (256 × 256) and `images/`;
   - an issue with the **Submit New Workflow** form, linking this repository and the forum topic.
3. **Every later version** needs an **Update Existing Workflow** issue there, with the Gallery page, the version and a list of changes (its section of `CHANGELOG.md`; see [Releasing](#releasing)). **The Gallery doesn't pull from this repository's GitHub releases:** the Alfred team publishes each version it's told about, and then Alfred offers the update to people who installed it from the Gallery. When the About or the screenshots change, a pull request updating `workflows/r3volution11/vela/` from `build/gallery` goes with the issue.

Copies installed from GitHub or from Vela have the same bundle id (`io.github.r3volution11.Vela.alfred`), so Alfred treats them as the Gallery's workflow too.

**What It Has:**

- **Name:** Vela IRC. **Description:** “Jump to and message your IRC conversations” (the Gallery wants 3 to 8 words). **Category:** Productivity.
- **Ready:** the About in the Gallery's style (it opens with “## Usage”, keys are in `<kbd>`, there's no Setup section, and nothing about Vela Dev), keywords of three letters or more in the Workflow's Configuration, a 256 × 256 icon in `build/gallery`, no binaries (only a script anyone can read), nothing downloaded or installed, no updater of its own, and no tracking.
- **To do: the screenshots** the About shows, in `images/`. Until they're all there, the build warns and a release build stops.

  | File | Shows |
  | --- | --- |
  | `vela.png` | `vela`: mentions, unread and the rest |
  | `write.png` | after ⌃↩, with a message typed |
  | `commands.png` | `vela catch`, `vela recap` or `vela mark` |
  | `vsearch.png` | `vsearch` with words typed |
  | `universal-action.png` | the **Search in Vela** Universal Action on selected text |

  Take them as the Gallery's guide says ([Taking Good Screenshots](https://alfred.app/submit/screenshots/)): the Alfred window only, with its shadow and no wallpaper (⌘⇧4, then Space, then click the window), only this workflow's results, nothing from other workflows, and data that looks real: Vela's demo (`open -a Vela --args --demo`), never your own networks.

## License

[MIT](LICENSE).

---

<sub>Vela and this workflow were made with the help of AI. The source code is open, so anyone can read exactly what it does.</sub>
