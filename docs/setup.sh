#!/bin/sh
# Pinned on-phone bootstrap for Open Minis. No Apple credentials live here.
set -eu
umask 077
BASE=https://raw.githubusercontent.com/FrizzleM/siboot/8e13dd2e13ad888de45bb866d65c200538d106d1/minis
INSTALLER_SHA=28aeefba5c4d99bbe19db5b3c041ce773864453ee87ae16249f7051c46649087
IPA_SHA=620a204073f98705288ad9d29e4b61d312a3579d7daef83fc8d6dc0adcb0627b
BINARY_SHA=8a0a1633e4ab003d72620a6cd57495e7cc5974f834920b9752fb0ff9ac0678db
fail() { printf '%s\n' "$1" >&2; exit 1; }
command -v minis-open >/dev/null 2>&1 || fail 'Open Minis → Shell Terminal is required.'
case "$(uname -m)" in aarch64|arm64) ;; *) fail 'Run this on your iPhone in Open Minis.' ;; esac
case "${1:-}" in ''|developer-mode) ;; *) fail 'Unrecognized setup option.' ;; esac
work_dir=$(mktemp -d /tmp/wayfarer-setup.XXXXXX)
trap 'rm -rf "$work_dir"' EXIT HUP INT TERM
fetch() { wget -q -T 30 -O "$2" "$1" || fail 'Download failed. Check Wi-Fi and retry.'; }
verify() { printf '%s  %s\n' "$1" "$2" | sha256sum -c - >/dev/null || fail 'Download checksum mismatch. Nothing was run.'; }
printf '%s\n' 'Downloading pinned siboot 0.22.1 and checking its checksum…'
fetch "$BASE/install.sh" "$work_dir/install.sh"
verify "$INSTALLER_SHA" "$work_dir/install.sh"
# The pinned upstream installer verifies BINARY_SHA itself before execution.
if [ "${1:-}" = developer-mode ]; then
    SIBOOT_BASE="$BASE" sh "$work_dir/install.sh" developer-mode
    exit
fi
printf '%s\n' 'Downloading SideInstaller 2.4.1 and checking its checksum…'
fetch https://github.com/FrizzleM/SideInstaller/releases/download/v2.4.1/SideInstaller.ipa "$work_dir/SideInstaller.ipa"
verify "$IPA_SHA" "$work_dir/SideInstaller.ipa"
printf '%s\n' 'This updates SideInstaller using the signing store already in Open Minis.' 'Use the same Apple Account as before. Keep the silent player open.' 'Stop if any step proposes revoking an existing certificate.'
SIBOOT_BASE="$BASE" sh "$work_dir/install.sh" --ipa "$work_dir/SideInstaller.ipa"
