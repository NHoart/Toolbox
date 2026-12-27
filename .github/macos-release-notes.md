## Toolbox for macOS

### Installation

1. Open `Toolbox.dmg` and drag `Toolbox` into the **Applications** folder.
2. Launch the app once. Because it is not signed with an Apple Developer
   certificate and not notarized, macOS blocks the first launch:
   - **Right-click** (or Control-click) `Toolbox` → **Open** → choose **Open**
     again in the dialog, or
   - **System Settings → Privacy & Security** → click **Open Anyway** below
     “Toolbox was blocked”, or
   - in Terminal: `xattr -dr com.apple.quarantine /Applications/Toolbox.app`

### New in 3.9.11

- **Keep-awake symbol in the menu bar:** while “Keep awake” is active, a
  crescent-moon symbol appears in the macOS menu bar. It disappears again when
  keep-awake is off. The symbol also appears at launch when keep-awake is
  already active.
- **Quick menu:** clicking the symbol shows the status (“Keep awake active”), a
  switch to turn keep-awake on or off right away, and entries to open Toolbox
  and the settings. The menu and the switch in the app share the same state, so
  they always match.
- **No other functional changes on macOS:** the tools, water tracker, sync,
  widget, Siri shortcuts, Wake-on-LAN and the keep-awake power logic behave as
  in 3.9.10. Other tools get no menu bar symbols.

### New in 3.9.10

- **Consistent “Copied” confirmation in the error popup:** the “Command failed”
  info popup now shows the Mac setup command with the same copy button and
  short “Copied” confirmation as the SSH dialog and the setup hints. The popup
  stays open after a tap, so the confirmation is visible, and the copied text
  is exactly the command shown.
- **Keep-awake switch cleanup:** if the reset after a reboot fails or an active
  `disablesleep 1` has no stored state, Toolbox keeps or takes over the state
  so quitting the app restores normal sleep. The page now says that a Mac
  password is needed once and that quitting Toolbox restores normal sleep.
- **First-use Wake-on-LAN hints:** the empty list points to the plus button at
  the top right, the add form shows the default broadcast address, the SSH
  dialog no longer repeats the shutdown-only hints, and the Wake-on-LAN screen
  no longer shows a permanent “Cancel” button on iPhone and iPad.
- **SSH login method and Linux hint:** changing the login method without a new
  password or key now asks for one instead of keeping the old secret. The Linux
  setup hint no longer shows the macOS sudoers example.
- **German Sharing hint:** German hints now name “Remote Login (Entfernte
  Anmeldung)”.
- **No other functional changes on macOS:** the tools, water tracker, sync,
  widget, Siri shortcuts and Wake-on-LAN behave as in 3.9.9.

### New in 3.9.9

- **Correct macOS shutdown path in the SSH hints:** the passwordless rule for
  `/etc/sudoers.d/toolbox` now names `/sbin/shutdown`, the real path of
  `shutdown` on macOS. The example rule has no arguments, so `-h now` is allowed
  as well. The hints are translated into German, English, Spanish and French.
- **Copyable Mac setup command:** the SSH settings dialog, the add-device form
  and the “Command failed” info popup show the full Terminal command for a Mac
  with a copy button and a short “Copied” confirmation. The text says to run the
  command in Terminal on the Mac and enter the Mac password once. The command
  and copy button appear only when macOS is the selected target.
- **Documented in the README:** the README now explains how to set up shutdown
  over SSH on a Mac and on Windows, including the copyable Mac command.
- **No other functional changes on macOS:** the keep-awake switch, tools, water
  tracker, sync, widget, Siri shortcuts and wake-on-LAN behave as in 3.9.8.

### New in 3.9.8

- **Keep-awake switch works again on macOS 27:** turning the switch on now
  writes the correct lid sleep value, and turning it off restores normal sleep.
  Before, the switch wrote the opposite value, so the system state never
  matched and the app showed an error.
