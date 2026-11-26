# Changelog

What changed in Vela IRC, the Alfred workflow for [Vela](https://velairc.app), version by version. The workflow has its own version, apart from Vela's. Each section is its GitHub release's notes, and the list of changes the Alfred Gallery gets.

## 1.1.0 - Unreleased

Ready for the Alfred Gallery.

- **Now called Vela IRC,** with a shorter description: “Jump to and message your IRC conversations”. The file is still `Vela.alfredworkflow`, and installing it over 1.0.0 keeps your keywords.
- **A new About** in Alfred, in the Alfred Gallery's style, with a screenshot of each part.
- **Catch Me Up is spelled the same everywhere:** in the results, the notifications and the About.
- **Vela Dev only for those who use it.** The **App** setting is gone from the Workflow's Configuration. On a Mac where Vela Dev, Vela's development build, is installed and the workflow has seen it running, the `vela` list ends with **Use Vela Dev**, and then **Use Vela** to switch back. While the workflow talks to Vela Dev, each conversation's subtitle starts with “Vela Dev”, and if Vela Dev is chosen but no longer installed, the workflow talks to Vela. Anyone else never sees it, and nothing is saved on their Mac.

### For Developers

- `scripts/build.sh` puts `images/` in the workflow, and also writes `build/gallery`: the About as `readme.md`, a 256 × 256 `icon.png` and `images/`, exactly what the Alfred Gallery takes.
- A screenshot the About shows that isn't in `images/` is a warning, and stops a release build (`--release`), as does a version without a dated section here.
- The `vela_app` environment variable set to Vela Dev still overrides the switch. Any other value is ignored, so the plain Vela that 1.0.0's App setting saved can't hide the switch after an update.
- GitHub releases take their notes from this changelog (`scripts/release-notes.sh`).

## 1.0.0 - 2026-11-23

The first release. Needs Vela 1.5 or later and Alfred 5 or later with the Powerpack, and comes with Vela 1.5 too, in **Settings → Integrations**.

- **Your conversations in Alfred.** The `vela` keyword lists your channels and private conversations: mentions first, then what's unread, then the rest, with each one's network and its unread and mention counts. Type to filter by name or network, or `vela unread` for what's waiting.
- **Act on one:** ↩ shows it in Vela, ⌘↩ opens Catch Me Up for it, ⌥↩ opens a Recap of it, ⇧↩ marks it read, and ⌘C copies its `vela://` link.
- **Write without leaving Alfred:** ⌃↩, type a message, and ↩ sends it, or ⌘↩ puts it in Vela's message box without sending it.
- **Catch Me Up, Open Recap and Mark All Read** with `vela catch`, `vela recap` and `vela mark`: Catch Me Up on your busiest unread conversation, a Recap of every network, or everything marked read.
- **Search your messages** in Vela with the `vsearch` keyword, or the **Search in Vela** Universal Action on selected text.
- **Problems in words.** When Vela isn't running, is still starting, is older than 1.5, or Alfred isn't allowed to control it, the workflow says so and offers what helps. Vela's own errors, such as not being connected or not being in that channel, show as notifications.
- **Light and private.** It never launches Vela just to list things, reads your conversations with a handful of Apple events however many you have, and talks only to Vela on your Mac. It's one script anyone can read: no binaries, nothing downloaded, no tracking.
- Change the keywords in the Workflow's Configuration. Its **App** setting picks Vela Dev, Vela's development build, instead of Vela.
