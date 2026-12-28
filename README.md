# pfSense firewall lab

An attacker (Kali) tries to reach a victim (Ubuntu) that sits behind a pfSense firewall.
You change the rules and prove each change with a scan.

```
 Kali (attacker)              pfSense                    Ubuntu (victim)
 10.0.50.x        ---->  WAN 10.0.50.x | LAN 10.20.20.1  ---->  10.20.20.x
        network: cyberlab-wan                 network: cyberlab-lan
```

**You need:** Windows with VirtualBox 7, about 10 GB of free memory while all three run, 60 GB of disk, and a Kali machine.

## 1. Create the machines

1. Download the [Netgate Installer](https://www.pfsense.org/download/) (ISO; it asks for a free account) and [Ubuntu Desktop](https://ubuntu.com/download/desktop).
2. Unpack the pfSense file if it ends in `.gz`.
3. In PowerShell: `.\create-vms.ps1 -PfSenseIso <path> -UbuntuIso <path>`
4. In VirtualBox, set your Kali machine's Adapter 1 to **NAT Network**, `cyberlab-wan`.

## 2. Install pfSense

1. Start `lab-pfsense`. Choose the **first** network card as WAN (DHCP) and the **second** as LAN.
2. Set the LAN address to `10.20.20.1/24` with DHCP on. Pick pfSense **CE**.
3. When it restarts, remove the ISO from the machine.
4. The console now shows the WAN address, such as `10.0.50.4`. Write it down.

## 3. First setup, from Ubuntu

1. Install Ubuntu on `lab-ubuntu`, then run `sudo apt update && sudo apt install -y nginx`.
2. Open `https://10.20.20.1` in its browser. The certificate warning is normal here. Sign in with the default login from the pfSense guide and **set a new password**.
3. In **Interfaces > WAN**, untick **Block private networks**. In this lab the "internet" side uses private addresses, so leaving it on would hide what your own rules do. On a real firewall, keep it on.

## 4. The experiments

Run each scan on Kali: `./scan-from-kali.sh <WAN address> <name>`

| # | Change in pfSense | Name | What you should see |
| --- | --- | --- | --- |
| 1 | Nothing | `1-default` | Every port `filtered`: the firewall drops everything by default |
| 2 | **Firewall > NAT > Port Forward**: WAN TCP 8080 to the Ubuntu address, port 80 | `2-forward` | 8080 `open`, web page `HTTP 200` |
| 3 | **Firewall > Rules > WAN**: block from the Kali address, placed **above** the forward rule, logging on | `3-block-attacker` | 8080 `filtered` again |
| 4 | Move the block rule **below** the forward rule | `4-wrong-order` | 8080 `open`: rules are read from the top and the first match wins |
| 5 | **Firewall > Rules > LAN**: at the top, block LAN to any on TCP 4444, logging on | none | On Ubuntu, `nc -vz -w 3 <Kali address> 4444` fails while `nc -lvnp 4444` waits on Kali |

### The flood, as in the video

This shows an attack that works, then stops when you add a rule.

1. **Firewall > Rules > WAN**: pass any protocol from the Kali address to the Ubuntu address.
2. On Kali: `sudo ip route add 10.20.20.0/24 via <WAN address>`, then check that `ping -c 3 <Ubuntu address>` works.
3. On Ubuntu, start Wireshark. On Kali, run for 10 seconds: `sudo timeout 10 hping3 -1 -i u1000 <Ubuntu address>`. That is about 1,000 pings a second, enough to see clearly without freezing your PC.
4. Add a **block** rule for Kali at the top of the WAN rules, with logging on. Clear **Diagnostics > States** and run the flood again. Wireshark on Ubuntu should stay quiet, and the firewall log should fill up.
5. In Wireshark, export the packets as CSV and open them in the [network tool](https://slumpy-grumpy.github.io/network-traffic-triage/). It should report high ICMP activity.

The video puts Kali on your home network. This lab uses a separate network inside VirtualBox, so the flood never reaches your router or your family's devices.

Experiment 5 matters because hacked machines often call out to the attacker. Firewalls should check traffic leaving too.

After runs 3 and 5, open **Status > System Logs > Firewall** and find your blocked attempts.

## 5. Save your proof

Put the scan files and screenshots of the rules and logs in [`results/`](results/).

## If it does not work

- Kali cannot reach pfSense: both must be on `cyberlab-wan`, and pfSense's first adapter must be WAN.
- The forward shows `filtered`: check that Ubuntu still has the same address and that nginx runs (`curl localhost`).
- Rules seem ignored: old connections stay open. Clear them in **Diagnostics > States**.
- Very slow or broken web pages: tick **Disable hardware checksum offload** in **System > Advanced > Networking** and restart pfSense.

## Status

Ready to run, results to come. The setup files were checked piece by piece, but have not yet been run from start to finish on real machines.

Built as a learning project with an AI coding assistant. The idea comes from [a video by The Social Dork](https://www.youtube.com/watch?v=nuYT-fZgAVk).
