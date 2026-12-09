# HTTP monitoring with Blackbox, Prometheus and Grafana

Blackbox sends an HTTP request to the service. Prometheus stores the result, and Grafana plots availability and probe duration. The Compose files use pinned image versions, named data volumes and local-only host ports.

## Current full demo

The [two-balancer quickstart](DEMO_HA.md) already starts this monitoring stack and targets the floating IP. The options below are for the smaller historical demo or for monitoring the VMware lab separately.

## Start the historical monitored Docker demo

From the repository root, with Docker and Compose V2:

```bash
docker compose -f deploy/local/compose.yaml --profile monitoring up -d --wait
```

Open [Grafana](http://127.0.0.1:3000) on the same host, sign in with the initial credentials shown in the [Grafana sign-in guide](https://grafana.com/docs/grafana/latest/setup-grafana/sign-in-to-grafana/), and set a new password. Do not commit credentials. Open **TFG - HTTP monitoring** in Dashboards; the Prometheus source and both panels are provisioned from this repository. Allow several seconds for samples to appear.

The probe uses `http://lb:8080/` on the Compose network. [The existing test](../scripts/test_local.sh) verifies failure and recovery of a **web backend**, not a second load balancer. The default unmonitored Compose command still starts only the core demo.

```bash
curl -fsS 'http://127.0.0.1:9090/api/v1/query?query=probe_success'
curl -fsS 'http://127.0.0.1:3000/api/health'
docker compose -f deploy/local/compose.yaml --profile monitoring down
```

In the Prometheus response, expect a `vip-http` result whose sample value is `"1"` while the web is responding. An empty result is not the same as a failed probe. The documented `down` keeps named volumes; do not add `-v` if you want to retain them.

## Four-VM lab monitoring

Run the stack from a Linux/Docker host on the private lab network that will remain running during the test. The lab test used node2 while stopping **HAProxy on LB1**; an independent host is preferable if testing loss of node2 itself. Confirm that the monitor host can reach the VIP before starting.

1. Copy `deploy/vmware-monitoring/prometheus.example.yml` to an untracked local file outside the repository. Replace the sample target `http://192.168.56.20/` with the VIP in your lab.
2. Start the stack using the absolute path to that configuration:

```bash
TFG_PROMETHEUS_CONFIG=/absolute/path/to/your-prometheus.yml \
  docker compose -f deploy/vmware-monitoring/compose.yaml up -d
```

3. Run the Prometheus query above on the monitor host. If viewing Grafana from a different PC, forward port 3000 through an existing SSH connection to the monitor's **own** IP, not the VIP:

```text
ssh -N -L 127.0.0.1:3000:127.0.0.1:3000 user@monitor-host
```

4. Follow the [controlled Keepalived test](VMWARE_HA.md#test-failover-and-failback). Keep one client outside the LB being stopped. The monitoring-only stack and the monitored Compose demo use the same local ports, so don't run both on one host at the same time.

## Interpret the panels

- `probe_success`: 1 means the endpoint passed that probe; 0 means it failed. No data can instead mean monitoring itself is unavailable.
- The availability panel displays `min_over_time(probe_success[20s])`: a failure remains visible in a rolling window. Its width is **not the outage duration**.
- Probe duration is converted from seconds to milliseconds. It includes the request as observed by Blackbox, not just application processing time.
- Scrape cadence and request timeout limit what can be detected. Lack of a failed sample is not proof of uninterrupted service.
