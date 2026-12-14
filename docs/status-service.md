# Rehearse the private status service

The status service reports its build revision and responds to liveness and readiness checks. The workload runs as UID and GID 65532 with a read-only filesystem, no Linux capabilities, and no mounted Kubernetes credentials. K3s runs in a disposable Docker cluster with its API bound to loopback. The service is ClusterIP-only. A NetworkPolicy denies pod ingress and egress, and Kubernetes can still run node health probes. The namespace's `status-reader` Role can be bound to an authorized operator.

## Run the rehearsal

Use Bash, curl, a local Linux-container Docker engine with Buildx, k3d v5.9.0, and kubectl v1.37.3. Use Go 1.26.12 for source checks. The rehearsal exports two local image archives with a disposable BuildKit builder so it can leave your existing image tags alone. It imports them into a disposable cluster, checks each rollout via a loopback port-forward, and removes the builder, cluster, archives, and temporary kubeconfig on exit.

```sh
(cd status-service && go fmt ./... && go vet ./... && go test -race ./...)
docker buildx build --check status-service
bash scripts/rehearse-status.sh
```

Look for the verified release sequence `lab-v1`, `lab-v2`, `lab-v1`. The final verification follows `kubectl rollout undo`. Apply the previous overlay to persist a rollback in a declarative deployment so the selected manifests and live Deployment agree.

To build an ARM64 image without pushing it, set the Buildx target platform. Run it on an ARM64 host or under local ARM64 emulation.

```sh
docker buildx build --platform linux/arm64 --build-arg RELEASE=lab-v1 \
  --load -t scoifa-status:lab-arm64 status-service
```

## Sample resources

To measure a cluster interactively, follow the create, import and first-apply commands in [the rehearsal script](../scripts/rehearse-status.sh), using a temporary kubeconfig and a dedicated cluster name. After the rollout, use `kubectl -n scoifa-status top pod --containers` for the status process and `docker stats --no-stream` on the server container for the full K3s node. The metrics server can take a minute to collect the first sample.

For a load sample, run `kubectl -n scoifa-status port-forward --address 127.0.0.1 service/status 18080:8080` and make repeated requests to `http://127.0.0.1:18080/status` while sampling. Stop the port-forward, delete your test cluster and remove its temporary kubeconfig when finished.

## Recorded results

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
