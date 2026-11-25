# When creating this issue

 - [ ] Set the title to "Review Flatpak default overrides, YEAR edition"
 - [ ] Set a "Roadmap:YEAR" label
 - [ ] Delete this section

# Process

In `config/chroot_local-includes/usr/local/lib/persistent-storage/on-activated-hooks/Flatpak/20-set-overrides` we're setting Flatpak permissions based on what was actually needed by common applications. This is a moving landscape, so we need to keep it up-to-date.

- [ ] To make sure you remember how overlapping `--filesystem=` and
      `--nofilesystem=` overrides work, read
      https://tails.net/contribute/design/flatpak/#flatpak-6994

- [ ] Check that all benchmarked apps still belong in our benchmark

  - Are they still available on Flathub?
  - Are they marked as abandoned on Flathub?
  - Do they look maintained on Flathub? As a simple criteria, check if they had a new release on Flathub in the last 6 months.
  - Do they look maintained upstream? As a simple criteria, check if they had a new upstream release in the last 6 months.

- [ ] Go through every occurrence of `REVIEW-ME` in comments, and check if we can change that block

  This is about permissions we'd ideally like to block by default,
  but cannot do that yet, because too many applications depend on it.

  For every application mentioned in this `REVIEW-ME` item:

  * Check if the application still needs this permission. If it doesn't, update the comment.
  * Do the comments still provide sufficient justification for us *not* blocking that permission?
    - If so, move on.
    - Else, do one more review: check if the manifests from all of our benchmark validate this: it might well be that new applications require that permission (e.g. Gajim might get audio/video support using `--device=all`), or that other applications were just ignored when the comment was written in the first place. Then decide whether we can now block that permission.

- [ ] Inspect `overrideOtherApps()`

  This is for apps that need permissions that we block by default. Check if those are still required, by comparing the function with the manifest from Flathub. If the app is not requiring a permission anymore, delete the relevant line to stop granting it.
 
 - [ ] Create a new related issue, using the "Keep Flatpak overrides up-to-date" template

/label ~"Tails Team"
/label ~"To Do"
