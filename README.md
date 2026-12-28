# OPNsense firewall lab

An attacker (Kali) tries to reach a victim (a second Kali) that sits behind an OPNsense firewall.
You change the rules and prove each change with a scan.

```
 Kali (attacker)              OPNsense                    Kali copy (victim)
 10.0.50.x        ---->  WAN 10.0.50.x | LAN 192.168.1.1  ---->  192.168.1.x
        network: cyberlab-wan                  network: cyberlab-lan
```

**You need:** Windows with VirtualBox 7, a Kali machine in it, about 10 GB of free memory while all three run, and 60 GB of disk.

**Why OPNsense and not pfSense?** The plan was pfSense, as in the video. Its current installer only offered the licensed Plus edition here, and the server with the older free image did not answer. OPNsense is free, began as a fork of pfSense, and teaches the same skills.

## 1. Create the machines

1. Download `OPNsense-26.7-nano-amd64.img.bz2` from [the OPNsense server](https://pkg.opnsense.org/releases/26.7/). This is a ready-made disk, so there is nothing to install.
2. Check it: `Get-FileHash` must give the SHA256 value in the [release notes](https://docs.opnsense.org/releases/CE_26.7.html).
3. Unpack it, for example with 7-Zip.
4. Shut Kali down, then in PowerShell: `.\create-vms.ps1 -OpnsenseImage <path to the .img> -KaliName "<name of your Kali machine>"`
5. In VirtualBox, set Adapter 1 of your own Kali to **NAT Network**, `cyberlab-wan`.

## 2. First start

Start `lab-opnsense` and touch nothing. It sets itself up: the first network card becomes LAN (`192.168.1.1`), the second becomes WAN and gets an address such as `10.0.50.5`. The serial log next to the machine's files shows both addresses.

## 3. First setup, from the victim

1. Start `lab-victim` and open `https://192.168.1.1`. The certificate warning is normal here. Sign in with the default login from the OPNsense guide and **set a new password**.
2. In **Interfaces > [WAN]**, untick **Block private networks**. In this lab the "internet" side uses private addresses, so leaving it on would hide what your own rules do. On a real firewall, keep it on.
3. In **Firewall > Settings > Advanced**, tick **Disable reply-to**. Kali sits on the same network as the WAN side. Without this, OPNsense sends the answers to the gateway and not to Kali, and an open port looks closed.
4. Start a small web page on the victim, in an empty folder: `python3 -m http.server 80`

## 4. The experiments

Run each scan on Kali: `./scan-from-kali.sh <WAN address> <name>`

| # | Change in OPNsense | Name | What you should see |
| --- | --- | --- | --- |
| 1 | Nothing | `1-default` | Every port `filtered`: the firewall drops everything by default |
| 2 | **Firewall > NAT > Destination NAT**: WAN TCP 8080 to the victim, port 80, firewall rule **Manual**. Then **Firewall > Rules**: on WAN, pass TCP to the victim, port 80 | `2-forward` | 8080 `open`, web page `HTTP 200` |
| 3 | **Firewall > Rules**: on WAN, block from the Kali address, placed **above** the pass rule, logging on | `3-block-attacker` | 8080 `filtered` again |
| 4 | Move the block rule **below** the pass rule (a new rule starts there, so you can run this one before 3) | `4-wrong-order` | 8080 `open`: the first rule that matches wins |
| 5 | **Firewall > Rules**: on LAN, at the top, block TCP 4444 to any, logging on | none | On the victim, `nc -nvz -w 3 <Kali address> 4444` works before the rule and fails after it, while `nc -lvnp 4444` waits on Kali |

Do not pick **Pass** for the firewall rule in experiment 2. Traffic would then skip your own rules, and the block in experiment 3 would do nothing.

### The flood, as in the video

This shows an attack that works, then stops when you add a rule.

1. **Firewall > Rules**: on WAN, pass any protocol from the Kali address to the victim's address.
2. On Kali: `sudo ip route add 192.168.1.0/24 via <WAN address>`, then check that `ping -c 3 <victim address>` works.
3. On the victim, start Wireshark. On Kali, run for 10 seconds: `sudo timeout 10 hping3 -1 -i u1000 <victim address>`. That is about 1,000 pings a second, enough to see clearly without freezing your PC.
4. Add a **block** rule for Kali at the top of the WAN rules, with logging on. Clear **Firewall > Diagnostics > States** and run the flood again. Wireshark on the victim should stay quiet, and the firewall log should fill up.
5. Optional: in Wireshark, export the packets as CSV and open them in the [network tool](https://mohannad-elkhaldy.github.io/network-traffic-triage/). It should report high ICMP activity.

The video puts Kali on your home network. This lab uses a separate network inside VirtualBox, so the flood never reaches your router or your family's devices.

Experiment 5 matters because hacked machines often call out to the attacker. Firewalls should check traffic leaving too.

After runs 3 and 5, open **Firewall > Log Files** and find your blocked attempts.

## 5. Save your proof

Put the scan files and screenshots of the rules and logs in [`results/`](results/).

## If it does not work

- Kali cannot reach the firewall: Kali's Adapter 1 must be on `cyberlab-wan`.
- The forward shows `filtered`: check **Disable reply-to**, check that the victim still has the same address, and that the web page runs (`curl localhost`).
- Rules seem ignored: old connections stay open. Clear them in **Firewall > Diagnostics > States**.
- Your own Kali already uses `192.168.1.x` on another adapter: switch that adapter off during the flood test.

## Status

Built and tested. All five experiments and the flood gave the expected result, see [`results/`](results/).

Built as a learning project. The idea comes from [a video by The Social Dork](https://www.youtube.com/watch?v=nuYT-fZgAVk).
