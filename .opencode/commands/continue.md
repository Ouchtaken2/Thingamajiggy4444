---
description: Continue the port from the durable plan
---

Continue the Frickbear's 3 native iOS port.

1. Read `AGENTS.md` and `PORT_PLAN.md` before changing anything.
2. Choose the first unchecked `Active` or `Pending` item in the current
   milestone. If I supplied arguments, work on that instead.
3. Implement one coherent batch, not a single tiny edit. Keep the app native
   Swift/UIKit; port GML semantics rather than copying GML verbatim.
4. Do not sideload or ask me to device-test. After the batch is pushed, run one
   CI build with `Scripts/build-ipa.ps1`. If it fails, fix that batch and rebuild.
5. Update `PORT_PLAN.md`, `AGENTS.md`, and `BUILD_LOG.md`.
6. Stop with: what changed, build result, artifact path/URL, and the next batch.

Focus: $ARGUMENTS
