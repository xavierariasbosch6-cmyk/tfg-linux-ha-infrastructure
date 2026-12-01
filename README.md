# Linux Infrastructure Lab

**Computer Engineering capstone · Universitat Oberta de Catalunya (UOC) · June 2026**

I built a three-VM Ubuntu Server lab with two Nginx web nodes and an HAProxy load balancer. I deployed containerized services with Docker, collected server metrics with Prometheus and Node Exporter, and scheduled service checks with Bash and cron.

| Start here | What you can see |
| --- | --- |
| [Original lab and evidence](docs/ORIGINAL_LAB.md) | Architecture diagram and actual captures of HTTP round-robin routing and scheduled service checks |
| [Docker Compose demo](docs/DEMO_LOCAL.md) | Two Nginx backends and HAProxy in a local demo you can run |
| [Recorded test results](docs/TEST_RESULTS.md) | Routing, backend failure and recovery checks from the later Compose demo |

## What I built and verified

- Configured a private VMware network with static addresses across three Ubuntu Server VMs.
- Configured HAProxy HTTP health checks and verified that repeated requests alternated between the two backends.
- Deployed Nginx in Docker and verified that traffic still reached the services through HAProxy.
- Set up Prometheus, Node Exporter and Grafana. Scheduled a Bash script with cron to log service and container status.

The lab had one HAProxy instance. Two backends provided redundancy for the web tier, with the load balancer remaining a single point of failure.

## Run the Docker Compose demo

The Docker Compose demo is a separate extension that reproduces the HAProxy and Nginx routing. The [GitHub Actions integration test](https://github.com/xavierariasbosch6-cmyk/tfg-linux-ha-infrastructure/actions/runs/39478467333) passed on 20 October 2026.

Clone the repository on a computer with Docker and Docker Compose V2:

```bash
git clone https://github.com/xavierariasbosch6-cmyk/tfg-linux-ha-infrastructure.git
cd tfg-linux-ha-infrastructure
docker compose -f deploy/local/compose.yaml up -d --wait
```

Open **http://127.0.0.1:8080** on that same computer. HAProxy routes requests to two Nginx containers. To test removal and recovery of a backend (requires Bash and curl):

```bash
bash scripts/test_local.sh
```

Clean up when finished:

```bash
docker compose -f deploy/local/compose.yaml down --remove-orphans
```

See [real test results from the Ubuntu Node2 VM](docs/TEST_RESULTS.md), plus the [complete demo and test instructions](docs/DEMO_LOCAL.md) and [implementation sources](deploy/local/). **This milestone validates backend availability only; HAProxy and the local host still remain single points of failure.**

## Further reading

- [Engineering roadmap](docs/ROADMAP.md)
- [Local recovery procedure for original VM files](docs/RECUPERAR_TFG.md)
- [Zero-budget cloud exploration](docs/CLOUD_0_EUR.md)

## Resumen en español

Trabajo de Fin de Grado de Ingeniería Informática de la UOC. El laboratorio reúne tres máquinas Ubuntu Server, dos nodos web con Nginx, un balanceador HAProxy, monitorización con Prometheus y Grafana y comprobaciones programadas con Bash y cron. [Ver capturas originales](docs/ORIGINAL_LAB.md) o [probar la demo posterior con Docker Compose](docs/DEMO_LOCAL.md).

**Author** · [Xavier Arias Bosch](https://github.com/xavierariasbosch6-cmyk)