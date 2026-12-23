# vllm-play

Small project to test vLLM.

## Prerequisites

* Docker Engine 29.10.1
* Docker Compose v5.8.0
* Enable Docker Engine job extension. See [Compose job documentation here](https://docs.docker.com/compose/how-tos/jobs/#prerequisites)

## Quick Start

Use Compose to start the vLLM server for [online serving](https://docs.vllm.ai/en/latest/getting_started/quickstart/#online-serving)
and Prometheus for metrics collection:

```sh
make compose

docker compose -p vllm ps -a
```

Default model is Qwen/Qwen2.5-1.5B-Instruct; can be overridden by setting the
`MODEL` environment variable.

Wait till the vLLM server is `healthy`:

```sh
docker compose ps --format json | jq .Status
```

Send sample queries to confirm server readiness:

```sh
make readiness
```

Use streaming inference:

```sh
make stream
```

Run [offline inference](https://docs.vllm.ai/en/latest/getting_started/quickstart/#offline-batched-inference):

```sh
make offline
```

The offline inference spawns an independent vLLM server and runs a batch of
queries against it.

Clean up:

```sh
make down
```

## Observability

Access Prometheus console at <http://localhost:9090>. vLLM targets should appear
healthy in the targets page. See [METRICS.md](METRICS.md) for details on the
metrics exposed by vLLM.

## Benchmark

Benchmark vLLM online serving throughput:

```sh
make bench

docker compose -p vllm-bench ps -a
```

It launches a vLLM server and runs a benchmark against it. The model can be
overridden by setting the `MODEL` environment variable.

The benchmark result is written to the hosts `./results` directory.

## Kubernetes

Create a new `kind` cluster:

```sh
make kind
```

Deploy the vLLM server CPU image:

```sh
make k8s/deploy
```

## LICENSE

See [LICENSE](LICENSE) for details.
