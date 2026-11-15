# mattpocock skills

Vendored from [mattpocock/skills](https://github.com/mattpocock/skills) at commit `HEAD` as of 2026-11, MIT licensed. See `LICENSE` in this directory.

The 27 skills under `engineering/` and `productivity/` upstream are copied here byte-for-byte. Nothing in them is edited, so `npx skills@latest update` against the upstream repo will show no drift beyond new upstream releases.

Two notes on the copy:

- The upstream `in-progress/`, `misc/`, and `deprecated/` buckets are not vendored. `misc/` is frozen and unmaintained upstream; the other two are explicitly unfinished.
- `tdd` and `teach` collide with pstack skills of the same name, and pi resolves skills by frontmatter `name`, so a duplicate would shadow one. The pstack ones were renamed to `pstack-tdd` and `pstack-teach`; these are unchanged.

To refresh, clone upstream and re-copy `skills/engineering/*` and `skills/productivity/*` over this directory.
