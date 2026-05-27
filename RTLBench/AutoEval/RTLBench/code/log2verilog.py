#################################################################################################
# Using log feedback to prompt large language models to generate more optimized code
#################################################################################################

import os
import sys
import re
import pickle
import numpy as np
import faiss
from langchain.output_parsers.json import SimpleJsonOutputParser
from set_model import chatModel
from langchain_core.output_parsers import StrOutputParser
from langchain_core.prompts import ChatPromptTemplate
from datetime import datetime
from TimeLogger import TimeLogger
from transformers import AutoTokenizer
import shutil
import sys
sys.path.insert(0, "/nfs/FM/gongoubo/new_project/RTL_Agent/RTLRAG")
from convert_embeddings import call_embedding


# Default folder paths (can be overridden via main function parameters)
DEFAULT_INPUT_DIR = "../nl2verilog"
DEFAULT_OUTPUT_DIR = "../log2verilog"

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
def get_processed_modules_file(output_dir):
    return os.path.join(output_dir, "processed_modules.txt")


# Load the processed module list
def load_processed_modules(output_dir):

    processed_file = get_processed_modules_file(output_dir)
    if not os.path.exists(processed_file):
        return set()
    try:
        with open(processed_file, 'r', encoding='utf-8') as f:
            return set(line.strip() for line in f if line.strip())
    except Exception as e:
        print(f"Error reading processed modules file: {e}", flush=True)
        return set()


# Save processed module names to a file
def save_processed_module(module_name, output_dir):

    processed_file = get_processed_modules_file(output_dir)
    try:
        with open(processed_file, 'a', encoding='utf-8') as f:
            f.write(f"{module_name}\n")
    except Exception as e:
        print(f"Error saving processed module {module_name}: {e}", flush=True)


def module_passed_all_checks(input_dir, module_name):
    """Return True when the previous round has no syntax/function/lint errors."""
    module_dir = os.path.join(input_dir, module_name)
    log_file = os.path.join(module_dir, f"{module_name}.log")
    rpt_file = os.path.join(module_dir, f"{module_name}.rpt")

    if not os.path.exists(log_file) or not os.path.exists(rpt_file):
        return False

    try:
        with open(log_file, 'r', encoding='utf-8') as f:
            log_content = f.read()
        with open(rpt_file, 'r', encoding='utf-8') as f:
            rpt_content = f.read()
    except Exception as e:
        print(f"Running Warning: Failed to inspect previous results for {module_name}: {e}", flush=True)
        return False

    has_syntax_error = "Exist Syntax Error" in log_content
    has_function_error = "Exist Function Error" in log_content
    has_lint_error = "Exist Lint Error" in rpt_content

    return not has_syntax_error and not has_function_error and not has_lint_error


def carry_forward_module(input_dir, output_dir, module_name):
    """Copy a previously clean module into the new round output unchanged."""
    src_dir = os.path.join(input_dir, module_name)
    dst_dir = os.path.join(output_dir, module_name)
    os.makedirs(dst_dir, exist_ok=True)

    for item in os.listdir(src_dir):
        src_path = os.path.join(src_dir, item)
        dst_path = os.path.join(dst_dir, item)
        if os.path.isdir(src_path):
            shutil.copytree(src_path, dst_path, dirs_exist_ok=True)
        else:
            shutil.copy2(src_path, dst_path)


# Make sure the module's output directory exists
def ensure_output_directory(module_name, output_dir):

    module_dir = os.path.join(output_dir, module_name)
    os.makedirs(module_dir, exist_ok=True)

    return module_dir


# Extract module names from Verilog code
def extract_module_name_from_verilog(verilog_code):

    match = re.search(r'\bmodule\s+(\w+)\s*[\(;#]', verilog_code)
    if match:
        return match.group(1).lower()
    
    return f"module_{datetime.now().strftime('%H%M%S')}"


# Use the design requirements, first generated code, and simulation log
# to prompt the LLM to generate optimized Verilog code
def generate_log_verilog_code(requirement, source_code, simulation_log, score_content):

    global rag_index, rag_texts, rag_config

    retrieved_context = ""
    if rag_config and rag_config['enabled'] and rag_index is not None and rag_texts is not None:
        if source_code and len(source_code.strip()) > 0:
            print("Performing RAG retrieval with generated code...")
            max_examples = rag_config['max_examples']
            max_example_tokens = rag_config['max_example_tokens']
            max_total_tokens = rag_config['max_total_tokens']
            
            retrieved = retrieve_similar_codes(source_code, rag_index, rag_texts, k=max_examples)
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
    user_template = "<design requirement>:\n\n{requirement}\n\nBased on the above design requirement, the generated Verilog code is as follows. <Verilog code>:\n\n{verilog_code}\n\nBut the code has error or warning logs when simulating. <simulation log>:\n\n{simulation_log}\n\nBased on the evaluation indicators such as readability, completeness of comments, and semantic consistency between code and comments, the code score (between 0 and 10) is {score_content}. Please debug and fix the Verilog code according to the simulation log and design requirements to get higher score. Ensure the code is complete, follows Verilog-2001 syntax, and includes appropriate module declaration, ports, logic and comments. Do not include any testbench or simulation code. Provide only the Verilog code. Output only the generated verilog code, no additional interpretation. If there is text not related to the code, please use // to comment it out. Don't use ```Verilog and ``` wrap." + retrieved_context

    prompt_template = ChatPromptTemplate.from_messages([
        ("system", system_template),
        ("user", user_template)
    ])

    output_parser = StrOutputParser()
    chain = prompt_template | chatModel | output_parser

    return chain.invoke({"requirement": requirement, "verilog_code": source_code, "simulation_log": simulation_log, "score_content": score_content})


