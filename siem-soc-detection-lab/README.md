# SIEM & SOC Detection Lab

A hands-on Blue Team lab built with **Wazuh**, **Suricata**, **Kali Linux**, **Ubuntu**, and **VMware Workstation**. The lab demonstrates endpoint monitoring, network intrusion detection, centralized alert collection, and SOC-style event investigation across six controlled scenarios.

> **Lab scope:** The systems and tests described here were part of a private VMware lab. Run scanning or authentication tests only against systems you own or are explicitly authorized to assess.

## Lab architecture

![Lab architecture](docs/architecture/lab-architecture.png)

| Virtual machine | Role | Lab IP | Components |
|---|---|---:|---|
| Ubuntu Server (`personwazuh`) | Central SIEM | `192.168.245.141` | Wazuh Manager, Indexer, Dashboard |
| Ubuntu Desktop (`person2`) | Monitored endpoint / scan target | `192.168.245.142` | Wazuh Agent, Suricata 7.0.3, FIM, Cron |
| Kali Linux | Controlled test source | `192.168.245.132` | Nmap and SSH test client |

The VMs used the private `192.168.245.0/24` VMware network. These are lab-only addresses.

## Technology stack

| Component | Version / detail | Role |
|---|---|---|
| Wazuh | `4.14.11` | Agent monitoring, Manager rules, Indexer and Dashboard |
| Suricata | `7.0.3` | Network IDS; writes EVE JSON events |
| Ubuntu | `24.04 LTS` | SIEM server and monitored Linux endpoint |
| Kali Linux | VM | Controlled source for test activity |
| Nmap | `7.99` | TCP SYN scan test |
| VMware Workstation | Virtualized lab | Isolated multi-VM environment |

## Detection data flow

1. Kali or the Ubuntu endpoint generates controlled test activity.
2. Suricata inspects network packets on the Ubuntu Desktop `ens33` interface and writes events to `/var/log/suricata/eve.json`.
3. The Wazuh Agent collects the Suricata EVE JSON log and endpoint telemetry.
4. The Wazuh Manager evaluates events using its decoders and rules.
5. The Indexer stores searchable events and the Dashboard presents them for investigation.

![SOC workflow](docs/architecture/soc-workflow.png)

## Six controlled scenarios

The rule IDs and levels below are the observed values in the lab evidence. A rule alert is an investigative lead; it does not prove malicious intent by itself.

| Scenario | Activity | Observed Wazuh rule(s) | Observed result |
|---|---|---|---|
| 01 | SSH authentication failures | `5760` / level `5` | Two failed SSH authentication events from Kali to the Ubuntu endpoint |
| 02 | File Integrity Monitoring | `550` / level `7`; `554` / level `5`; `553` / level `7` | File modification, creation and deletion events |
| 03 | Local account and group activity | `5902` / level `8`; `5901` / level `8` | `soc_labuser` account event, separate `sshd` service-account event, and `soc_labuser` group creation |
| 04 | Privileged command monitoring | `5402` / level `3` | Successful sudo-to-root activity for the benign `id` command |
| 05 | TCP SYN port-scan detection | Suricata SID `1000001` / severity `3`; Wazuh rule `86601` / level `3` | Suricata alert reached Wazuh; Dashboard query displayed `980` matching hits for the selected time window (hits are not separate scans) |
| 06 | Cron-based persistence simulation | `554` / level `5`; `553` / level `7` | Wazuh FIM detected Cron file creation and deletion; execution was checked in the Ubuntu journal |

### Scenario 01 — SSH authentication failures

Kali (`192.168.245.132`) made two controlled failed SSH login attempts against Ubuntu Desktop (`192.168.245.142`). Wazuh displayed two matching events for rule `5760` at level `5`. This validates visibility of the failed attempts; it was not a high-volume brute-force campaign.

Evidence: [`scenario-01-ssh`](docs/images/scenario-01-ssh/).

### Scenario 02 — File Integrity Monitoring

The real-time FIM test covered `/home/person2/fim-test`. Wazuh recorded file modification (rule `550`, level `7`), addition (rule `554`, level `5`) and deletion (rule `553`, level `7`). Analysts should review the affected path, owner, permissions, timestamps and checksums before deciding whether a change is suspicious.

Evidence: [`scenario-02-fim`](docs/images/scenario-02-fim/).

### Scenario 03 — Local account and group activity

The lab account `soc_labuser` was created on Ubuntu Desktop. Two Rule `5902` events were observed: one for `soc_labuser` and a separate event for the `sshd` service account. A Rule `5901` event recorded creation of the `soc_labuser` group (GID `1001`). The `sshd` UID is deliberately omitted here because it still requires confirmation against `id sshd` on the endpoint.

