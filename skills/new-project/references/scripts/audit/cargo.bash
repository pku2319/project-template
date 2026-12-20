# shellcheck shell=bash disable=SC2034
# Cargo, for bin/audit-dependencies. Checks Cargo.lock.
#
# The lockfile does not record which crates have a build script (build.rs) or
# are procedural macros, both of which run code when compiled, so install
# scripts are not checked.

DEPS_PM=cargo DEPS_ECO=crates DEPS_MANIFEST=Cargo.toml DEPS_LOCK=Cargo.lock
AUDIT_OSV_ECOSYSTEM=crates.io

# The project's own crates and path dependencies have no source line and are
# skipped.
audit_scan() {
  awk '
    function flush(    problem) {
      if (name != "" && source != "") {
        if (source != "registry+https://github.com/rust-lang/crates.io-index" && source != "sparse+https://index.crates.io/") problem = "does not come from crates.io (" source ")"
        else if (!checksum) problem = "has no checksum in the lockfile"
        else problem = "-"
        printf "%s\t%s\t%s\t-\n", name, version, problem
      }
      name = ""; version = ""; source = ""; checksum = 0
    }
    /^\[\[package\]\]/ { flush(); seen = 1; next }
    /^name = / { name = $3; gsub(/"/, "", name) }
    /^version = / { version = $3; gsub(/"/, "", version) }
    /^source = / { source = $3; gsub(/"/, "", source) }
    /^checksum = "[0-9a-f]+"/ { checksum = 1 }
    END { flush(); if (!seen) { print "no packages" > "/dev/stderr"; exit 1 } }' "$1/Cargo.lock"
}
