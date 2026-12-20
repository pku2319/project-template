# shellcheck shell=bash disable=SC2034
# uv, for bin/audit-dependencies. Checks uv.lock.
#
# A package with no wheel is built on install, which runs its setup code, so it
# is reported like an install script. One that has wheels, but none for this
# platform, is also built; the lockfile alone does not show that.

DEPS_PM=uv DEPS_ECO=pypi DEPS_MANIFEST=pyproject.toml DEPS_LOCK=uv.lock
AUDIT_OSV_ECOSYSTEM=PyPI

# The project itself and its workspace members have an editable, virtual or
# directory source and are skipped.
audit_scan() {
  awk '
    function flush(    problem) {
      if (name != "" && source !~ /^\{ (editable|virtual|directory) = /) {
        if (source != "{ registry = \"https://pypi.org/simple\" }") { problem = "does not come from pypi.org (" source ")" }
        else if (foreign != "") problem = "downloads from outside files.pythonhosted.org (" foreign ")"
        else if (files == 0 || unhashed) problem = "has no sha256 hash in the lockfile"
        else problem = "-"
        printf "%s\t%s\t%s\t%s\n", name, (version == "" ? "unknown" : version), problem,
          (wheels ? "-" : "has no wheel, so installing it runs its build code")
      }
      name = ""; version = ""; source = ""; foreign = ""; files = 0; unhashed = 0; wheels = 0; inwheels = 0
    }
    /^requires-python = |^version = / { seen = 1 }
    /^\[\[package\]\]/ { flush(); next }
    /^name = / { name = $3; gsub(/"/, "", name) }
    /^version = / { version = $3; gsub(/"/, "", version) }
    /^source = / { source = $0; sub(/^source = /, "", source) }
    /^wheels = \[/ { inwheels = 1 }
    /^sdist = \{/ || (inwheels && /\{ (url|path) = /) {
      files++
      if (inwheels) wheels++
      if ($0 !~ /hash = "sha256:[0-9a-f]+"/) unhashed = 1
      if ($0 !~ /\{ url = "https:\/\/files\.pythonhosted\.org\//) {
        foreign = $0; sub(/^[^"]*"/, "", foreign); sub(/".*/, "", foreign)
      }
    }
    /^\]/ { inwheels = 0 }
    END { flush(); if (!seen) { print "not a uv lockfile" > "/dev/stderr"; exit 1 } }' "$1/uv.lock"
}
