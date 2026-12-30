# AnTT Traversal

Prove that a worklist has room for a new vertex, that a scan makes progress
even when the queue grows, and that an exhausted search has seen every
reachable vertex. The library uses [AnTT](https://github.com/anthropics/rattle/tree/3237c1496bb7566637d2bacf51c67d8c984d4e56/antt)
with native natural numbers and declares no axioms.

## Worked examples

[Queue](examples/src/Queue.antt) starts with site 2 in a three-site queue.
Scanning it discovers sites 0 and 1. The pending count **grows from one to
two**, but pending plus undiscovered falls from three to two. The client
also proves that no two used slots can contain the same site, for any queue
satisfying the rank invariant.

[Rooms](examples/src/Rooms.antt) has a directed cycle 0 → 1 → 2 → 0 and a
key from 3 to 0. Starting at 0, the client exhibits a path to 2 and proves
that 3 is unreachable. Its `locked` theorem works for any adjacency list.
Once the queue is exhausted, a short mark count yields both a missing
index and a proof that no path reaches it.

[Connectivity](examples/src/Connectivity.antt) builds components from
isolated vertices by merging the labels of both endpoints. The example
then adds a red bond between two blue components. A walk in the smaller
description lifts to a walk in the combined graph. One endpoint has
label 0 but index 1, so comparing labels against that index would miss
the merge. Site 4 stays separate.

## Choose a module

- [Connectivity](src/Connectivity.antt) treats bonds as undirected.
  Supply a `Snapshot` proving both directions of the old connectivity
  relation. `merge` characterizes an inserted edge by the old relation
  and the two ways to cross the edge. `batch` lets any additional edge
  relation act on the old snapshot with the same connected pairs as
  the original graph. This preserves neither distances nor a choice of
  representatives. It does not handle deletions or verify array writes.
- [Marks](src/Marks.antt) counts nonzero labels in a prefix. `free_slot`
  gives a strict capacity bound from a zero label. `missing` gives a
  witness in the other direction. `mark_one` handles a fresh write both
  inside and outside the counted prefix. Reads past the list return zero,
  so prove the physical length bound separately before writing.
- [Worklist](src/Worklist.antt) relates each queue slot to a one-based
  rank stored in the mark array. `add_index` preserves both directions
  of this relation. `scan_decreases` proves an exact drop of one when
  the cursor advances over a pending site and the mark count does not
  decrease. The client must prove that each scan finishes.
- [Reach](src/Reach.antt) takes a seed, a vertex validity predicate, a
  destination function and a legal-move predicate. `covers` proves that
  any closed set containing the valid seed contains every path endpoint.
  `exhausted` derives this bound from a queue slot for each seen vertex
  and a scan of each processed slot. To prove equality with the reachable
  set, the client must also justify every mark by a path.

## Build and check

With Git, Bash, a C toolchain and Rust via rustup, start in an empty directory.

```sh
git clone --branch v0.1.0 --depth=1 https://github.com/PeaBrane/antt-traversal.git
git init upstream
git -C upstream fetch --depth=1 https://github.com/anthropics/rattle.git 3237c1496bb7566637d2bacf51c67d8c984d4e56
git -C upstream checkout --detach FETCH_HEAD
ln -s upstream/antt antt
(cd upstream/antt && cargo build --locked --release -p antt)
./antt-traversal/check.sh
```

Set `ANTT` to the absolute path of an existing checker from the pinned
revision to reuse it. The [CI check](.github/workflows/check.yml) runs
this same script with the proof cache disabled. It checks the library
and [external client](examples/antt-project.json), requires AnTT to
reject a wrong rank at `second_rank`, a path to the wrong room at
`path_to_two`, a faulty relabeling at `paint_exact` and a false connection
at `grey_label` in a temporary copy, then checks the restored copy.

## Use from another project

Place `demo/` beside `antt/` and `antt-traversal/`. Save this as
`demo/antt-project.json`.

```json
{
  "name": "Demo",
  "mounts": {
    "Traversal": "../antt-traversal",
    "std": "../antt/lib",
    "native": "../antt/lib/native"
  },
  "native-extensions": ["nat"]
}
```

Save this as `demo/src/Lib.antt` and run `antt/target/release/antt check demo/src`.
The count increases by one for each positive label, regardless of its value.

```text
from Traversal.Marks use marked
from std.List use [], ◌∷◌
from std.Path use refl, ◌≡◌

pub occupied : marked (7 ∷ 0 ∷ 4 ∷ []) 3 ≡ 2
occupied = refl
```

For Rattle, place the checkout at `rattle/pilot/traversal` and add
`libraries = {"//pilot/traversal:traversal": "Traversal"}` to the
client's `rattle_logic` target. The [Bazel target](BUILD.bazel) exports
only the library. The [Peapods Wolff cluster](https://github.com/PeaBrane/peapods/tree/main/experiments/rattle/wolff)
uses queue ranks. [Keys and Rooms](https://github.com/PeaBrane/rattle-leetcode/blob/main/specs/Rooms.antt)
uses the path and mark-count proofs.

## Scope

The [petgraph](https://maraca.dev/seeds/petgraph) visit map exposes
Boolean marks. [rattle_graph_csr](https://maraca.dev/seeds/rattle_graph_csr)
supplies graph algorithms for a compressed sparse row representation.
A grid and a queue of integer ranks instead need prefix counts and an
inverse from each nonzero rank to its slot. Here the count and worklist
lemmas handle that representation, while the closure theorem is generic.

AnTT's [native.List](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/antt/lib/native/src/List.antt)
gives the value read at the written index and preserves every other
index. `mark_one` turns these local equalities into a change in the
count for any prefix. `add_index` uses that count to prove spare
capacity and keep the queue and ranks in agreement.

The [reachability proof](src/Reach.antt) is independent of list storage.
It works over vertex and move types in `Type 0`. The client chooses what
constitutes a legal edge and proves that each processed slot covers all
legal moves to valid destinations. The library establishes no shortest
path or traversal order.

Released under the [MIT license](LICENSE).