Evidence: [`scenario-03-accounts`](docs/images/scenario-03-accounts/).

### Scenario 04 — Privileged command monitoring

The benign command `sudo id` was run to demonstrate visibility of elevated command execution. Wazuh rule `5402`, level `3`, described successful sudo-to-root activity. This test did not exploit a privilege-escalation vulnerability.

Evidence: [`scenario-04-sudo`](docs/images/scenario-04-sudo/).

### Scenario 05 — TCP SYN port scanning

Kali ran the following scan against Ubuntu Desktop:

```bash
sudo nmap -sS -T3 -p 1-1000 -oN ~/attack05_nmap_scan.txt 192.168.245.142
```

The supplied Nmap output showed `22/tcp` (`ssh`) open and the other `999` scanned ports closed. Suricata produced the signature `LOCAL TCP SYN Port Scan Detected` (SID `1000001`, severity `3`). Wazuh rule `86601`, level `3`, surfaced the event. The selected Dashboard query showed `980` hits associated with the scan traffic; this is not a count of 980 scan executions.

The proposed Suricata threshold tuning was **not tested** in the captured lab results. No alert-volume reduction is claimed.

Evidence: [`scenario-05-port-scan`](docs/images/scenario-05-port-scan/).

### Scenario 06 — Cron-based persistence simulation

A harmless scheduled task was created at `/etc/cron.d/soc-lab-persistence`:

```cron
* * * * * root /usr/bin/logger -t soc-lab-persistence "SOC lab cron persistence test executed"
```

The logger message was verified in the Ubuntu journal. Real-time FIM monitoring was configured for `/etc/cron.d`; Wazuh detected file creation (rule `554`, level `5`) and deletion (rule `553`, level `7`). A dedicated Wazuh execution alert was not confirmed; execution evidence came from `journalctl`.

Evidence: [`scenario-06-cron`](docs/images/scenario-06-cron/).

## Configuration snippets

The `configs/wazuh/` directory contains **configuration fragments**, not a complete replacement for the agent's `/var/ossec/etc/ossec.conf`:

- `suricata-eve-localfile.xml` — collect `/var/log/suricata/eve.json` as JSON.
- `fim-directories.xml` — the two real-time monitored directories used in the test.

Merge the relevant elements into the existing `<ossec_config>` / `<syscheck>` sections. Do not overwrite the complete agent configuration with a fragment. See [`configs/wazuh/README.md`](configs/wazuh/README.md).

The observed Suricata signature metadata is recorded in [`configs/suricata/README.md`](configs/suricata/README.md). The exact original rule expression was not exported into the evidence set, so this repository does not recreate or guess its syntax. The Suricata event was handled by Wazuh rule `86601` from the built-in Suricata ruleset.

## Repository contents

```text
siem-soc-detection-lab/
├── README.md
├── SECURITY.md
├── .gitignore
├── configs/
│   ├── wazuh/
│   │   ├── suricata-eve-localfile.xml
│   │   ├── fim-directories.xml
│   │   └── README.md
│   └── suricata/
│       └── README.md
├── docs/
│   ├── architecture/
│   │   ├── lab-architecture.png
│   │   └── soc-workflow.png
│   ├── images/
│   │   ├── infrastructure/
│   │   └── scenario-01-ssh/ ... scenario-06-cron/
│   ├── report/
│   │   └── SIEM_SOC_Detection_Lab_Clean_Professional.docx
│   └── REPORT_REVIEW.md
└── scripts/
    ├── check-ubuntu-desktop.sh
    └── check-wazuh-server.sh
```

## Before making the repository public

The editable report is included in `docs/report/`. Two values in that report still need independent confirmation before public release:

1. **Rule 550 `size_before`:** the report table currently says `10 → 55`; the original screenshot may read `18 → 55`. Confirm the original `size_before` value from the Wazuh alert record before relying on it.
2. **`sshd` UID:** the report currently shows `128`, but the screenshot is not fully clear. Confirm on Ubuntu Desktop with `id sshd` and update the report if necessary.

Do not upload the original unredacted 74-page setup PDF. Some source pages contain credential-bearing setup information. This package contains selected screenshots extracted from the edited report, not the original PDF.

## Responsible use

This project is for education and authorised testing. Do not run the included test commands against systems you do not own or have permission to assess. Review screenshots and files before public release to ensure they do not expose credentials, private keys, tokens or unrelated personal data.
