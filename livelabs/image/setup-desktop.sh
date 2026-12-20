#!/usr/bin/env bash
# setup-desktop.sh — runs the official LiveLabs noVNC setup non-interactively.
# Same scripts and order as the LiveLabs guide "Setup Graphical Remote Desktop"
# (Task 1 static hostname, Task 2 noVNC), answering its prompts with:
#   keep current hostname?  -> n
#   static host shortname   -> $LL_HOST (default holserv1, the LiveLabs default)
#   extra host aliases?     -> n
#   desktop OS user         -> $APP_USER (default oracle)
# Run it as root BEFORE install-workshop.sh on a fresh Oracle Linux 8 instance:
#   sudo bash livelabs/image/setup-desktop.sh
set -Eeuo pipefail

LL_HOST=${LL_HOST:-holserv1}
APP_USER=${APP_USER:-oracle}
LL_PAR=https://objectstorage.us-ashburn-1.oraclecloud.com/p/JsqfrhyU1XL4XO9bVtcIwGUSyFvXdh-C3bAQlm8tBCjCubXXjibfvAWeJkHFOmbj/n/c4u02/b/hosted_workshops/o/stacks

[[ $EUID -eq 0 ]] || { echo "Run as root: sudo bash $0" >&2; exit 1; }
# setup-novnc-livelabs.sh loops forever on an unknown user when stdin is a pipe.
id "$APP_USER" >/dev/null 2>&1 || useradd -m "$APP_USER"
export TERM=${TERM:-xterm}

# The LiveLabs scripts expect to live in /tmp/ll-setup.
cd /tmp
rm -rf ll-setup setup-novnc-livelabs.zip
# Retry loop: right after first boot the VCN resolver can briefly fail lookups
# (curl 7.61 on OL8 has no --retry-all-errors).
for attempt in 1 2 3 4 5 6; do
  curl -sSfL "$LL_PAR/setup-novnc-livelabs.zip" -o setup-novnc-livelabs.zip && break
  ((attempt < 6)) || exit 1
  sleep 10
done
unzip -oq setup-novnc-livelabs.zip -d ll-setup
cd ll-setup
chmod +x ./*.sh ./.*.sh
# The bundle fetches livelabs-get_started.zip (the script that opens the guide
# and app windows) and livelabs.ico from an expired pre-authenticated URL
# (HTTP 404, checked December 2026); both are served from $LL_PAR. Without
# this the desktop boots with no windows. The rewrite also lands in the
# per-instance /root/bootstrap/firstboot.sh that setup-firstboot.sh generates.
sed -i -E "s#https://objectstorage\.us-ashburn-1\.oraclecloud\.com/p/[^/]+/n/c4u02/b/hosted_workshops/o/stacks#$LL_PAR#g" ./*.sh ./.*.sh

# setup-firstboot.sh rewrites the hostname and /etc/hosts; on a test build the
# yum mirror and ifconfig.me were briefly unreachable right after it, which
# left nginx uninstalled. Wait until the regional yum mirror answers again.
wait_for_network() {
  local region
  region=$(curl -sf -H 'Authorization: Bearer Oracle' http://169.254.169.254/opc/v2/instance/canonicalRegionName || echo us-ashburn-1)
  for _ in $(seq 1 30); do
    curl -sf -o /dev/null --max-time 5 "https://yum.$region.oci.oraclecloud.com/repo/OracleLinux/OL8/appstream/x86_64/repodata/repomd.xml" &&
      curl -sf -o /dev/null --max-time 5 https://ifconfig.me && return 0
    sleep 5
  done
  echo "Network still unreachable after 150 s" >&2
  return 1
}

printf 'n\n%s\nn\n' "$LL_HOST" | ./setup-firstboot.sh
sleep 10
wait_for_network
printf '%s\n' "$APP_USER" | ./setup-novnc-livelabs.sh
# The LiveLabs script reports success even when dnf failed; check its result.
systemctl is-enabled nginx.service "vncserver_${APP_USER}@:1.service" >/dev/null
[[ -x /usr/local/bin/livelabs-get_started.sh ]]

# Skip the first-run screens the LiveLabs guide clicks through by hand
# (Task 3): GNOME initial setup, and Chrome's default-browser, metrics and
# sign-in prompts in the two LiveLabs browser profiles.
home_dir=/home/$APP_USER
install -d -o "$APP_USER" -g "$APP_USER" "$home_dir/.config" \
  "$home_dir/.livelabs/chrome-window1" "$home_dir/.livelabs/chrome-window2"
echo yes >"$home_dir/.config/gnome-initial-setup-done"
touch "$home_dir/.livelabs/chrome-window1/First Run" "$home_dir/.livelabs/chrome-window2/First Run"
# setup-novnc-livelabs.sh creates ~/.config/autostart and monitors.xml as root;
# with a root-owned ~/.config the GNOME session never picks up the
# initial-setup marker and the LiveLabs windows don't open.
chown -R "$APP_USER:$APP_USER" "$home_dir/.config" "$home_dir/.livelabs"
install -d /etc/opt/chrome/policies/managed
cat >/etc/opt/chrome/policies/managed/livelabs-desktop.json <<'EOF'
{
  "DefaultBrowserSettingEnabled": false,
  "MetricsReportingEnabled": false,
  "BrowserSignin": 0,
  "SyncDisabled": true,
  "PromotionalTabsEnabled": false,
  "PrivacySandboxPromptEnabled": false
}
EOF

echo
echo "noVNC is configured for user $APP_USER with static hostname $LL_HOST."
echo "Next: sudo bash livelabs/image/install-workshop.sh"
