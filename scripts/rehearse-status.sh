#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "$0")/.."
umask 077

endpoint=${DOCKER_HOST:-$(docker context inspect --format '{{.Endpoints.docker.Host}}')}
case "$endpoint" in
  unix://* | npipe://*) ;;
  *) echo "Use a local Docker engine for this rehearsal." >&2; exit 1 ;;
esac

case "$(docker info --format '{{.OSType}}/{{.Architecture}}')" in
  linux/x86_64 | linux/amd64) platform=linux/amd64 ;;
  linux/aarch64 | linux/arm64) platform=linux/arm64 ;;
  *) echo "Use a Linux AMD64 or ARM64 Docker engine." >&2; exit 1 ;;
esac

work=$(mktemp -d)
cluster="scoifa-status-$RANDOM-$RANDOM"
created=false
builder_created=false
export KUBECONFIG="$work/kubeconfig"

cleanup() {
  local result=$?
  if "$created"; then
    k3d cluster delete "$cluster" || result=1
  fi
  if "$builder_created"; then
    docker buildx rm "$cluster" || result=1
  fi
  rm -f -- "$work/kubeconfig" "$work/lab-v1.tar" "$work/lab-v2.tar" "$work/forward.log" || result=1
  rmdir -- "$work" || result=1
  return "$result"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

verify_revision() (
  revision=$1
  kubectl -n scoifa-status rollout status deployment/status --timeout=90s
  kubectl -n scoifa-status port-forward --address 127.0.0.1 service/status :8080 >"$work/forward.log" 2>&1 &
  forward=$!
  trap 'kill "$forward" 2>/dev/null || true; wait "$forward" 2>/dev/null || true' EXIT

  for ((attempt=0; attempt<50; attempt++)); do
    port=$(sed -nE 's/^Forwarding from 127\.0\.0\.1:([0-9]+) -> 8080.*/\1/p' "$work/forward.log")
    if [[ -n "$port" ]]; then
      url="http://127.0.0.1:$port"
      if [[ "$(curl --noproxy 127.0.0.1 -fsS --max-time 5 "$url/healthz")" == ok &&
            "$(curl --noproxy 127.0.0.1 -fsS --max-time 5 "$url/readyz")" == ready &&
            "$(curl --noproxy 127.0.0.1 -fsS --max-time 5 "$url/status")" == '{"release":"'"$revision"'"}' ]]; then
        printf 'Verified health, readiness, and release %s.\n' "$revision"
        exit 0
      fi
      printf 'Expected healthy, ready service with release %s.\n' "$revision" >&2
      exit 1
    fi
    sleep 0.2
  done

  cat "$work/forward.log" >&2
  exit 1
)

docker buildx create --name "$cluster" --driver docker-container \
  --driver-opt image=docker.io/moby/buildkit:v0.35.2@sha256:806a47f64ca083ba5729962932a9a5221cce2caf09948e20e671161835091f0c
builder_created=true

for revision in lab-v1 lab-v2; do
  docker buildx build --builder "$cluster" --platform "$platform" --build-arg "RELEASE=$revision" \
    --tag "scoifa-status:$revision" --output "type=docker,dest=$work/$revision.tar" status-service
done

k3d cluster create "$cluster" --config deploy/status/k3d.yaml
created=true
k3d kubeconfig get "$cluster" >"$KUBECONFIG"
case "$(kubectl config view --minify -o jsonpath='{.clusters[0].cluster.server}')" in
  https://127.0.0.1:*) ;;
  *) echo "Expected a loopback-only Kubernetes API." >&2; exit 1 ;;
esac

k3d image import "$work/lab-v1.tar" "$work/lab-v2.tar" --cluster "$cluster"
kubectl apply -k deploy/status/overlays/lab-v1
verify_revision lab-v1

kubectl apply -k deploy/status/overlays/lab-v2
verify_revision lab-v2

kubectl -n scoifa-status rollout undo deployment/status
verify_revision lab-v1
