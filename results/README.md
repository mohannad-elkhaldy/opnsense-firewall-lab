# Results

Run on 28 December 2026 with OPNsense 26.7 in VirtualBox. Attacker `10.0.50.6`, firewall `10.0.50.5`, victim `192.168.1.147`. These addresses exist only inside the lab.

| # | Test | Expected | What happened | Proof |
| --- | --- | --- | --- | --- |
| 1 | Default firewall | every port filtered | 6 of 6 ports filtered | [scan](1-default.txt) |
| 2 | Port 8080 sent to the victim's web page | 8080 open, HTTP 200 | 8080 open, HTTP 200, other 5 ports still filtered | [scan](2-forward.txt) |
| 3 | Block the attacker, rule on top | 8080 filtered | 8080 filtered, page timed out | [scan](3-block-attacker.txt) |
| 4 | Same block rule, but below the allow rule | 8080 open | 8080 open, HTTP 200: the block did nothing | [scan](4-wrong-order.txt) |
| 5 | Stop the victim from calling out on port 4444 | connection fails | open before the rule, timed out after it, normal web still worked | [output](5-calling-out.txt) |
| 6 | 10-second ping flood, without and with the block rule | arrives, then stops | 5,813 pings reached the victim, then 0 of 5,667 | [output](6-flood.txt) |

Test 4 was run before test 3, because a new rule lands at the bottom of the list.

## The firewall's own log

Every blocked attempt shows the name of the rule that stopped it. The top three lines are the victim calling out, the rest is the attacker's scan.

![Firewall log with the blocked attempts](firewall-log.png)

## The rule order that worked

![Block rules above the allow rules](rules-final.png)

And the order that did not (test 4), with the block rule last:

![Block rule below the allow rule](rules-wrong-order.png)

## The flood, seen from the victim

![Pings per second on the victim](flood-victim.png)

## Setup checks

| Check | Result |
| --- | --- |
| Download matches the published SHA256 | yes |
| The firewall starts, sets itself up and survives a restart | yes |
| LAN and WAN addresses | 192.168.1.1/24 and 10.0.50.5/24 |

## Good to know

- The flood aimed for 1,000 pings a second. These virtual machines managed about 580.
- For test 1, **Block private networks** was already off, so the result comes from the default rule alone.
- Virtual network card addresses were removed from the scan files. Nothing else was changed.
- The machines were first built with separate small scripts. `create-vms.ps1` puts the same steps in one file. It has been checked against a stand-in for VirtualBox, but not yet used to build a fresh lab.
