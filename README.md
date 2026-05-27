# VerilogRAG
使用RAG来生成Verilog代码。

使用的数据源VerilogDB，来自论文：VerilogDB: The Largest, Highest-Quality Dataset with a Preprocessing Framework for LLM-based RTL Generation

向量化模型：Qwen3-Embedding-4B，使用vllm进行部署，部署方法可参考 `rag/run_server.sh`。

RAG思路：将VerilogDB中的verilog代码转换为向量（由于该数据集中的描述不是所有题目都有，因此统一只使用代码）。用户输入要实现的功能的描述，将描述进行向量化，然后去向量数据库中检索，返回topk内容。该内容和问题描述一起输入给大模型进行生成，然后将生成的代码进行向量化，再和问题进行拼接，取数据库检索topk，再拼回到prompt里面（和之前生成的verilog代码编译运行后的信息一起）让大模型进行修改生成代码。

## rag运行方法

rag/flow.py中：

```python
descs, verilogs, metedatas = process_verilog_data()
# verilogs = verilogs[:10]
print(len(verilogs))
shared = {
    "chunk_data": verilogs, 
    "metedatas": metedatas,
    "index_path": "index/verilog_code.faiss"
}
await create_index_flow(shared)
```

并发将VerilogDB进行向量化并存储到faiss向量数据库中。

```python
shared = {
        "index_path": "index/verilog_code.faiss",
        "query": 'Design a 128-bit AES encryption core module with inputs: 1-bit clock clk, reset rst, start signal start, 128-bit plaintext p, 128-bit key k, and outputs: 128-bit ciphertext c and completion signal done. module_name is "aes_encrypt_128". input pin: clk, rst, start, p[127:0], k[127:0]. output pin: c[127:0], done.'
    }

texts_path = shared["index_path"].replace('.faiss', '_texts.pkl')
if os.path.exists(texts_path):
    with open(texts_path, 'rb') as f:
        shared["texts"] = pickle.load(f)

index = faiss.read_index(shared["index_path"])
shared["index"] = index

create_rag_flow(shared)
```

然后输入一个query测试检索召回的内容。

## 结合RTLBench使用

准备环境：

```shell
cd RTLBench/AutoEval
pip install -r requirements
bash install.sh
```

下载VerilogDB数据，将VerilogDB数据放在RTLBench/AutoEval/RTLBench/code/VerilogDB下。

修改RTLBench/AutoEval/RTLBench/code/api.txt里面参数：

```txt
### Chat Model ###

# set API key
chat_api_key=sk-fxJwvWKZepzDmHolkmF7fwamu2Gcw6KiaE6mate4G11TK

# set base url
chat_api_base=http://192.168.16.2:8317/v1

# set model provider
chat_model_provider=openai

# set model name
chat_model_name=gpt-5.4

# set temperature
chat_temperature=0

# set max tokens
chat_max_tokens=10000


### Judge Model ###

# set API key
judge_api_key=sk-8SvkAvKReoFZ8dVmRFylhgkjpb6r1rw5q6I7RcMLb2c9I

# set base url
judge_api_base=http://192.168.16.2:8317/v1

# set model provider
judge_model_provider=openai

# set model name
judge_model_name=gpt-5.4

# set temperature
judge_temperature=0

# set max tokens
judge_max_tokens=10000


### RAG Settings ###

# enable RAG (true/false)
rag_enabled=true

# RAG index directory
rag_index_dir=/nfs/FM/gongoubo/new_project/RTL_Agent/RTLRAG/index

# max examples to retrieve
rag_max_examples=5

# max tokens per example
rag_max_example_tokens=3000

# max total context tokens
rag_max_total_tokens=10000


### Iteration Settings ###

# max iterations for optimization (0 = no iteration, 1 = one round of optimization, etc.)
max_iterations=3

# stop iteration if syntax passes (true/false)
stop_on_syntax_pass=true

# stop iteration if function passes (true/false)
stop_on_function_pass=true
```

cd RTLBench/AutoEval/RTLBench/code/并运行main.py即可。

## 测试结果

