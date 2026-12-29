# vllm-play

A small project for trying out vLLM and Kinference on CPU and GPU, with Docker
Compose and Kubernetes.

## Table of Contents

* [Prerequisites](#prerequisites)
  * [Docker Setup](#docker-setup)
  * [K8s Setup](#k8s-setup)
* [Quick Start with Docker Compose](#quick-start-with-docker-compose)
  * [Observability](#observability)
  * [Benchmark](#benchmark)
* [Quick Start with KinD](#quick-start-with-kind)
  * [kinference](#kinference)
  * [Observability](#observability-1)
  * [Clean up](#clean-up)
* [LICENSE](#license)

## Prerequisites

These setups are tested on AWS with the following EC2 types:

* `c7i.2xlarge` for CPU
* `g6.xlarge` for GPU

### Docker Setup

* Docker Engine 29.10.1
* Docker Compose v5.8.0
* The Docker Engine job extension must be enabled. See the
  [Compose job documentation](https://docs.docker.com/compose/how-tos/jobs/#prerequisites).

### K8s Setup

* [KinD 0.33.0](https://kind.sigs.k8s.io/)
* [kubectl](https://kubernetes.io/docs/tasks/tools/#kubectl)
* [Helm v4.3.3](https://helm.sh/)

## Quick Start with Docker Compose

Set the `COMPOSE_PROFILES` environment variable to either `cpu` or `gpu` depending
on your hardware. If not set, the default is `cpu`.

Start the vLLM server for [online serving](https://docs.vllm.ai/en/latest/getting_started/quickstart/#online-serving)
and Prometheus for metrics collection, then list the containers:

```sh
make compose
```

The default model is `Qwen/Qwen2.5-1.5B-Instruct`. Override it with the `MODEL`
environment variable.

Wait until the vLLM server is `healthy`:

```sh
docker compose -p vllm-play ps --format json | jq .Status
```

Send sample queries to confirm the server is ready. This calls the `/version`,
`/metrics`, `/v1/models`, `/v1/completions` and `/v1/chat/completions` endpoints:

```sh
make readiness
```

Run a streaming chat completion against the server:

```sh
make stream
```

Run [offline inference](https://docs.vllm.ai/en/latest/getting_started/quickstart/#offline-batched-inference):

```sh
make offline
```

Offline inference does not use the running server. It loads its own vLLM engine
in a separate container and runs a batch of prompts through it.

Clean up:

```sh
make down
```

### Observability

The Prometheus console is at <http://localhost:9090>. The `vllm-server` target
should show as healthy on the Targets page. See [METRICS.md](METRICS.md) for the
metrics vLLM exposes.

### Benchmark

Benchmark vLLM online serving throughput:

```sh
make bench

docker compose -p vllm-play ps -a
```

This stops any running stack, starts a vLLM server and runs `vllm bench serve`
against it. Override the model with the `MODEL` environment variable.

Results are written to `./results` on the host.

## Quick Start with KinD

Create a new KinD cluster:

```sh
make k8s/kind
```

Deploy kube-prometheus-stack for metrics collection:

```sh
make k8s/kube-prometheus-stack
```

Run this before `make k8s/qwen-vllm` and `make k8s/kinf`. It installs the
Prometheus Operator CRDs that the vLLM `ServiceMonitor` and the kinference
`PodMonitor` need.

Deploy the vLLM CPU image with the ZMQ KV-event publisher enabled:

```sh
make k8s/qwen-vllm
```

`make k8s/qwen-vllm` applies a `ServiceMonitor`([k8s/vllm/service-monitor.yaml](k8s/vllm/service-monitor.yaml))
that selects the `qwen-vllm` service and scrapes `/metrics` on its `http` port.
See [METRICS.md](METRICS.md) for the metrics vLLM exposes.

### kinference

Install the Gateway API CRDs, the Buoyant gateway and [kinference](https://kinference.ai):

```sh
make k8s/kinf
```

Kinference is deployed with `podMonitor.enabled=true` and
`grafanaDashboard.enabled=true`.

Deploy the kinference worker set, inference pool, gateway and route to the vLLM
server:

```sh
make k8s/kinf-qwen-vllm
```

Port-forward to the gateway and send a chat request to the inference pool:

```sh
kubectl -n vllm-play port-forward svc/kinference-gw-gatewayd 8080

curl -d '{"model":"qwen-simple", "messages":[{"role":"user","content":"hello world"}]}' -H 'content-type: application/json' localhost:8080/v1/chat/completions
```

### Observability

Port-forward to the Prometheus console:

```sh
kubectl -n vllm-play port-forward svc/kube-prometheus-stack-prometheus 9090
```

The Prometheus console is at <http://localhost:9090>. The `qwen-vllm` service
should show as healthy on the Targets page.

Port-forward to the Grafana dashboard:

```sh
kubectl -n vllm-play port-forward svc/kube-prometheus-stack-grafana 3000:80
```

The Grafana dashboard is available at <http://localhost:3000>. The default
username is `admin`. Get the password with:

```sh
kubectl -n vllm-play get secret kube-prometheus-stack-grafana -o jsonpath='{.data.admin-password}' | base64 -d;echo
```

### Clean up

Delete the `vllm-play` namespace and everything deployed in it:

```sh
make k8s/clean
```

Delete the whole `kind` cluster:

```sh
make k8s/purge
```

## LICENSE

See [LICENSE](LICENSE) for details.
