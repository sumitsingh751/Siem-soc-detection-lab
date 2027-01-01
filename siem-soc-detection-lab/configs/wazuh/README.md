# Wazuh Agent configuration fragments

These are small, evidence-based fragments from the Ubuntu Desktop endpoint setup. They are **not a full `ossec.conf`** and must not replace the complete file.

## Suricata EVE JSON collection

Merge the `<localfile>` element from `suricata-eve-localfile.xml` into the agent's existing top-level `<ossec_config>` configuration. The path and format match the observed endpoint configuration:

- Format: `json`
- Location: `/var/log/suricata/eve.json`

## Real-time FIM directories

Merge the two `<directories realtime="yes">` elements from `fim-directories.xml` inside the existing `<syscheck>` element. The lab monitored:

- `/home/person2/fim-test`
- `/etc/cron.d`

Do not create a second `<syscheck>` block if one already exists. Preserve the other configuration entries already present on the endpoint.

## Manager address

The Wazuh Manager used in this lab was `192.168.245.141`. The snippets intentionally do not replace the existing `<client>` registration block.

## Validate after merging

```bash
sudo systemctl restart wazuh-agent
sudo systemctl is-active wazuh-agent
sudo journalctl -u wazuh-agent -n 20 --no-pager
```
