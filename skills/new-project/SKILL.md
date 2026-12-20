---
name: new-project
description: Scaffold a brand new software project from scratch. Asks for a name, stack and supported versions, creates the folder, runs git init, installs the stack with its build tools, writes AGENTS.md and README.md from templates, adds a `bin/setup` script with an `install` skill that keeps it current and a `dependencies` skill with scripts for choosing, upgrading and removing libraries, then installs linting, unit, e2e and coverage tooling, committing after each stage. Use this whenever the user wants to start, bootstrap, scaffold, spin up or initialize a new project, app, service, library or repo, even if they only name a stack ("start a new FastAPI thing", "make me a fresh Rails app").
---

# New Project

This skill takes a user from nothing to a committed, documented, tested project in four phases. Each phase ends in a commit, so the history reads as: stack installed, then docs with `bin/setup` and the install and dependencies skills, then the testing suite.

Templates live next to this file in `templates/`. Stack defaults (build tools, test tools, task runners) live in `references/stacks.md`; read it once the stack is known. Lint configs that `stacks.md` says to copy, which were tested by running them, live next to it in `references/javascript/`. The dependency scripts every project gets live in `references/scripts/`, with their tests in this repo's `tests/` (run `tests/run`).

## Keeping the user oriented

The run is long, so the user should always know where they are and how much is left.

- **At the start**, before the first question, show the outline: phase 1 has 8 steps of questions, then phases 2 to 4 run on their own and each ends in a commit.
- **In phase 1**, prefix every question with its position, for example "Step 3 of 8: Stack". When a step has several questions, show both levels: "Step 6 of 8: Testing tools (2 of 4: unit and integration testing)". If an answer makes a step unnecessary, say it is skipped rather than silently renumbering.
- **In phases 2 to 4**, announce each phase as it starts ("Phase 3 of 4: AGENTS.md, bin/setup, install and dependencies skills, and README") and each commit as it lands, so the user can follow along without being asked anything.

## Placeholders

Templates contain `{{UPPER_SNAKE}}` placeholders. Fill every one with real, project specific content. `{{TEMPLATE_VERSION}}` is the exception: fill it with the contents of the `VERSION` file next to this one, so each project records which version of this skill made it. A placeholder you cannot fill means phase 1 missed a question: ask rather than guess, then add that question to phase 1 of this skill so future runs gather it up front. Before each commit, run `grep -rnE '\{\{[A-Z_]+\}\}' AGENTS.md README.md bin/setup .agents/ .github/` in the project (skip any file not created yet); it must return nothing. The `${{ }}` expressions in the workflow are GitHub's own and stay.

Write all generated text in line with the Communication Style section of the AGENTS.md template: no coined hyphenated compound modifiers, plain prose instead.

## Stable releases only

Never choose or install a release candidate, beta, alpha, nightly, canary or any other prerelease. This covers the same things as the release age rule below. A registry's `latest` tag is not proof of a stable release (npm's `latest` for `prisma` has pointed at an `8.0.0-rc` while `@prisma/client` was on 7.x), so check the version string and name the newest stable release explicitly. Ignore update notices that suggest a prerelease. If the user asks for a prerelease, say what it is and confirm before installing it.

## Release age

Never choose or install a release that was published less than 3 days ago. Compromised versions of popular packages are usually reported and yanked within a few days, so waiting that long avoids most of them. This covers language and framework versions, generator packages (`create-vite`, the `rails` gem), and every library installed in phases 2 and 4, including indirect dependencies the package manager resolves. The saved setting below keeps the rule in force for libraries added after the project is created.

- Save the package manager's own release age setting in the project's config file, which `references/stacks.md` names per stack, so every later install by a person or an agent gets the same rule. Write it as soon as the generator has created the project files and before any other install, and commit it with the stack. Commands that run before the file exists (the `bundle install` inside `rails new`) get the setting as a flag or environment variable instead.
- Where the stack has no such setting, look up the publish date of each newly added package and pin back to the newest release that is at least 3 days old.
- `bin/check-dependencies`, copied in phase 2, checks every installed package against this rule and the stable releases rule. Run it after every install in this run.
- Never pull a generator with `@latest` or an unpinned `gem install`; name a version that is at least 3 days old.
- When the newest release is held back, say so in the plan and record it in the decision log, with the version used instead and the date it becomes eligible.
- If a package has no release old enough, or the newer one fixes a security problem the user needs, stop and ask rather than overriding the setting quietly.

The dependencies skill written in phase 3 carries this rule and the stable releases rule into the project, and adds more for libraries added later: reuse what is already installed when it covers the need, choose libraries with a release in the last year and enough history of use, and install the newest release that meets every rule and works with the stack, clearing what holds it back where possible.