数据来源于：https://fangzhigang32.github.io/RTLBench/
| Model Name | Baseline Evaluation （单轮） |  | Log2BetterRTL （额外1轮迭代） |  |
|---|---|---|---|---|
|  | Syntax % | Function % | Syntax % | Function % |
| Grok-2 | 91.88% | 44.38% | 90.00% (-1.88) | 50.63% (+6.25) |
| Grok-3 | 92.50% | 40.00% | 90.63% (-1.87) | 43.75% (+3.75) |
| GPT-3.5 | 66.25% | 22.50% | 74.38% (+8.13) | 26.25% (+3.75) |
| GPT-4 | 77.50% | 35.63% | 82.50% (+5.00) | 37.50% (+1.87) |
| GPT-4o | 82.50% | 39.38% | 91.88% (+9.38) | 46.25% (+6.87) |
| GPT-4o-mini | 84.38% | 36.25% | 88.13% (+3.75) | 41.25% (+5.00) |
| o1 | 88.13% | 42.50% | 92.50% (+4.37) | 56.88% (+14.38) |
| o1-mini | 81.25% | 42.50% | 85.63% (+4.38) | 46.88% (+4.38) |
| o3-mini | 88.75% | 43.75% | 89.38% (+0.63) | 51.25% (+7.50) |
| o4-mini | 88.75% | 40.63% | 90.63% (+1.88) | 51.88% (+11.25) |
| Claude-3.5-sonnet | 85.63% | 41.88% | 87.50% (+1.87) | 49.38% (+7.50) |
| Gemini-2.0-flash | 80.00% | 32.50% | 77.50% (-2.50) | 38.13% (+5.63) |
| Gemini-2.5-flash | 73.75% | 35.63% | 65.00% (-8.75) | 36.25% (+0.62) |
| Llama-2-70b | 56.25% | 23.75% | 74.38% (+18.13) | 27.50% (+3.75) |
| Llama-3-sonar | 62.50% | 25.00% | 75.00% (+12.50) | 29.38% (+4.38) |
| Llama-3.1-405b-instruct | 60.00% | 28.75% | 73.13% (+13.13) | 35.63% (+6.88) |
| Qwen2.5-32B-Instruct | 73.75% | 33.75% | 76.88% (+3.13) | 38.13% (+4.38) |
| Qwen2.5-72B-Instruct | 75.00% | 33.13% | 79.38% (+4.38) | 41.25% (+8.12) |
| Qwen2.5-Coder-32B-Instruct | 66.88% | 32.50% | 71.88% (+5.00) | 37.50% (+5.00) |
| Deepseek-v3 | 85.63% | 38.75% | 88.75% (+3.12) | 46.25% (+7.50) |
| Doubao-1.5-pro | 86.88% | 43.13% | 77.50% (-9.38) | 46.25% (+3.12) |
| Moonshot-v1 | 73.13% | 28.13% | 78.13% (+5.00) | 33.75% (+5.62) |
| GLM-4 | 53.75% | 15.00% | 53.75% (+0.00) | 15.00% (+0.00) |
| Phi-4 | 66.25% | 33.13% | 67.50% (+1.25) | 33.13% (+0.00) |
| 实测GPT-5.4 | 94.38% | 46.25% | / | / |
| 实测GPT-5.4+RAG | 96.25% | 48.12% | / | / |

---

| Model Name | Baseline Evaluation （单轮） |  | Log2BetterRTL （额外1轮迭代） |  | Log2BetterRTL （额外2轮迭代） |  | Log2BetterRTL （额外3轮迭代） |  |
|---|---|---|---|---|---|---|---|---|
|  | Syntax % | Function % | Syntax % | Function % | Syntax % | Function % | Syntax % | Function % |
| 实测GPT-5.4 | 94.38% | 46.25% | / | / | / | / | / | / |
| 实测GPT-5.4+RAG | 96.25% | 48.12% | / | / | / | / | / | / |
| 实测GPT-5.4 | 94.37% | 48.75% | 98.75% | 67.50% | 98.75% | 68.75% | 98.75% | 70.62% |
| 实测GPT-5.4+RAG | 95.62% | 49.37% | 97.50% | 66.25% | 98.12% | 71.25% | 98.75% | 73.12% |

```
@misc{VerilogRAG,
  author = {Oubo Gong},
  title = {VerilogRAG:RAG For Verilog Code Generation},
  year = {2026},
  publisher = {GitHub},
  journal = {GitHub repository},
  url="https://github.com/taishan1994/VerilogRAG.git",
}
