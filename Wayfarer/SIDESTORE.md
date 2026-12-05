# Install Wayfarer on an iPhone with SideStore

Open the [Wayfarer installation page](https://lovie97.github.io/wayfarer/) for the illustrated, phone-friendly version of this guide. **If SideStore already works on your iPhone, go straight to step 3.** You do not need Xcode or the Wayfarer source project to install the app.

Wayfarer runs on the iPhone. SideStore installs and refreshes it. LocalDevVPN provides the local connection used by both apps. Everyday use does not require a Mac companion or a Wayfarer server.

The from-scratch route below uses **Open Minis → siboot → SideInstaller → SideStore 0.7.0-alpha** on the iPhone, following the [Toke-n setup guide](https://lovie97.github.io/toke-n-install/). This bootstrap is experimental and has not been independently verified end to end for Wayfarer. In particular, a fresh phone without a Developer Mode toggle is an unresolved setup case. SideStore also offers an official computer-assisted route, described in step 8 as a fallback.

This is a **development preview**: 40 automated iOS, Rust and backend tests pass, but physical iOS 27 installation, pairing, location changes, restoration and background behavior have not yet been verified. These instructions describe the intended setup flow, not completed hardware acceptance.

## 1. Prepare your iPhone

You need:

- An iPhone running **iOS 27 or newer**, with a passcode.
- An Apple Account for signing. A free account can be used, subject to the limits in step 6.
- **Wi-Fi** for SideStore installation and refreshes. SideStore’s current guide says cellular alone is insufficient for these operations.
- [LocalDevVPN from the App Store](https://apps.apple.com/app/localdevvpn/id6755608044).
- For phones that already have Open Minis, keep version **1.16 or newer** installed with its existing data. Its maintainer reports that Open Minis is no longer available from the App Store.
- For a new phone without Open Minis, follow the [current official a-Shell bootstrap](https://github.com/FrizzleM/siboot/tree/main/ashell) to install SideInstaller, then continue with **Install SideStore through SideInstaller** below. The Minis command does not run in a-Shell.
- The [Wayfarer IPA](https://github.com/lovie97/wayfarer/releases/download/v0.1.0-build1/Wayfarer-0.1.0-unsigned.ipa), either by itself or inside the [installation kit](https://github.com/lovie97/wayfarer/releases/download/v0.1.0-build1/Wayfarer-install-kit-3.zip).

Install LocalDevVPN, open it, tap **Connect**, and allow its VPN configuration when iOS asks. Enter the iPhone passcode if requested. Keep LocalDevVPN connected when installing, updating or refreshing with SideStore and when using Wayfarer.

For fresh setup, open Minis and allow **Local Network** and **Notifications**. In Minis, open **Settings → Network → Local Discovery** and turn it on.

Open **iPhone Settings → Privacy & Security → Developer Mode**. Enable it, restart when prompted, then confirm after restarting. **If the toggle is missing, stop this bootstrap:** enabling it on a fresh phone through this route has not been verified. Step 8 provides SideStore’s official computer-assisted alternative.

## 2. Install SideStore on the iPhone

Skip this section if SideStore already works and can refresh itself. Do not replace a working installation just to follow this path.

**Install or update SideInstaller using an existing Open Minis installation:**

The earlier guide pinned SideInstaller 2.1.0, which predates an Apple sign-in 503 fix. The corrected command uses pinned Minis siboot 0.22.1 and official SideInstaller 2.4.1, retaining the signing store already in Minis. Use the same Apple Account. Keep Open Minis and its data while updating.

1. Keep Wi-Fi and LocalDevVPN connected. In Open Minis, open **terminal icon → Shell Terminal**.
2. Paste and run this command: `wget -qO /tmp/wayfarer-setup.sh https://lovie97.github.io/wayfarer/setup.sh && sh /tmp/wayfarer-setup.sh`
3. Follow the local setup prompts. The script downloads a pinned siboot installer and SideInstaller 2.4.1; checksums are checked before execution or installation. When pairing is ready, leave the silent player open as instructed.
4. Open **iPhone Settings → Privacy & Security → Developer Mode → Pair with siboot**. Enter the iPhone passcode and the pairing code locally when prompted.
5. Enter Apple Account details only in the setup tools on your own phone. Return to Minis and keep it open until SideInstaller finishes installing. Stop if any prompt proposes revoking an existing signing certificate.
6. If iOS requests developer trust, open **Settings → General → VPN & Device Management**, select the developer account and follow the trust prompts.

You can [review the setup script](https://lovie97.github.io/wayfarer/setup.sh) and [published checksums](https://lovie97.github.io/wayfarer/SHA256SUMS.txt) before running it. The installation website does not ask for Apple Account credentials.

**Install SideStore through SideInstaller:**

1. Open SideInstaller and use the **same Apple Account** used in the preceding setup. Confirm the team and keep LocalDevVPN connected.
2. Return to the [installation page](https://lovie97.github.io/wayfarer/) and tap **Install SideStore 0.7.0-alpha**. The supported link opens SideInstaller with the fixed official IPA. Confirm installation there. If the link does not open, download the [official 0.7.0-alpha IPA](https://github.com/SideStore/SideStore/releases/download/0.7.0-alpha/SideStore.ipa) and use SideInstaller’s custom IPA option.
3. If installation succeeds, continue to the first SideStore refresh below. If SideInstaller reports **error 7460**, use the local key handoff described next.

**Only for error 7460:**

1. Return to the Minis Shell Terminal on the same iPhone and run: `wget -qO /tmp/wayfarer-repair.sh https://lovie97.github.io/wayfarer/repair.sh && sh /tmp/wayfarer-repair.sh`
2. The helper opens a local page. Enter the Apple Account email used in both setup tools, then tap **Send key to SideInstaller**.
3. Confirm the signing-key import in SideInstaller, then retry the **Install SideStore 0.7.0-alpha** button.
4. If the key does not match, stop. Do not revoke existing certificates or delete installed apps as a workaround.

This repair transfers the existing signing key locally from the Minis signing store to SideInstaller. Do not share the transfer page, its URL, or signing files. The helper does not upload the key to the installation website. [Review the repair script](https://lovie97.github.io/wayfarer/repair.sh) and [handoff helper](https://lovie97.github.io/wayfarer/handoff.py).

**Complete SideStore’s first refresh:**

1. Open SideStore and finish its setup using the same Apple Account.
2. Keep Wi-Fi and LocalDevVPN connected. Open **My Apps** and refresh **SideStore itself before installing Wayfarer**, using its days-remaining control or refresh action.
3. Follow SideStore’s signing prompts without revoking an existing certificate to bypass an error. If SideStore returns to the Home Screen during its own refresh, wait briefly and reopen it.
4. Continue when SideStore can refresh itself successfully. With a free account, a renewed installation commonly shows **7 DAYS**.

**Free the temporary slot:** after SideStore successfully refreshes itself, hold SideInstaller on the Home Screen and choose **Remove App → Delete App**. Removing only its Home Screen icon does not free the slot. SideStore now handles installation and renewal. Keep SideInstaller until that self-refresh succeeds. Open Minis and LocalDevVPN installed through the App Store do not consume sideloaded-app slots. See step 6 for the limits.

## 3. Install Wayfarer entirely on the iPhone

**Quick route:** once SideStore can sign in and refresh itself, open the [installation page](https://lovie97.github.io/wayfarer/) on your iPhone and tap **Install with SideStore**. Confirm in SideStore; it downloads and signs the IPA directly. You can also tap **Add Wayfarer to SideStore for future updates** and confirm the source. Both use SideStore’s supported URL schemes and do not change its authentication settings.

**If SideStore sign-in returns error 503:** the install action cannot proceed until SideStore authentication works. The public website and Wayfarer cannot modify another app’s authentication settings. The official 0.7.0-alpha build resolved sign-in in the current user test. Use the pinned release linked above if starting fresh; a working installation does not need replacement. A custom installer is not required for the current route. The current manual recovery is described in [SideStore’s troubleshooting guide](https://github.com/SideStore/SideStore-Docs/blob/main/docs/troubleshooting/common-issues.mdx).

**Manual file-import fallback:**

1. Save the supplied IPA to the iPhone’s **Files** app. For a Safari download, use Downloads or **Share → Save to Files**. If you received `Wayfarer-install-kit-3.zip`, tap it in Files to extract it; use the IPA inside the extracted folder.
2. Join Wi-Fi and make sure **LocalDevVPN is connected**.
3. Open **SideStore → My Apps**.
4. Tap **+** (the add/sideload action), choose **Files** if offered, and select `Wayfarer-0.1.0-unsigned.ipa`.
5. Let SideStore finish signing and installing the app. “Unsigned” is expected: SideStore supplies the signing step using your Apple Account.
6. Open **Wayfarer** from the Home Screen. If iOS asks you to trust the developer, return to **Settings → General → VPN & Device Management** and follow its prompts.

Install this as a standalone SideStore app. LiveContainer is not part of this guide. Wayfarer occupies one active sideloaded-app slot; SideStore occupies another. LocalDevVPN installed from the App Store does not use a sideloaded-app slot.

## 4. Pair this iPhone inside Wayfarer

1. Keep Developer Mode enabled and LocalDevVPN connected. Use Wi-Fi for this first setup.
2. Open Wayfarer and complete the introduction. Anonymous usage sharing is optional and starts off.
3. Open **Device Setup → Pair This iPhone**. Allow **Local Network** access when asked. Allow notifications if you want to see the pairing-code notification while in Settings.
4. Read **Get Settings ready**. Open **Settings → Privacy & Security → Developer Mode**, then return to Wayfarer.
5. Tap **Begin Pairing** in Wayfarer. The timed attempt starts now.
6. Return to the Developer Mode screen in Settings and choose **Pair with Wayfarer** when it appears.
7. Enter the six-digit code displayed by Wayfarer. Its notification can help you read the code while switching apps.
8. Return to Wayfarer and wait for pairing to finish. The pairing record is stored in this iPhone’s device-only Keychain.

If a code expires, use **Try Pairing Again** and complete a new attempt. SideStore’s pairing file and Wayfarer’s pairing record are different: do not import a SideStore pairing file into Wayfarer.

## 5. Start and stop a location session

1. Keep LocalDevVPN connected. Open Wayfarer and search for a place, enter latitude and longitude, or tap the map.
2. For a fixed position, tap **Start Location**. For movement, select Walking, Driving or Cycling and preview a route. **Movement** also offers manual drawing, GPX import and joystick control.
3. Wait for the connection to become active. The intended effect is to change the location reported by iOS to location-consuming apps; it does not change your internet IP address.
4. When finished, choose **Stop & Restore** and confirm. Keep Wayfarer open until its restoration result is shown. Another app may need a fresh location sample before showing your real position.
5. If restoration is unconfirmed, reconnect LocalDevVPN and retry restoration. After an interruption, use Wayfarer’s recovery choices. Closing the app is not a confirmed restoration operation.

Wayfarer has its own guided cellular connection flow for everyday sessions. This does not remove SideStore’s Wi-Fi requirement for signing and refreshes. Background and screen-lock operation are subject to iOS execution limits.

## 6. Keep the apps working

With a free Apple Account, SideStore documents **seven-day app expiry**. Refresh **both SideStore and Wayfarer before their counters reach zero**.

1. Join Wi-Fi and connect LocalDevVPN.
2. If Wayfarer has an active location session, complete **Stop & Restore** before updating or refreshing the app.
3. Open **SideStore → My Apps** and refresh the apps, using their days-remaining controls or **Refresh All** where available.
4. Check that both expiry counters have renewed. Keep LocalDevVPN connected when returning to Wayfarer.

Free-account signing also has limits of **three active sideloaded apps, including SideStore**, and **ten App IDs registered within seven days**. These are separate limits. Removing an app does not immediately free an App ID registration; see the [SideStore FAQ](https://docs.sidestore.io/docs/faq).

For a new Wayfarer version, first save a backup from **Wayfarer → Settings → Backup & Restore**. Import the newer IPA through SideStore over the existing installation, using the same account and app identity. Do not delete the installed app as a routine update step.

## 7. If something goes wrong

**“Maximum number of installed apps using a free developer profile”:** iOS already counts three active sideloaded apps, including apps installed by other tools that may not appear in SideStore. If SideStore can successfully refresh itself, delete the temporary SideInstaller app using **Remove App → Delete App**, then retry Wayfarer. The displayed “10 App IDs Remaining” is a separate registration limit, not ten active app slots.

**SideInstaller fails its own Apple sign-in with HTTP 503:** the old 2.1.0 version predates the compatibility fix in 2.1.1. Use the corrected Minis command in step 2 to update to 2.4.1, retaining the existing Minis signing store. Installing a different SideStore IPA does not change SideInstaller’s authentication client. If SideStore already opens and refreshes itself, use it directly.

**SideStore cannot install or refresh:** verify Wi-Fi, LocalDevVPN, Apple Account sign-in, available active-app slots and App ID limits. Complete SideStore’s own first refresh if this is a new setup. Follow its [current troubleshooting guide](https://docs.sidestore.io/docs/troubleshooting/common-issues).

**SideStore reports an invalid pairing file:** follow the [SideStore pairing-file repair guide](https://docs.sidestore.io/docs/advanced/pairing-file). Repair may require iloader and a computer, particularly after an iOS update or device reset. Re-pairing in Wayfarer does not repair SideStore’s file.

**Wayfarer does not appear in the Developer Mode pairing screen:** make sure you tapped Begin Pairing, the attempt has not expired, LocalDevVPN is connected, and Local Network access is enabled for Wayfarer in Settings. Return to Wayfarer and retry.

**Wayfarer has pairing but cannot connect:** toggle LocalDevVPN off and on, return to Wayfarer, and use **Settings → Connection Health → Run Connection Check**. The check does not change your location. Follow any stale-pairing guidance shown by the app.

**The app expires or will not open:** use SideStore’s recovery instructions for your expiry/signing error. Preserve the installed app and its data where possible. Reinstallation after deleting the app is not a backup strategy.

**A location session fails or stops in the background:** reopen Wayfarer and use the offered recovery or restoration action. Capture a report from Connection Health if needed. This development build still needs real-device validation under the exact SideStore/iOS versions in use.

## 8. Optional official computer-assisted fallback

If you prefer SideStore’s official installation route, or the experimental phone bootstrap cannot proceed, use a supported Mac, Windows or Linux computer (or supported Chromebook), a USB cable, and [iloader](https://iloader.app). A computer may also be needed for a later SideStore pairing-file repair. Wayfarer’s own pairing still takes place on the iPhone.

On the computer:

1. Install iloader using the [official SideStore prerequisites](https://docs.sidestore.io/docs/installation/prerequisites). Windows also needs the Apple device drivers described there; Linux needs `usbmuxd`.
2. Connect and unlock the iPhone. Tap **Trust** when asked to trust the computer.
3. Open iloader and sign in with the Apple Account you will use in SideStore. Complete account verification yourself.
4. Select the iPhone and choose **Install SideStore (Stable)**.

On the iPhone:

1. Open **Settings → General → VPN & Device Management**, select the developer account and follow the trust or **Allow & Restart** prompts.
2. Enable **Settings → Privacy & Security → Developer Mode**, restart, and confirm when asked.
3. Join Wi-Fi, connect LocalDevVPN, and open SideStore. Sign in with the same account used in iloader.
4. Open **My Apps** and refresh SideStore itself before installing Wayfarer. Once this succeeds, return to step 3 of this guide.

The [official SideStore installation guide](https://docs.sidestore.io/docs/installation/install) is the authority for changes to this fallback’s screens.

## Source of these instructions

Checked 4 December 2026 against Wayfarer’s implemented screens, the [Toke-n on-phone guide](https://lovie97.github.io/toke-n-install/) at commit `e9fa1bcc1308e690e81aacab19fa7519539331c7`, and official SideStore documentation. The phone bootstrap uses siboot at pinned commit `8e13dd2e13ad888de45bb866d65c200538d106d1` and SideInstaller 2.4.1; SideStore is pinned to the official 0.7.0-alpha release; the guide does not follow the moving Nightly URL. One user reported successful sign-in on this version, followed by the separate three-active-app limit. The reused bootstrap scripts retain the [Toke-n MIT notice](https://lovie97.github.io/wayfarer/BOOTSTRAP-LICENSE.txt).

If the official SideStore website is unavailable, its documents are also available in GitHub: [prerequisites](https://github.com/SideStore/SideStore-Docs/blob/main/docs/installation/prerequisites.mdx), [installation](https://github.com/SideStore/SideStore-Docs/blob/main/docs/installation/install.mdx), [FAQ](https://github.com/SideStore/SideStore-Docs/blob/main/docs/faq.mdx), [troubleshooting](https://github.com/SideStore/SideStore-Docs/blob/main/docs/troubleshooting/common-issues.mdx), and [pairing repair](https://github.com/SideStore/SideStore-Docs/blob/main/docs/advanced/pairing-file.mdx).
