## Toolbox for Windows

Download `Toolbox-Setup.exe` above, run it and follow the instructions – the
installation runs in the user profile without administrator rights.

Because the installer is not signed, Windows SmartScreen may show a warning on
the first launch. **More info → Run anyway** starts the app.

### New in 3.9.11

- **No functional changes on Windows:** the tools, water tracker, Wi-Fi sync,
  Microsoft Store version and wake-on-LAN behave as in 3.9.10. The new
  keep-awake menu bar symbol exists only in the Mac app.

### New in 3.9.10

- **Linux setup hint corrected:** the Linux SSH hint no longer shows the macOS
  sudoers example.
- **SSH login method:** changing the login method without a new password or key
  now asks for one instead of keeping the old secret.
- **No other functional changes on Windows:** the tools, water tracker, Wi-Fi
  sync, Microsoft Store version and wake-on-LAN behave as in 3.9.9.

### New in 3.9.9

- **Correct macOS shutdown path in the SSH hint:** the example sudoers rule in
  the SSH dialog now names `/sbin/shutdown` instead of `/usr/bin/shutdown`, the
  real path of `shutdown` on macOS. The hint is translated into German, English,
  Spanish and French.
- **No other functional changes on Windows:** the tools, water tracker, Wi-Fi
  sync, Microsoft Store version and wake-on-LAN behave as in 3.9.8.

### New in 3.9.8

- **No functional changes on Windows:** the tools, water tracker, Wi-Fi sync,
  Microsoft Store version and wake-on-LAN behave as in 3.9.7. The keep-awake
  fix for a closed Mac lid does not affect the Windows app.

### New in 3.9.7

- **Correct macOS shutdown path in the SSH hint:** the example sudoers rule in
  the SSH dialog now names `/sbin/shutdown` instead of `/usr/bin/shutdown`, the
  real path of `shutdown` on macOS. The hint is translated into German, English,
  Spanish and French.
- **No other functional changes on Windows:** the tools, water tracker, Wi-Fi
  sync, Microsoft Store version and wake-on-LAN behave as in 3.9.6.

### New in 3.9.6

- **MAC address help in the add dialog:** the “Add device” dialog now shows
  where to find the MAC address on a Mac and on Windows, including the menu path
  and the terminal command. This hint is translated into German, English,
  Spanish and French.
- **Clearer setup hints:** the add dialog and the SSH dialog now mark the SSH
  steps as “Only needed for shutdown” and say that Wake-on-LAN needs no SSH
  setup. The connection error help lists quick checks, the exact OpenSSH Server
  commands for Windows and Remote Login for Mac.
- **iPhone and iPad layout fix:** the “Add device” sheet in the iPhone and iPad
  app now places “Cancel” and “Add” at the same height as the navigation title.

### New in 3.9.5

- **Two-tap shutdown instead of a confirmation dialog:** tapping “Shut down”
  no longer opens a confirmation dialog. The button stays active and its label
  changes smoothly to “Confirm”. A second tap within two seconds shuts the
  device down with the usual animation. Without a second tap the label returns
  to “Shut down” after about two seconds, so a new attempt needs two taps again.
  The label is translated into German, English, Spanish and French.
- **Wake unchanged:** “Wake” still starts with one tap. The disabled “Shut
  down” button without SSH access and the SSH setup button stay as they are.

### New in 3.9.4

- **Broadcast address in the gear settings:** the gear button of each saved device now opens a “Broadcast address” field that is filled with the current value (default `255.255.255.255`). You can change it per device and save it; waking uses the new value. An empty field resets the device to the default. An invalid value shows a clear IPv4 error.
- **Setup hints in the add dialog:** the “Add device” dialog now explains what
  the target device needs for shutdown and wake: OpenSSH Server on Windows,
  Remote Login and a passwordless shutdown rule on a Mac, correct host/IP and
  port, and a user name with password or key. The SSH dialog shows the matching
  steps and commands for the selected system.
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
  visible. A plus button at the top right opens it as a dialog. The dialog
  keeps all fields (name, MAC address with automatic hyphen formatting,
  optional broadcast address) plus Add and Cancel. After adding, the dialog
  closes and the new device appears in the list. Cancel closes the dialog
  without saving.
- **No other functional changes on Windows:** the tools, water tracker, SSH
  shutdown, Wi-Fi sync and the wake animation behave as in 3.9.2.

### New in 3.9.2

- **No functional changes on Windows:** the app is identical to 3.9.1. This
  release fixes the shutdown button layout and the SSH hint on iPhone, iPad
  and Mac.

### New in 3.9.1

- **Animated confirmation for wake and shutdown:** clicking “Wake” or “Shut down”
  no longer shows a success toast. The button shrinks, shows a spinner while a
  shutdown runs, then a checkmark pops in for about a second and the normal label
  returns. Failures show an X on the button and the error message as a toast.
  Reduce Motion is respected.
- **Shutdown keeps its confirmation:** the “Shut down” question still asks before
  a device shuts down; only the success message after it is replaced by the
  animation.
- **No other functional changes on Windows:** the tools, water tracker, installer
  update check, Wi-Fi sync and the Microsoft Store version behave as in 3.9.0.

### New in 3.9.0

- **Shut down Wake-on-LAN devices over SSH:** every saved device now has a
  “Shut down” button. It asks for confirmation, shows a progress state and
  reports success or a clear error. Devices without SSH access keep the
  button disabled with a hint.