## Phase 1: Gather requirements

Every question for the whole run is asked here, so that once the user approves the plan, phases 2 to 4 run to the end without waiting on them. Only stop later for something truly unexpected that the plan cannot answer, such as a generator failing in a way that forces a different choice.

Ask one step at a time, in the order below, and wait for the answer before moving on. Later steps depend on earlier answers (versions depend on the stack, testing defaults depend on the build tools), and a single question is easier to think about than a form. Where the options are knowable, offer them as choices, using your agent's question tool if it has one (AskUserQuestion in Claude Code) with one question per call; use free text otherwise.

1. **Name.** Ask for the project name, then separately for a one sentence description (it seeds the README). Derive a folder name in the stack's convention (usually lowercase with hyphens or underscores) and confirm it.
2. **Location.** Default to creating the folder inside the current working directory. Show the full absolute path and confirm. If the folder already exists and is not empty, stop and ask; never write into an existing project.
3. **Stack.** Ask what language, framework and notable pieces (database, frontend framework, package manager) they want.
4. **Versions.** Only offer versions that are currently officially supported, because starting a project on something near end of life creates an upgrade chore on day one. Look them up rather than relying on memory:
   - `curl -s https://endoflife.date/api/<product>.json` (for example `python`, `nodejs`, `ruby`, `rails`, `django`, `go`, `react`, `postgresql`). A cycle is supported if its `eol` is `false` or a date after today.
   - If the product is not on endoflife.date, check its official release or download page.
   - Within each cycle, offer the newest release that is at least 3 days old (see Release age). endoflife.date gives `latestReleaseDate`; if that is too recent, check the release page for the previous patch release.
   - Offer the newest stable cycle as the recommended option, plus the other supported cycles. Point out compatibility constraints between pieces (for example a framework release that needs a minimum language version) and anything brand new enough that libraries may lag.
5. **Build tools.** Read `references/stacks.md` for the stack. Ask any choice it leaves open (for example which JavaScript package manager).
6. **Testing tools.** Go through the categories one at a time: linting and formatting, then unit and integration testing, then e2e testing, then coverage. For each, propose the default from `references/stacks.md` marked as recommended. When the project has a web UI (HTML templates or components), include accessibility linting with linting and formatting, proposing the stack's **Accessibility** entry. Libraries, CLIs and APIs skip it. The user may skip a category (for example no e2e for a library); note the reason, since AGENTS.md records it later so nobody wonders whether it was forgotten.
7. **System tools.** Check which version managers and build tools already exist (`which uv asdf mise nvm rbenv pnpm bun`, `asdf current`, and so on) and plan to use what the user already has. List anything missing at the system level (for example `brew install uv`) and get approval to install it now, since that changes their machine rather than the project. Include tools that only the testing suite needs, and `curl` and `jq`, which the dependency scripts need.
8. **Plan.** Summarize everything: path, stack, versions (noting any release held back for being under 3 days old), build tools, testing tools, system installs, and the three commits that will be made. Get a single go ahead before touching the filesystem.

## Phase 2: Create and install the stack

1. `mkdir -p <path> && cd <path> && git init`. Work from this directory for everything after this point.
2. **Install the approved system tools** from the plan, if any.
3. **Install the stack in place.** Run the generator or init command inside the current folder (`uv init .`, `npm create vite@<version> .`, `rails new .`, and so on), because many generators otherwise create a nested folder or a nested git repo. Pin the chosen versions in the files the ecosystem expects (`.python-version`, `.tool-versions`, `.nvmrc`, `engines`, `.ruby-version`, `go.mod`).
4. **Make sure `.gitignore` exists** and covers dependency folders, virtual environments, build output, env files and OS files before the first commit, plus `.dependency-cache/`, where the dependency scripts cache publish dates. Use the generator's file if it made one and extend it if needed.
5. **Copy the dependency scripts.** Copy `references/scripts/check-dependencies` and `references/scripts/dependency-report` to `bin/` (`chmod +x`), and `references/scripts/lib/dependencies.bash` to `bin/lib/`. Copy `references/claude-settings.json` to `.claude/settings.json` (merge it if the file exists), so a Claude Code hook runs `bin/check-dependencies --hook` after any command or edit that changes dependencies. Run `bin/check-dependencies` now and after every later install in this run. A failure means a package breaks the stable releases or release age rule, so pin it back before going on. List any warning in the final report.
6. **Add the dependency audit.** Copy `references/scripts/audit-dependencies` to `bin/` (`chmod +x`), and from `references/scripts/audit/` only the files for the package managers this project uses to `bin/lib/audit/` (both `bundler.bash` and `npm.bash` for a Rails app that also uses npm, for example). The script runs every file in that folder, so an extra one would fail for want of its lockfile. Make sure `.gitignore` does not exclude the lockfile. Copy `templates/github/workflows/dependencies.yml` to `.github/workflows/dependencies.yml`:
   - Replace `{{DEPENDENCY_PATHS}}` with one `- <file>` line for each of this project's dependency files, indented like the lines below it: the manifest, the lockfile, and the file holding the release age setting. For npm that is `package.json`, `package-lock.json` and `.npmrc`. Leave out files from other stacks.
   - If the project's branch is not `main`, change `branches` to match.

   Then run `bin/audit-dependencies`. It treats every package as new, so it fails on each known vulnerability and, where the lockfile records them, each install script. Fix what a different version or package fixes. Malware, and anything left that needs an exception, is one of the unexpected cases where you stop and ask the user: show what it found and, for an install script, what it does. Never add an exception on your own. Run the audit again after the installs in phase 4.
