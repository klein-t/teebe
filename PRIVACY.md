# Privacy

teebe is a local macOS app. Short version: we count downloads and website page
views in aggregate so we know roughly how many people are interested in teebe,
and that's it. No accounts, no personal data, no tracking of what you do inside
the app.

The canonical, always-current version of this notice lives at
**https://teebe.io/privacy/**.

## What we collect

When you install teebe, the download is served through `dl.teebe.io`, which
records one anonymous, aggregate event:

- the app **version** you downloaded,
- your **country** (derived at the edge, not stored as a precise location), and
- the **user-agent** string your downloader sends.

When you open a page on `teebe.io`, a small script records one anonymous,
aggregate page-view event: the **page** you viewed, the **referring site** (if
any), and your **country**. To tell a fresh visit from a page-to-page click we
keep a single per-tab flag in your browser's `sessionStorage`; it holds no
identifier and is gone when you close the tab.

We use all of this only to gauge interest and adoption. It is not tied to your
identity and is not sold or shared.

## What we don't collect

- We do **not** store your IP address.
- We do **not** track anything you do inside the app; teebe contains no in-app
  analytics or telemetry.
- We do **not** use cookies or ad trackers.
- We have no accounts, so there is no personal profile to collect.

## What the app reads on your Mac (and why)

Everything below stays on your Mac. None of it is collected, stored by us, or
transmitted anywhere.

- **Your repository folders.** teebe reads the folder you add (and its git
  worktrees) to show worktrees, changes, and files. macOS may ask you to allow
  access if a repository lives in Documents, Desktop, or Downloads; if you
  decline, teebe simply can't display repositories in that folder. Nothing
  else breaks, and you can change your mind any time in System Settings →
  Privacy & Security → Files & Folders.
- **Claude Code and Codex session logs** (`~/.claude/projects`,
  `~/.claude/sessions`, `~/.codex/sessions`). teebe reads the start and the end
  of recent session logs to tell whether an agent is working or waiting in a
  worktree, and to show the task it was given and what it is asking you. While
  teebe is open, it also reads the lines Codex adds to its logs, to notice when
  a turn ends. The task and the question appear only in teebe's window and
  menu bar. They are kept in memory only: they are not written to disk,
  indexed, put in notifications, or sent anywhere. You can hide them in
  Settings, under Integrations; teebe still reads the logs to show each
  agent's state.
- **Running processes.** To show activity from other tools, teebe checks which
  processes are running inside your worktrees. When you choose an agent in the
  menu bar list, it also looks up that session's process and its cmux terminal
  to bring it to the front. That lookup happens only on the click.

## Updates

teebe checks for new versions via [Sparkle](https://sparkle-project.org/), which
fetches an update feed from teebe.io. We use those requests to estimate how
many installs are active: each check is counted by day, country, and app
version, in aggregate. No IP address and no device or user identifier is
stored, and nothing extra is sent by the app beyond the feed request Sparkle
already makes.

## If this ever changes

If we ever add in-app analytics, it will be **opt-in** and this notice will be
updated first.

## Contact

Questions? Open an issue on [GitHub](https://github.com/klein-t/teebe).
