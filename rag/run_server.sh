CUDA_VISIBLE_DEVICES=0,1 vllm serve /nfs/FM/gongoubo/checkpoints/Qwen/Qwen3-Embedding-4B \
--task embed \
--dtype half \
--host 0.0.0.0 \
--port 8000 \
--max-model-len 8192 \
--tensor-parallel 2