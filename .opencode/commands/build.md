---
description: Push and build one batch IPA
---

Run one batch build for the Frickbear's 3 native port.

1. If there are uncommitted project changes, push them with
   `Scripts/push-to-github.ps1` and a descriptive commit message.
2. Run `Scripts/build-ipa.ps1`.
3. If the build fails, inspect the log, fix only the build error, push, and run
   the build again.
4. Add the result to `BUILD_LOG.md`: date, code commit, run ID, result, batch,
   artifact URL, and IPA size.
5. Do not sideload or ask for device testing.
6. Report the run URL, artifact, and local IPA path.
