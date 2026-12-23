VLLM_IMAGE_NAME ?= vllm/vllm-openai-cpu
VLLM_IMAGE_TAG ?= latest-x86_64
VLLM_CPU_KVCACHE_SPACE ?= 4G
MODEL ?= Qwen/Qwen2.5-1.5B-Instruct

PROMETHEUS_IMAGE_NAME ?= prom/prometheus
PROMETHEUS_IMAGE_TAG ?= latest

COMPOSE_PROJECT_NAME ?= vllm

KIND_CLUSTER_NAME ?= vllm
KIND_VLLM_NAMESPACE ?= vllm-play

GWAPI_VERSION ?= 1.5.1

.env:
	echo -n "VLLM_IMAGE_NAME=$(VLLM_IMAGE_NAME)\n\
VLLM_IMAGE_TAG=$(VLLM_IMAGE_TAG)\n\
VLLM_CPU_KVCACHE_SPACE=$(VLLM_CPU_KVCACHE_SPACE)\n\
MODEL=$(MODEL)\n\
PROMETHEUS_IMAGE_NAME=$(PROMETHEUS_IMAGE_NAME)\n\
PROMETHEUS_IMAGE_TAG=$(PROMETHEUS_IMAGE_TAG)" > .env

compose: .env
	docker compose -p $(COMPOSE_PROJECT_NAME) up

down:
	docker compose -p $(COMPOSE_PROJECT_NAME) down --remove-orphans

readiness:
	docker compose -p $(COMPOSE_PROJECT_NAME) run readiness

stream: .env
	docker compose -p $(COMPOSE_PROJECT_NAME) run stream

offline: .env
	docker compose -p $(COMPOSE_PROJECT_NAME) run offline

bench: .env down
	docker compose -p $(COMPOSE_PROJECT_NAME) run bench

kind:
	kind create cluster --name $(KIND_CLUSTER_NAME) --config kind.yaml

k8s/deploy:
	kubectl create ns $(KIND_VLLM_NAMESPACE) || true
	kubectl -n $(KIND_VLLM_NAMESPACE) apply -f k8s/deploy.yaml

k8s/clean:
	kubectl -n $(KIND_VLLM_NAMESPACE) delete -f k8s/deploy.yaml
	kubectl delete ns $(KIND_VLLM_NAMESPACE)
