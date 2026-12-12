#!/bin/bash
# Optional refresh of the vendored ISCAS'85 bench files.
# The TalTech directory https://www.pld.ttu.ee/~maksim/benchmarks/iscas85/bench/
# is not available. Files already in database/iscas85/ are left in place.
set -u
dest="$(cd "$(dirname "$0")" && pwd)/iscas85"
mkdir -p "$dest"
urls=(
  "https://computing.ece.vt.edu/~mhsiao/ISCAS85"
  "https://raw.githubusercontent.com/SiddharthaG09/gridlock/master/benchmarks"
  "https://raw.githubusercontent.com/ali-sedaghi/Deductive-Fault-Simulation/master/bench_files"
)
names="c17 c432 c499 c880 c1355 c1908 c2670 c3540 c5315 c6288 c7552"
for base in "${urls[@]}"; do
  echo "TRY $base"
  ok=0
  for name in $names; do
    tmp="$(mktemp)"
    if curl -fsSL -m 25 -o "$tmp" "$base/$name.bench"; then
      mv -f "$tmp" "$dest/$name.bench"
      ok=$((ok + 1))
      echo "  got $name $(wc -c < "$dest/$name.bench")"
    else
      rm -f "$tmp"
      echo "  miss $name"
      ok=0
      break
    fi
  done
  if [ "$ok" -eq 11 ]; then
    echo "COMPLETE $base"
    exit 0
  fi
done
echo "NO MIRROR"
exit 1
