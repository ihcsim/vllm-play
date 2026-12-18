VLLM_IMAGE_NAME ?= vllm/vllm-openai-cpu
VLLM_IMAGE_TAG ?= latest-x86_64
VLLM_CPU_KVCACHE_SPACE ?= 4G
MODEL ?= Qwen/Qwen2.5-1.5B-Instruct

PROMETHEUS_IMAGE_NAME ?= prom/prometheus
PROMETHEUS_IMAGE_TAG ?= latest

COMPOSE_PROJECT_NAME ?= vllm
COMPOSE_BENCHMARK_PROJECT_NAME ?= vllm-bench

.env:
	echo -n "VLLM_IMAGE_NAME=$(VLLM_IMAGE_NAME)\n\
VLLM_IMAGE_TAG=$(VLLM_IMAGE_TAG)\n\
VLLM_CPU_KVCACHE_SPACE=$(VLLM_CPU_KVCACHE_SPACE)\n\
MODEL=$(MODEL)\n\
PROMETHEUS_IMAGE_NAME=$(PROMETHEUS_IMAGE_NAME)\n\
PROMETHEUS_IMAGE_TAG=$(PROMETHEUS_IMAGE_TAG)" > .env

compose: .env
	docker compose --project-name $(COMPOSE_PROJECT_NAME) up

down:
	docker compose down --remove-orphans

online/curl:
	curl -s http://localhost:8000/version | jq
	curl -s http://localhost:8000/metrics
	curl -s http://localhost:8000/v1/models | jq
	curl -s http://localhost:8000/v1/completions \
		-H "Content-Type: application/json" \
		-d '{"model": "$(MODEL)","prompt":"San Francisco is a","max_tokens":7,"temperature":0}' | jq . 
	curl -s http://localhost:8000/v1/chat/completions \
		-H "Content-Type: application/json" \
		-d '{"model": "$(MODEL)", "messages": [{"role": "system", "content": "You are a helpful assistant."}, {"role": "user", "content": "Who won the world series in 2020?"}]}' | jq .

online/stream:
	docker run --rm \
		--cap-add SYS_NICE \
		--entrypoint=python3 \
		--env VLLM_CPU_KVCACHE_SPACE=$(VLLM_CPU_KVCACHE_SPACE) \
		--mount type=bind,source=`pwd`/examples/online,target=/work \
		--mount type=bind,source=$(HOME)/.cache/huggingface,target=/root/.cache/huggingface \
		--network $(COMPOSE_PROJECT_NAME)_default \
		--security-opt seccomp=unconfined \
		--shm-size=4g \
		--workdir /work \
		$(VLLM_IMAGE_NAME):$(VLLM_IMAGE_TAG) \
		stream.py

offline:
	docker run --rm \
		--entrypoint=python3 \
		--env VLLM_CPU_KVCACHE_SPACE=4 \
		--mount type=bind,source=`pwd`/examples/offline,target=/work \
		--mount type=bind,source=$(HOME)/.cache/huggingface,target=/root/.cache/huggingface \
		--cap-add SYS_NICE \
		--security-opt seccomp=unconfined \
		--shm-size=4g \
		--workdir /work \
		$(VLLM_IMAGE_NAME):$(VLLM_IMAGE_TAG) \
		basic.py

bench: .env
	docker compose --project-name $(COMPOSE_BENCHMARK_PROJECT_NAME) down --remove-orphans bench
	docker compose --project-name $(COMPOSE_BENCHMARK_PROJECT_NAME) run bench
