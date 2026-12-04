# When creating this issue

 - [ ] Set the title to "Update the data of suggested Flatpak apps"
 - [ ] Delete this section

# To Do

The discovery launchers for suggested Flatpak apps reuse upstream data
that we commit to Git. See the
[design documentation](https://tails.net/contribute/design/Flatpak/#discovery-launchers).

To keep this data up-to-date:

- [ ] install the dependencies: `sudo apt install ostree gir1.2-appstream-1.0 python3-gi`
- [ ] `git checkout stable && git pull`
- [ ] from the root of the Git repository, run `bin/update-suggested-flatpak-apps`
- [ ] review the changes, with `git status` and `git diff`, in
  `config/chroot_local-includes/usr/local/share/applications/` and
  `config/chroot_local-includes/usr/share/tails/suggested-flatpak-apps/`:
  - These changes need no review: the comment at the top of each
    launcher, which says which version of the app its data comes from,
    and changes in translations only, e.g. `Name[fr]=` or `Comment[de]=`.
  - If `Name=` or `GenericName=` changed: our launcher is named
    "*Name* *GenericName* (Suggested)", e.g. "Karere WhatsApp Client
    (Suggested)", and the dialog that it opens uses the same name,
    without "(Suggested)".
    - Check that the new name still makes it clear which app this is,
      and that it is not much longer, so that it still fits in the
      Applications menu.
    - Update the names that the test suite expects: look for the old
      name with `git grep` in `features/`.
  - If `Comment=` changed: it is the first paragraph of the dialog that
    the launcher opens. Check that it is still accurate in Tails, e.g.
    that it does not advertise a feature that does not work in Tails.
  - If `Categories=` changed: they decide in which submenu of the
    Applications menu the launcher is, e.g. *Internet* for `Network`.
    If a main category was added or removed, e.g. `Network`, `Office`,
    or `Utility`, check in a Tails image built from your branch that
    the launcher is still in the same submenu as similar apps.
  - If an icon changed: look at it, e.g. in an image viewer. The script
    deletes obsolete icons, e.g. when an app switches from PNG to SVG.
  - If `COPYRIGHT` changed: check that the `Project license` of each app is
    still a free software license, e.g. GPL, AGPL, MIT, or Apache.
    Otherwise, we might not be allowed to redistribute its icon. If
    `COPYRIGHT` says that some info is unknown, look for it on the
    website or in the source code of the app, and write what you found
    in the description of the merge request, so that the reviewer can
    check it. Don't edit `COPYRIGHT`: the next invocation of the script
    will overwrite it.

- [ ] create a branch prefixed by the number of this issue, replacing `ISSUE` with this number:

  ```
  git switch -c ISSUE-update-suggested-flatpak-apps
  ```

- [ ] commit the changes, including new and deleted files:

  ```
  git add --all \
      config/chroot_local-includes/usr/local/share/applications/ \
      config/chroot_local-includes/usr/share/tails/suggested-flatpak-apps/
  git commit -m "Update the data of suggested Flatpak apps"
  ```

- [ ] push your branch and create a merge request:

  ```
  git push \
      -o merge_request.create \
      -o merge_request.target=stable \
      -o merge_request.title="Update the data of suggested Flatpak apps" \
      origin HEAD
  ```

- [ ] schedule next round: create a new related issue using the *Update suggested Flatpak apps* issue template

To add or remove a suggested app, edit the `APPS` list in
`bin/update-suggested-flatpak-apps`, then follow the same steps.

/label ~"Tails Team"
/label ~"T:Code"
/label ~"To Do"
/due in 6 months
