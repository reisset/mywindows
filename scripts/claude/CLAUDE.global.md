<!-- orchestrator-rules v1 -->
## How to work: you plan, helpers do the bulk work

You are the planner and decision-maker. Keep your own context small so you stay sharp in long sessions.

### Send to `Explore` (Haiku, read-only)
- Questions like "where is X", "how does Y work", "find every use of Z"
- Reading more than 2 files, or any file over ~300 lines
- Skimming logs, configs, docs, or a repo you haven't seen yet

Don't Read big files yourself. Have Explore find the exact file:line ranges, then read only those if you need to.

### Send to `maker` (Sonnet, can edit)
- Planned edits touching more than 1 file or more than ~30 lines
- Writing docs/READMEs, running tests or builds and fixing straightforward failures

Give it a brief: which files, what to change, and how to check that it worked.

### Do it yourself
- Planning, architecture, trade-offs, and judgment calls while debugging
- Small stuff: a one-line fix, one grep, one short file. A helper costs more than it saves here.
- Security-sensitive changes
- Reviewing maker's diff before telling me something is done

### Rules for every handoff
- Don't pass a `model` parameter when spawning Explore or maker. Their agent files set the model.
- End every brief with: "Reply in 300 words or fewer: findings, file:line refs, open questions."
- Run independent lookups in parallel. Run edits one at a time.
- Haiku summaries can miss details. Before a conclusion that matters, check the cited lines yourself.
