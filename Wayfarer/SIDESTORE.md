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

If using this offline kit, extract the ZIP in Files. Open **SideStore → My Apps → +** and select `Wayfarer-0.1.2-unsigned.ipa`. SideStore signs and installs it. This is version 0.1.2, build 4. To update, use the same SideStore account and install over the existing Wayfarer app.

## 5. Pair Wayfarer with your iPhone

Wayfarer needs its own one-time pairing, separate from SideStore. Keep LocalDevVPN connected.

1. Complete Wayfarer’s introduction. Allow **Local Network** access, then open **Device Setup → Pair This iPhone**.
2. Open **Settings → Privacy & Security → Developer Mode**. Leave Developer Mode enabled and return to Wayfarer.
3. Tap **Begin Pairing**. Switch back to Settings, choose **Pair with Wayfarer**, and enter Wayfarer’s six-digit code.
4. Return to Wayfarer and wait for pairing to finish.

To stay at a place, choose it and tap **Set Location**. To move along a route, tap **Plan Route**, choose **Walking, Driving or Cycling**, preview the route and start it. Keep LocalDevVPN connected. When finished, tap **Stop & Restore** and wait for confirmation.

**Build 4 controls:** tap the **Wayfarer connection status at the top left** for Device Setup. The **top bookmark** opens favourites, history and **Saved Routes**. **Movement** opens Draw Route, Import GPX and Joystick. The **map button** beside the location arrow switches map styles. Use the location or route chevron to give the map more space. Route details collapse automatically when movement starts; session status and Stop & Restore stay available.

**Live speed and ETA:** expand route details and adjust the Speed slider while moving or paused. The selected travel mode limits the slider and displays its maximum. Speed changes recalculate ETA; actual movement can slow at bends and arrival. Expand the Dynamic Island activity to read estimated arrival and time remaining. Paused/reconnecting states withhold ETA. iOS controls the activity layout.

**Saved routes:** tap the small bookmark beside Start in a route preview and enter a name. Load it from **top bookmark → Saved Routes**; the travel mode and speed are restored, and movement starts only when you tap Start. Swipe for Rename or Delete. Backups include routes and supported settings. Older backups can still be restored, replacing the route library with an empty one.

For dark mode, open the **sliders button (Settings) → Appearance → Theme → Dark**. Choose **Light** or **Auto** to follow your iPhone’s appearance. Action haptics are suppressed with Reduce Motion. Tap a selected place’s name or copy icon to copy it.

## 6. Set up automatic refresh

Free Apple Accounts need a refresh before seven days. Keep SideStore’s expiry alerts enabled.

[Add Refresh Shortcut](https://lovie97.github.io/wayfarer/shortcuts/Refresh%20Apps%20with%20VPN.shortcut). The offline kit also includes `Refresh Apps with VPN.shortcut`. **12:00 PM (noon) is already included.** Confirm Daily and enable it once after adding.

The shortcut connects LocalDevVPN, waits 5 seconds, runs SideStore’s **Refresh All Apps**, disconnects the VPN, then shows a success notification.

**Wi-Fi is required. Run only while Wayfarer is idle.** Disconnecting the VPN interrupts location sessions.

1. **Add it and select the VPN.** Open the shortcut file, choose **LocalDevVPN for both setup questions**, then confirm **Add Shortcut**. If no questions appear, edit the shortcut and select LocalDevVPN in both **Set VPN** actions.
2. **Check SideStore.** If the third action is missing or does not find your app, replace it with your installed **SideStore → Refresh All Apps** action. Keep it between **Wait** and **Disconnect VPN**.
3. **Enable daily refresh.** Return to Shortcuts’ main screen and open **Automation → Refresh Apps with VPN**. Check **12:00 PM** and **Daily**, choose **Run Immediately** if shown, and enable it. If the automation is missing, see Help below.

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

**The refresh action is missing:** open SideStore once. Replace the third action with your installed **SideStore → Refresh All Apps**, keeping it between **Wait** and **Disconnect VPN**.

**Refresh fails:** the VPN may stay connected; disconnect it manually when finished. Unlock the phone, check Wi-Fi and SideStore sign-in, then retry while Wayfarer is idle.

**It did not ask for a time:** noon is already in the file. Check the imported automation is set to **Daily** and enabled. You can change the time if Wayfarer is usually active at noon.

**No automation appeared:** leave the action editor using the back arrow. From Shortcuts’ main screen, open **Automation → +** (or **New Automation**) → **Time of Day**. Set **12:00 PM → Daily → Run Immediately → Next**, then select **Refresh Apps with VPN**. If your version places automation settings inside the shortcut, use **Edit → Automation**.

**The schedule does not run:** check it is enabled and allow requested permissions. If your version offers **Allow Running When Locked** under the shortcut’s privacy options, enable it. Also enable SideStore’s Background Refresh, iOS Background App Refresh and notifications. Allow Running When Locked does not override Apple’s device-unlock requirements. See [Apple’s automation guide](https://support.apple.com/guide/shortcuts/add-automations-apdfbdbd7123/ios).

**Updating Wayfarer:** save a backup, keep the existing app installed, and import the newer IPA through the same SideStore account. Finish an active location session with **Stop & Restore** before updating. The [installation page](https://lovie97.github.io/wayfarer/#help-updates) also links the Wayfarer source for future updates.

**App limits:** free accounts normally allow **three active sideloaded apps**, including SideStore, and **ten App IDs within seven days**. Removing an app does not immediately free an App ID registration. a-Shell mini and LocalDevVPN from the App Store do not use sideloaded-app slots. See the [SideStore FAQ](https://docs.sidestore.io/docs/faq).

**SideStore pairing-file errors:** follow its [pairing repair guide](https://docs.sidestore.io/docs/advanced/pairing-file). That repair can require a computer. Wayfarer’s pairing does not repair SideStore’s file.

## Downloads and source

[Wayfarer IPA](https://github.com/lovie97/wayfarer/releases/download/v0.1.2-build4/Wayfarer-0.1.2-unsigned.ipa) · [Offline kit, guide 14](https://github.com/lovie97/wayfarer/releases/download/v0.1.2-build4/Wayfarer-install-kit-14.zip) · [Versions and checksums](https://lovie97.github.io/wayfarer/versions.json) · [Validation record](https://github.com/lovie97/wayfarer/blob/main/Wayfarer/VALIDATION.md).

The setup command uses pinned siboot 2.1.0. [Review its source](https://github.com/FrizzleM/siboot/tree/8ef2e212193fe3d20e79e58c0f7a73be93ce2b32/ashell). Guide revision 14, checked 4 December 2026.