- **Reliable first-time approval:** the one-time administrator approval for the
  passwordless rule now uses the standard system admin dialog from
  `osascript` instead of a deprecated API. The rule still allows only the two
  exact `pmset` commands for `disablesleep 1` and `disablesleep 0`.
- **Normal sleep restored on quit and after a reboot:** quitting the app or
  starting it after a reboot now sets `disablesleep 0`, including the fallback
  path when the passwordless rule is missing.
- **Clearer error messages:** a failed change now shows the status code and
  technical detail in the red message.
- **No other functional changes on macOS:** the tools, water tracker, sync,
  widget, Siri shortcuts and wake-on-LAN behave as in 3.9.7.

### New in 3.9.7

- **Correct macOS shutdown path in the SSH hints:** the passwordless rule for
  `/etc/sudoers.d/toolbox` now names `/sbin/shutdown`, the real path of
  `shutdown` on macOS. The example rule has no arguments, so `-h now` is allowed
  as well. The hints are translated into German, English, Spanish and French.
- **Copyable Mac setup command:** the SSH settings dialog, the add-device form
  and the “Command failed” info popup now show the full Terminal command for a
  Mac with a copy button and a short “Copied” confirmation. The text says to
  run the command in Terminal on the Mac and enter the Mac password once. The
  command and copy button appear only when macOS is the selected target.
- **No other functional changes on macOS:** the tools, water tracker, sync,
  widget, Siri shortcuts and wake-on-LAN behave as in 3.9.6.

### New in 3.9.6

- **Add device buttons aligned on iPhone and iPad:** in the Wake-on-LAN “Add
  device” sheet, “Cancel” on the left and “Add” on the right now sit at the same
  height as the navigation title and back button at the top of the screen. The
  title stays centered, and the buttons stay on one line at all text sizes.
- **MAC address help in the add form:** the “Add device” form now shows where to
  find the MAC address on a Mac and on Windows, including the menu path and the
  terminal command. This hint is translated into German, English, Spanish and
  French.
- **Clearer setup hints:** the add form and the SSH settings now mark the SSH
  steps as “Only needed for shutdown” and say that Wake-on-LAN needs no SSH
  setup. The connection error help lists quick checks, the exact OpenSSH Server
  commands for Windows and Remote Login for Mac.

### New in 3.9.5

- **Two-tap shutdown instead of a confirmation dialog:** tapping “Shut down”
  no longer opens a dialog. The button stays active and its label changes
  smoothly to “Confirm”. A second tap within two seconds shuts the device down
  with the usual animation. Without a second tap the label returns to “Shut
  down” after about two seconds, so a new attempt needs two taps again. The
  label is translated into German, English, Spanish and French.
- **Wake unchanged:** “Wake” still starts with one tap. The disabled “Shut
  down” button without SSH access and the “Set up SSH access” button stay as
  they are.

### New in 3.9.4

- **Broadcast address in the gear settings:** the gear button of each saved device now opens a “Broadcast address” field that is filled with the current value (default `255.255.255.255`). You can change it per device and save it; waking uses the new value. An empty field resets the device to the default. An invalid value shows a clear IPv4 error.
- **Setup hints in the add form:** the “Add device” sheet now explains what the
  target device needs for shutdown and wake: OpenSSH Server on Windows, Remote
  Login and a passwordless shutdown rule on a Mac, correct host/IP and port, and
  a user name with password or key. The SSH settings show the matching steps and
  commands for the selected system.
- **Info button for errors:** when wake or shutdown fails, an info symbol (i)
  appears next to the error message. A click opens a popup that explains what to
  check: connection failed or timed out, connection refused, login failed,
  command or permission failed, plus a general hint. The popup closes with
  “Okay”.
- **Refined action animation:** the label of the Wake and Shut down buttons
  narrows smoothly while it shrinks. The checkmark and X still appear as before.
- **Localized in German, English, Spanish and French:** all new hints and help
  texts are translated. The plus button, MAC address formatting, SSH setup and
  wake-on-LAN work as before.

