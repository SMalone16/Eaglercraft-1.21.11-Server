# Dependency maintenance

The review-only workflow runs daily at 10:17 UTC and can be started manually in Actions. It checks stable GitHub releases, proposes a matched ViaVersion/ViaBackwards upgrade only when both tags agree and are newer, requires official asset SHA-256 digests, and downloads/verifies the JARs and runs the stack smoke test before opening a PR. It never executes the downloaded plugin code, merges automatically, or touches a classroom world.

ViaRewind, EaglerXServer and TuffXPlus are monitored in the run summary but require manual review because their compatibility and multi-asset changes have a larger blast radius. Paper and Velocity stable/recommended release candidates are also reported from the official Fill API; upgrades remain manual. Java major-version and security-patch reviews remain manual. The current version pins remain the single source of truth.

Enable **Settings → Actions → General → Workflow permissions → Allow GitHub Actions to create and approve pull requests** if permitted by your organization; this workflow never approves PRs. GitHub may require approval to run CI on workflow-created PRs. The monitor itself validates before creating a PR, but actual client login and plugin behavior still need testing. Do not add a long-lived personal token just to bypass review.

If PR creation fails after the branch is pushed, inspect that branch and open its PR manually. Existing branches and previously reviewed PRs are never overwritten or recreated automatically. If a workflow is disabled due to inactivity, manually re-enable it. Use `python3 scripts/check_dependency_updates.py` for local report-only mode or `python3 -m unittest discover -s scripts -p test_dependency_updates.py` for offline selection tests.

The startup script fetches only approved changes merged into main. No automated dependency proposal is a production deployment.
