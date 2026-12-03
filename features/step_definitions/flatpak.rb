When /^GNOME Software has fetched the Flathub appstream$/ do
  try_for(60) do
    systemd_journal_includes?(
      'libostree pull from .flathub. for appstream2/x86_64 complete.*',
      options: ['--unit=gnome-software.service'],
      user:    LIVE_USER,
      regexp:  true
    )
  end
end

When /^I start GNOME Software$/ do
  @gnome_software = launch_gnome_software
  # Wait until it is done "Refreshing Data"
  try_for(60) { @gnome_software.child('Explore', roleName: 'page tab') }
end

When /^I try to start GNOME Software$/ do
  launch_gnome_software(check_started: false)
end

Then /^I see an error about GNOME Software requiring Tor to be ready$/ do
  Dogtail::Application.new('zenity')
                      .dialog('GNOME Software')
                      .child(
                        'GNOME Software can only start once Tor has bootstrapped.',
                        roleName: 'label'
                      )
end

When /^I install (.*) using GNOME Software$/ do |term|
  @gnome_software.child('Explore', roleName: 'page tab').click
  @gnome_software.child('Search', roleName: 'toggle button').click
  try_for(10) { @gnome_software.focused_child.roleName == 'entry' }
  @gnome_software.focused_child.text = term
  @gnome_software.child(term, roleName: 'label').click

  # The "Install" button comes and go: it's shown at first, then it disappears,
  # then it's shown again. This means it's easy to try to click it too early.
  # This try_for block will attempt to find the right time to do it.
  try_for(20) do
    install_button = @gnome_software.button('Install')
    # Let's wait for the Install button to be ready, and for the Cancel button to
    # disappear
    if install_button.sensitive? &&
       !@gnome_software.child?('Cancel', retry: false, roleName: 'button')
      # You might think that calling .click can be put outside of this loop,
      # but because of the "volatile" status of the Install button, this would
      # mean that we're calling it too early.
      install_button.click

      # After clicking, we want to verify that the "Install" button has been converted
      # into a Cancel button, and there is a "Preparing…" label below it. If this
      # doesn't happen, then this means that the previous click has been lost, and the
      # try_for should do another round.
      @gnome_software.child('Preparing…')
    end
  end
end

When /^I uninstall (.*) using GNOME Software$/ do |app_name|
  @gnome_software.child('Installed', roleName: 'page tab').click
  # While "Apps" are listed instantaneously "Add-ons" are not showing
  # immediately, and will in fact trigger a loading screen before it
  # loads which is racing with the interaction of the "Uninstall..."
  # button. We have seen that lead to lost clicks, so let's prevent
  # that by waiting for the "Add-ons" to be listed.
  try_for(30) { @gnome_software.child('Add-ons', roleName: 'label') }
  @gnome_software.child(app_name, roleName: 'label')
                 .parent.parent.parent.child('Uninstall…', roleName: 'button').click
  @gnome_software.child("Uninstall #{app_name}?", roleName: 'alert')
                 .button('Uninstall').click
end

When /^I go to the main screen of GNOME Software$/ do
  $vm.execute('gnome-software --mode=overview', user: LIVE_USER)
end

def installed_flatpak_apps
  $vm.execute_successfully(
    'flatpak --user list --app --columns=application', user: LIVE_USER
  ).stdout.split("\n")
end

Then /^the (.*) Flatpak is (un)?installed after at most (\d+) seconds$/ do |app_id, uninstall, timeout|
  try_for(timeout.to_i) do
    installed_flatpak_apps.include?(app_id) == !uninstall
  end
end

Given /^the (.+) Flatpak is not installed$/ do |app_id|
  assert(!installed_flatpak_apps.include?(app_id),
         "The #{app_id} Flatpak is installed")
end

When /^I start the (.*) Flatpak$/ do |app_id|
  launch_user_flatpak_app(app_id, check_started: false)
end

def flatpak_running?(app_id)
  $vm.execute(
    'flatpak ps --columns=application', user: LIVE_USER
  ).stdout.split("\n").include?(app_id)
end

Then /^the (.*) Flatpak is running$/ do |app_id|
  try_for(30) do
    flatpak_running?(app_id)
  end
end

When /^I kill the (.*) Flatpak$/ do |app_id|
  $vm.execute_successfully("flatpak kill #{app_id}", user: LIVE_USER)
  try_for(10, msg: "Flatpak #{app_id} could not be killed") do
    !flatpak_running?(app_id)
  end
end

Then /^the "([^"]+)" locale is not present in the (.+) Flatpak extension$/ do |locale, id|
  assert_false(
    $vm.directory_exist?(
      "/home/#{LIVE_USER}/.local/share/flatpak/runtime/#{id}/x86_64/stable/active/" \
      "files/#{locale}"
    )
  )
end

