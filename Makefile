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
	docker compose --project-name $(COMPOSE_PROJECT_NAME) down --remove-orphans
	docker compose --project-name $(COMPOSE_BENCHMARK_PROJECT_NAME) down --remove-orphans

readiness:
	docker compose --project-name $(COMPOSE_PROJECT_NAME) run readiness

stream: .env
	docker compose --project-name $(COMPOSE_PROJECT_NAME) run stream

offline: .env
	docker compose --project-name $(COMPOSE_PROJECT_NAME) run offline

bench: .env
	docker compose --project-name $(COMPOSE_BENCHMARK_PROJECT_NAME) down --remove-orphans bench
	docker compose --project-name $(COMPOSE_BENCHMARK_PROJECT_NAME) run bench