### New in 3.9.3

- **Add device behind a plus button:** the Wake-on-LAN add form no longer stays
  visible. A plus button at the top right opens it as a sheet on iPhone, iPad
  and Mac. The sheet keeps all fields (name, MAC address with automatic
  hyphen formatting, optional broadcast address) plus Add and Cancel. After
  adding, the sheet closes and the new device appears in the list. Cancel
  closes the sheet without saving.
- **No other functional changes on macOS:** the tools, water tracker, sync,
  widget, Siri shortcuts, SSH shutdown and the wake animation behave as in
  3.9.2.

### New in 3.9.2

- **Clear SSH hint for shutdown:** a device without SSH access now shows a visible
  “Set up SSH access” button below its disabled “Shut down” button. The gear
  button still opens the same settings. Devices with saved SSH access are
  unchanged.
- **Shutdown button fits on iPhone:** the Wake and Shut down buttons now have
  their own row with the full device width. The label wraps or scales with
  larger text sizes (Dynamic Type), and the buttons stack vertically at
  accessibility text sizes, so “Shut down” is fully readable on small iPhones.
  The checkmark animation is unchanged.
- **No other functional changes on macOS:** the tools, water tracker, sync,
  widget and Siri shortcuts behave as in 3.9.1.

### New in 3.9.1

- **Animated confirmation for wake and shutdown:** tapping “Wake” or “Shut down”
  no longer opens an “OK” dialog. The button shrinks, a checkmark pops in for
  about a second and then the normal label returns. On iPhone and iPad a haptic
  confirms success. If a wake or shutdown fails, the button briefly shows an X
  and the error message appears inline. Reduce Motion is respected.
- **Shutdown keeps its confirmation:** the “Shut down” prompt still asks before
  a device shuts down; only the success message after it is replaced by the
  animation.
- **No other functional changes on macOS:** the tools, water tracker, sync,
  widget and Siri shortcuts behave as in 3.9.0.

### New in 3.9.0

- **Shut down Wake-on-LAN devices over SSH:** every saved device now has a
  “Shut down” button on Mac, iPhone and iPad. It asks for confirmation, shows
  a progress state and reports success or a clear error. Devices without SSH
  access keep the button disabled with a hint.
- **SSH settings per device:** enter host name or IP address, port, user name
  and either a password or an unencrypted Ed25519 key in OpenSSH format, plus
  the target system (Windows, macOS or Linux). Toolbox explains the required
  command and target setup in the settings.
- **Secrets in the Keychain:** passwords and keys are stored in the macOS and
  iOS Keychain, never in the app's preferences. Deleting a device deletes its
  entry.
- **Wake-on-LAN unchanged:** waking devices, the MAC address formatting and
  the keyboard fix from 3.8.1 work as before.

### New in 3.8.1

- **Keyboard stays open in the MAC address field:** on iPhone and iPad the
  keyboard no longer closes after each typed character. The field keeps its
  focus while typing, formats the address as `AA-BB-CC-DD-EE-FF` and keeps
  the caret in place, including edits in the middle.
- **Stable caret on the Mac:** the MAC address field on the Mac also keeps the
  caret in place while the address is formatted.
- **No other functional changes on macOS:** the tools, water tracker, sync,
  widget and Siri shortcuts behave as in 3.8.0.

### New in 3.8.0

- **Automatic MAC address formatting in Wake-on-LAN:** the MAC address field
  now formats while typing. Hex pairs are separated with a hyphen
  (`AA-BB-CC-DD-EE-FF`), addresses pasted with colons, dots or as 12 hex
  digits are converted to the same format, and the caret stays in place when
  editing in the middle. Validation, saving and loading work as before.
- **No other functional changes on macOS:** the tools, water tracker, sync,
  widget and Siri shortcuts behave as in 3.7.9.

### New in 3.7.9

- **Wake-on-LAN:** wake devices in the local network with a magic packet.
  Save devices with a name, MAC address and an optional broadcast address;
  saved devices persist across restarts, and each wake attempt shows its
  result.
