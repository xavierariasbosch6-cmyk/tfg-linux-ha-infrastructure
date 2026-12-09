# Current architecture: four VMs, two layers of redundancy

```mermaid
flowchart LR
    Client["Windows or an independent client"]
    VIP["Floating IP (VIP)"]
    subgraph Lab["Private VMware network · one physical host"]
      LB1["LB1 · HAProxy + Keepalived"]
      LB2["LB2 · HAProxy + Keepalived"]
      N1["node1 · Nginx"]
      N2["node2 · Nginx"]
      LB1 <-->|"VRRP · health and priority"| LB2
      LB1 --> N1
      LB1 --> N2
      LB2 --> N1
      LB2 --> N2
    end
    Client --> VIP
    VIP -->|"Owner before failure"| LB1
    VIP -.->|"Owner after failover"| LB2
    Probe["Blackbox HTTP probe"] --> VIP
    Prom["Prometheus"] -->|"Scrapes probe results"| Probe
    Grafana["Grafana"] -->|"Queries samples"| Prom
```

Only **one** load balancer owns the floating IP at a time. Both are configured to serve the same two Nginx backends. In normal operation LB1 owns the IP because its priority is higher. The dashed path is an alternative, not simultaneous traffic to both owners.

## What happens during a request or a failure?

1. A client requests the floating IP rather than a specific LB. The active HAProxy forwards it to a healthy Nginx server. The two Nginx servers have different response bodies so routing can be verified.
2. **Web backend failure:** HAProxy health checks remove the failing backend from rotation; the load balancer and its VIP do not need to move.
3. **Primary HAProxy failure:** Keepalived's local service check fails. The primary relinquishes the VIP and the lower-priority peer takes over. The client can retry the **same IP address**. Restoring HAProxy lets LB1 take the IP back after the local check recovers.
4. **Observability:** Blackbox requests the VIP independently of both LBs, Prometheus keeps the result, and Grafana shows whether a request worked and how long it took. A 20-second rolling minimum makes an observed failure visible; it is not an outage timer.

## What a reviewer can run

| Path | Reproduces | How to verify |
| --- | --- | --- |
| [Portable Docker demo](DEMO_HA.md) | Two load balancers, Keepalived, two Nginx backends, independent client and monitor | Launch from a fresh clone; run the failover check; inspect the local Grafana dashboard |
| [Four-VM VMware lab](VMWARE_HA.md) | The same roles in four separate Ubuntu VMs | Follow the private-network setup and repeat the Windows HTTP and VIP ownership checks |
| [Historical three-VM capstone](ORIGINAL_LAB.md) | Only the earlier single-balancer design | Use as a reference, not as the current quickstart |

The monitored VMware run captured at least one failing probe and recovery. No claim is made about zero downtime, exact outage duration, or physical-host resilience. SSH keys, personal VM images, and passwords are not required or distributed.
