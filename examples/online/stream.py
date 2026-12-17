from openai import OpenAI

client = OpenAI(base_url="http://vllm-server:8000/v1", api_key="unused")

stream = client.chat.completions.create(
    model="Qwen/Qwen2.5-1.5B-Instruct",
    messages=[{"role": "user", "content": "Explain the KV cache in 3 sentences."}],
    stream=True,
)
for chunk in stream:
    print(chunk.choices[0].delta.content or "", end="", flush=True)
print()
