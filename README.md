# vllm-play

A small project for trying out vLLM and Kinference on CPU, with Docker Compose
and Kubernetes.

## Table of Contents

* [Prerequisites](#prerequisites)
  * [Docker Setup](#docker-setup)
  * [K8s Setup](#k8s-setup)
* [Quick Start](#quick-start)
* [Observability](#observability)
* [Benchmark](#benchmark)
* [Kubernetes](#kubernetes)
  * [kinference](#kinference)
  * [Clean up](#clean-up)
* [LICENSE](#license)

## Prerequisites

### Docker Setup

* Docker Engine 29.10.1
* Docker Compose v5.8.0
* The Docker Engine job extension must be enabled. See the
  [Compose job documentation](https://docs.docker.com/compose/how-tos/jobs/#prerequisites).

### K8s Setup

* [KinD 0.33.0](https://kind.sigs.k8s.io/)
* [kubectl](https://kubernetes.io/docs/tasks/tools/#kubectl)
* [Helm v4.3.3](https://helm.sh/)

## Quick Start

Start the vLLM server for [online serving](https://docs.vllm.ai/en/latest/getting_started/quickstart/#online-serving)
and Prometheus for metrics collection, then list the containers:

```sh
make compose

docker compose -p vllm-play ps -a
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

## Observability

The Prometheus console is at <http://localhost:9090>. The `vllm-server` target
should show as healthy on the Targets page. See [METRICS.md](METRICS.md) for the
metrics vLLM exposes.

## Benchmark

Benchmark vLLM online serving throughput:

```sh
make bench

docker compose -p vllm-play ps -a
```

This stops any running stack, starts a vLLM server and runs `vllm bench serve`
against it. Override the model with the `MODEL` environment variable.

Results are written to `./results` on the host.

## Kubernetes

Create a new `kind` cluster:

```sh
make k8s/kind
```

Deploy the vLLM CPU image with the ZMQ KV-event publisher enabled:

```sh
make k8s/qwen-vllm
```

### kinference

Install the Gateway API CRDs, the Buoyant gateway and [kinference](https://kinference.ai):

```sh
make k8s/kinf
```

Deploy the kinference worker set, inference pool, gateway and route to the vLLM
server:

```sh
make k8s/kinf-qwen-vllm
```

Port-forward the gateway and send a chat request to the inference pool:

```sh
kubectl -n vllm-play port-forward svc/kinference-gw-gatewayd 8080
curl -d '{"model":"qwen-simple", "messages":[{"role":"user","content":"hello world"}]}' -H 'content-type: application/json' localhost:8080/v1/chat/completions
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
