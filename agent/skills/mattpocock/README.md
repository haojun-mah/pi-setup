# mattpocock skills

Vendored from [mattpocock/skills](https://github.com/mattpocock/skills) at commit `HEAD` as of 2026-11, MIT licensed. See `LICENSE` in this directory.

13 of the 27 upstream skills are copied here. The other 14 were cut for measured disuse and for overlapping a skill that already covers the job. One of the kept skills carries a small edit, noted below.

What was cut: `ask-matt`, `grill-me`, `grill-with-docs`, `implement`, `implement-spec`, `to-spec`, `to-tickets`, `triage`, `wayfinder`, `improve-codebase-architecture`, `retro`, `handoff`, `setup-matt-pocock-skills`, `teach`. Upstream `in-progress/`, `misc/`, and `deprecated/` buckets were never vendored: `misc/` is frozen and unmaintained, the other two are explicitly unfinished.

Edits to the kept set:

- `code-review/SKILL.md` no longer tells the reader to run `/setup-matt-pocock-skills`, which is gone. It now says to find the tracker or spec from the repo, and to fall back to the Standards axis when there is none.

`tdd` here is the only `tdd` in the tree; pstack's was removed, so there is no longer a naming collision to work around.

To refresh a skill, clone upstream and re-copy `skills/engineering/*` and `skills/productivity/*` over this directory, then re-apply the `code-review` edit and re-cut the 14 listed above.