7. **Verify it runs.** Start the app or run the hello world entry point once and confirm the output. Fix problems now; a broken first commit poisons everything after it.
8. Keep a running log of every command you ran, every choice made and why. Phase 3 turns it into `bin/setup` and the decision log.
9. Commit: `git add -A && git commit -m "Install <stack summary>"`, listing the versions in the body.

## Phase 3: AGENTS.md, bin/setup, install skill and README

### AGENTS.md
Copy `templates/AGENTS.md` to the project root and fill it in:
- **Communication Style**: keep verbatim.
- **Installation**: toolchain with pinned versions and where each pin lives, plus the everyday setup and run commands.
- **Commenting**: rewrite the bad and good examples in the project's language, using the same ideas (a named constant instead of a "what" comment; a "why" comment about a real trade off).
- **Documentation**: list the ways a command becomes runnable in this stack (console scripts in `pyproject.toml`, `package.json` scripts, rake tasks, `cmd/` binaries, new flags on existing ones).

Do not add the Testing section yet; that happens in phase 4.

### bin/setup
The setup script does the actual installing; the install skill only wraps it. Putting the steps in a script means people without an agent get the same setup, and there is one place to fix when setup changes.

Copy `templates/bin/setup` to `bin/setup` (`chmod +x`) and fill it from the phase 2 log. If the generator already made a `bin/setup` (Rails does), merge the template's prerequisite checks and exit codes into it rather than replacing it.
- **Prerequisites**: one `require` line per system tool (version manager, build tool, database server, and `curl` and `jq` for the dependency scripts), with the install command as the hint. Also check versions where a wrong one would break things, including the minimum package manager version that honors the release age setting, because older versions can ignore it without a warning. The script checks system tools but never installs them, so it is always safe to run.
- **Dependencies**: everything inside the project: language version through the version manager, packages, `.env` copied from `.env.example` if missing, database creation. Each step skips work that is already done.
- **Verify**: a fast command that proves the install works (import the package, run the CLI with `--help`, boot the app and hit it once).

Then prove it from a clean state: remove what the script creates (`.venv`, `node_modules`, and so on), run `bin/setup`, and confirm it passes. Run it a second time to confirm it is idempotent.

### bin/update-ruby (Ruby projects on asdf)
When Ruby is managed by asdf, add `bin/update-ruby` (`chmod +x`), which upgrades Ruby the way that works with the asdf ruby plugin (see `references/stacks.md`). With no argument it installs the version in `.tool-versions`; with a version argument it also updates every pin (`.tool-versions`, `.ruby-version`, the `RUBY_VERSION` argument in `Dockerfile` if present) and runs `bundle install`. Before `asdf plugin remove ruby` it lists the Rubies that removal will uninstall and asks for confirmation (`--yes` skips the prompt), and at the end it prints the command to reinstall them. Exit early with a clear message if asdf is missing. Run it once with `--help` to confirm it works, document it in the README's Other Commands, and point to it from `bin/setup` (in the message when the pinned Ruby cannot be installed) and from the install skill's Troubleshooting.

### Install skill
Copy `templates/install-skill/SKILL.md` to `.agents/skills/install/SKILL.md` and fill it in. Most of it is fixed text about running and maintaining `bin/setup`.

`.agents/skills/` is the shared project folder for agents that follow the open Agent Skills format. Claude Code only reads `.claude/skills/`, so also link the skill there: `mkdir -p .claude/skills && ln -s ../../.agents/skills/install .claude/skills/install`. Commit the link, not a copy, so there is only one set of files to keep current.

