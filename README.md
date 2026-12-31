# vllm-play

A small project for trying out vLLM and Kinference on CPU and GPU, with Docker
Compose and Kubernetes.

## Table of Contents

* [Prerequisites](#prerequisites)
  * [Docker Setup](#docker-setup)
  * [GPU Setup](#gpu-setup)
  * [K8s Setup](#k8s-setup)
  * [nvkind Setup](#nvkind-setup)
* [Quick Start with Docker Compose](#quick-start-with-docker-compose)
  * [Observability](#observability)
  * [Benchmark](#benchmark)
    * [Benchmark (CPU)](#benchmark-cpu)
    * [Benchmark (GPU)](#benchmark-gpu)
* [Quick Start with KinD](#quick-start-with-kind)
  * [kinference](#kinference)
  * [Observability](#observability-1)
  * [Clean up](#clean-up)
* [Quick Start with nvkind](#quick-start-with-nvkind)
* [LICENSE](#license)

## Prerequisites

These setups are tested on AWS with the following EC2 types:

* `c7i.2xlarge` for CPU
* `g6.xlarge` for GPU

### Docker Setup

* [Docker Engine 29.10.1](https://docs.docker.com/engine/)
* [Docker Compose v5.8.0](https://docs.docker.com/compose/)
* The Docker Engine job extension must be enabled. See the
  [Compose job documentation](https://docs.docker.com/compose/how-tos/jobs/#prerequisites).

### GPU Setup

GPU runs need the NVIDIA driver and the NVIDIA Container Toolkit. See
[GPU.md](GPU.md) for the steps on Ubuntu 24.04.

### K8s Setup

* [KinD 0.33.0](https://kind.sigs.k8s.io/)
* [kubectl](https://kubernetes.io/docs/tasks/tools/#kubectl)
* [Helm v4.3.3](https://helm.sh/)

### nvkind Setup

* [KinD 0.33.0](https://kind.sigs.k8s.io/)
* [kubectl](https://kubernetes.io/docs/tasks/tools/#kubectl) (to create `nvkind` cluster)
* [Golang 1.27](https://go.dev/doc/install)
* jq
* `gcc` (to build `nvkind` - see [GPU.md](GPU.md))

## Quick Start with Docker Compose

Set the `COMPUTE_TYPE` make variable to either `cpu` or `gpu` depending on your
hardware. The default is `cpu`. It selects the image (`vllm/vllm-openai-cpu` or
`vllm/vllm-openai`) and is written to `.env` as `COMPOSE_PROFILES`. The Makefile
unexports `COMPOSE_PROFILES`, so a value set in your shell is ignored by make
targets.

Other default configurations are written to `.env` by Make targets.

Start the vLLM server for [online serving](https://docs.vllm.ai/en/latest/getting_started/quickstart/#online-serving)
and Prometheus for metrics collection, then list the containers:

```sh
make compose [COMPUTE_TYPE=cpu|gpu]

make ps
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
make offline [COMPUTE_TYPE=cpu|gpu]
```

Offline inference does not use the running server. It loads its own vLLM engine
in a separate container and runs a batch of prompts through it. The model is
`facebook/opt-125m`, set in [examples/offline-basic.py](examples/offline-basic.py);
`MODEL` does not apply. It stops the running stack first, because a GPU offline
run needs the GPU to itself.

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
make bench [COMPUTE_TYPE=cpu|gpu]

make ps
```

This stops the running stack, starts `vllm-server-<type>`, waits until it is
healthy, then runs `vllm bench serve` against it. Override the model with the
`MODEL` environment variable. Results are written to `./results` on the host.
Clean up with `make down`.

#### Benchmark (CPU)

```
============ Serving Benchmark Result ============
Successful requests:                     100       
Failed requests:                         0         
Maximum request concurrency:             4         
Benchmark duration (s):                  429.38    
Total input tokens:                      51200     
Total generated tokens:                  12800     
Request throughput (req/s):              0.23      
Output token throughput (tok/s):         29.81     
Peak output token throughput (tok/s):    36.00     
Peak concurrent requests:                8.00      
Total token throughput (tok/s):          149.05    
---------------Time to First Token----------------
Mean TTFT (ms):                          1551.71   
Median TTFT (ms):                        1663.39   
P50 TTFT (ms):                           1663.39   
P95 TTFT (ms):                           2006.13   
P99 TTFT (ms):                           2866.94   
-----Time per Output Token (excl. 1st token)------
Mean TPOT (ms):                          123.00    
Median TPOT (ms):                        125.09    
P50 TPOT (ms):                           125.09    
P95 TPOT (ms):                           126.83    
P99 TPOT (ms):                           145.29    
---------------Inter-token Latency----------------
Mean ITL (ms):                           123.00    
Median ITL (ms):                         118.71    
P50 ITL (ms):                            118.71    
P95 ITL (ms):                            120.01    
P99 ITL (ms):                            157.09    
----------------End-to-end Latency----------------
Mean E2EL (ms):                          17172.52  
Median E2EL (ms):                        17038.52  
P50 E2EL (ms):                           17038.52  
P95 E2EL (ms):                           17511.00  
P99 E2EL (ms):                           19855.85  
==================================================
```

#### Benchmark (GPU)

```
============ Serving Benchmark Result ============
Successful requests:                     100       
Failed requests:                         0         
Maximum request concurrency:             4         
Benchmark duration (s):                  46.81     
Total input tokens:                      51200     
Total generated tokens:                  12800     
Request throughput (req/s):              2.14      
Output token throughput (tok/s):         273.43    
Peak output token throughput (tok/s):    292.00    
Peak concurrent requests:                8.00      
Total token throughput (tok/s):          1367.15   
---------------Time to First Token----------------
Mean TTFT (ms):                          100.41    
Median TTFT (ms):                        120.91    
P50 TTFT (ms):                           120.91    
P95 TTFT (ms):                           122.45    
P99 TTFT (ms):                           126.39    
-----Time per Output Token (excl. 1st token)------
Mean TPOT (ms):                          13.95     
Median TPOT (ms):                        13.81     
P50 TPOT (ms):                           13.81     
P95 TPOT (ms):                           14.45     
P99 TPOT (ms):                           14.46     
---------------Inter-token Latency----------------
Mean ITL (ms):                           13.95     
Median ITL (ms):                         13.78     
P50 ITL (ms):                            13.78     
P95 ITL (ms):                            13.98     
P99 ITL (ms):                            14.59     
----------------End-to-end Latency----------------
Mean E2EL (ms):                          1872.16   
Median E2EL (ms):                        1872.81   
P50 E2EL (ms):                           1872.81   
P95 E2EL (ms):                           1877.14   
P99 E2EL (ms):                           1877.47   
==================================================
```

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

GPU is supported with Docker Compose only for now.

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

## Quick Start with nvkind

`gcc` is required to build `nvkind`:

```sh
sudo apt install -y build-essential
```

Should show `1`:

```sh
go env CGO_ENABLED
```

Install `KinD` first, and then `nvkind`:

```sh
make k8s/nvkind/install
```

Create the cluster:

```sh
make k8s/nvkind
```

Install the GPU device plugin:

```sh
make k8s/nvkind/device-plugin
```

Run a single GPU pod to confirm the GPU is available:

```sh
make k8s/nvkind/gpu-pod
```

Delete the `nvkind` cluster:

```sh
make k8s/purge
```

## LICENSE

See [LICENSE](LICENSE) for details.
