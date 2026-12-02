# Severity

Every review finding carries one of three labels. Judge by what happens if the diff merges as
it is, not by the checklist the finding came from.

- **high** — wrong results, a crash, lost or corrupted data, or a security hole, on an input or
  state the code can reach.
- **medium** — a concrete cost short of that: documentation that contradicts the code, its tests
  or its sources; new behavior without a test, or a test that would pass with the bug; a run
  that is slower, costlier or not reproducible (a full table scan, a nondeterministic training
  setting); a design problem with a named cost, such as duplicated logic that will drift apart.
- **low** — conventions, naming, comments, idioms and style: anything that changes neither what
  the code does nor what a reader concludes from it.

A finding that depends on runtime state you could not confirm keeps the label of its
consequence; say what would confirm it.