Copy `templates/install-skill/decision_log.txt` next to it and fill the first entry from the phase 2 log: the generator command, versions chosen and why, tools picked over the alternatives offered, and any workaround needed. Keeping this history out of `SKILL.md` means the skill stays short instructions while the log can grow over the life of the project.

### Dependencies skill
Copy `templates/dependencies-skill/SKILL.md` to `.agents/skills/dependencies/SKILL.md` and link it the same way: `ln -s ../../.agents/skills/dependencies .claude/skills/dependencies`. Fill it from the stack's **Release age** and **Dependencies skill** entries in `references/stacks.md`, using the package manager chosen in phase 1:
- `{{ADD_COMMANDS}}` and `{{DEPENDENCY_FILES}}`: the commands that add, change or remove a dependency and the files that record them, so the description matches what an agent is about to do.
- `{{CHECK_COMMAND}}`: the stack's `check` command from its task runner (`make check`, `npm run check`, `bin/rails check`), which phase 4 creates.
- `{{ENFORCEMENT}}`: which file holds the release age setting and, where there is one, the prerelease setting. For Go, say that Go has no such setting, so `bin/check-dependencies` is the only check.
- `{{ADD_EXAMPLE}}`, `{{PRERELEASE_CHECK}}`, `{{UPGRADE_EXAMPLE}}`, `{{REMOVE_EXAMPLE}}`, `{{OUTDATED_COMMAND}}` and `{{OUTDATED_NOTES}}`: the commands and caveats from the entry. Where the package manager already refuses prereleases, the prerelease check says so in one sentence.
- `{{FINISHED_NOTE}}`: where a finished library note goes in this stack, with the example from the entry.
- `{{EXCEPTION_NOTE}}`: how the package manager makes an approved exception. For Go, say there is nothing to change there.

Run `bin/check-dependencies` and `bin/audit-dependencies` once more and confirm both pass.

### README.md
If the generator wrote a README, replace it with `templates/README.md` filled in (keep anything useful from the generated one). The Installation section must explain both routes: the install skill through a coding agent (`/install` in Claude Code), and running `bin/setup` directly for people not using an agent. Keep the "Built using skill project-template" line at the very bottom, below any sections added later.

Run the placeholder grep, then commit: `git commit -m "Add AGENTS.md, README, bin/setup, install and dependencies skills"`.

## Phase 4: Testing suite

1. **Use the tools chosen in phase 1.** For any skipped category, write the reason in its AGENTS.md section instead of a tool.
2. **Install and configure** each tool as a development dependency, with config in the conventional place. Install the accessibility linter, if there is one, alongside the main linter, and run it as part of the lint command rather than adding a new one. After the installs, run `bin/audit-dependencies` again and handle failures as in phase 2.
3. **Add one real example test per category** (a unit test of the hello world code, an e2e test that loads the app or runs the CLI) so every command proves it works. The example e2e test waits only through the e2e tool's built in waiting, as listed under the stack's **E2e waiting** in `references/stacks.md`, never with a sleep or a fixed timeout, so later tests copy a good pattern. Fix any lint errors the linter reports in the generated code, accessibility ones included, rather than disabling the rule.
4. **Wire up commands** using the stack's task runner from `references/stacks.md`. The required set is: lint, auto fix, unit, e2e, coverage, `check` (everything except e2e, plus `bin/check-dependencies`) and `check:all` or equivalent (everything including e2e). Run every one of them and confirm each passes. Do not claim a command works without having run it.
5. **Update bin/setup and the install skill**: add anything the testing tools need to `bin/setup` (browser binaries for Playwright, for example), and make its verify step run `check`. Rerun it from a clean state as in phase 3. Add a dated entry for the testing choices to `.agents/skills/install/decision_log.txt`, including any category the user skipped and why.
6. **Update AGENTS.md**: append `templates/AGENTS.testing.md` filled in, between Installation and Commenting. Fill `{{E2E_WAITING}}` from the stack's **E2e waiting** entry: the waiting calls to use, with a short example in the project's language, and the fixed pause calls they replace. If e2e was skipped, remove the paragraphs about waiting along with the placeholder. Fill `{{ACCESSIBILITY_LINT}}` with one or two sentences: which accessibility rules the lint command runs, and that their failures are errors to fix, never rules to disable. If the project has no UI, say that accessibility linting was skipped for that reason.
7. **Update README.md**: fill the Testing section with the commands.
8. Run the placeholder grep, then commit: `git commit -m "Add testing suite"`.

## Finish

Report the path, the three commits (`git log --oneline`), the commands to run the app and the checks, and anything skipped or left for the user (for example a tool they declined to install). Do not push or create a remote unless asked.
