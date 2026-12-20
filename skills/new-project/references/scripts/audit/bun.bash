# shellcheck shell=bash disable=SC2034
# Bun, for bin/audit-dependencies. Checks bun.lock.
#
# The lockfile does not record which packages have install scripts. Bun runs
# them only for its built in list of trusted packages and the ones in
# trustedDependencies in package.json, so that is the place to review.

DEPS_PM=bun DEPS_ECO=npm DEPS_MANIFEST=package.json DEPS_LOCK=bun.lock
AUDIT_OSV_ECOSYSTEM=npm

# bun.lock is JSON with trailing commas, and keeps each package on one line:
#   "key": ["name@version", "registry", { details }, "sha512-..."],
audit_scan() {
  grep -q '"lockfileVersion"' "$1/bun.lock" || { echo "no lockfileVersion" >&2; return 1; }
  awk '/^  "packages": \{/ { inpk = 1; next } /^  \}/ { inpk = 0 } inpk && NF' "$1/bun.lock" |
    jq -Rr --arg registry "$DEPS_NPM_REGISTRY/" '
      sub(",[[:space:]]*$"; "") | "{" + . + "}" | fromjson | to_entries[0].value
      | (.[0] | capture("^(?<name>@?[^@]+)@(?<version>.*)$")) as $p
      | select($p.version | test("^(workspace|link|root):") | not)
      | select(($p.version | test("^file:")) and ($p.version | test("\\.(tgz|tar\\.gz)$") | not) | not)
      | [$p.name, $p.version,
          (if ($p.version | test("^[0-9]") | not) then "does not come from the npm registry"
           elif (.[1] != "" and (.[1] | tostring | startswith($registry) | not)) then "does not come from registry.npmjs.org (\(.[1]))"
           elif (last | type != "string" or (startswith("sha512-") | not)) then "has no integrity hash in the lockfile"
           else "-" end),
          "-"]
      | @tsv'
}