- **SSH settings per device:** enter host name or IP address, port, user name
  and either a password or an unencrypted Ed25519 key in OpenSSH format, plus
  the target system (Windows, macOS or Linux). The dialog shows the command
  that runs and what the target device needs.
- **Encrypted secrets:** passwords and keys are encrypted with Windows DPAPI
  and stored separately, never in plain text in `data.json`. Deleting a device
  removes its saved secret.
- **Wake-on-LAN unchanged:** waking devices and the MAC address formatting
  work as in 3.8.1.

### New in 3.8.1

- **No functional changes on Windows:** the app is identical to 3.8.0. This
  release only fixes the MAC address field on iPhone, iPad and Mac.

### New in 3.8.0

- **Automatic MAC address formatting in Wake-on-LAN:** the MAC address field
  now formats while typing. Hex pairs are separated with a hyphen
  (`AA-BB-CC-DD-EE-FF`), addresses pasted with colons, dots or as 12 hex
  digits are converted to the same format, and the caret stays in place when
  editing in the middle. Validation, saving and loading work as before.
- **No other functional changes on Windows:** the tools, water tracker,
  installer update check, Wi-Fi sync and the Microsoft Store version behave as
  in 3.7.9.

### New in 3.7.9

- **Wake-on-LAN:** wake devices in the local network with a magic packet.
  Save devices with a name, MAC address and an optional broadcast address;
  saved devices persist across restarts, and each wake attempt shows its
  result.
- **No other functional changes on Windows:** the tools, water tracker,
  installer update check, Wi-Fi sync and the Microsoft Store version behave as
  in 3.7.8.

### New in 3.7.8

- **Corrected developer and copyright details:** Windows file properties, Apps &
  Features and the Microsoft Store listing now show **NHoartApps** instead of an
  incorrect personal name.
- **No functional changes on Windows:** the tools, water tracker, installer
  update check, Wi-Fi sync and the Microsoft Store version behave as in 3.7.7.

### New in 3.7.7

- **Correct French day label at zero:** on the History tab the day label now
  reads “0 sur 0 jour” instead of “0 sur 0 jours”, because French uses the
  singular for zero. The numbers themselves are unchanged.
- **No other functional changes on Windows:** the tools, water tracker,
  installer update check, Wi-Fi sync and the Microsoft Store version behave as
  in 3.7.6.

### New in 3.7.6

- **Skipped days no longer count in the water statistics:** the average, the
  number of days the goal was reached and the day list on the History tab now
  use only days on which water was actually logged. A day without an entry
  therefore no longer lowers the average or counts as a missed goal; the chart
  still spans the last 30 days.
- **Clear history when nothing was logged:** instead of 30 rows with 0 ml, the
  day list now shows “No entries yet.”
- **No other functional changes on Windows:** the tools, water tracker,
  installer update check, Wi-Fi sync and the Microsoft Store version behave as
  in 3.7.5.

### New in 3.7.5

- **No more unexpected counter resets when syncing:** the counter value and the
  automatic count speed now carry separate change times. Changing only the speed
  on the Windows PC therefore no longer makes its older count look newer, so it
  can no longer overwrite a newer count from the Mac or iPhone during the next
  sync – and the other way round.
- **Water from the Apple widget or Siri arrives immediately:** while the updated
  iPhone, iPad or Mac app is running, entries made in its widget or via Siri are
  now passed on to the Windows PC right away instead of waiting for another
  change.
- **Auto count keeps running on a speed update:** when only the automatic speed
  arrives from another device, a running auto count continues at the new speed.
  A newer counter value from another device still stops it.
- **No other functional changes on Windows:** the tools, water tracker, installer
  update check and Wi-Fi sync behave as in 3.7.4.

### New in 3.7.4

- **No more unexpected water amounts when syncing:** amounts and sizes (glass,
  bottle, daily goal) now carry separate change times. Changing a size on the
  Windows PC therefore no longer makes its older water level look newer, so it
  can no longer overwrite amounts logged on the Mac or iPhone during the next
  sync – and the other way round.
- **Undo stays with its day:** the water tracker only syncs the undo history of
  the current day.
- **No other functional changes on Windows:** the tools, the installer update
  check and the Wi-Fi sync behave as in 3.7.3.

### New in 3.7.2

- **Updated brand header:** the title bar now shows the Toolbox app icon at the
  same size as the macOS sidebar, together with the app name and the localized
  subtitle (“Everyday tools”, “Alltagswerkzeuge”, “Herramientas diarias”,
  “Outils du quotidien”).
- **Microsoft Store version:** Settings no longer contain an Updates section.
  The Microsoft Store keeps Toolbox up to date automatically.
- **Installer version:** no functional change; the GitHub update check remains
  in Settings, and the tools and the Wi-Fi sync work exactly as before.

### New in 3.7.1

- **No functional changes on Windows:** the app is identical to 3.7.0 and keeps
  the system language support with English fallback. This release only fixes
  the labels in the Apple water widget.

### Windows: updating from 3.1.x

Windows versions before 3.2.0 do not contain the updater yet. Once, download
`Toolbox-Setup.exe` above, close Toolbox and run the installer over the existing
installation – uninstalling is not necessary, the data is preserved. From 3.2.0
on the auto-update takes over and offers the newest release automatically.

### Sync with Mac and iPhone

The Windows app uses the same sync over the local Wi-Fi network as the Apple app.
Enter the same name on all devices in Settings under **Local network**; without a
name the sync is off. Only devices with this name connect. Mac, iPhone and
Windows PC can be connected at the same time; changes are also passed on through
a third device that acts as a bridge.

There is no server and no account; the data stays on the devices.
