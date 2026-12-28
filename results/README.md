# Results

## Setup: done

Checked on 28 December 2026, OPNsense 26.7 in VirtualBox.

| Check | Result |
| --- | --- |
| Download matches the published SHA256 | yes |
| The firewall starts and sets itself up | yes |
| LAN address | 192.168.1.1/24 |
| WAN address, from the lab network | 10.0.50.5/24 |
| Comes back after a restart | yes, same addresses |
| Shuts down cleanly | yes |

From the firewall's own start log:

```
*** OPNsense.internal: OPNsense 26.7 (amd64) ***

 LAN (em0)       -> v4: 192.168.1.1/24
 WAN (em1)       -> v4/DHCP4: 10.0.50.5/24
```

The machines were first built with separate small scripts. `create-vms.ps1` puts the same steps in one file. It has been checked against a stand-in for VirtualBox, but not yet used to build a fresh lab.

## Experiments: not run yet

After each one, add the scan file, a screenshot of the rule, and one line on what you learned.

| # | Expected | What I saw | Proof |
| --- | --- | --- | --- |
| 1 | every port filtered | | |
| 2 | 8080 open, HTTP 200 | | |
| 3 | 8080 filtered | | |
| 4 | 8080 open again | | |
| 5 | connection out is blocked | | |