Then /^the "([^"]+)" locale is present in the (.+) Flatpak extension after at most (\d+) seconds$/ do |locale, id, timeout|
  try_for(timeout.to_i) do
    $vm.directory_exist?(
      "/home/#{LIVE_USER}/.local/share/flatpak/runtime/#{id}/x86_64/stable/active/" \
      "files/#{locale}"
    )
  end
end

Given /^it has been (\d+) days since GNOME Software checked for updates$/ do |days_since|
  new_timestamp = (DateTime.now - days_since.to_i).to_time.utc.to_i
  dconf_file = '/live/persistence/TailsData_unlocked/flatpak/gnome-software/' \
               'org.gnome.software.dconf-dump'
  if $vm.file_exist?(dconf_file)
    $vm.execute_successfully(
      'sed --regexp-extended -i ' \
      "'s/^check-timestamp=int64 .*$/check-timestamp=int64 #{new_timestamp}/' " +
      dconf_file
    )
  end
  $vm.execute_successfully(
    "gsettings set org.gnome.software check-timestamp 'int64 #{new_timestamp}'",
    user: LIVE_USER
  )
end

# GNOME Software refuses to do update checks no matter what if it is
# between 00:00 and 06:00, so in that case we shift the timezone 12
# hours to make it stop refusing.
Given /^GNOME Software thinks it is after 06:00 but before 23:00$/ do
  now = Time.now.utc
  next if now.hour >= 6 && now.hour < 23
  if $vm.execute('systemctl --user is-active gnome-software.service',
                 user: LIVE_USER).success?
    raise 'This step must be run before GNOME Software starts'
  end

  $vm.execute_successfully(
    "sed --regexp-extended -i 's@ExecStart=@ExecStart=env TZ=Etc/GMT+12 @' " \
    '/lib/systemd/user/gnome-software.service'
  )
  $vm.execute_successfully('systemctl --user daemon-reload', user: LIVE_USER)
end

def pseudo_flatpaks
  cmd = 'find /var/lib/flatpak-tails/app/ -mindepth 1 -maxdepth 1 ' \
    '-type d -printf "%f\n"'
  $vm.execute_successfully(cmd).stdout.split
end

Then(/^no pseudo-flatpak has access to broad filesystem permissions$/) do
  broad_permissions = ['host', 'home', '/home']
  pseudo_flatpaks.each do |app|
    fs_access = flatpak_app_access(app, :has, 'filesystem')
    broad_permissions.each do |p|
      assert_not_include(fs_access, p)
    end
  end
end

Then(/^no pseudo-flatpak is impacted by global overrides$/) do
  pseudo_flatpaks.each do |app|
    test_app_permissions_vs_global_overrides(app, installation: 'tails')
  end
end

Then(/^(.+) is not impacted by global overrides(?: except (.+))$/) do |app_name, settings_list|
  settings = settings_list.split(';').map { |s| s.split('=') }
  test_app_permissions_vs_global_overrides(app_name) do |with, without|
    settings.each do |key, value|
      with['Context'][key] ||= []
      with['Context'][key].push(value) unless with['Context'][key].include?(value)
      with['Context'][key].sort!
    end
    [with, without]
  end
end

# test_app_permissions_vs_global_overrides will check whether an application has
# all of the permissions that it is requesting.
# Its effectiveness is however limited by how filesystem permissions are actually
# handled: there are cases in which this function might pass, but where the app
# might lacks access it needs: https://tails.net/contribute/design/flatpak/#flatpak-6994
def test_app_permissions_vs_global_overrides(app_name, installation: nil, &edit_results)
  # The edit_results block is meant to be used by the caller to make it possible
  # to ignore some parameters which we know are ok

  # The output by flatpak-info is not stable: fields are not sorted relatively to
  # each other; fields which are semicolon-delimited lists are not sorted
  # internally; trailing semicolon seems to be undefined.
  # That's why we use desktop-file-change to_json: we don't really care about it
  # being JSON, but it has the valuable side effect of normalizing the output.

  installation_opt = installation.nil? ? '' : "--installation=#{installation}"

  cmd = "flatpak #{installation_opt} info --show-permissions #{app_name} | " \
    '/usr/local/lib/desktop-file-change --file - to_json'
  with_overrides = JSON.parse($vm.execute_successfully(
    cmd,
    user: LIVE_USER
  ).stdout)
  global_overrides = '/home/amnesia/.local/share/flatpak/overrides/global'

  # Get how it would be hadn't the global overrides been present
  $vm.execute_successfully("mv #{global_overrides} /tmp/global", user: LIVE_USER)
  without_overrides = JSON.parse($vm.execute_successfully(
    cmd,
    user: LIVE_USER
  ).stdout)

  unless edit_results.nil?
    with_overrides, without_overrides = edit_results.call(with_overrides,
                                                          without_overrides)
  end

  # Put that file back
  $vm.execute_successfully("mv /tmp/global #{global_overrides}", user: LIVE_USER)

  # Please note that in case it fails, cucumber will show a diff between
  # Ruby representation of the overrides, based on the JSON objects we have loaded.
  # This JSON content is not the "real" content you actually want to change.
  assert_equal(without_overrides, with_overrides,
               "#{app_name}'s permissions are not honored due to our global overrides")
