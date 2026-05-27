#################################################################################################
# Using design requirements to prompt large language models to generate RTL code for the first time
#################################################################################################

import os
import sys
import re
import pickle
import numpy as np
import faiss
import time
from langchain.output_parsers.json import SimpleJsonOutputParser
from set_model import chatModel
from langchain_core.output_parsers import StrOutputParser
from langchain_core.prompts import ChatPromptTemplate
from datetime import datetime
from TimeLogger import TimeLogger
from transformers import AutoTokenizer
import sys
sys.path.insert(0, "/nfs/FM/gongoubo/new_project/RTL_Agent/RTLRAG")
from convert_embeddings import call_embedding


# Set folder path
# Set design requirements and testbench location
DESC_DIR = "../desc_and_bench"

# Set the RTL folder location for LLM-Generation
GENERATED_DIR = "../nl2verilog"

TOKENIZER_PATH = "/nfs/FM/gongoubo/checkpoints/Qwen/Qwen3-Embedding-4B"
tokenizer = None


def get_tokenizer():
    """Load tokenizer lazily"""
    global tokenizer
    if tokenizer is None:
        tokenizer = AutoTokenizer.from_pretrained(TOKENIZER_PATH)
    return tokenizer


def count_tokens(text):
    """Count tokens in text using tokenizer"""
    tok = get_tokenizer()
    return len(tok.encode(text))


def load_rag_config(filepath="api.txt"):
    """Load RAG configuration from api.txt"""
    config = {}
    try:
        with open(filepath, "r") as f:
            for line in f:
                line = line.strip()
                if line and "=" in line and not line.startswith("#"):
                    key, value = line.split("=", 1)
                    config[key.strip()] = value.strip()
    except Exception as e:
        print(f"Warning: Failed to load RAG config: {e}")
    
    return {
        'enabled': config.get('rag_enabled', 'false').lower() == 'true',
        'index_dir': config.get('rag_index_dir', ''),
        'max_examples': int(config.get('rag_max_examples', '5')),
        'max_example_tokens': int(config.get('rag_max_example_tokens', '2000')),
        'max_total_tokens': int(config.get('rag_max_total_tokens', '6000'))
    }


# Global RAG config and index
rag_config = None
rag_index = None
rag_texts = None


def load_rag_index():
    """Load FAISS index and texts for RAG"""
    global rag_config
    
    if not rag_config or not rag_config['enabled']:
        print("RAG is disabled in config")
        return None, None
    
    index_dir = rag_config['index_dir']
    if not index_dir:
        print("Warning: RAG index directory not configured")
        return None, None
    
    index_path = os.path.join(index_dir, "verilog_code.faiss")
    texts_path = os.path.join(index_dir, "verilog_code_texts.pkl")

    if not os.path.exists(index_path) or not os.path.exists(texts_path):
        print(f"Warning: RAG index not found at {index_dir}, RAG will be disabled")
        return None, None

    index = faiss.read_index(index_path)
    with open(texts_path, 'rb') as f:
        texts = pickle.load(f)

    print(f"Loaded RAG index with {index.ntotal} vectors")
    return index, texts


def retrieve_similar_codes(query, index, texts, k=5):
    """Retrieve top-k similar code snippets"""
    if index is None or texts is None:
        return []

    query_embedding = call_embedding(query)
    query_embedding = query_embedding.reshape(1, -1).astype('float32')

    distances, indices = index.search(query_embedding, k=k)

    retrieved = []
    for i, idx in enumerate(indices[0]):
        if idx < len(texts):
            retrieved.append({
                'text': texts[idx],
                'distance': distances[0][i],
                'rank': i + 1
            })

    return retrieved  


# Record the processed module information, which is used to continue execution 
# from the current position after interruption
PROCESSED_MODULES_FILE = os.path.join(GENERATED_DIR, "processed_modules.txt")


# Load the processed module list
def load_processed_modules():

    if not os.path.exists(PROCESSED_MODULES_FILE):
        return set()
    try:
        with open(PROCESSED_MODULES_FILE, 'r', encoding='utf-8') as f:
            return set(line.strip() for line in f if line.strip())
    except Exception as e:
        print(f"Error reading processed modules file: {e}", flush=True)
        return set()


# Save processed module names to a file
def save_processed_module(module_name):

    try:
        with open(PROCESSED_MODULES_FILE, 'a', encoding='utf-8') as f:
            f.write(f"{module_name}\n")
    except Exception as e:
        print(f"Error saving processed module {module_name}: {e}", flush=True)


# Make sure the module's output directory exists
def ensure_output_directory(module_name):

    module_dir = os.path.join(GENERATED_DIR, module_name)
    os.makedirs(module_dir, exist_ok=True)

    return module_dir


# Extract module names from Verilog code
def extract_module_name_from_verilog(verilog_code):

    match = re.search(r'\bmodule\s+(\w+)\s*[\(;#]', verilog_code)

    if match:
        return match.group(1).lower()
    
    return f"module_{datetime.now().strftime('%H%M%S')}"


