# shellcheck shell=bash disable=SC2034
# Bundler, for bin/audit-dependencies. Checks Gemfile.lock.
#
# The lockfile does not record which gems build native extensions on install, so
# install scripts are not checked.

DEPS_PM=bundler DEPS_ECO=rubygems DEPS_MANIFEST=Gemfile DEPS_LOCK=Gemfile.lock
AUDIT_OSV_ECOSYSTEM=RubyGems

# Gems in a PATH block inside this repository, such as the project's own
# gemspec, are the project's code and are skipped. Hashes are only checked when
# the lockfile has a CHECKSUMS section; audit_warnings covers a missing one.
audit_scan() {
  awk '
    /^[A-Z]/ {
      block = $0; foreign = ""; own = 0
      if (block == "CHECKSUMS") checksums = 1
      if (block == "DEPENDENCIES") seen = 1
      next
    }
    /^  remote: / {
      remote = $2
      if (block == "PATH") { if (remote !~ /^(\/|~)/ && remote !~ /(^|\/)\.\.(\/|$)/) own = 1 }
      else if (block != "GEM" || (remote != "https://rubygems.org/" && remote != "https://rubygems.org")) foreign = remote
      if (block == "PATH" && !own) foreign = remote
      next
    }
    block == "CHECKSUMS" && /^  [^ ]/ { if ($3 ~ /sha256=[0-9a-f]+/) hashed[$1 " " $2] = 1; next }
    /^    [^ ]/ && !own && (block == "GEM" || block == "GIT" || block == "PATH" || block == "PLUGIN SOURCE") {
      count++
      names[count] = $1; versions[count] = $2; remotes[count] = foreign
    }
    END {
      if (!seen) { print "no DEPENDENCIES section" > "/dev/stderr"; exit 1 }
      for (i = 1; i <= count; i++) {
        problem = "-"
        if (remotes[i] != "") problem = "does not come from rubygems.org (" remotes[i] ")"
        else if (checksums && !((names[i] " " versions[i]) in hashed)) problem = "has no sha256 hash in the CHECKSUMS section"
        version = versions[i]; gsub(/[()]/, "", version)
        sub(/-(x86|x64|arm|aarch|universal|java|mingw|mswin|darwin|linux|freebsd).*$/, "", version)
        printf "%s\t%s\t%s\t-\n", names[i], version, problem
      }
    }' "$1/Gemfile.lock"
}

audit_warnings() {
  grep -q '^CHECKSUMS$' Gemfile.lock ||
    echo "Gemfile.lock has no CHECKSUMS section, so nothing verifies the downloaded gems; add it with bundle lock --add-checksums"
}
