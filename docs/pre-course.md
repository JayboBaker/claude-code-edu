# Pre-course · Fresh machine setup (macOS)

Do this **before the session**, on your own time — it's mostly downloads, and on
a brand-new Mac it takes 30–45 minutes. Arrive with this done and `docs/00`
really is the five-minute step it claims to be.

Everything below is one-time, per-machine. If you've developed on this laptop
before, run `make verify` in your clone and skip anything it says is `ok`.

## 1 · Xcode Command Line Tools

A fresh Mac has neither `git` nor `make`. Get both (plus compilers) with:

```bash
xcode-select --install
```

Accept the dialog and let the download finish before continuing — the next
steps need `git`.

## 2 · Homebrew

The rest of the toolchain installs through [Homebrew](https://brew.sh). It
needs an admin account:

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```

Follow the "Next steps" it prints at the end (two lines that put `brew` on your
`PATH`), then open a new terminal.

## 3 · Toolchain

```bash
brew install node pnpm gh
brew tap hashicorp/tap && brew install hashicorp/tap/terraform
```

- **node** — any version ≥ 20 works; current Homebrew node is fine.
- **pnpm** — installed directly rather than via corepack, because corepack no
  longer ships with current node.
- **terraform** — ⚠️ must come from the `hashicorp/tap` line above. The plain
  `brew install terraform` formula is frozen at a pre-1.6 version (a licensing
  artefact) and this repo requires ≥ 1.6.

**Don't install the AWS CLI** — `make login` does that for you in `docs/00`.

## 4 · GitHub

You need authenticated GitHub access *before* you can clone your copy of this
repo — and the ATG plugin marketplace pulls a private repo over git too, so
this has to work first:

```bash
gh auth login        # GitHub.com → HTTPS → login with a web browser
```

Then tell git who you are (use your **work** email — it's what shows on your
commits and PR):

```bash
git config --global user.name  "Your Name"
git config --global user.email "you@atgentertainment.com"
```

## 5 · Claude Code

```bash
curl -fsSL https://claude.ai/install.sh | bash
```

Then run `claude` once and log in when prompted — choose the **Claude account**
option and use your ATG team account.

## 6 · Accounts checklist

Nothing to install here, but each of these must be true for you *before* the
session — if any isn't, tell the facilitator now, not on the day:

- [ ] A seat on the **ATG Claude team** (the `claude` login above succeeds).
- [ ] Membership of the **atg-digital** GitHub org (`gh auth status` shows your
      account; you can open this repo's page).
- [ ] The **Sandbox permission set** in AWS IAM Identity Center (everyone on
      the course list should have it — `make login` in `docs/00` is where it's
      exercised).
- [ ] A **New Relic** user on the EU account **4102417** (you can log in at
      one.eu.newrelic.com).
- [ ] **Atlassian** access to the **CCEDU** Jira project.

## Checkpoint

Make your copy of the template (**Use this template** on GitHub), clone it,
and run:

```bash
make verify
```

Every line `ok` → you're done; start at `docs/00-setup.md` in the session.

---

**Not on a Mac?** Linux works too — install the same tools with your package
manager (`make verify` tells you what's missing), and note the dev-container
warning at the top of `docs/00`. Apple Silicon needs no special handling;
everything here is arm64-native.