# Use LLM to generate Verilog code directly from hardware description
def generate_verilog_code(user_input, max_retries=3):

    global rag_index, rag_texts, rag_config

    retrieved_context = ""
    if rag_config and rag_config['enabled'] and rag_index is not None and rag_texts is not None:
        print("Performing RAG retrieval...")
        max_examples = rag_config['max_examples']
        max_example_tokens = rag_config['max_example_tokens']
        max_total_tokens = rag_config['max_total_tokens']
        
        retrieved = retrieve_similar_codes(user_input, rag_index, rag_texts, k=max_examples)
        if retrieved:
            retrieved_context = "\n\n## Similar Code Reference:\n"
            total_tokens = 0
            example_count = 0
            for i, doc in enumerate(retrieved):
                text = doc['text']
                text_tokens = count_tokens(text)
                if text_tokens > max_example_tokens:
                    print(f"Skipping example {i+1}: too long ({text_tokens} tokens)")
                    continue
                if total_tokens + text_tokens > max_total_tokens:
                    print(f"Stopping at {example_count} examples: context limit reached")
                    break
                escaped_text = text.replace('{', '{{').replace('}', '}}')
                retrieved_context += f"\n--- Example {example_count+1} ---\n{escaped_text}\n"
                total_tokens += text_tokens
                example_count += 1
            if example_count == 0:
                retrieved_context = ""

    system_template = "You are a chip design expert with twenty years of work experience."
    user_template = "Based on the following design requirement, generate synthesizable Verilog code. Ensure the code is complete, follows Verilog-2001 syntax, and includes appropriate module declaration, ports, logic and comments. Do not include any testbench or simulation code." + retrieved_context + "\n\n<design requirement>:\n\n{requirement}\n\nOutput only the generated verilog code, no additional interpretation. If there is text not related to the code, please use // to comment it out. Don't use ```Verilog and ``` wrap."

    prompt_template = ChatPromptTemplate.from_messages([
        ("system", system_template),
        ("user", user_template)
    ])

    output_parser = StrOutputParser()
    chain = prompt_template | chatModel | output_parser

    for attempt in range(max_retries):
        try:
            return chain.invoke({"requirement": user_input})
        except Exception as e:
            print(prompt_template)
            if attempt < max_retries - 1:
                wait_time = (attempt + 1) * 5
                print(f"Attempt {attempt + 1} failed: {e}. Retrying in {wait_time}s...")
                time.sleep(wait_time)
            else:
                raise e


# Processing a single design description
def process_description(user_input, module_name, index, processed_modules):

    # Print begin log
    current_time = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    print(f"{current_time} Generating Verilog code for description {index + 1}", flush=True)

    try:
        # Generating Verilog Code
        verilog_code = generate_verilog_code(user_input)

        # Make sure the module output directory exists
        module_dir = ensure_output_directory(module_name)
        verilog_file_path = os.path.join(module_dir, f"{module_name}.v")

        # Saving Verilog Code
        with open(verilog_file_path, 'w') as f:
            f.write(verilog_code)

        # Record processed modules
        save_processed_module(module_name)

        # Print finish log
        current_time = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
        print(f"{current_time} Verilog code has been saved to {verilog_file_path}", flush=True)

    except Exception as e:
        current_time = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
        print(f"{current_time} Error processing module {module_name}: {e}", flush=True)
        # Do not record failed modules so that they can be tried again next time


# Process all description files in the input directory
def process_input_directory():

    if not os.path.exists(DESC_DIR):
        print(f"Running Error: {DESC_DIR} directory does not exist", flush=True)

        return

    # Loading processed modules
    processed_modules = load_processed_modules()

    # Get all module subfolders
    module_dirs = [d for d in os.listdir(DESC_DIR) if os.path.isdir(os.path.join(DESC_DIR, d))]
    completed_count = len([d for d in module_dirs if d in processed_modules])
    remaining_count = len(module_dirs) - completed_count

    print(f"Total of {len(module_dirs)} modules", flush=True)
    print(f"[Resume] Completed modules: {completed_count}", flush=True)
    print(f"[Resume] Remaining modules: {remaining_count}", flush=True)

    for i, module_name in enumerate(module_dirs):
        if module_name in processed_modules:
            current_time = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
            print(f"{current_time} Skipping already processed module {module_name}", flush=True)
            continue

        current_time = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
        print(f"{current_time} Processing Module {i + 1}/{len(module_dirs)}: {module_name}", flush=True)
        
        # Read description file
        desc_file = os.path.join(DESC_DIR, module_name, "desc.txt")
        if not os.path.exists(desc_file):
            print(f"Running Error: {desc_file} not exist, skip this module", flush=True)
            continue

        try:
            with open(desc_file, 'r', encoding='utf-8') as f:
                description = f.read().strip()
        except Exception as e:
            print(f"Running Error: Failed to read {desc_file}: {e}, skip this module", flush=True)
            continue
        
        if description:
            process_description(description, module_name, i, processed_modules)
        else:
            print(f"Running Warning: {desc_file} is empty, skip this module", flush=True)


# Main function
def main():

    global rag_index, rag_texts, rag_config

    # Setting the log file location
    log_file = "../log/nl2verilog.log"
    sys.stdout = TimeLogger(log_file)
    sys.stderr = sys.stdout

    # Load RAG configuration
    rag_config = load_rag_config()
    print(f"RAG enabled: {rag_config['enabled']}")
    
    # Load RAG index
    rag_index, rag_texts = load_rag_index()

    # Make sure the output directory exists
    os.makedirs(GENERATED_DIR, exist_ok=True)

    # Processing input directories
    process_input_directory()


if __name__ == "__main__":
    main()
