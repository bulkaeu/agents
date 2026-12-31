# Host notes

The plan skills name Claude Code's mechanisms. A session on Codex, OpenCode or Cursor reads its own
section here before the first step, to know what each one means there; a session on Claude Code never
needs this file. The model behind each tier is `CONVENTIONS.md`, *Model tiers*, on every host.

## On Codex

Read each mechanism the skills name as follows:

- **Invocation:** each `/plan-x` means `$plan-x`, or picking it from `/skills`. Codex has no
  slash-command form for a skill.
- **Editing files:** `Edit`/`Write` means Codex's own patch tool. The rule behind the wording
  still holds: a tracked write, never a shell redirect or `sed -i`.
- **Subagents:** an `Explore` dispatch uses the `explorer` agent, a `general-purpose` one the
  `worker` agent, where the spawn tool offers an agent type. It may offer none: spawn without one, and
  then the prompt alone keeps a reviewer read-only. Where subagents are unavailable, use the
  `review: same-agent` fallback (`DISPATCH.md` §3).
- **Model and effort:** set both on every spawn, as *Model tiers* says, even though the spawn tool's
  own text suggests leaving them out. A spawn without them runs on the controller's model.
- **Helpers at once:** at most three beside the controller. Start more in waves, the next as slots free.
- **Instruction files:** a helper does receive `AGENTS.md`, unlike an `Explore` subagent on Claude Code.
  The brief or prompt still carries every rule the helper must obey.
- **Long output:** a command's output over about 10,000 tokens reaches the reader cut in the middle. What
  was cut has not been read: print it again in smaller pieces.
- **Plan mode and `ExitPlanMode`:** Codex has no equivalent. A stop that depends on one of them
  does not apply there; **every other stop in `STOPS.md` still binds**, unchanged.
- **Harness prompts:** Codex's approval prompt is the equivalent gate, raised whenever a
  command needs to leave the sandbox. `STOPS.md`'s *A harness prompt is not a stop-list item*
  carries over: answer the prompt, and never rephrase, chain or wrap a command to get past it.
- **`bypassPermissions`:** the ban carries over. On Codex it is a ban on
  `--dangerously-bypass-approvals-and-sandbox`, `approval_policy = "never"` and
  `danger-full-access` — a skill never switches any of them on.
- **Run directory:** Codex cannot write `~/.claude/plan-runs/`. Set `ROW_SNAPSHOT_HOME` to a directory that
  survives a restart, never under `/tmp` or `$TMPDIR`: `.plan-runs` in the workspace root if outside any
  repo's tracked tree, else one the user names. If it cannot be created, stop and ask; never use a temp one.
- **Progress nag:** Codex has no Stop hook, so nothing nags about open rows. The executor's own
  table updates, at every boundary, are the only guard.

## On OpenCode

- **Invocation:** `/plan-x` means `@plan-x`, or loading the skill by ID; a hidden skill still loads.
- **Subagents:** `Explore` means `explore` and `general-purpose` means `general`; *Model
  tiers* gives the model, except for the reviewers in the next point.
- **Reviewers that skip the Contributor model:** `plan-code-review`'s `general`, `security`, `recheck`
  and `dispute` reviewers go straight to the strong tier's Opus fallback, the id `tiers.sh opencode`
  prints as that fallback. The redaction plugin rewrites what a Contributor model receives, and that can
  remove the sign-in and secret-handling code under review. The plugin itself stays on, unchanged.
- **`${CLAUDE_SKILL_DIR}`:** the "Base directory for this skill" path OpenCode appends to a loaded skill.
- **Questions:** `opencode run` cancels a question and tells the session to go on with assumptions. In
  every plan skill, that is not a yes: whatever needed the user's yes is not done, and the report says so.
- **Plan mode:** as in *On Codex* — only the stops that depend on it lapse.

## On Cursor

- **Invocation:** `/plan-x` starts the skill, as on Claude Code.
- **Subagents:** helpers start through the Task tool, and several can run at once: put their calls in
  one message. `Explore` means `explore` and `general-purpose` means `generalPurpose`.
- **Model:** set it on every Task call, from the host's own list, as *Model tiers* says. Cursor may run
  another model when the user's plan does not offer the one named (from the vendor's documentation, not
  seen here). When a reply or the host shows that it did, log the model that ran in the Run log.
