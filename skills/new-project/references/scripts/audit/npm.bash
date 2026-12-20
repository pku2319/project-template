# shellcheck shell=bash disable=SC2034
# npm, for bin/audit-dependencies. Checks package-lock.json.

DEPS_PM=npm DEPS_ECO=npm DEPS_MANIFEST=package.json DEPS_LOCK=package-lock.json
AUDIT_OSV_ECOSYSTEM=npm

# An alias ("foo": "npm:bar@1") is listed under the real name, which the
# lockfile keeps in "name". The URL must be that package's own, so an entry
# cannot claim to be one package and download another. A package bundled inside
# another has no URL or hash of its own, because its parent's hash covers it.
audit_scan() {
  jq -r --arg registry "$DEPS_NPM_REGISTRY/" '
    .packages | to_entries[]
    | select((.key | contains("node_modules/")) and (.value.link | not))
    | (.value.name // (.key | split("node_modules/") | last)) as $name
    | (.value.version // "unknown") as $version
    | (.value.resolved // "") as $url
    | [$name, $version,
        (if .value.inBundle then "-"
         elif $url == "" then "has no download URL in the lockfile"
         elif ($url | startswith($registry) | not) then "does not come from registry.npmjs.org (\($url))"
         elif ($url | gsub("%2[fF]"; "/") | startswith($registry + $name + "/-/") | not) then "downloads a different package (\($url))"
         elif ($url | split("+")[0] | endswith("-" + ($version | split("+")[0]) + ".tgz") | not) then "downloads a different version (\($url))"
         elif (.value.integrity // "") == "" then "has no integrity hash in the lockfile"
         else "-" end),
        (if .value.hasInstallScript then "runs an install script" else "-" end)]
    | @tsv' "$1/package-lock.json"
}