# Processing a single hardware description
def process_description(requirement, source_code, simulation_log, score_content, module_name, index, output_dir):

    current_time = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    print(f"{current_time} Generating Verilog code for description {index + 1}", flush=True)

    try:
        # Generate optimized Verilog code
        verilog_code = generate_log_verilog_code(requirement, source_code, simulation_log, score_content)

        # Make sure the module output directory exists
        module_dir = ensure_output_directory(module_name, output_dir)
        verilog_file_path = os.path.join(module_dir, f"{module_name}.v")

        # Saving Verilog Code
        with open(verilog_file_path, 'w') as f:
            f.write(verilog_code)

        # Record processed modules
        save_processed_module(module_name, output_dir)

        current_time = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
        print(f"{current_time} Verilog code has been saved to {verilog_file_path}", flush=True)

    except Exception as e:
        current_time = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
        print(f"{current_time} Error processing module {module_name}: {e}", flush=True)


# Process all module subfolders in the input directory
def process_input_directory(input_dir, output_dir):

    if not os.path.exists(input_dir):
        print(f"Running Error: {input_dir} directory does not exist", flush=True)
        return

    # Loading processed modules
    processed_modules = load_processed_modules(output_dir)

    # Get all module subfolders
    module_dirs = [d for d in os.listdir(input_dir) if os.path.isdir(os.path.join(input_dir, d))]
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

        if module_passed_all_checks(input_dir, module_name):
            current_time = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
            print(f"{current_time} Carrying forward already clean module {module_name}", flush=True)
            try:
                carry_forward_module(input_dir, output_dir, module_name)
                save_processed_module(module_name, output_dir)
            except Exception as e:
                print(f"Running Warning: Failed to carry forward {module_name}: {e}", flush=True)
            continue

        current_time = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
        print(f"{current_time} Processing Module {i + 1}/{len(module_dirs)}: {module_name}", flush=True)
        
        # Read design requirement file
        desc_file = os.path.join(input_dir, module_name, "desc.txt")
        if not os.path.exists(desc_file):
            print(f"Running Error: {desc_file} not exist, skip this module", flush=True)
            continue

        try:
            with open(desc_file, 'r', encoding='utf-8') as f:
                description = f.read().strip()
        except Exception as e:
            print(f"Running Error: Failed to read {desc_file}: {e}, skip this module", flush=True)
            continue

        # Read the Verilog source code file generated for the first time
        source_file = os.path.join(input_dir, module_name, f"{module_name}.v")
        source_code = ""
        if os.path.exists(source_file):
            try:
                with open(source_file, 'r', encoding='utf-8') as f:
                    source_code = f.read().strip()
            except Exception as e:
                print(f"Running Warning: Failed to read {source_file}: {e}, using empty source code", flush=True)
        else:
            print(f"Running Warning: {source_file} not exist, using empty source code", flush=True)

        # Reading log files
        simulation_log = ""
        log_content = ""
        rpt_content = "## Lint Result:\n"
        score_content = ""
        log_file = os.path.join(input_dir, module_name, f"{module_name}.log")
        rpt_file = os.path.join(input_dir, module_name, f"{module_name}.rpt")
        score_file = os.path.join(input_dir, module_name, f"{module_name}.txt")

        # Reading Icarus Verilog log file contents
        if os.path.exists(log_file):
            try:
                with open(log_file, 'r', encoding='utf-8') as f:
                    log_content = f.read().strip() + "\n"
            except Exception as e:
                print(f"Running Warning: Failed to read {log_file}: {e}, skipping", flush=True)
        else:
            print(f"Running Warning: {log_file} not exist, skipping", flush=True)

        # Reading LLM-as-judge log file contents
        if os.path.exists(score_file):
            try:
                with open(score_file, 'r', encoding='utf-8') as f:
                    score_content = f.read().strip() + "\n"
            except Exception as e:
                print(f"Running Warning: Failed to read {score_file}: {e}, skipping", flush=True)
        else:
            print(f"Running Warning: {score_file} not exist, skipping", flush=True)
        
        # Reading Verilator log file contents
        if os.path.exists(rpt_file):
            try:
                with open(rpt_file, 'r', encoding='utf-8') as f:
                    rpt_content += f.read()
            except Exception as e:
                print(f"Running Warning: Failed to read {rpt_file}: {e}, skipping", flush=True)
        else:
            print(f"Running Warning: {rpt_file} not exist, skipping", flush=True)

        simulation_log = log_content + "\n" + rpt_content

        if description:
            process_description(description, source_code, simulation_log, score_content, module_name, i, output_dir)
        else:
            print(f"Running Warning: {desc_file} is empty, skip this module", flush=True)


# Main function
def main(input_dir=None, output_dir=None, log_file=None):

    global rag_config, rag_index, rag_texts

    # Use default paths if not specified
    if input_dir is None:
        input_dir = DEFAULT_INPUT_DIR
    if output_dir is None:
        output_dir = DEFAULT_OUTPUT_DIR
    if log_file is None:
        log_file = "../log/log2verilog.log"

    # Set the run log path
    sys.stdout = TimeLogger(log_file)
    sys.stderr = sys.stdout

    # Load RAG configuration and index
    rag_config = load_rag_config()
    if rag_config['enabled']:
        print("RAG is enabled, loading index...")
        rag_index, rag_texts = load_rag_index()
        if rag_index is None or rag_texts is None:
            print("Warning: Failed to load RAG index, RAG will be disabled")
    else:
        print("RAG is disabled")

    # Make sure the output directory exists
    os.makedirs(output_dir, exist_ok=True)

    # Processing input directories
    process_input_directory(input_dir, output_dir)


if __name__ == "__main__":
    main()
