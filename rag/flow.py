# 导入工具函数
from convert_embeddings import call_embedding
from convert_document_node import EmbedDocumentsNode, AsyncEmbedDocumentsNode
from chunk_document_node import ChunkRTLDocumentsNode
from create_index_node import CreateIndexNode
from embed_query_node import EmbedQueryNode
from retrival_document_node import RetrieveDocumentNode

# 导入异步流程
import asyncio
from pocketflow import AsyncFlow, Flow
from pathlib import Path
import os
import faiss
import pickle
from tqdm import tqdm
import json
import io

def process_verilog_data():
    data_dir = Path("/nfs/FM/gongoubo/new_project/RTL_Agent/data")
    json_files = list(data_dir.glob("*.json"))
    print(json_files[0])
    descs = []
    verilogs = []
    metedatas = []
    for json_file in tqdm(json_files, desc="Processing documents", total=len(json_files)):
        with open(json_file, 'r') as f:
            data = json.load(f)

        verilog_code = data["verilog_code"]

        verilogs.append(verilog_code)
        metedatas.append(data)

    return descs, verilogs, metedatas


async def create_index_flow(shared):
    # Check if index already exists
    if os.path.exists(shared["index_path"]):
        print(f"📁 Index already exists at {shared['index_path']}, skipping document processing...")
        
        # Load the existing index
        index = faiss.read_index(shared["index_path"])
        shared["index"] = index
        
        # Load the texts from the corresponding file
        texts_path = shared["index_path"].replace('.faiss', '_texts.pkl')
        if os.path.exists(texts_path):
            with open(texts_path, 'rb') as f:
                shared["texts"] = pickle.load(f)
            print(f"✅ Loaded {len(shared['texts'])} texts from {texts_path}")
        else:
            print(f"⚠️ Texts file not found at {texts_path}")
            shared["texts"] = []
            
        print(f"✅ Loaded existing index with {index.ntotal} vectors")
    else:
        print("🔍 Creating new index from documents...")
        chunk_rtl_documents_node = ChunkRTLDocumentsNode()
        # embed_documents_node = EmbedDocumentsNode()
        embed_documents_node = AsyncEmbedDocumentsNode()
        create_index_node = CreateIndexNode()

        chunk_rtl_documents_node >> embed_documents_node >> create_index_node

        flow = AsyncFlow(start=chunk_rtl_documents_node)
        await flow.run_async(shared)

    print(shared.keys())

def create_rag_flow(shared):
    query_node = EmbedQueryNode()
    retrieval_node = RetrieveDocumentNode()

    query_node >> retrieval_node
    flow = Flow(start=query_node)
    flow.run(shared)

async def main():
    # descs, verilogs, metedatas = process_verilog_data()
    # # verilogs = verilogs[:10]
    # print(len(verilogs))
    # shared = {
    #     "chunk_data": verilogs, 
    #     "metedatas": metedatas,
    #     "index_path": "index/verilog_code.faiss"
    # }
    # await create_index_flow(shared)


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



if __name__ == "__main__":
    asyncio.run(main())