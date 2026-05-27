# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project

from openai import OpenAI
from loguru import logger
from transformers import AutoTokenizer
import numpy as np


# Modify OpenAI's API key and API base to use vLLM's API server.
openai_api_key = "EMPTY"
openai_api_base = "http://192.168.16.2:8111/v1"


def call_embedding(text):
    client = OpenAI(
        # 若没有配置环境变量，请用百炼API Key将下行替换为：api_key="sk-xxx",
        api_key=openai_api_key,
        base_url=openai_api_base,
    )
    if isinstance(text, str):
        text = [text]
    
    model_name = client.models.list().data[0].id

    tokenizer = AutoTokenizer.from_pretrained(model_name, trust_remote_code=True)
    tmp_texts = []
    for t in text:
        tokens = tokenizer(t).input_ids
        if len(tokens) > 8190:
            tokens = tokens[:8190]
            tmp = tokenizer.decode(tokens)
        else:
            tmp = t
        tmp_texts.append(tmp)

    text = tmp_texts

    responses = client.embeddings.create(
            model=model_name,
            input=text   
    )

    if isinstance(responses.data[0].embedding[0], float):
        embeddings = [responses.data[0].embedding]
    else:
        embeddings = [d.embedding[0] for d in responses.data]
    
    # print(np.array(embeddings, dtype=np.float32).shape)
    return np.array(embeddings, dtype=np.float32)


if __name__ == "__main__":
    print("=== Testing embedding function ===")
    
    text1 = "The quick brown fox jumps over the lazy dog."
    text2 = "Python is a popular programming language for data science."
    
    oai_emb1 = call_embedding(text1)
    oai_emb2 = call_embedding(text2)
    print(f"OpenAI Embedding 1 shape: {oai_emb1.shape}")
    oai_similarity = np.dot(oai_emb1, oai_emb2.T)[0][0]
    print(oai_similarity)
    print(f"OpenAI similarity between texts: {oai_similarity:.4f}")
