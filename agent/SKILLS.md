# Skills

86 skills in three sets. They split by what stage of work you're in, and that split is the whole reason they coexist rather than compete.

## 0 to 1: `mattpocock/`

For going from an idea to something that exists. Greenfield work, or a feature whose shape isn't settled yet.

These come from [Matt Pocock's skills](https://github.com/mattpocock/skills) (MIT). They're deliberately small and composable, and they assume a real engineering process rather than an autonomous one: you stay in the loop, and the skill helps you think.

Start with `ask-matt` if you don't know which one you want. That's a router over the rest.

| When you are | Use |
| --- | --- |
| Working out what to build | `grilling`, `grill-me`, `grill-with-docs` |
| Deciding how to build it | `codebase-design`, `domain-modeling`, `prototype` |
| Turning a decision into work | `to-spec`, `to-tickets`, `wayfinder` |
| Building it | `implement`, `implement-spec`, `tdd` |
| Reviewing it | `code-review`, `pr`, `diagnosing-bugs` |
| Learning from it | `retro`, `teach`, `research` |
| Writing for agents | `writing-for-agents`, `to-questionnaire`, `handoff`, `wait-what` |

`setup-matt-pocock-skills` runs once per repo. It scaffolds the issue-tracker config and label vocabulary the engineering skills expect. Until it has run, those skills will ask you about it.

## 1 to n: `pstack/`

For running a codebase you already understand, at a scale one person can't hold. Fan-out, bake-offs, adversarial review, sustained iteration.

These are built around spawning subagents on specific models and checking their work. They're heavier than the 0-to-1 set on purpose: a task that needs five reviewers and a cross-judge is worth that machinery, and a task that doesn't isn't.

Start with `poteto-mode` when a task is too big for one pass. Start with `poteto-help` when you want the map.

The common entry points:

| When you are | Use |
| --- | --- |
| Explaining existing code | `how`, `why`, `pstack-teach` |
| Designing under constraints | `architect`, `arena`, `interrogate` |
| Running wide | `swarm`, `poteto-mode` |
| Pressure-testing a design | `blast-radius`, `interrogate`, `arena` |
| Fixing a specific bug test-first | `pstack-tdd` |
| Choosing models for a job | `pstack-models.md`, `setup-pstack` |

`pstack-models.md` sits at the agent-directory root and maps each role to a model. It ships with every role set to `inherit-parent`, so it works with no provider setup at all. Edit a line to pin a specific model.

## Both: `reverse-engineer-anything/`

REA reads a codebase you didn't write and produces a working model of it. It's the natural bridge: you use it when a 1-to-n codebase is new to you, and its output feeds either set.

## The one real difference

The 0-to-1 skills ask you questions and wait. The 1-to-n skills spawn workers and check them.

That's not a style preference. A greenfield decision is cheap to change and expensive to get wrong, so the right move is to interrogate it. A migration across forty files is the opposite: you know what you want, and the cost is in doing it consistently. The 1-to-n skills are built for the second case, and they will feel like overkill on the first.
