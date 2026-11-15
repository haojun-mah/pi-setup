<!-- pstack per-role model choices. Read by the pstack role-reading skills. -->
<!-- pi has no "always-applied rule" file; this is a plain file that skills read by absolute path. -->

# pstack model configuration. One line per role. Delete a line to fall back to the skill default.
# `inherit-parent` or `auto` as a value: the role runs on the parent chat model (omit Task `model`).
# Alias entries in a panel list still count toward its fan-out.
#
# The values below are STARTING POINTS for pi's built-in providers. Replace them with
# whatever you actually have credentials for. Run `/login` in pi to see which providers
# are available, or `pi --list-models` to see the model ids.
#
# A value of `inherit-parent` means the role runs on your default chat model, so the
# whole table works with an empty provider setup. Edit a line to pin a specific model.
#
# Format: `<provider>/<model-id>` for built-in providers, or any id from your own
# models.json if you added a custom provider.

feature, refactoring: inherit-parent
bug-fix: inherit-parent
perf-issue: inherit-parent
hillclimb: inherit-parent

judgment and prose: inherit-parent
hardest tasks: inherit-parent

how explorer: inherit-parent
how explainer: inherit-parent
why investigators: inherit-parent
why synthesizer: inherit-parent
reflect tooling: inherit-parent
reflect judgment, divergent, synthesizer: inherit-parent

# Panel roles take a comma-separated list. Listing the same value twice is fine;
# it fans out the same model across seats. Mix families when you have them.
arena runners: inherit-parent, inherit-parent
arena cross-judge pool: inherit-parent, inherit-parent
swarm workers: inherit-parent
architect runners: inherit-parent, inherit-parent
interrogate reviewers: inherit-parent, inherit-parent
