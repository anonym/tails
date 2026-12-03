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
- [ ] inspect changes in `config/chroot_local-includes/usr/local/share/applications/`
  and `config/chroot_local-includes/usr/share/tails/suggested-flatpak-apps/`:
  - Did an app change its name, description, or icon in a way that
    affects our discovery launchers or the dialogs they open?
  - Did an app change its `Categories`, which could move its launcher
    to another submenu of the Applications menu?
  - Did `COPYRIGHT` change? Is the license of each app still compatible
    with our redistributing its icon? If `COPYRIGHT` says that some info
    is unknown, look for it on the app's website.
- [ ] create a branch prefixed by the number of this issue, replacing `ISSUE` with this number:

  ```
  git switch -c ISSUE-update-suggested-flatpak-apps
  ```

- [ ] commit the changes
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
