# Git Sync For Company Machine

Current home-machine branch:

- `main`

Check the exact commit after importing:

```powershell
git log -1 --oneline
```

Portable bundle created on the home machine:

- `C:\Users\Administrator\Documents\镜中情人\MirrorLover_sync_20260614_2340.bundle`

Use this when the company machine is not synced with this home-machine project.

If the company machine does not have the project yet:

```powershell
git clone "C:\path\to\MirrorLover_sync_20260614_2340.bundle" MIRRORLOVER
cd MIRRORLOVER
git switch main
```

If the company machine already has an older copy:

```powershell
cd "C:\path\to\company\MIRRORLOVER"
git remote add home_bundle "C:\path\to\MirrorLover_sync_20260614_2340.bundle"
git fetch home_bundle main
git switch main
git merge --ff-only home_bundle/main
```

If `--ff-only` refuses because the company copy has its own different commits, do not overwrite it blindly. Create a safety branch first:

```powershell
git switch -c company_backup_before_home_sync
git switch main
git merge home_bundle/main
```

If a real remote repository URL becomes available later:

```powershell
git remote add origin <REMOTE_URL>
git push -u origin main
git push origin baseline_before_scale_wall_graybox_cleanup
```

Notes:

- The project has no configured remote URL on this machine right now.
- Generated ZIPs, screenshots, videos, logs, and Godot cache folders are intentionally kept out of Git.
- The latest code pass fixes camera framing, starfruit canopy occlusion, near cutaway wall behavior, and cremation hall wall readability without regenerating screenshots or videos.
