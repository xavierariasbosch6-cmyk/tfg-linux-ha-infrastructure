# Four-VM VMware lab: load-balancer failover

This is a post-capstone extension, separate from the [original three-VM lab](ORIGINAL_LAB.md) and the [single-host Compose demo](DEMO_LOCAL.md). The files in [deploy/vmware-ha](../deploy/vmware-ha/) are public example configurations with a consistent sample subnet, **not an export of the original VMs**.

```text
Client Windows -> VIP:80 -> active HAProxy (LB1 or LB2)
                                 |
                         Nginx node1 / node2

Blackbox -> VIP:80; Prometheus -> Blackbox; Grafana -> Prometheus
```

## Bring up a private lab

1. Prepare four Ubuntu Server VMs on a private VMware host-only network (the same virtual switch for all four). The lab addresses below are examples; pick an unused subnet and addresses outside the DHCP pool, or reserve them. Keep DHCP/NAT for package download on a separate, non-overlapping network if needed. Enable SSH only on the private network if you need it. Clones must have distinct MAC addresses and DHCP identities; do not copy private keys into the repo.
2. Use a distinct fixed address per VM. Start with the [Netplan example](../deploy/vmware-ha/netplan.example.yaml) and adapt the interface and address. Configure only its **own** address in Netplan; do not set the VIP there. On a lab-only adapter the Netplan settings can be `dhcp4: false` and `addresses: [192.168.56.101/24]` for node1, with the appropriate address and interface on each VM. Preserve your existing management route. Verify with `ip -br -4 addr`; apply network changes from the VMware console with `sudo netplan try`, not across the network being changed.

| Role | Example addresses |
| --- | --- |
| Windows host-only adapter | `192.168.56.1/24` |
| node1, node2 | `192.168.56.101/24`, `192.168.56.102/24` |
| LB1, LB2 | `192.168.56.11/24`, `192.168.56.12/24` |
| Virtual address (VIP) | `192.168.56.20/24`, owned by only one load balancer |

3. On the web VMs, install Nginx (`sudo apt install nginx`), use [the sample pages](../configs/original/) for node1 and node2 or give each server a distinct index page, and start Nginx. From **each** load balancer, verify HTTP 200 on **both** backend addresses before enabling Keepalived.
4. On both load balancer VMs, install HAProxy and Keepalived (`sudo apt install haproxy keepalived`). Back up any existing configuration. Adapt the [HAProxy example](../deploy/vmware-ha/haproxy.cfg) to the two backend IPs and install it as `/etc/haproxy/haproxy.cfg` on both. Validate with `sudo haproxy -c -f /etc/haproxy/haproxy.cfg`, then enable/start it with `sudo systemctl enable --now haproxy`. If replacing a running configuration, reload after validation. The sample listens on port 80; use it only in the isolated lab.
5. Install the matching [LB1](../deploy/vmware-ha/keepalived-lb1.conf) and [LB2](../deploy/vmware-ha/keepalived-lb2.conf) configurations as `/etc/keepalived/keepalived.conf`. Set the real interface names, each server's own unicast source address and the other server's peer address. Keep the same VIP and VRRP ID on both, with a higher priority on LB1. Ensure peers can exchange VRRP protocol 112 on the private lab network. Check `sudo keepalived --config-test` on each VM, then run `sudo systemctl start keepalived` on LB1 followed by LB2. Confirm `ip -br -4 addr` shows the VIP **only on LB1** before proceeding.

Both peers start in BACKUP and elect an owner. The tracked script checks whether the local HAProxy systemd unit is active; it does not on its own check application health. HAProxy independently checks both Nginx backends by HTTP.

## Test failover and failback

- From the Windows host, run `curl.exe -i --max-time 5 http://192.168.56.20/` (use your VIP). Record HTTP 200 and verify which LB owns the address from the VM consoles.
- In the **LB1** console or its own-IP SSH session, run `sudo systemctl stop haproxy`. Leave Keepalived running. This simulates a service failure, not a VM or host power loss.
- After the health checks, look for the VIP on LB2 and verify that it is absent from LB1. Repeat the **same** client request. Expected: HTTP 200 from the same IP, now owned by LB2.
- Always restore with `sudo systemctl start haproxy` on LB1, even if the test fails. Verify the VIP returns to LB1 and HTTP still returns 200. If both peers hold the VIP, stop the test and check their interface, unicast peers and VRRP communication.
- To observe the exercise, follow the [monitoring instructions](MONITORING.md#four-vm-lab-monitoring) and keep the observer running on a machine other than the LB being stopped.

## Observed results, December 2026

In a four-VM VMware lab, the Windows client received HTTP 200 before the failure. Stopping HAProxy on LB1 moved the VIP to LB2, and repeat requests to the unchanged address returned HTTP 200. Restoring HAProxy moved the VIP back to LB1; both Nginx backend pages were subsequently observed from Windows.

In a later monitored run, Blackbox probed the VIP, Prometheus stored samples every four seconds, and Grafana showed at least one unsuccessful probe followed by recovery. The dashboard used a 20-second rolling minimum to make a brief failure visible when the display sampled less frequently. **Neither the interruption duration nor zero downtime was established.** All VMs ran on one physical host, so the lab does not cover loss of that host.

During lab setup, two Ubuntu VMs reported duplicate DHCP leases. On the affected web node, setting Netplan's `dhcp-identifier: mac` for the networkd-managed adapters resulted in different DHCP addresses while preserving the static HAProxy backend address. This was an observed fix for the lab, not a universal DHCP remedy.
