# Run the private status service

Build the Go application from [scoifa/services](https://github.com/scoifa/services).
Use the [cluster rehearsal](https://github.com/scoifa/cluster) to run it with
the approved synthetic project site. That repository owns the Kubernetes
manifests, access policies, and rollout and recovery tests.

For NixOS host setup and commissioning, use the
[node provisioning guide](node-provisioning.md).

## Node Kit v0.2 measurements

The [original status-only rehearsal](https://github.com/scoifa/infra/blob/6364d6b926d9a171bd65323b52da725599c495b6/docs/status-service.md)
records the exact commands and the resources measured below.

An x86-64 workstation ran Docker Engine 28.4.0 in WSL2, k3d v5.9.0, and one K3s v1.37.3+k3s1 server. Traefik, ServiceLB, and local storage were disabled. The Kubernetes API bound to loopback, and `/healthz`, `/readyz`, and `/status` returned the expected values at every revision. The Linux AMD64 `scoifactl cluster status` command reported the server as Ready. The ARM64 image passed Docker health, readiness, and clean SIGTERM exit under emulation.

| Observation | Result |
| --- | --- |
| Docker Engine image size | 2,795,409 B AMD64 and 2,539,282 B ARM64 |
| Status pod at idle | 1 millicore, 1 MiB |
| Status pod during 500 successful loopback requests over 37 seconds | 2–7 millicores, 2 MiB across three samples |
| K3s node container during the request sample | 8.0–24.9% Docker CPU, 646–650 MiB |
| Per-pod requests and limits | 10m CPU and 16 MiB requested, 100m and 32 MiB limited |

The status workload is small enough to consider for a future private Pi 4 trial. The control plane and host need most of the headroom. K3s lists two cores and 2 GB of RAM as its server minimum before workload overhead. Older K3s profiling on a Pi 4B reported roughly 1.6 GB for a server with a workload and SQLite. A Pi 4 with at least 4 GB and the planned SSD is a reasonable candidate after operator access, RAM, cooling, and approval are confirmed. The 2 GB model has limited headroom for the host and other workloads.

The results cover a workstation and ARM64 emulation. Physical boot, networking, thermal behavior, and sustained load still require approved tests on the Pi.

- [K3s hardware requirements](https://docs.k3s.io/installation/requirements#hardware)
- [K3s resource profiling](https://docs.k3s.io/reference/resource-profiling)
