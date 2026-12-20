# shellcheck shell=bash disable=SC2034
# pnpm, for bin/audit-dependencies. Checks pnpm-lock.yaml.
#
# pnpm stopped recording which packages run install scripts (requiresBuild) in
# version 9 of the lockfile. From pnpm 10 it does not run them unless
# pnpm-workspace.yaml allows the package, so that list is the place to review.
# The lockfile also does not name a custom registry set in .npmrc, because pnpm
# only records a tarball URL that differs from the configured registry's.

DEPS_PM=pnpm DEPS_ECO=npm DEPS_MANIFEST=package.json DEPS_LOCK=pnpm-lock.yaml
AUDIT_OSV_ECOSYSTEM=npm

audit_scan() {
  awk -v registry="$DEPS_NPM_REGISTRY/" '
    function flush(    source) {
      if (name == "" || directory) { name = ""; return }
      if (version !~ /^[0-9]/) source = "does not come from the npm registry"
      else if (resolution ~ /(repo|type): /) source = "does not come from the npm registry"
      else if (tarball != "" && index(tarball, registry) != 1) source = "does not come from registry.npmjs.org (" tarball ")"
      else if (resolution !~ /integrity: sha[0-9]+-/) source = "has no integrity hash in the lockfile"
      else source = "-"
      printf "%s\t%s\t%s\t%s\n", name, version, source, (build ? "runs an install script" : "-")
      name = ""
    }
    /^lockfileVersion:/ { seen = 1 }
    /^packages:/ { inpk = 1; next }
    /^[a-z-]/ { flush(); inpk = 0 }
    inpk && /^  [^ ]/ {
      flush()
      line = $0; sub(/^  /, "", line); sub(/:( \{\})?$/, "", line); gsub(/'\''/, "", line)
      sub(/^\//, "", line); sub(/\(.*$/, "", line)
      at = match(substr(line, 2), /@/)
      if (at == 0) { print "cannot read the entry " line > "/dev/stderr"; bad = 1; exit 1 }
      name = substr(line, 1, at); version = substr(line, at + 2)
      resolution = ""; tarball = ""; build = 0; directory = 0
    }
    inpk && /^    resolution:/ {
      resolution = $0
      if (resolution ~ /type: directory/) directory = 1
      if (match(resolution, /tarball: [^,}]+/)) tarball = substr(resolution, RSTART + 9, RLENGTH - 9)
      gsub(/'\''/, "", tarball)
    }
    inpk && /^    requiresBuild: true/ { build = 1 }
    END {
      if (bad) exit 1
      flush()
      if (!seen) { print "no lockfileVersion" > "/dev/stderr"; exit 1 }
    }' "$1/pnpm-lock.yaml"
}
