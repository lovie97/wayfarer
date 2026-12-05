# Install Wayfarer on your iPhone

Use the [phone-friendly guide](https://lovie97.github.io/wayfarer/) for buttons and copyable setup commands.

You need an iPhone running **iOS 27 or later**, Wi-Fi, your Apple Account and your iPhone passcode. This is a development preview. Installation of build 1 is user-confirmed; this update, pairing, location changes and restoration still need device verification.

**Already have working SideStore?** Connect Wi-Fi and LocalDevVPN, refresh SideStore itself, then skip to **4. Install Wayfarer**.

## 1. Get two free apps

- [Get a-Shell mini](https://apps.apple.com/app/a-shell-mini/id1543537943).
- [Get LocalDevVPN](https://apps.apple.com/app/localdevvpn/id6755608044).

Open **LocalDevVPN**, allow its VPN configuration, then tap **Connect**. Keep it connected throughout setup.

## 2. Start setup in a-Shell mini

Open the [setup step](https://lovie97.github.io/wayfarer/#setup-ashell) and tap **Copy setup command**. Open **a-Shell mini**, paste it and press **Return**.

For offline use, copy this entire command: `curl -fsSL https://raw.githubusercontent.com/FrizzleM/siboot/8ef2e212193fe3d20e79e58c0f7a73be93ce2b32/ashell/install.sh | SIBOOT_BASE=https://raw.githubusercontent.com/FrizzleM/siboot/8ef2e212193fe3d20e79e58c0f7a73be93ce2b32 sh`

**When Local Discovery or Local Network appears, tap Allow.** Wait for the setup screen to open. To open it again later, type `siboot` in a-Shell mini.

## 3. Install SideStore

1. In the setup screen, choose **Install → SideStore → Stable → Advanced → 0.7.0-alpha**.
2. Tap **Install SideStore 0.7.0-alpha**, then **Start pairing**.
3. Keep the small video playing. Open **Settings → Privacy & Security → Developer Mode → Pair with siboot**. Enter your passcode and the pairing code when asked.
4. Return to **a-Shell mini** and finish Apple Account sign-in. Keep it open until installation finishes.
5. Open **SideStore**, finish setup with the same Apple Account, then go to **My Apps** and tap SideStore’s days-remaining counter to refresh it.

Continue once SideStore refreshes successfully. If Developer Mode is missing or disabled, see the help below.

## 4. Install Wayfarer

Open the [installation page](https://lovie97.github.io/wayfarer/#install), tap **Install with SideStore**, confirm in SideStore, then open Wayfarer.

If using this offline kit, extract the ZIP in Files. Open **SideStore → My Apps → +** and select `Wayfarer-0.1.5-unsigned.ipa`. SideStore signs and installs it. This is version 0.1.5, build 7. To update, use the same SideStore account and install over the existing Wayfarer app.

## 5. Pair Wayfarer with your iPhone

Wayfarer needs its own one-time pairing, separate from SideStore. Keep LocalDevVPN connected.

1. Complete Wayfarer’s introduction. Allow **Local Network** access, then open **Device Setup → Pair This iPhone**.
2. Open **Settings → Privacy & Security → Developer Mode**. Leave Developer Mode enabled and return to Wayfarer.
3. Tap **Begin Pairing**. Switch back to Settings, choose **Pair with Wayfarer**, and enter Wayfarer’s six-digit code.
4. Return to Wayfarer and wait for pairing to finish.

To stay at a place, choose it and tap **Set Location**. To move along a route, tap **Plan Route**, choose **Walking, Driving or Cycling**, preview the route and start it. Keep LocalDevVPN connected. When finished, tap **Stop & Restore** and wait for confirmation.

**Build 5 route editor:** open **Movement → Draw Route** for a full-screen map. Choose Walking, Driving or Cycling. Points mode adds numbered pins; tap a pin to select it, then hold and drag it to edit. Undo/Redo revise whole strokes or edits; Clear can be undone. **Move map** enables panning and zooming, then **Draw** returns to editing. Freehand strokes continue near End. The +/− buttons work in either mode.

**Follow roads** is on by default. Use Route calculates roads/paths between 2–12 waypoints, including a selected destination. Freehand road matching samples up to 12 anchors. Preview the result before starting. If a road route is unavailable, adjust a point or turn Follow roads off for a direct line. Your draft is kept.

**Map during movement:** pinch, pan, rotation or any map touch releases camera following. Your zoom stays under your control. The location arrow follows again. Location and route chevrons give the map more space; travel modes are inset and appear only during planning.

**Joystick:** the compact corner pad leaves the map ahead visible. Joystick options above it include left/right placement, travel mode, maximum speed and direction-step buttons. Release the pad to stop steering; Stop & Restore stays in the session bar.

**Trip progress:** the system activity ring follows distance confirmed by the iPhone. It freezes without accepted movement while paused or reconnecting. Arrival fills the ring while location remains held until you stop. Expand the Dynamic Island activity for ETA/time remaining. iOS controls this activity layout.

**Refresh unlock action (experimental):** build 6 added **Wayfarer → Unlock to Refresh Apps**. In the user’s scheduled locked test, no Face ID/passcode prompt appeared and the phone remained locked. It is not a working locked-refresh fix on that device. Use unlocked refresh for now. The action changes no VPN, pairing or location state; future fixes can be delivered through the new updater.

**Connect VPN:** tap the shield at the top before starting. LocalDevVPN opens, requests connection and returns to Wayfarer. Complete any required setup there. The callback alone does not confirm a VPN/device connection; Wayfarer verifies the device handshake when a session starts. The shortcut is disabled during active/pending sessions. Missing LocalDevVPN shows an install link.

**Live speed and saved routes:** expand route details to change speed while moving or paused, within the selected travel mode limits. Save with the small bookmark beside Start, then load/rename/delete under **top bookmark → Saved Routes**. Loading previews a journey without starting it. **Use last location** sets a fixed place rather than resuming a route. Backups include saved routes; restoring an older backup replaces the route library with an empty one.

For appearance, open the **sliders button (Settings) → Appearance → Theme** and choose **Auto, Light or Dark**. The map button changes map style. Haptics respect Reduce Motion. The Wayfarer status header opens Device Setup.

## 6. Set up automatic refresh

Free Apple Accounts need a refresh before seven days. Keep SideStore’s expiry alerts enabled.

[Add Refresh Shortcut](https://lovie97.github.io/wayfarer/shortcuts/Refresh%20Apps%20with%20VPN.shortcut). The offline kit also includes `Refresh Apps with VPN.shortcut`. **12:00 PM (noon) is already included.** It can initially say **Automation is turned off**. Confirm Daily and enable it once after adding.

With the iPhone unlocked, the shortcut connects LocalDevVPN, waits 5 seconds, runs SideStore’s **Refresh All Apps**, disconnects the VPN, then shows a success notification.

**Wi-Fi is required. Run only while Wayfarer is idle.** Disconnecting the VPN interrupts location sessions.

1. **Add it and select the VPN.** Open the shortcut file, choose **LocalDevVPN for both setup questions**, then confirm **Add Shortcut**. If no questions appear, edit the shortcut and select LocalDevVPN in both **Set VPN** actions.
2. **Check SideStore.** If the Refresh All Apps action is missing or does not find your app, replace it with your installed **SideStore → Refresh All Apps** action. Keep it between **Wait** and **Disconnect VPN**.
3. **Enable daily refresh.** Return to Shortcuts’ main screen and open **Automation → Refresh Apps with VPN**. If the editor says **Automation is turned off**, tap the **blue arrow beside 12:00 PM**, turn the schedule on and confirm **Daily**. Choose **Run Immediately** if offered. Return to the editor and confirm the turned-off banner is gone. If the automation is missing, see Help below.

Finish any active location session, then run the shortcut once with your phone unlocked. Open SideStore if asked. A successful free-account refresh normally returns the expiry counters to about **7 days**.

This refreshes SideStore and all its active apps. Automatic renewal can still need an unlock, a working connection or renewed sign-in. Follow expiry alerts and refresh manually if needed. Installing new Wayfarer versions is separate.

## Only if you get stuck

**Developer Mode is missing or disabled:** while siboot waits to pair, check **Settings → Privacy & Security → Developer Mode**. Enable it, restart and confirm if asked. Reconnect LocalDevVPN, reopen a-Shell mini, type `siboot` and repeat step 3. If the toggle never appears, use [SideStore’s official setup fallback](https://docs.sidestore.io/docs/installation/install), which requires a computer. Fresh-device activation remains unverified here.

**iOS asks you to trust the developer:** use **Settings → General → VPN & Device Management** and follow its trust prompts.

**SideStore 0.7.0-alpha is not in the list:** it is under **Stable → Advanced**, despite its alpha name. If the list cannot load, use [this fixed IPA link](https://github.com/SideStore/SideStore/releases/download/0.7.0-alpha/SideStore.ipa). In siboot, choose **Custom .ipa → Paste a download link**, paste the URL and tap **Get**. Keep **Set up as SideStore** enabled. If a file picker says the file is not an IPA, try the named version-picker path in step 3.

**SideStore sign-in fails or shows 503:** use the named **0.7.0-alpha** build. Complete sign-in before installing Wayfarer. A 503 alone does not mean you should remove developer profiles or revoke certificates. See [SideStore troubleshooting](https://github.com/SideStore/SideStore-Docs/blob/main/docs/troubleshooting/common-issues.mdx).

**Wayfarer shows pairing saved, but Start fails:** keep LocalDevVPN connected and Local Network access enabled for Wayfarer. Open **Device Setup → Pair This iPhone Again** and repeat step 5. From an interrupted session, tap **Open Device Setup**. Return to restore or resume afterward. Do not import SideStore’s pairing file into Wayfarer.

**Safari downloaded the shortcut:** open `Refresh Apps with VPN.shortcut` from **Downloads or Files**, then confirm in Shortcuts.

**VPN is not selected:** edit the shortcut and choose **LocalDevVPN** in both **Set VPN** actions: Connect at the start and Disconnect after the refresh.

**The refresh action is missing:** open SideStore once. Replace the Refresh All Apps action with your installed **SideStore → Refresh All Apps**, keeping it between **Wait** and **Disconnect VPN**.

**Refresh fails:** the VPN may stay connected; disconnect it manually when finished. Unlock the phone, check Wi-Fi and SideStore sign-in, then retry while Wayfarer is idle.

**Automation is turned off:** the time imported, but the schedule still needs one-time activation. Tap the **blue arrow beside 12:00 PM**, turn it on, confirm **Daily** and choose **Run Immediately** if offered. Return and check the turned-off banner is gone. The download does not enable the schedule for you.

**It did not ask for a time:** noon is already in the file. Check the imported automation is set to **Daily** and enabled. You can change the time if Wayfarer is usually active at noon.

**No automation appeared:** leave the action editor using the back arrow. From Shortcuts’ main screen, open **Automation → +** (or **New Automation**) → **Time of Day**. Set **12:00 PM → Daily → Run Immediately → Next**, then select **Refresh Apps with VPN**. If your version places automation settings inside the shortcut, use **Edit → Automation**.

**It stops at Refresh All Apps while locked:** the timer can start even when SideStore cannot refresh. A missing Developer Disk Image under JIT Requirements is separate from ordinary refresh. The optional **Wayfarer → Unlock to Refresh Apps** action also showed no authentication prompt in the user’s scheduled locked test. Unlock and run manually for now; this remains unresolved. If the action is missing, update Wayfarer, open it once, then reopen Shortcuts. If authentication is cancelled or the run expires, unlock and run again. Check SideStore’s expiry counters after a test.

**The schedule does not run:** check it is enabled and allow requested permissions. If your version offers **Allow Running When Locked** under the shortcut’s privacy options, enable it. Also enable SideStore’s Background Refresh, iOS Background App Refresh and notifications. Allow Running When Locked does not override Apple’s device-unlock requirements. See [Apple’s automation guide](https://support.apple.com/guide/shortcuts/add-automations-apdfbdbd7123/ios).

**Updating Wayfarer (build 7 onward):** Wayfarer checks for published updates at most once a day when you open or return to it, including our preview releases. Use **Settings → Updates → Check for Updates** to check immediately. Tap **Update with SideStore**, then confirm signing/installation in SideStore. Keep Wi-Fi and LocalDevVPN connected. Installation is disabled while a location session is active, starting or interrupted; use **Stop & Restore** first. Automatic prompts wait until the main screen is available. If SideStore cannot open or an install package is missing, use **Open Update Guide** or **View Release**.

**One update to get the updater:** builds 6 and earlier miss our preview/build tags. Use the install button or import the current IPA once to get build 7; after that, future published versions can use the in-app button. Keep the existing app installed and use the same SideStore account to preserve data. Checks occur while Wayfarer is active; they are not push delivery while it is closed, and installation still needs confirmation in SideStore. Refresh renews signing rather than installing a new version.

**App limits:** free accounts normally allow **three active sideloaded apps**, including SideStore, and **ten App IDs within seven days**. Removing an app does not immediately free an App ID registration. a-Shell mini and LocalDevVPN from the App Store do not use sideloaded-app slots. See the [SideStore FAQ](https://docs.sidestore.io/docs/faq).

**SideStore pairing-file errors:** follow its [pairing repair guide](https://docs.sidestore.io/docs/advanced/pairing-file). That repair can require a computer. Wayfarer’s pairing does not repair SideStore’s file.

## Downloads and source

[Wayfarer IPA](https://github.com/lovie97/wayfarer/releases/download/v0.1.5-build7/Wayfarer-0.1.5-unsigned.ipa) · [Offline kit, guide 17](https://github.com/lovie97/wayfarer/releases/download/v0.1.5-build7/Wayfarer-install-kit-17.zip) · [Versions and checksums](https://lovie97.github.io/wayfarer/versions.json) · [Validation record](https://github.com/lovie97/wayfarer/blob/main/Wayfarer/VALIDATION.md).

The setup command uses pinned siboot 2.1.0. [Review its source](https://github.com/FrizzleM/siboot/tree/8ef2e212193fe3d20e79e58c0f7a73be93ce2b32/ashell). Guide revision 17, checked 5 December 2026.