- **Keep awake with the lid closed:** a new switch keeps the Mac awake when the
  lid is closed. The first toggle asks once for administrator approval and
  installs a narrow rule only for `pmset disablesleep 1` and `0`; later toggles
  work without a password, also after app restarts. Normal sleep returns when
  switched off, on quit and after a reboot.
- **No other functional changes on macOS:** the tools, water tracker, sync,
  widget and Siri shortcuts behave as in 3.7.8.

### New in 3.7.8

- **Corrected developer and copyright details on Windows:** the Microsoft Store
  listing and the Windows package now credit **NHoartApps** instead of an
  incorrect personal name.
- **No functional changes on macOS:** the tools, water tracker, sync, widget and
  Siri shortcuts behave exactly as in 3.7.7.

### New in 3.7.7

- **Correct French day label at zero:** the History statistics now read
  “0 sur 0 jour” instead of “0 sur 0 jours”, because French uses the singular
  for zero. The numbers themselves are unchanged.
- **No other functional changes on macOS:** the tools, water tracker, sync,
  widget and Siri shortcuts behave as in 3.7.6.

### New in 3.7.6

- **Skipped days no longer count in the water statistics:** the average, the
  number of days the goal was reached and the day list now use only days on
  which water was actually logged. A day without an entry therefore no longer
  lowers the average or counts as a missed goal; the chart still spans the last
  30 days.
- **Clear history when nothing was logged:** instead of 30 rows with 0 ml, the
  day list now shows “No entries yet.”
- **No other functional changes on macOS:** the tools, sync, widget and Siri
  shortcuts behave as in 3.7.5.

### New in 3.7.5

- **No more unexpected counter resets when syncing:** the counter value and the
  automatic count speed now carry separate change times. Changing only the speed
  on one device therefore no longer makes its older count look newer, so it can
  no longer overwrite a newer count from another device during the next sync.
- **Widget and Siri entries reach the other devices immediately:** water logged
  from the widget or via Siri while the app is running is now forwarded to the
  running app and synced right away instead of waiting for the next change.
- **Auto count keeps running on a speed update:** when only the automatic speed
  arrives from another device, a running auto count continues at the new speed.
  A newer counter value from another device still stops it.
- **No other functional changes on macOS:** the tools, water tracker, widget and
  Siri shortcuts behave as in 3.7.4.

### New in 3.7.4

- **No more unexpected water amounts when syncing:** amounts and sizes (glass,
  bottle, daily goal) now carry separate change times. Changing a size on one
  device therefore no longer makes its older water level look newer, so it can
  no longer overwrite amounts logged on another device during the next sync.
- **Undo stays with its day:** the water tracker only syncs the undo history of
  the current day; yesterday's entries can no longer appear in today's undo
  list.
- **No other functional changes on macOS:** the tools, widget and Siri shortcuts
  behave as in 3.7.2.

### New in 3.7.2

- **The real app icon in the sidebar:** the header now shows the Toolbox app
  icon instead of the old water-drop badge, so it matches the icon in the Dock,
  the Finder and the app switcher.
- **No other functional changes on macOS:** the tools, sync and widget behave
  exactly as in 3.7.1.

### New in 3.7.1

- **Widget labels fixed:** the two buttons in the water widget now show
  “Glass” and “Bottle” again instead of a raw debug string, so the medium
  widget is readable at a glance.
- **Localized labels:** the buttons follow the app language – “Glas” and
  “Flasche” in German, “Vaso” and “Botella” in Spanish, “Verre” and
  “Bouteille” in French – and fall back to English for unsupported languages.

### Updating from an older version

Versions **before 2.0.3** (for example 1.3.0 or 2.0.2) cannot install this
update automatically – the built-in updater stalls after the download. In that
case install the DMG manually once following the steps above. From 2.0.3 on, one
click on “Install and Restart” is enough, and the app restarts itself.
