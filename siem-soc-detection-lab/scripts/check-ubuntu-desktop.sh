#!/usr/bin/env bash
set -u
printf '%s\n' '== Ubuntu Desktop lab checks =='
printf '\n%s\n' '-- Network interfaces --'
ip -br addr
printf '\n%s\n' '-- Service status --'
for service in wazuh-agent suricata cron; do
  if systemctl is-active --quiet "$service"; then
    printf '%-16s %s\n' "$service" 'active'
  else
    printf '%-16s %s\n' "$service" "$(systemctl is-active "$service" 2>/dev/null || true)"
  fi
done
printf '\n%s\n' '-- Suricata EVE JSON --'
if [ -s /var/log/suricata/eve.json ]; then
  ls -lh /var/log/suricata/eve.json
  printf 'Alert events currently in file: '
  grep -a -c '"event_type":"alert"' /var/log/suricata/eve.json || true
else
  echo 'EVE JSON file missing or empty.'
fi
