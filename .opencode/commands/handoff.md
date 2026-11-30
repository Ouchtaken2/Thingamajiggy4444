---
description: Write a clean handoff and docs-only commit
---

Update the handoff for the Frickbear's 3 native port.

1. Update `AGENTS.md`: current state, last successful code commit/build, next
   move, and any new gotchas.
2. Update `PORT_PLAN.md` statuses and the current milestone.
3. Append any unrecorded successful or failed build to `BUILD_LOG.md`.
4. Do not start new feature work and do not run a code build.
5. Push the docs with `Scripts/push-to-github.ps1` using a docs-only commit
   message.
6. Report the docs commit, the last successful build, and the next batch.
