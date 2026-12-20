#!/usr/bin/env bash
# prepare-capture.sh — the last command before "Create custom image".
#   sudo bash /home/oracle/financial-fraud-agent/livelabs/image/prepare-capture.sh
#
# 1. stops the workshop services and shuts the database down cleanly;
# 2. removes secrets (LLM keys, Flask secret) and the per-instance marker;
# 3. restores pristine notebooks and clears caches, logs and histories;
# 4. runs the official LiveLabs image cleanup (livelabs-image-cleanup.sh):
#    it stops VNC, runs oci-image-cleanup, locks every password and removes
#    SSH keys, so this SSH session is the last one on this instance.
# SKIP_LIVELABS_CLEANUP=1 does steps 1-3 only (handy for a dry run).
set -Eeuo pipefail
# shellcheck source=bin/ffa-lib.sh
. /usr/local/lib/ffa/ffa-lib.sh

LL_PAR=https://objectstorage.us-ashburn-1.oraclecloud.com/p/JsqfrhyU1XL4XO9bVtcIwGUSyFvXdh-C3bAQlm8tBCjCubXXjibfvAWeJkHFOmbj/n/c4u02/b/hosted_workshops/o/stacks
home_dir=/home/$APP_USER

[[ $EUID -eq 0 ]] || { echo "Run as root: sudo bash $0" >&2; exit 1; }

echo "==> Stopping workshop services (clean database shutdown)"
systemctl stop ffa-jupyter.service ffa-frontend.service ffa-backend.service
systemctl stop ffa-oracle.service

echo "==> Removing secrets"
ffa_env_set "$ENV_FILE" OCI_GENAI_API_KEY replace-me-with-your-oci-genai-key
for key in OCI_GENAI_API_KEY_{2..6} OCI_GENAI_FALLBACK_API_KEY OCI_GENAI_FALLBACK_API_KEY_{2..6} TAVILY_API_KEY; do
  if [[ -n $(ffa_env_get "$ENV_FILE" "$key") ]]; then
    ffa_env_set "$ENV_FILE" "$key" ""
  fi
done
ffa_env_set "$ENV_FILE" FLASK_SECRET_KEY change-me-to-a-random-string
rm -f /var/lib/ffa/firstboot.instance

echo "==> Restoring pristine notebooks, clearing caches and logs"
rsync -a /usr/local/share/ffa/notebooks/ "$WS_DIR/"
chown "$APP_USER:$APP_USER" "$WS_DIR"/*.ipynb
find "$WS_DIR" -name .ipynb_checkpoints -prune -exec rm -rf {} +
rm -rf "$WS_DIR/.devcontainer/logs" \
  "$home_dir/.local/share/jupyter/runtime" \
  "$home_dir/.ipython/profile_default/history.sqlite" \
  "$home_dir/.cache/pip" "$home_dir/.npm/_cacache" /root/.cache/pip \
  "$home_dir/.cache/fraud-workshop"
for f in /var/lib/docker/containers/*/*-json.log; do
  [[ -f $f ]] && truncate -s 0 "$f"
done
for h in /root "$home_dir" /home/opc; do
  rm -f "$h/.bash_history" "$h/.python_history"
done
dnf clean all
journalctl --rotate
journalctl --vacuum-time=1s

if [[ ${SKIP_LIVELABS_CLEANUP:-0} == 1 ]]; then
  echo "SKIP_LIVELABS_CLEANUP=1: not running livelabs-image-cleanup.sh. Start again with: ffa-restart"
  exit 0
fi

echo "==> Running the official LiveLabs image cleanup"
cd /tmp
for attempt in 1 2 3 4 5 6; do
  curl -sSfL "$LL_PAR/livelabs-image-cleanup.zip" -o livelabs-image-cleanup.zip && break
  ((attempt < 6)) || exit 1
  sleep 10
done
unzip -oq livelabs-image-cleanup.zip livelabs-image-cleanup.sh
chmod +x livelabs-image-cleanup.sh
./livelabs-image-cleanup.sh
echo
echo "Done. In the OCI Console: instance > More actions > Create custom image."
