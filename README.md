# Linux HA Infrastructure Lab

**Two HAProxy load balancers, Keepalived failover, two Nginx servers, and HTTP monitoring.** Built as a post-capstone extension of the Computer Engineering project at Universitat Oberta de Catalunya (UOC).

## Try the current architecture on your PC

Install Docker with Linux containers (Docker Desktop or Docker Engine) and Docker Compose V2. From a terminal:

```bash
git clone https://github.com/xavierariasbosch6-cmyk/tfg-linux-ha-infrastructure.git
cd tfg-linux-ha-infrastructure
docker compose -f deploy/ha/compose.yaml up -d --build --wait --wait-timeout 120
```

Open [Grafana](http://127.0.0.1:3000) and look for **TFG - HTTP monitoring**. Follow the [Grafana login guide](https://grafana.com/docs/grafana/latest/setup-grafana/sign-in-to-grafana/) on first use and set a new password. From a terminal, check the website at its floating IP from the independent client:

```bash
docker compose -f deploy/ha/compose.yaml exec -T client wget -S -O - http://10.201.47.20:8080/
```

The VIP is inside the Docker network, so this command works without routing Docker Desktop's internal addresses into the host. Grafana is exposed only on localhost.

**Test a web backend failure, then primary HAProxy failover and recovery** (Linux, macOS, or WSL with Docker integration, from the repository root):

```bash
bash scripts/test_ha.sh
```

[Portable demo guide](docs/DEMO_HA.md) also has manual commands for PowerShell, monitoring notes and cleanup. The test first stops and restores one demo Nginx backend, then stops and restores the primary demo HAProxy. It checks exclusive VIP ownership and HTTP recovery at the same address.

## Architecture and evidence

[See the architecture diagram, request flow and failure modes](docs/ARCHITECTURE.md). The four roles are **LB1 and LB2** (HAProxy + Keepalived) and **node1 and node2** (Nginx). The floating IP is owned by one load balancer at a time; the active one distributes requests to both web servers.

## What was implemented and observed

- **Four-VM VMware lab:** two Nginx backends and two HAProxy load balancers. Keepalived moved the VIP to LB2 when HAProxy on LB1 stopped. A Windows client received HTTP 200 on the same address during takeover; the VIP returned to LB1 and HTTP worked again after recovery. See the [VMware guide, example configurations and evidence](docs/VMWARE_HA.md).
- **Monitoring:** Blackbox requests the VIP, Prometheus stores the measurements, and Grafana shows availability and probe duration. During a monitored VMware run the dashboard recorded at least one failed probe and subsequent recovery. The outage duration was **not measured**.
- **Scope:** the containers reproduce service failover within a single Docker host. The VMs also run on one physical host. Neither design demonstrates surviving the loss of that host.

## Earlier versions and reference material

- [Original three-VM capstone (June 2026)](docs/ORIGINAL_LAB.md): historical configuration and evidence before adding a second load balancer.
- [Legacy single-balancer Compose demo](docs/DEMO_LOCAL.md): backend failure and recovery only; retained as a smaller training example.
- [Monitoring reference](docs/MONITORING.md) and [engineering roadmap](docs/ROADMAP.md).

## Resumen en español

La versión actual del laboratorio tiene **dos Nginx, dos HAProxy, Keepalived y una IP flotante**, con monitorización en Grafana. El inicio rápido de arriba permite reproducir la conmutación sin descargar imágenes personales de VMware. La [guía del laboratorio de cuatro VMs](docs/VMWARE_HA.md) documenta la prueba original y sus límites.

**Author** · [Xavier Arias Bosch](https://github.com/xavierariasbosch6-cmyk)
