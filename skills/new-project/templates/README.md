# {{PROJECT_NAME}}

{{ONE_SENTENCE_DESCRIPTION}}

## Installation

Setup is handled by `bin/setup`, which checks for {{TOOLCHAIN_SHORT}}, installs dependencies and runs a quick check. It is safe to rerun at any time.

### With a coding agent (recommended)

Open this folder in a coding agent that supports skills and ask it to run the install skill. In Claude Code, run:

```
/install
```

The install skill runs `bin/setup`, offers to install any missing system tools, fixes problems as they come up and updates the script so the next person does not hit them.

### Manually

```
bin/setup
```

If it stops on a missing tool, run the install command it prints and rerun it.

{{MANUAL_STEPS_OR_NOTHING}}

## Running

{{RUN_COMMANDS}}

## Testing

Coming soon: the testing suite is added in the next setup step.

## Other Commands

- `bin/check-dependencies` checks every installed package: it fails on prereleases and on releases published less than 3 days ago, and warns about direct dependencies with no release in the last year. `check` runs it too.
- `bin/audit-dependencies` checks every package in the lockfiles: it fails on malware, sources outside the official registry, missing hashes, known vulnerabilities and install scripts. Add `--base <git ref>` to compare with another commit, so known vulnerabilities and install scripts fail only for packages added or upgraded since. GitHub Actions runs it, with `bin/check-dependencies`, when dependencies change and once a week.
- `bin/dependency-report <package>` shows a library's releases, maintenance, usage and what holds its version back, before adding, upgrading or removing it. Add `--candidates <a>,<b>` to compare alternatives, or `--removing` before removing it.

---

Built using skill [project-template](https://github.com/pku2319/project-template) version {{TEMPLATE_VERSION}} by [@pku2319](https://github.com/pku2319)
