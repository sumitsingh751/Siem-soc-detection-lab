#!/usr/bin/env bash
set -u
printf '%s\n' '== Ubuntu Server / Wazuh checks =='
for service in wazuh-manager wazuh-indexer wazuh-dashboard; do
  if systemctl is-active --quiet "$service"; then
    printf '%-20s %s\n' "$service" 'active'
  else
    printf '%-20s %s\n' "$service" "$(systemctl is-active "$service" 2>/dev/null || true)"
  fi
done
ALERTS='/var/ossec/logs/alerts/alerts.json'
printf '\n%s\n' '-- Alert log --'
if [ -f "$ALERTS" ]; then
  ls -lh "$ALERTS"
  printf '\n%s\n' '-- Recent relevant rule IDs (5402, 550, 553, 554, 5760, 5901, 5902, 86601) --'
  grep -aE '"id":"(5402|550|553|554|5760|5901|5902|86601)"' "$ALERTS" | tail -n 10 || true
else
  echo "Alert file not found: $ALERTS"
fi
