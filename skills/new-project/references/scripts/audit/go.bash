# shellcheck shell=bash disable=SC2034
# Go, for bin/audit-dependencies. Checks go.mod and go.sum, and needs the go
# command to list the modules.
#
# Go never runs a module's code on install, so there are no install scripts to
# check.

DEPS_PM=go DEPS_ECO=go DEPS_MANIFEST=go.mod DEPS_LOCK=go.sum
AUDIT_OSV_ECOSYSTEM=Go
# A project without dependencies has no go.sum.
AUDIT_REQUIRES=go.mod
AUDIT_FILES='go.mod go.sum'

# Prints "require <module> <version>" and "replace <module> <version or *>
# <target> <target version>" for each such line of a go.mod.
go_mod_lines() {
  awk '
    { sub(/\/\/.*/, "") }
    /^(require|replace) \(/ { block = $1; next }
    /^[a-z]+ \(/ { block = "other"; next }
    /^\)/ { block = ""; next }
    /^(require|replace) / { kind = $1; $1 = ""; $0 = $0; emit(kind); next }
    block == "require" || block == "replace" { emit(block) }
    function emit(kind,    i) {
      gsub(/"/, "")
      if (NF < 2) return
      if (kind == "require") { print kind, $1, $2; return }
      for (i = 1; i <= NF; i++) if ($i == "=>") break
      print kind, $1, (i == 3 ? $2 : "*"), $(i + 1), $(i + 2)
    }' "$1/go.mod"
}

# The build list names modules that only take part in choosing versions and are
# never downloaded. The ones checked are those go.mod requires and those whose
# code has a hash in go.sum. A replaced module is checked as its replacement,
# since that is the code in use.
audit_scan() {
  deps_installed_all >"$work/go-list" || return 1
  go_mod_lines "$1" >"$work/go-mod" || return 1
  [ -f "$1/go.sum" ] && cp "$1/go.sum" "$work/go-sum" || : >"$work/go-sum"
  awk '
    FILENAME == ARGV[1] {
      if ($1 == "require") required[$2] = 1
      else { target[$2 " " $3] = $4; targetversion[$2 " " $3] = $5 }
      next
    }
    FILENAME == ARGV[2] {
      if ($3 !~ /^h1:/) next
      version = $2
      if (sub(/\/go\.mod$/, "", version)) modhash[$1 " " version] = 1
      else ziphash[$1 " " version] = 1
      next
    }
    {
      name = $1; version = $2
      key = (name " " version) in target ? name " " version : name " *"
      if (key in target) {
        if (target[key] ~ /^\.?\.?\//) {
          printf "%s\t%s\tis replaced by a local folder (%s)\t-\n", name, version, target[key]
          next
        }
        replaced = 1; name = target[key]; version = targetversion[key]
      } else replaced = 0
      id = name " " version
      if (!(id in ziphash) && !($1 in required)) next
      printf "%s\t%s\t%s\t-\n", name, version, ((id in ziphash) || (id in modhash) ? "-" : "has no hash in go.sum")
    }' "$work/go-mod" "$work/go-sum" "$work/go-list"
}

# go list only works on the files in place, so the base is read from go.mod and
# go.sum alone.
audit_scan_base() {
  awk '$3 ~ /^h1:/ && $2 !~ /\/go\.mod$/ { print $1 "\t" $2 }' "$1/go.sum"
  go_mod_lines "$1" | awk '$1 == "require" { print $2 "\t" $3 }'
}
