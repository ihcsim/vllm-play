COMPOSE_PROJECT_NAME ?= vllm-play
unexport COMPOSE_PROFILES

COMPUTE_TYPE ?= cpu
$(if $(filter $(COMPUTE_TYPE),cpu gpu),,$(error COMPUTE_TYPE must be cpu or gpu, got '$(COMPUTE_TYPE)'))

ifeq ($(strip $(VLLM_IMAGE_NAME)),)
ifeq ($(COMPUTE_TYPE),gpu)
VLLM_IMAGE_NAME = vllm/vllm-openai
else
VLLM_IMAGE_NAME = vllm/vllm-openai-cpu
endif
endif

VLLM_IMAGE_TAG ?= latest-x86_64
VLLM_KVCACHE_SPACE ?= 4G
MODEL ?= Qwen/Qwen2.5-1.5B-Instruct

PROMETHEUS_IMAGE_NAME ?= prom/prometheus
PROMETHEUS_IMAGE_TAG ?= latest

KIND_VERSION ?= v0.33.0
KIND_CLUSTER_NAME ?= vllm-play
VLLM_NAMESPACE ?= vllm-play

GWAPI_VERSION ?= 1.5.1

.PHONY: .env k8s/nvkind k8s/kinf
.NOTPARALLEL:

.env:
	echo -n "COMPOSE_PROFILES=$(COMPUTE_TYPE)\n\
VLLM_IMAGE_NAME=$(VLLM_IMAGE_NAME)\n\
VLLM_IMAGE_TAG=$(VLLM_IMAGE_TAG)\n\
VLLM_KVCACHE_SPACE=$(VLLM_KVCACHE_SPACE)\n\
MODEL=$(MODEL)\n\
PROMETHEUS_IMAGE_NAME=$(PROMETHEUS_IMAGE_NAME)\n\
PROMETHEUS_IMAGE_TAG=$(PROMETHEUS_IMAGE_TAG)" > .env

compose: down .env
	docker compose -p $(COMPOSE_PROJECT_NAME) up

ps:
	docker compose -p $(COMPOSE_PROJECT_NAME) ps -a

down:
	docker compose -p $(COMPOSE_PROJECT_NAME) down --remove-orphans

readiness:
	docker compose -p $(COMPOSE_PROJECT_NAME) run --rm readiness

stream:
	docker compose -p $(COMPOSE_PROJECT_NAME) run --rm stream

offline: down .env
	docker compose -p $(COMPOSE_PROJECT_NAME) run --rm offline-$(COMPUTE_TYPE)

bench: down .env
	docker compose -p $(COMPOSE_PROJECT_NAME) run --rm bench-$(COMPUTE_TYPE)

k8s/kind:
	kind create cluster --name $(KIND_CLUSTER_NAME) --config kind.yaml

k8s/purge:
	kind delete cluster --name $(KIND_CLUSTER_NAME)

k8s/clean:
	kubectl delete ns $(VLLM_NAMESPACE)

k8s/ns:
	kubectl create ns $(VLLM_NAMESPACE) || true

k8s/qwen-vllm: k8s/ns
	kubectl -n $(VLLM_NAMESPACE) apply -Rf k8s/vllm/

k8s/gwapi: k8s/ns
	kubectl -n $(VLLM_NAMESPACE) apply --server-side --force-conflicts \
		-f https://github.com/kubernetes-sigs/gateway-api/releases/download/v$(GWAPI_VERSION)/standard-install.yaml

k8s/kinf: k8s/gwapi
	helm -n $(VLLM_NAMESPACE) upgrade -i --create-namespace --devel \
		gateway-crds oci://ghcr.io/buoyantio/charts/gateway-crds
	helm -n $(VLLM_NAMESPACE) upgrade -i --create-namespace --devel --wait \
		gateway oci://ghcr.io/buoyantio/charts/gateway
	helm -n $(VLLM_NAMESPACE) upgrade -i --create-namespace --devel \
		kinference-crds oci://cr.kinference.ai/kinference-ai/charts/kinference-crds
	helm -n $(VLLM_NAMESPACE) upgrade -i --create-namespace --devel --wait \
		--set extension.enabled=true \
		--set podMonitor.enabled=true \
		--set grafanaDashboard.enabled=true \
		kinference oci://cr.kinference.ai/kinference-ai/charts/kinference

k8s/kinf-qwen-vllm: k8s/ns
	kubectl -n $(VLLM_NAMESPACE) apply -Rf k8s/kinf/
	kubectl -n $(VLLM_NAMESPACE) get iws,infpool,gateway,httproute

k8s/kube-prometheus-stack:
	helm -n $(VLLM_NAMESPACE) upgrade -i --create-namespace \
		--set grafana.sidecar.dashboards.searchNamespace=ALL \
		--set prometheus.prometheusSpec.podMonitorSelectorNilUsesHelmValues=false \
		--set prometheus.prometheusSpec.serviceMonitorSelectorNilUsesHelmValues=false \
		--wait \
		kube-prometheus-stack oci://ghcr.io/prometheus-community/charts/kube-prometheus-stack

k8s/nvkind/install:
	go install sigs.k8s.io/kind@$(KIND_VERSION)
	go install github.com/NVIDIA/nvkind/cmd/nvkind@latest

k8s/nvkind:
	@command -v kubectl >/dev/null 2>&1 || { echo >&2 "Error: kubectl not found; required to create nvkind cluster"; exit 1; }
	nvkind cluster create --name $(KIND_CLUSTER_NAME) \
		--wait 600s \
		--config-template=k8s/nvkind/one-worker-per-gpu.yaml
	nvkind cluster list
	nvkind cluster print-gpus

k8s/nvkind/purge: k8s/purge

k8s/nvkind/device-plugin:
	helm repo add nvdp https://nvidia.github.io/k8s-device-plugin
	helm repo update
	helm -n nvidia upgrade -i --create-namespace \
		--set runtimeClassName=nvidia \
		--wait \
		nvidia-device-plugin nvdp/nvidia-device-plugin
	kubectl get pod -n nvidia
	kubectl get nodes -o json | jq -r '.items[] | select(.metadata.name | test("-worker[0-9]*$")) | {name: .metadata.name, "nvidia.com/gpu": .status.allocatable["nvidia.com/gpu"]}'

k8s/nvkind/gpu-pod: k8s/ns
	kubectl -n $(VLLM_NAMESPACE) delete --ignore-not-found -f k8s/nvkind/workload/gpu-pod.yaml
	pod_name=$$(kubectl -n $(VLLM_NAMESPACE) create -f k8s/nvkind/workload/gpu-pod.yaml -oname) && \
	kubectl -n $(VLLM_NAMESPACE) wait --for=condition=Ready $$pod_name --timeout=180s && \
	kubectl -n $(VLLM_NAMESPACE) exec $$pod_name -- /bin/bash -c "echo 'device files present?' && \
		ls /dev/nvidia* && \
		echo 'driver library mounted?' && \
		ls /usr/lib/x86_64-linux-gnu/libcuda* && \
		echo 'NVIDIA_VISIBLE_DEVICES set by the device plugin?' && \
		env | grep NVIDIA"
