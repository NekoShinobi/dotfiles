#!/bin/bash

export LC_ALL=C
VM_STATS=$(vm_stat 2>/dev/null) || exit 0
SWAP_STATS=$(sysctl -n vm.swapusage 2>/dev/null) || exit 0

# Physical pages in use, excluding reclaimable file-backed and purgeable cache.
# Read the actual page size: Apple Silicon and Intel use different sizes.
RAM_USED=$(printf '%s\n' "$VM_STATS" | awk -F ': *' '
  NR == 1 {
    size = $0
    sub(/^.*page size of /, "", size)
    sub(/ bytes.*$/, "", size)
    page_size = size + 0
  }
  /^Pages active:/                 {active = $2 + 0; seen++}
  /^Pages inactive:/               {inactive = $2 + 0; seen++}
  /^Pages speculative:/            {speculative = $2 + 0; seen++}
  /^Pages wired down:/             {wired = $2 + 0; seen++}
  /^Pages occupied by compressor:/ {compressed = $2 + 0; seen++}
  /^Pages purgeable:/              {purgeable = $2 + 0; seen++}
  /^File-backed pages:/            {file_backed = $2 + 0; seen++}
  END {
    if (seen != 7 || page_size <= 0) exit 1
    bytes = (active + inactive + speculative + wired + compressed - purgeable - file_backed) * page_size
    if (bytes < 0) bytes = 0
    printf "%.1f GiB", bytes / 1073741824
  }
') || exit 0

SWAP_USED=$(printf '%s\n' "$SWAP_STATS" | awk '
  {
    for (i = 1; i <= NF - 2; i++) {
      if ($i != "used" || $(i+1) != "=") continue
      value = $(i+2)
      if (value !~ /^[0-9]+([.][0-9]+)?[BKMGT]$/) exit 1
      unit = substr(value, length(value), 1)
      bytes = value + 0
      if (unit == "K") bytes *= 1024
      if (unit == "M") bytes *= 1048576
      if (unit == "G") bytes *= 1073741824
      if (unit == "T") bytes *= 1099511627776
      if (bytes < 1073741824) printf "%.0f MiB", bytes / 1048576
      else printf "%.1f GiB", bytes / 1073741824
      found = 1
      break
    }
  }
  END {if (!found) exit 1}
') || exit 0

sketchybar --set memory label="$RAM_USED" --set swap label="$SWAP_USED"
