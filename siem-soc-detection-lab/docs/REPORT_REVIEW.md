# Report review items before public release

The included editable report is `SIEM_SOC_Detection_Lab_Clean_Professional.docx`. Two fields need confirmation from the endpoint before the report is treated as final:

1. **Rule 550 file size:** The report's key-field table currently states `10 → 55`. The original captured alert image may show `18 → 55`. Confirm the original `size_before` from `/var/ossec/logs/alerts/alerts.json` on the Wazuh Server and update the report to match the actual record.
2. **`sshd` UID:** The report currently captions the separate `sshd` Rule 5902 event as UID `128`. Confirm on Ubuntu Desktop with `id sshd` and update only if the command output differs.

The README omits these two uncertain numbers. No claim is made that the proposed Suricata threshold tuning was tested.
