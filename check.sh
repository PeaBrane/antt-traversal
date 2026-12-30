#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
checker=${ANTT:-../antt/target/release/antt}
if [[ $# -ne 0 ]]; then
    echo "usage: ./check.sh" >&2
    exit 2
fi

check() {
    "$checker" check -j 2 --no-cache "$1"
}

check src
check examples/src

# Mutate only a temporary copy at the same depth as the original project.
work=$(mktemp -d .negative.XXXXXXXX)
trap 'rm -rf "$work"' EXIT

reject() {
    local file=$1 edit=$2 goal=$3 error=${4:-TypeMismatch} status=0
    sed "$edit" "$file" > "$work/src/${file##*/}"
    check "$work/src" > "$work/log" 2>&1 || status=$?
    if [[ $status != 1 ]] || ! grep -Fq "$error: in \`$goal\`:" "$work/log"; then
        cat "$work/log" >&2
        echo "Expected a proof failure at $goal, got exit $status" >&2
        exit 1
    fi
    echo "Rejected $goal as expected (exit $status)"
    cp "$file" "$work/src/"
}

cp -R examples/src examples/antt-project.json "$work/"
check "$work/src"
reject examples/src/Queue.antt 's/cell after 0 ≡ 2/cell after 0 ≡ 1/' second_rank
reject examples/src/Rooms.antt 's/Reach graph 2$/Reach graph 3/' path_to_two
reject examples/src/Connectivity.antt 's/eqb (f i) (f b)/eqb (f i) b/' paint_exact NoProofFound
reject examples/src/Connectivity.antt 's/≡ paint blue_ids 2 1 3$/≡ paint blue_ids 2 1 4/' grey_label
check "$work/src"
