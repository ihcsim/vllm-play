VLLM_IMAGE_NAME ?= vllm/vllm-openai-cpu
VLLM_IMAGE_TAG ?= latest-x86_64
VLLM_CPU_KVCACHE_SPACE_GB ?= 4
MODEL ?= Qwen/Qwen2.5-1.5B-Instruct

online:
	docker run --rm \
		--cap-add SYS_NICE \
		--ipc=host \
		--env VLLM_CPU_KVCACHE_SPACE=$(VLLM_CPU_KVCACHE_SPACE_GB) \
		--mount type=bind,source=$(HOME)/.cache/huggingface,target=/root/.cache/huggingface \
		--publish 8000:8000 \
		--security-opt seccomp=unconfined \
		--shm-size=4g \
		$(VLLM_IMAGE_NAME):$(VLLM_IMAGE_TAG) \
		$(MODEL)

online/curl:
	curl http://localhost:8000/version | jq
	curl http://localhost:8000/metrics
	curl http://localhost:8000/v1/models | jq
	curl http://localhost:8000/v1/completions \
		-H "Content-Type: application/json" \
		-d '{"model": "$(MODEL)","prompt":"San Francisco is a","max_tokens":7,"temperature":0}'
	curl http://localhost:8000/v1/chat/completions \
		-H "Content-Type: application/json" \
		-d '{"model": "$(MODEL)", "messages": [{"role": "system", "content": "You are a helpful assistant."}, {"role": "user", "content": "Who won the world series in 2020?"}]}'
	curl -N http://localhost:8000/v1/chat/completions \
	-H "Content-Type: application/json" \
	-d '{"model": "$(MODEL)","messages": [{"role": "user", "content": "Explain the KV cache in 3 sentences."}], "stream": true}'

online/stream:
	docker run --rm \
		--cap-add SYS_NICE \
		--entrypoint=python3 \
		--env VLLM_CPU_KVCACHE_SPACE=$(VLLM_CPU_KVCACHE_SPACE_GB) \
		--ipc=host \
		--mount type=bind,source=`pwd`/examples/online,target=/work \
		--mount type=bind,source=$(HOME)/.cache/huggingface,target=/root/.cache/huggingface \
		--security-opt seccomp=unconfined \
		--shm-size=4g \
		--workdir /work \
		$(VLLM_IMAGE_NAME):$(VLLM_IMAGE_TAG) \
		stream.py

offline:
	docker run --rm \
		--entrypoint=python3 \
		--env VLLM_CPU_KVCACHE_SPACE=$(VLLM_CPU_KVCACHE_SPACE_GB) \
		--ipc=host \
		--mount type=bind,source=`pwd`/examples/offline,target=/work \
		--mount type=bind,source=$(HOME)/.cache/huggingface,target=/root/.cache/huggingface \
		--cap-add SYS_NICE \
		--security-opt seccomp=unconfined \
		--shm-size=4g \
		--workdir /work \
		$(VLLM_IMAGE_NAME):$(VLLM_IMAGE_TAG) \
		basic.py
