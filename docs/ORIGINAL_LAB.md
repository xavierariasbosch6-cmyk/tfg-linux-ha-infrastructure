# Original Ubuntu Server lab

This page summarizes the June 2026 Computer Engineering capstone at Universitat Oberta de Catalunya. The three figures are extracted from the author's final report. The later [Docker Compose demo](DEMO_LOCAL.md) has its own [test results](TEST_RESULTS.md).

## Architecture

Three Ubuntu Server VMs ran in VMware Workstation. The two web nodes hosted Nginx. HAProxy handled incoming HTTP requests and used round-robin routing and backend health checks. The VMs communicated on a private host-only network, with NAT available for outbound access.

![Original architecture diagram showing HAProxy and the two Nginx backends](../screenshots/original-lab-architecture.png)

*Original report, figure 2. The IP addresses shown are private lab addresses.*

## Configuration recovered from the VMs

These are byte-for-byte copies of selected files recovered from the three local VMware disks in read-only mode. The configuration represents the host-based Nginx stage, with both backends on port 80. The capstone later tested containerized Nginx on port 8080.

| Component | Original files |
| --- | --- |
| HAProxy load balancer | [HAProxy config](../configs/original/lb/haproxy.cfg), [Netplan](../configs/original/lb/netplan.yaml) |
| Node 1 | [Netplan](../configs/original/node1/netplan.yaml), [test response](../configs/original/node1/index.html) |
| Node 2 | [Netplan](../configs/original/node2/netplan.yaml), [test response](../configs/original/node2/index.html) |

The disks also contained the same [cloud-init Netplan file](../configs/original/cloud-init-netplan.yaml) on all three VMs. It sets DHCP on `ens33`, whereas the installer file specifies a static address on that interface. These files are historical evidence. The [two-balancer quickstart](DEMO_HA.md) is the runnable entry point for the current project.

## HTTP routing validation

The backend pages returned different response bodies. Four consecutive requests to the load balancer alternated between `SOY NODE2` and `SOY NODE1`, confirming routing to both backends in this test.

![Four consecutive curl requests alternating between Node 2 and Node 1](../screenshots/original-round-robin.png)

*Original report, figure 16.*

## Monitoring and scheduled checks

Prometheus and Node Exporter collected server metrics, with Grafana available for visualisation. A Bash script scheduled through cron recorded service and container status. The excerpt below shows Nginx and Docker active on node1 and the monitoring containers running. HAProxy was inactive on node1 because the load balancer ran on its own VM.

![Original service log showing Nginx, Docker and the monitoring containers on node1](../screenshots/original-service-check.png)

*Original report, figure 14.*

The architecture gives the web tier two backends. The single HAProxy instance remains a single point of failure.

For the current design and its verified failover, see [the four-VM extension](VMWARE_HA.md).
