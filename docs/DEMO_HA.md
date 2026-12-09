# Reproduce the current two-balancer lab on one PC

Use a private Docker bridge with Linux containers. This is a portable recreation of the four-VM design, not an export of the author's VMware disks. See [the real VMware test](VMWARE_HA.md) for what was observed on the VMs.

```text
Independent client / Blackbox -> VIP 10.201.47.20:8080
                                    |
                   lb1 + haproxy1 OR lb2 + haproxy2
                                    |
                             Nginx node1 / node2

Prometheus -> Blackbox; Grafana -> Prometheus
```

There are two load balancers, not an extra proxy. Each HAProxy container shares the network namespace of its own Keepalived container. Keepalived checks that HAProxy responds on that namespace's loopback, and the pair exchanges VRRP over the private bridge. The capabilities required to move the IP address are granted only to the two Keepalived containers. No host networking or privileged container is used.

## Start and verify

Run the [README quickstart](../README.md#try-the-current-architecture-on-your-pc). The demo publishes Grafana on `127.0.0.1:3000` and Prometheus on `127.0.0.1:9090`. The client container reaches the VIP without adding routes to Windows or macOS. Initial images/build packages require Internet access; no cloud account is used.

For an automated test, run `bash scripts/test_ha.sh` from the repository root. The script first stops one Nginx backend, waits for three consecutive good responses from the other, and restores it; then it tests the two HAProxy instances. Both backends have fixed demo-network addresses so HAProxy sees the same targets after a stop/start.

For a manual two-balancer test from PowerShell or another terminal:

```text
docker compose -f deploy/ha/compose.yaml exec -T lb1 ip -br -4 addr show eth0
docker compose -f deploy/ha/compose.yaml exec -T client wget -S -O - http://10.201.47.20:8080/
docker compose -f deploy/ha/compose.yaml stop haproxy1
```

Wait a few seconds. Check that the VIP is on **LB2 only**, then repeat the same HTTP request:

```text
docker compose -f deploy/ha/compose.yaml exec -T lb2 ip -br -4 addr show eth0
docker compose -f deploy/ha/compose.yaml exec -T client wget -S -O - http://10.201.47.20:8080/
docker compose -f deploy/ha/compose.yaml start haproxy1
```

Always restore `haproxy1` after the test. Verify failback by checking both adapters again, then request the same endpoint. The web response header `X-Backend-Node` identifies the **web backend**, not the load balancer. Inspect both IP tables to identify the active load balancer.

## Monitor and clean up

The provisioned **TFG - HTTP monitoring** dashboard shows HTTP probe duration and a 20-second rolling minimum of probe success. A zero is evidence of a failed sample, not the length of the outage. With four-second sampling, a shorter failure can go undetected.

```bash
docker compose -f deploy/ha/compose.yaml down
```

This keeps the two named data volumes. Stop the old monitored demo if it already uses host ports 3000/9090. If `10.201.47.0/24` overlaps a local Docker or VPN network, adjust the pool and addresses consistently in `deploy/ha/compose.yaml`, both Keepalived configurations, `monitoring/prometheus-ha.yml`, and the test script before deploying. This lab demonstrates service interruption only; it cannot protect one PC from its own failure.
