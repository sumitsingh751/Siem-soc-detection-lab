# Suricata rule evidence

The lab used Suricata `7.0.3` on the Ubuntu Desktop endpoint, monitoring interface `ens33` and writing EVE JSON to `/var/log/suricata/eve.json`.

The captured port-scan event contains the following custom signature metadata:

| Field | Observed value |
|---|---|
| SID | `1000001` |
| Signature | `LOCAL TCP SYN Port Scan Detected` |
| Suricata severity | `3` |
| Protocol in captured event | `TCP` |
| Source | `192.168.245.132` |
| Destination | `192.168.245.142` |

The exact original rule expression was not available as a verified text file in the supplied evidence. This package therefore records the observed SID and signature but does not invent a replacement rule. Before distributing a rule file, export the actual line from the endpoint, for example:

```bash
sudo grep -n 'sid:1000001' /var/lib/suricata/rules/suricata.rules
```

The captured Wazuh alert used rule `86601` (level `3`) from the installed Suricata ruleset. The proposed `threshold: type both` tuning was not tested in the supplied results and is not included as a validated change.