end

def flatpak_app_access(app_name, ask_or_has, field)
  source_flag = if ask_or_has == :has
                  '--show-permissions'
                else
                  '--show-metadata'
                end
  cmd = "flatpak --user info #{source_flag} #{app_name} | " \
    '/usr/local/lib/desktop-file-change --file - to_json'
  permissions = JSON.parse($vm.execute_successfully(
    cmd,
    user: LIVE_USER
  ).stdout)
  permissions.fetch('Context', {}).fetch(field, [])
end

Then(/^([^ ]+) (doesn't |)(have|has|ask|asks) access to (.+)=(.+)$/) do |app_name, negate, info_source, field, value|
  actual_value = flatpak_app_access(
    app_name, info_source.start_with?('ha') ? :has : :asks, field
  )
  if negate.empty?
    assert_include(actual_value, value)
  else
    assert_not_include(actual_value, value)
  end
end

Given /^the Flatpak AppStream is outdated$/ do
  two_weeks_ago = (Time.now.utc - 14 * 24 * 60 * 60).to_s
  $vm.execute_successfully('mkdir -p /tmp/dummy', user: LIVE_USER)
  $vm.execute_successfully(
    'ostree commit ' \
    '--repo=$HOME/.local/share/flatpak/repo/ ' \
    '--branch=flathub:appstream2/x86_64 ' \
    "--timestamp='#{two_weeks_ago}' " \
    '--subject="Dummy commit" ' \
    '--add-metadata-string="ostree.ref-binding=appstream2/x86_64" ' \
    '--add-metadata-string="ostree.collection-binding=org.flathub.Stable" ' \
    '/tmp/dummy',
    user: LIVE_USER
  )
end

When /^Tails checks if the Flatpak AppStream is outdated$/ do
  $vm.spawn('/usr/local/lib/tails-outdated-flatpaks-check --no-wait', user: LIVE_USER)
end

# Returns the IDs of the apps whose discovery launcher is installed
def installed_discovery_launchers
  # Ignore mimeinfo.cache, which update-desktop-database generates
  $vm.execute_successfully(
    "find '#{SUGGESTED_FLATPAK_APPS_LAUNCHERS_DIR}' -maxdepth 1 " \
    "-name '*.desktop' -printf '%f\\n'"
  ).stdout.split("\n").map { |f| f.delete_suffix('.desktop') }
end

Then /^the discovery launchers of these suggested Flatpak apps are installed:$/ do |table|
  expected_names = table.hashes.to_h { |row| [row['app'], row['name']] }
  assert_equal(expected_names.keys.sort, installed_discovery_launchers.sort)
  expected_names.each do |app_id, name|
    launcher = "#{SUGGESTED_FLATPAK_APPS_LAUNCHERS_DIR}/#{app_id}.desktop"
    assert_equal(name, $vm.file_content(launcher)[/^Name=(.*)$/, 1])
  end
end

# Returns the path to the launcher that GNOME Shell uses for app_id,
# i.e. the first one found in the XDG_DATA_DIRS of the user session.
def launcher_used_for(app_id)
  session_env = $vm.execute_successfully(
    'systemctl --user show-environment', user: LIVE_USER
  ).stdout
  xdg_data_dirs = session_env[/^XDG_DATA_DIRS=(.*)$/, 1]
  assert_not_nil(xdg_data_dirs, 'XDG_DATA_DIRS is not set in the session')
  script = 'import gi; gi.require_version("Gio", "2.0"); ' \
           'from gi.repository import Gio; ' \
           "print(Gio.DesktopAppInfo.new(\"#{app_id}.desktop\").get_filename())"
  $vm.execute_successfully(
    "env XDG_DATA_DIRS='#{xdg_data_dirs}' python3 -c '#{script}'",
    user: LIVE_USER
  ).stdout.chomp
end

Then /^the (.+) Flatpak's own launcher hides its discovery launcher$/ do |app_id|
  assert_equal(
    "/home/#{LIVE_USER}/.local/share/flatpak/exports/share/applications/" \
    "#{app_id}.desktop",
    launcher_used_for(app_id)
  )
end

Then /^the discovery launcher for (.+) is used$/ do |app_id|
  assert_equal(
    "#{SUGGESTED_FLATPAK_APPS_LAUNCHERS_DIR}/#{app_id}.desktop",
    launcher_used_for(app_id)
  )
end
