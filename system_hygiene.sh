#!/bin/bash

echo "===== SYSTEM HYGIENE REPORT ====="
echo

###############################################################################
# 1. Basic system info
###############################################################################

echo "💻 System Info:"
sw_vers 2>/dev/null || echo "  (could not read macOS version)"
echo

###############################################################################
# 2. Disk encryption (FileVault)
###############################################################################

echo "🔐 Disk Encryption (FileVault):"
if command -v fdesetup >/dev/null 2>&1; then
  fv_status=$(fdesetup status 2>/dev/null)
  if echo "$fv_status" | grep -qi "FileVault is On"; then
    echo "✅ FileVault is ON"
  elif echo "$fv_status" | grep -qi "FileVault is Off"; then
    echo "⚠️ FileVault is OFF (disk not fully encrypted)"
  else
    echo "⚠️ Could not determine FileVault status:"
    echo "   $fv_status"
  fi
else
  echo "⚠️ fdesetup command not available; cannot check FileVault"
fi
echo

###############################################################################
# 3. macOS automatic updates
###############################################################################

echo "🔁 macOS Automatic Updates:"
if command -v softwareupdate >/dev/null 2>&1; then
  sched=$(softwareupdate --schedule 2>/dev/null)
  echo "• Software update schedule: ${sched:-Unknown}"

  # Try to read specific App Store / system update prefs
  au_commerce=$(defaults read /Library/Preferences/com.apple.commerce AutoUpdate 2>/dev/null || echo "")
  au_download=$(defaults read /Library/Preferences/com.apple.SoftwareUpdate AutomaticDownload 2>/dev/null || echo "")

  [[ -n "$au_commerce" ]] && echo "• App updates (com.apple.commerce AutoUpdate): $au_commerce"
  [[ -n "$au_download" ]] && echo "• System update auto-download (AutomaticDownload): $au_download"
else
  echo "⚠️ softwareupdate command not available; cannot check automatic updates"
fi
echo

###############################################################################
# 4. Gatekeeper & System Integrity Protection
###############################################################################

echo "🛡️ OS Protections:"

if command -v spctl >/dev/null 2>&1; then
  gk_status=$(spctl --status 2>/dev/null)
  echo "• Gatekeeper: ${gk_status:-Unknown}"
else
  echo "• Gatekeeper: spctl command not available"
fi

if command -v csrutil >/dev/null 2>&1; then
  sip_status=$(csrutil status 2>/dev/null)
  echo "• System Integrity Protection (SIP): ${sip_status:-Unknown}"
else
  echo "• System Integrity Protection (SIP): csrutil command not available (only in Recovery)"
fi
echo

###############################################################################
# 5. Login items (apps starting at login)
###############################################################################

echo "🚪 Login Items:"
if command -v osascript >/dev/null 2>&1; then
  login_items=$(osascript -e 'tell application "System Events" to get the name of every login item' 2>/dev/null)
  if [[ -n "$login_items" ]]; then
    echo "• Apps set to start at login:"
    # osascript returns comma-separated list
    IFS=',' read -ra items <<< "$login_items"
    for item in "${items[@]}"; do
      # trim leading/trailing spaces
      clean_item=$(echo "$item" | sed 's/^ *//;s/ *$//')
      [[ -n "$clean_item" ]] && echo "   - $clean_item"
    done
  else
    echo "• No login items found (or could not read them)"
  fi
else
  echo "• Cannot read login items (osascript not available)"
fi
echo

###############################################################################
# 6. Current Wi‑Fi network
###############################################################################

echo "📶 Network (Wi‑Fi):"
if command -v networksetup >/dev/null 2>&1; then
  wifi_device=$(networksetup -listallhardwareports 2>/dev/null | awk '/Wi-Fi/{getline; print $2}')
  if [[ -n "$wifi_device" ]]; then
    current_net=$(networksetup -getairportnetwork "$wifi_device" 2>/dev/null)
    echo "• Device: $wifi_device"
    echo "• Current network: ${current_net:-Unknown}"
  else
    echo "• No Wi‑Fi device found"
  fi
else
  echo "• networksetup command not available; cannot check Wi‑Fi network"
fi
echo

###############################################################################
# 7. Installed applications summary
###############################################################################

echo "📦 Installed Applications (summary):"
app_count=$(find /Applications -maxdepth 1 -iname "*.app" 2>/dev/null | wc -l | tr -d ' ')
echo "• Apps in /Applications: ${app_count:-Unknown}"
echo "• Tip: periodically remove apps you no longer use, especially ones with network or kernel extensions."
echo

###############################################################################
# 8. Browser extensions (manual review hint)
###############################################################################

echo "🌐 Browser Extensions:"
echo "• This script does not enumerate extensions (paths and formats vary by browser)."
echo "• Recommended: open each browser and manually review extensions/add‑ons:"
echo "   - Remove any you do not recognize or no longer need."
echo

echo "===== END OF SYSTEM HYGIENE REPORT ====="
echo

echo "Note: This script focuses on configuration hygiene. For port and service checks, run: ./ports.sh"

exit 0
