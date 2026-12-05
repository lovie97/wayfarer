# Install Wayfarer on an iPhone with SideStore

Open the [Wayfarer installation page](https://lovie97.github.io/wayfarer/) for the illustrated, phone-friendly version of this guide. **If SideStore already works and can refresh itself, go straight to step 3.** You do not need Xcode or the Wayfarer source project to install the app.

The default setup is **a-Shell mini → siboot → SideStore 0.7.0-alpha → Wayfarer**, entirely on the iPhone. a-Shell mini runs the setup tool, which installs SideStore directly. SideStore then installs and refreshes Wayfarer. LocalDevVPN provides the local connection used by these apps.

This is a **development preview**. One user confirmed installation through a-Shell mini and SideStore on iOS 27. Pairing, location changes, restoration and renewal still need physical verification for this update. Step 8 describes SideStore’s official computer-assisted fallback if the phone setup cannot proceed.

## 1. Prepare your iPhone

You need:

- An iPhone running **iOS 27 or newer**, with a passcode.
- An Apple Account for signing. A free account can be used, subject to the limits in step 6.
- **Wi-Fi** for installation and refreshes.
- [a-Shell mini from the App Store](https://apps.apple.com/app/id1543537943).
- [LocalDevVPN from the App Store](https://apps.apple.com/app/localdevvpn/id6755608044).
- The [Wayfarer IPA](https://github.com/lovie97/wayfarer/releases/download/v0.1.1-build2/Wayfarer-0.1.1-unsigned.ipa), either by itself or inside the [installation kit](https://github.com/lovie97/wayfarer/releases/download/v0.1.1-build2/Wayfarer-install-kit-0.1.1.zip).

Open LocalDevVPN, tap **Connect**, and allow its VPN configuration when iOS asks. Enter the iPhone passcode if requested. Keep it connected when installing, updating or refreshing with SideStore and when using Wayfarer.

Open a-Shell mini. **When the Local Discovery pop-up appears, tap Allow.** Also tap **Allow** if iOS asks for Local Network access. If previously denied, enable it in **iPhone Settings → Privacy & Security → Local Network → a-Shell mini**.

Open **iPhone Settings → Privacy & Security → Developer Mode**. Enable it, restart when prompted, then confirm after restarting. If the toggle is missing, continue to siboot’s pairing step below: its maintainer says the toggle appears while siboot waits to pair. This fresh-phone case remains unverified here.

## 2. Install SideStore with a-Shell mini

Skip this section if SideStore already works and can refresh itself.

**Open the setup tool:**

1. Connect Wi-Fi and LocalDevVPN, then open **a-Shell mini**.
2. Paste this entire command into its terminal and press Return: `curl -fsSL https://raw.githubusercontent.com/FrizzleM/siboot/8ef2e212193fe3d20e79e58c0f7a73be93ce2b32/ashell/install.sh | SIBOOT_BASE=https://raw.githubusercontent.com/FrizzleM/siboot/8ef2e212193fe3d20e79e58c0f7a73be93ce2b32 sh`
3. Wait for siboot to open its setup page inside a-Shell mini. If the **Local Discovery** pop-up appears here, tap **Allow** to continue. Keep a-Shell mini open during installation. To reopen this tool later, type `siboot` and press Return.

The command uses a fixed siboot 2.1.0 installer and download location; the installer checks the downloaded program’s SHA-256 before loading it. You can [review the pinned installer](https://github.com/FrizzleM/siboot/blob/8ef2e212193fe3d20e79e58c0f7a73be93ce2b32/ashell/install.sh) and [upstream instructions](https://github.com/FrizzleM/siboot/blob/8ef2e212193fe3d20e79e58c0f7a73be93ce2b32/ashell/README.md).

**Install SideStore 0.7.0-alpha:**

1. In siboot’s **Install** tab, tap the app selector and choose **SideStore**.
2. Select **Stable**, open **Advanced**, and choose **0.7.0-alpha**. This named version appears under Stable despite its alpha name.
3. Confirm **Install SideStore 0.7.0-alpha**, then tap it. This route was confirmed by a user who successfully installed SideStore and Wayfarer on iOS 27.

If the version list cannot load, the [installation page](https://lovie97.github.io/wayfarer/) also has a download and copy-link button for the [fixed official IPA](https://github.com/SideStore/SideStore/releases/download/0.7.0-alpha/SideStore.ipa). In siboot, choose **Custom .ipa → Paste a download link**, paste `https://github.com/SideStore/SideStore/releases/download/0.7.0-alpha/SideStore.ipa`, tap **Get**, and keep **Set up as SideStore** enabled before installing. If a selected file reports “This file is not an IPA,” use the confirmed version-picker path above; the official download itself has been verified as a valid archive.

**Pair and finish installation:**

1. Tap **Start pairing** when prompted and keep the **Picture in Picture** player open while switching to Settings. Tap **Allow** if a Local Discovery or Local Network permission pop-up appears.
2. Open **iPhone Settings → Privacy & Security → Developer Mode → Pair with siboot**. Enter the iPhone passcode and the six-digit code shown by siboot.
3. If Developer Mode only now becomes available, enable it, restart and confirm. Reconnect LocalDevVPN, open a-Shell mini, type `siboot`, then select **SideStore → Stable → Advanced → 0.7.0-alpha** and start pairing again. If the toggle still does not appear, see step 8.
4. Return to a-Shell mini and complete Apple Account sign-in and verification locally in the setup tool. Select your team if asked. Keep a-Shell mini in the foreground until installation finishes; retain Picture in Picture whenever the setup asks you to switch apps.
5. If iOS requests developer trust, open **Settings → General → VPN & Device Management**, select the developer account and follow the trust prompts.

The installation website does not ask for Apple Account credentials. If setup cannot use an existing signing identity, preserve the existing apps and signing store rather than revoking a certificate to bypass the error.

**Complete SideStore’s first refresh:**

1. Open SideStore and finish its setup using the same Apple Account.
2. Keep Wi-Fi and LocalDevVPN connected. Open **My Apps** and refresh **SideStore itself before installing Wayfarer**, using its days-remaining control or refresh action.
3. Follow SideStore’s signing prompts. If SideStore returns to the Home Screen during its own refresh, wait briefly and reopen it.
4. Continue when SideStore can refresh itself successfully. With a free account, a renewed installation commonly shows **7 DAYS**.

SideStore and Wayfarer each occupy one sideloaded-app slot. a-Shell mini and LocalDevVPN installed from the App Store do not use these slots.

## 3. Install Wayfarer entirely on the iPhone

**Quick route:** once SideStore can sign in and refresh itself, open the [installation page](https://lovie97.github.io/wayfarer/) on your iPhone and tap **Install with SideStore**. Confirm in SideStore; it downloads and signs the IPA directly. You can also tap **Add Wayfarer to SideStore for future updates** and confirm the source. Both use SideStore’s supported URL schemes and do not change its authentication settings.

**If SideStore sign-in returns error 503:** complete SideStore sign-in before installing Wayfarer. The official 0.7.0-alpha build resolved sign-in in one user test. A working installation does not need replacement. Follow [SideStore’s troubleshooting guide](https://github.com/SideStore/SideStore-Docs/blob/main/docs/troubleshooting/common-issues.mdx) if the error continues.

**Manual file-import fallback:**

1. Save the supplied IPA to the iPhone’s **Files** app. For a Safari download, use Downloads or **Share → Save to Files**. If you received `Wayfarer-install-kit-0.1.1.zip`, tap it in Files to extract it; use the IPA inside the extracted folder.
2. Join Wi-Fi and make sure **LocalDevVPN is connected**.
3. Open **SideStore → My Apps**.
4. Tap **+** (the add/sideload action), choose **Files** if offered, and select `Wayfarer-0.1.1-unsigned.ipa`.
5. Let SideStore finish signing and installing the app. “Unsigned” is expected: SideStore supplies the signing step using your Apple Account.
6. Open **Wayfarer** from the Home Screen. If iOS asks you to trust the developer, return to **Settings → General → VPN & Device Management** and follow its prompts.

Install this as a standalone SideStore app. LiveContainer is not part of this guide. Wayfarer occupies one active sideloaded-app slot; SideStore occupies another. LocalDevVPN installed from the App Store does not use a sideloaded-app slot.

## 4. Pair this iPhone inside Wayfarer

Wayfarer needs its own confirmation in iPhone Settings. Installation through SideStore does not automatically pair it. If a saved record is already present but connecting fails, select **Pair This iPhone Again** in Device Setup. It preserves the existing record until the new pairing succeeds and keeps interrupted sessions available for restoration.

1. Keep Developer Mode enabled and LocalDevVPN connected. Use Wi-Fi for this first setup.
2. Open Wayfarer and complete the introduction. Anonymous usage sharing is optional and starts off.
3. Open **Device Setup → Pair This iPhone**. Tap **Allow** when the **Local Discovery** or **Local Network** permission pop-up appears. Allow notifications if you want to see the pairing-code notification while in Settings.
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

**“Maximum number of installed apps using a free developer profile”:** iOS already counts three active sideloaded apps, including apps installed by other tools that may not appear in SideStore. The displayed “10 App IDs Remaining” is a separate registration limit, not ten active app slots. Review your installed sideloaded apps and the limits in step 6 before retrying.

**SideStore cannot install or refresh:** verify Wi-Fi, LocalDevVPN, Apple Account sign-in, available active-app slots and App ID limits. Complete SideStore’s own first refresh if this is a new setup. Follow its [current troubleshooting guide](https://docs.sidestore.io/docs/troubleshooting/common-issues).

**SideStore reports an invalid pairing file:** follow the [SideStore pairing-file repair guide](https://docs.sidestore.io/docs/advanced/pairing-file). Repair may require iloader and a computer, particularly after an iOS update or device reset. Re-pairing in Wayfarer does not repair SideStore’s file.

**Wayfarer does not appear in the Developer Mode pairing screen:** make sure you tapped Begin Pairing, the attempt has not expired, LocalDevVPN is connected, and Local Network access is enabled for Wayfarer in Settings. Return to Wayfarer and retry.

**Wayfarer has pairing but cannot connect:** “Pairing saved” confirms local storage only. Device Setup shows the latest connection error. Keep LocalDevVPN connected and follow that specific message. For a rejected pairing, use **Pair This iPhone Again**; an interrupted session now has **Open Device Setup** so you can repair pairing without clearing it. Return to that session to restore or resume after pairing. **Connection Health → Run Connection Check** checks discovery without changing your location.

**The app expires or will not open:** use SideStore’s recovery instructions for your expiry/signing error. Preserve the installed app and its data where possible. Reinstallation after deleting the app is not a backup strategy.

**A location session fails or stops in the background:** reopen Wayfarer and use the offered recovery or restoration action. Capture a report from Connection Health if needed. This development build still needs real-device validation under the exact SideStore/iOS versions in use.

## 8. Optional official computer-assisted fallback

If the phone setup cannot proceed, SideStore also provides an [official computer-assisted installation guide](https://docs.sidestore.io/docs/installation/install) using [iloader](https://iloader.app). Follow its [prerequisites](https://docs.sidestore.io/docs/installation/prerequisites) for your computer. That guide may install a different release; use the fixed IPA route in step 2 for the exact **0.7.0-alpha** version covered here.

A computer may also be needed for [SideStore pairing-file repair](https://docs.sidestore.io/docs/advanced/pairing-file). Wayfarer’s own pairing still takes place on the iPhone.

## Source of these instructions

Checked 4 December 2026 against Wayfarer’s screens, [siboot’s a-Shell instructions](https://github.com/FrizzleM/siboot/tree/8ef2e212193fe3d20e79e58c0f7a73be93ce2b32/ashell), and official SideStore documentation. This guide uses siboot 2.1.0 and official SideStore 0.7.0-alpha.

If the official SideStore website is unavailable, its documents are also available in GitHub: [prerequisites](https://github.com/SideStore/SideStore-Docs/blob/main/docs/installation/prerequisites.mdx), [installation](https://github.com/SideStore/SideStore-Docs/blob/main/docs/installation/install.mdx), [FAQ](https://github.com/SideStore/SideStore-Docs/blob/main/docs/faq.mdx), [troubleshooting](https://github.com/SideStore/SideStore-Docs/blob/main/docs/troubleshooting/common-issues.mdx), and [pairing repair](https://github.com/SideStore/SideStore-Docs/blob/main/docs/advanced/pairing-file.mdx).
