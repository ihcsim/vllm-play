# vllm-play

Small project to test vLLM.

## Prerequisites

* Docker Engine 29.10.1
* Docker Compose v5.8.0
* jq

## Quick Start

Use Compose to start the vLLM server for [online serving](https://docs.vllm.ai/en/latest/getting_started/quickstart/#online-serving)
and Prometheus for metrics collection:

```sh
make compose
```

Default model is Qwen/Qwen2.5-1.5B-Instruct; can be overridden by setting the
`MODEL` environment variable.

Wait till the vLLM server is `healthy`:

```sh
docker compose ps --format json | jq .Status
```

Send sample queries to the server:

```sh
make online/curl

make online/stream
```

Run [offline inference](https://docs.vllm.ai/en/latest/getting_started/quickstart/#offline-batched-inference):

```sh
make offline
```

The offline inference spawns an independent vLLM server and runs a batch of
queries against it.

## Observability

Access Prometheus console at <http://localhost:9090>.

vLLM targets should appear healthy in the targets page.

### Throughput Metrics

`rate(vllm:prompt_tokens_total[1m])` and `rate(vllm:generation_tokens_total[1m])`
: tokens per second in and out.

### Latency

`vllm:time_to_first_token_seconds`: prefill cost. It grows with prompt length.
`vllm:inter_token_latency_seconds`: decode speed. It's the one that feels slow on
CPU.
`vllm:e2e_request_latency_seconds` and `vllm:request_queue_time_seconds`: total
time, and how much of it is waiting.

In `prefill`, the model reads the whole prompt in one parallel pass, which is
fast. In `decode`, it writes the reply one token at a time, and each new token
needs another pass. Decode is the slow part.

### Load and scheduling Metrics

`vllm:num_requests_running`` and`vllm:num_requests_waiting`: how big the batch
is and how deep the queue gets. If you send a burst, you'll see continuous
batching in action.

`vllm:num_preemptions_total`: requests kicked out because the KV cache filled. If
this climbs, cache is too small.

### KV cache

`vllm:kv_cache_usage_perc`: how full the cache is. Try longer prompts or more
concurrent requests and watch it rise.
`vllm:prefix_cache_hits` / `vllm:prefix_cache_queries`: send requests that share
a long system prompt and the hit rate goes up.
