# Changelog

Versions follow [semantic versioning](https://semver.org). While the version is below 1.0, a release that changes or removes something the skill used to do bumps the minor number (0.3 to 0.4), and a release that only adds or fixes things bumps the patch number (0.3.0 to 0.3.1).

The current version is in `skills/new-project/VERSION`, and every generated project records the version it was made with.

## Unreleased

## 0.3.1 (2026-12-20)

- Generated projects get `bin/audit-dependencies`, which checks every package in the lockfile for malware, untrusted sources, missing hashes, known vulnerabilities and install scripts, and a GitHub Actions workflow that runs it with `bin/check-dependencies` when dependencies change and once a week.

## 0.3.0 (2026-11-17)

The first versioned release. Earlier changes are in the git history.

- Generated projects record the template version in the README credit line and in the first decision log entry.
