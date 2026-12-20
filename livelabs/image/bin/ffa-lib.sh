# shellcheck shell=bash
# Shared helpers for the ffa-* commands. Sourced, never executed.
# /etc/ffa.conf (written by install-workshop.sh) defines APP_USER and WS_DIR.

# shellcheck source=/dev/null
. /etc/ffa.conf
ENV_FILE="$WS_DIR/app/.env"
# shellcheck disable=SC2034 # used by the scripts that source this file
FFA_SERVICES=(ffa-oracle.service ffa-backend.service ffa-frontend.service ffa-jupyter.service)

# ffa_env_get FILE KEY -> prints the value of KEY= (empty if absent).
ffa_env_get() {
  awk -v k="$2" 'index($0, k "=") == 1 { print substr($0, length(k) + 2); exit }' "$1"
}

# ffa_env_set FILE KEY VALUE -> replaces the first KEY= line or appends one.
# VALUE goes through ENVIRON, so API keys with / + = need no escaping.
ffa_env_set() {
  local file=$1 tmp
  tmp=$(mktemp "$file.XXXXXX")
  KEY=$2 VALUE=$3 awk '
    BEGIN { k = ENVIRON["KEY"]; v = ENVIRON["VALUE"]; done = 0 }
    index($0, k "=") == 1 { if (!done) { print k "=" v; done = 1 } ; next }
    { print }
    END { if (!done) print k "=" v }
  ' "$file" >"$tmp"
  chown --reference="$file" "$tmp"
  chmod --reference="$file" "$tmp"
  mv -f "$tmp" "$file"
}

# True when app/.env holds a real OCI Generative AI key (not blank, not the
# .env.example placeholder).
ffa_llm_key_configured() {
  local v
  v=$(ffa_env_get "$ENV_FILE" OCI_GENAI_API_KEY)
  [[ -n $v && $v != replace-me* ]]
}

# ffa_systemctl ARGS... -> systemctl as root, via the sudoers rule otherwise.
ffa_systemctl() {
  if [[ $EUID -eq 0 ]]; then
    /usr/bin/systemctl "$@"
  else
    sudo -n /usr/bin/systemctl "$@"
  fi
}
