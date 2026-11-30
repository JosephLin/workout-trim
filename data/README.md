# data/

Files kept out of git (see `~/Projects/CLAUDE.md` §2). Only this README is tracked.
Back up with `~/Projects/bin/data-push`; restore with `data-pull`.

| Folder | What | Back up? |
|---|---|---|
| `out/app-store/screenshots/` | App Store screenshots, 1320 × 2868 (6.9-inch), no alpha. Steps in `docs/app-store.md`. | yes |
| `out/archive/` | Signed archive and exported `.ipa` from `scripts/archive.sh`, the local fallback; releases normally come from Xcode Cloud. Rebuildable, so `.syncignore` may skip it. | optional |
| `work/` | Raw simulator captures and other churn. | no |
