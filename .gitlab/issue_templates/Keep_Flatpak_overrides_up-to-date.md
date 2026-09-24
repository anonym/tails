# When creating this issue

 - [ ] Set the title to "Review Flatpak default overrides, YEAR edition"
 - [ ] Set a "Roadmap:YEAR" label
 - [ ] Delete this section

# Process

In config/chroot_local-includes/usr/local/lib/persistent-storage/on-activated-hooks/Flatpak/20-set-overrides we're setting flatpak permissions based on what was actually needed by common applications. This is a moving landscape, so we need to keep it up-to-date.

 - [ ] check that all benchmarked apps are still in Flathub and looks like they're maintained. As a simple criteria, check if they had a new release in the last 6 months.
 go through every REVIEW-ME item, and check if we can change that block: it's for permissions we'd ideally like to block, but can't because too many applications depend on it.
 For every application that is mentioned:
   * check if this is still che case, and fix the comment if it isn't
   * If the comments are now providing no more reasons not to remove that permission, do one more review: check if the manifests from all of our benchmark validates this: it might well be that new applications require that permission (eg: Gajim might get audio/video support using --device=all?), or that other applications were just ignored when the comment was written in the first place.


 - [ ] inspect overrideTier3Apps. This is for apps that need special permissions. Check if those are still required, by comparing the function with the manifest from flathub. If the app is not requiring a permission anymore, just delete the relevant lines.
 
 - [ ] Create a new issue, using the "Kee Flatpak overrides up-to-date" template

/label ~"Tails Team"
/label ~"To Do"
