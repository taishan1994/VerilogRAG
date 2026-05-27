#################################################################################################
# Main function for automated evaluation
#################################################################################################

import sim_and_lint
import re_sim_and_lint
import nl2verilog
import log2verilog
import os
import shutil
import glob
from dotenv import load_dotenv
load_dotenv()

os.makedirs("../log", exist_ok=True)

RESUME_STATE_FILE = "../log/resume_state.txt"


def load_config(filepath="api.txt"):
    """Load configuration from api.txt"""
    config = {}
    with open(filepath, "r") as f:
        for line in f:
            line = line.strip()
            if line and "=" in line and not line.startswith("#"):
                key, value = line.split("=", 1)
                config[key.strip()] = value.strip()
    return config


def get_experiment_archive_dir():
    """Get archived experiment directory based on the configured chat model name."""
    config = load_config()
    model_name = config.get("chat_model_name", "unknown")
    experiment_model_name = model_name.split('/')[-1] if model_name else "unknown"
    return os.path.join("../experiment", experiment_model_name)


def bootstrap_from_experiment_archive():
    """Restore missing runtime directories from archived experiment outputs."""
    archive_dir = get_experiment_archive_dir()
    if not os.path.isdir(archive_dir):
        return

    restored_items = []

    # Restore top-level runtime directories if they were archived by a previous run.
    candidate_names = ["nl2verilog", "log2verilog", "log"]
    candidate_names.extend(
        sorted(
            name for name in os.listdir(archive_dir)
            if name.startswith("iteration_") or name.startswith("log2verilog_round")
        )
    )

    for name in candidate_names:
        src = os.path.join(archive_dir, name)
        dst = os.path.join("..", name)
        if os.path.exists(src) and not os.path.exists(dst):
            os.symlink(os.path.abspath(src), dst)
            restored_items.append(name)

    # If local log already exists, backfill missing archived log files into it.
    local_log_dir = os.path.join("..", "log")
    archived_log_dir = os.path.join(archive_dir, "log")
    if os.path.isdir(local_log_dir) and os.path.isdir(archived_log_dir):
        for name in os.listdir(archived_log_dir):
            src = os.path.join(archived_log_dir, name)
            dst = os.path.join(local_log_dir, name)
            if os.path.isfile(src) and not os.path.exists(dst):
                os.symlink(os.path.abspath(src), dst)
                restored_items.append(f"log/{name}")

    if restored_items:
        print(f"[Resume] Restored archived workspace items from {archive_dir}")
        for item in restored_items:
            print(f"[Resume]   linked: {item}")


def load_resume_override():
    """Load explicit resume override from environment variables."""
    round_value = os.environ.get("AUTOEVAL_RESUME_ROUND")
    phase_value = os.environ.get("AUTOEVAL_RESUME_PHASE")
    input_dir = os.environ.get("AUTOEVAL_INPUT_DIR")
    output_dir = os.environ.get("AUTOEVAL_OUTPUT_DIR")

    if round_value is None and phase_value is None and input_dir is None and output_dir is None:
        return None

    state = {}
    if round_value is not None:
        state["round"] = round_value
    if phase_value is not None:
        state["phase"] = phase_value
    if input_dir is not None:
        state["input_dir"] = input_dir
    if output_dir is not None:
        state["output_dir"] = output_dir
    return state


def normalize_state(state):
    """Normalize state values for comparison and downstream use."""
    if not state:
        return None
    normalized = dict(state)
    normalized["round"] = int(normalized.get("round", 0))
    normalized["phase"] = normalized.get("phase", "start")
    normalized["input_dir"] = normalized.get("input_dir", "../nl2verilog")
    normalized["output_dir"] = normalized.get("output_dir", "../log2verilog")
    return normalized


def state_progress_key(state):
    """Return a sortable progress key for comparing resume states."""
    state = normalize_state(state)
    phase = state["phase"]
    round_num = state["round"]

    if phase == "start":
        phase_rank = 0
    elif phase == "round0_generating":
        phase_rank = 1
    elif phase == "round0_evaluating":
        phase_rank = 2
    elif phase == "round0_done":
        phase_rank = 3
    elif phase.endswith("_generating"):
        phase_rank = 4
    elif phase.endswith("_evaluating"):
        phase_rank = 5
    elif phase.endswith("_done"):
        phase_rank = 6
    else:
        phase_rank = 0

    return (round_num, phase_rank)


def get_iteration_config():
    """Get iteration configuration"""
    config = load_config()
    return {
        'max_iterations': int(config.get('max_iterations', '0')),
        'stop_on_syntax_pass': config.get('stop_on_syntax_pass', 'false').lower() == 'true',
        'stop_on_function_pass': config.get('stop_on_function_pass', 'false').lower() == 'true'
    }


def check_pass_rate(report_file):
    """Check pass rate from summary report"""
    if not os.path.exists(report_file):
        return {'syntax': 0, 'function': 0, 'total': 0}
    
    syntax_error = 0
    function_error = 0
    total = 0
    
    with open(report_file, 'r') as f:
        content = f.read()
        syntax_error = content.count("Exist Syntax Error")
        function_error = content.count("Exist Function Error")
        total = content.count("# Design name:")
    
    syntax_pass_rate = (total - syntax_error) / total if total > 0 else 0
    function_pass_rate = (total - function_error) / total if total > 0 else 0
    
    return {
        'syntax': syntax_pass_rate,
        'function': function_pass_rate,
        'total': total,
        'syntax_errors': syntax_error,
        'function_errors': function_error
    }


def report_has_valid_results(report_file):
    """Return True only when a summary report contains at least one design result."""
    if not os.path.exists(report_file):
        return False
    return check_pass_rate(report_file).get('total', 0) > 0


def count_design_dirs(design_dir):
    """Count immediate subdirectories that represent designs/modules."""
    if not os.path.isdir(design_dir):
        return 0
    return len([
        d for d in os.listdir(design_dir)
        if os.path.isdir(os.path.join(design_dir, d))
    ])


def report_is_complete(report_file, design_dir):
    """A report is complete only if it covers all designs in the target directory."""
    if not report_has_valid_results(report_file):
        return False
    expected_total = count_design_dirs(design_dir)
    actual_total = check_pass_rate(report_file).get('total', 0)
    return expected_total > 0 and actual_total >= expected_total


def get_round_result_dir(round_num):
    """Return the preferred directory that stores the completed outputs of a round."""
    candidates = []
    if round_num == 0:
        candidates.append("../nl2verilog")
    else:
        candidates.append(f"../iteration_{round_num}")
        candidates.append(f"../log2verilog_round{round_num}")
    for candidate in candidates:
        if os.path.isdir(candidate):
            return candidate
    return candidates[0] if candidates else None


def save_resume_state(state):
    """Save resume state to file"""
    with open(RESUME_STATE_FILE, 'w') as f:
        for key, value in state.items():
            f.write(f"{key}={value}\n")


def load_resume_state():
    """Load resume state from file"""
    if not os.path.exists(RESUME_STATE_FILE):
        return None
    
    state = {}
    with open(RESUME_STATE_FILE, 'r') as f:
        for line in f:
            line = line.strip()
            if line and "=" in line:
                key, value = line.split("=", 1)
                state[key.strip()] = value.strip()
    return state


def clear_resume_state():
    """Clear resume state file"""
    if os.path.exists(RESUME_STATE_FILE):
        os.remove(RESUME_STATE_FILE)


def detect_current_state():
    """Detect current execution state by checking existing files"""
    state = {
        'round': 0,
        'phase': 'start',
        'input_dir': '../nl2verilog',
        'output_dir': '../log2verilog'
    }

    # Detect partial progress in round 0 so an interrupted first run can resume.
    if os.path.exists("../nl2verilog/processed_modules.txt") or os.path.exists("../log/nl2verilog.log"):
        state['phase'] = 'round0_generating'

    if os.path.exists("../log/processed_designs.txt") or os.path.exists("../log/sim_and_lint.log"):
        state['phase'] = 'round0_evaluating'
    
    round0_result_dir = get_round_result_dir(0)
    if round0_result_dir and report_is_complete("../log/summary_report.txt", round0_result_dir):
        state['round'] = 1
        state['phase'] = 'round0_done'
        state['input_dir'] = '../nl2verilog'
        state['output_dir'] = '../log2verilog'
    
    for i in range(1, 10):
        report_file = f"../log/re_summary_report_round{i}.txt"
        round_result_dir = get_round_result_dir(i)
        if round_result_dir and report_is_complete(report_file, round_result_dir):
            state['round'] = i + 1
            state['phase'] = f'round{i}_done'
            state['input_dir'] = round_result_dir
            state['output_dir'] = f"../log2verilog_round{i+1}"
    
    # Detect a partially completed optimization round:
    # generation output exists, but the evaluation summary for that round does not.
    for i in range(1, 10):
        output_dir = f"../log2verilog_round{i}"
        report_file = f"../log/re_summary_report_round{i}.txt"
        processed_file = os.path.join(output_dir, "processed_modules.txt")
        if (
            os.path.exists(output_dir)
            and os.path.exists(processed_file)
            and not report_is_complete(report_file, output_dir)
        ):
            state['round'] = i
            state['phase'] = f'round{i}_evaluating'
            state['input_dir'] = get_round_result_dir(i - 1) if i > 1 else "../nl2verilog"
            state['output_dir'] = output_dir
    
    return state


# Performing automated evaluation steps
def autoEval():

    bootstrap_from_experiment_archive()

    iter_config = get_iteration_config()
    max_iterations = iter_config['max_iterations']
    
    print(f"=== Starting Auto Evaluation ===")
    print(f"Max iterations: {max_iterations}")
    print(f"Stop on syntax pass: {iter_config['stop_on_syntax_pass']}")
    print(f"Stop on function pass: {iter_config['stop_on_function_pass']}")
    print("-" * 50)

    current_state = detect_current_state()
    saved_state = load_resume_state()
    override_state = load_resume_override()
    current_state = normalize_state(current_state)
    saved_state = normalize_state(saved_state)
    override_state = normalize_state(override_state)
    
    if override_state:
        print(f"\n[Resume] Found environment override: {override_state}")
        start_round = int(override_state.get('round', current_state['round']))
        current_phase = override_state.get('phase', current_state['phase'])
        current_input_dir = override_state.get('input_dir', current_state['input_dir'])
        current_output_dir = override_state.get('output_dir', current_state['output_dir'])
    elif saved_state:
        if state_progress_key(current_state) > state_progress_key(saved_state):
            print(f"\n[Resume] Ignoring stale saved state: {saved_state}")
            print(f"[Resume] Using detected state instead: {current_state}")
            chosen_state = current_state
        else:
            print(f"\n[Resume] Found saved state: {saved_state}")
            chosen_state = saved_state
        start_round = int(chosen_state.get('round', 0))
        current_phase = chosen_state.get('phase', current_state['phase'])
        current_input_dir = chosen_state.get('input_dir', '../nl2verilog')
        current_output_dir = chosen_state.get('output_dir', '../log2verilog')
    else:
        start_round = current_state['round']
        current_phase = current_state['phase']
        current_input_dir = current_state['input_dir']
        current_output_dir = current_state['output_dir']
    
    print(f"[Resume] Starting from Round {start_round}")
    print(f"[Resume] Phase: {current_phase}")
    print(f"[Resume] Input dir: {current_input_dir}")
    print(f"[Resume] Output dir: {current_output_dir}")
    print("-" * 50)

    if start_round == 0:
        print("\n=== Round 0: Initial Code Generation ===")

        if current_phase in ('start', 'round0_generating'):
            save_resume_state({
                'round': 0,
                'phase': 'round0_generating',
                'input_dir': '../nl2verilog',
                'output_dir': '../log2verilog'
            })
            nl2verilog.main()
        else:
            print("[Resume] Skipping Round 0 generation and continuing from evaluation phase.")

        save_resume_state({
            'round': 0,
            'phase': 'round0_evaluating',
            'input_dir': '../nl2verilog',
            'output_dir': '../log2verilog'
        })
        sim_and_lint.run_with_params(
            verilog_dir="../nl2verilog",
            log_file="../log/sim_and_lint.log",
            report_file="../log/summary_report.txt"
        )
        
        pass_rate = check_pass_rate("../log/summary_report.txt")
        print(f"\nRound 0 Pass Rate - Syntax: {pass_rate['syntax']*100:.1f}%, Function: {pass_rate['function']*100:.1f}%")
        
        if max_iterations == 0:
            print("No iterations configured, stopping.")
            clear_resume_state()
            return
        
        if iter_config['stop_on_syntax_pass'] and pass_rate['syntax'] == 1.0:
            print("All designs passed syntax check, stopping iterations.")
            clear_resume_state()
            return
        if iter_config['stop_on_function_pass'] and pass_rate['function'] == 1.0:
            print("All designs passed function check, stopping iterations.")
            clear_resume_state()
            return
        
        start_round = 1
        current_phase = 'round1_generating'
        current_input_dir = "../nl2verilog"
        current_output_dir = "../log2verilog"
    else:
        if report_has_valid_results("../log/summary_report.txt"):
            pass_rate = check_pass_rate("../log/summary_report.txt")
            print(f"\n[Resume] Round 0 already completed - Syntax: {pass_rate['syntax']*100:.1f}%, Function: {pass_rate['function']*100:.1f}%")
            
            if max_iterations == 0:
                print("No iterations configured, stopping.")
                clear_resume_state()
                return
            
            if iter_config['stop_on_syntax_pass'] and pass_rate['syntax'] == 1.0:
                print("All designs passed syntax check, stopping iterations.")
                clear_resume_state()
                return
            if iter_config['stop_on_function_pass'] and pass_rate['function'] == 1.0:
                print("All designs passed function check, stopping iterations.")
                clear_resume_state()
                return

        if start_round > 1:
            for completed_round in range(1, start_round):
                previous_report = f"../log/re_summary_report_round{completed_round}.txt"
                previous_dir = get_round_result_dir(completed_round)
                if previous_dir and report_is_complete(previous_report, previous_dir):
                    pass_rate = check_pass_rate(previous_report)
                    print(
                        f"[Resume] Round {completed_round} already completed - "
                        f"Syntax: {pass_rate['syntax']*100:.1f}%, "
                        f"Function: {pass_rate['function']*100:.1f}%"
                    )

    for iteration in range(start_round, max_iterations + 1):
        print(f"\n=== Round {iteration}: Optimization Iteration ===")
        print(f"Input: {current_input_dir}")
        print(f"Output: {current_output_dir}")

        round_generate_phase = f'round{iteration}_generating'
        round_evaluate_phase = f'round{iteration}_evaluating'

        if current_phase in (round_generate_phase, f'round{iteration - 1}_done', 'round0_done'):
            save_resume_state({
                'round': iteration,
                'phase': round_generate_phase,
                'input_dir': current_input_dir,
                'output_dir': current_output_dir
            })

            log2verilog.main(
                input_dir=current_input_dir,
                output_dir=current_output_dir,
                log_file=f"../log/log2verilog_round{iteration}.log"
            )
        else:
            print(f"[Resume] Skipping Round {iteration} generation and continuing from evaluation phase.")

        save_resume_state({
            'round': iteration,
            'phase': round_evaluate_phase,
            'input_dir': current_input_dir,
            'output_dir': current_output_dir
        })

        re_sim_and_lint.run_with_params(
            verilog_dir=current_output_dir,
            log_file=f"../log/re_sim_and_lint_round{iteration}.log",
            report_file=f"../log/re_summary_report_round{iteration}.txt"
        )
        
        pass_rate = check_pass_rate(f"../log/re_summary_report_round{iteration}.txt")
        print(f"\nRound {iteration} Pass Rate - Syntax: {pass_rate['syntax']*100:.1f}%, Function: {pass_rate['function']*100:.1f}%")
        current_phase = f'round{iteration}_done'
        
        if iter_config['stop_on_syntax_pass'] and pass_rate['syntax'] == 1.0:
            print("All designs passed syntax check, stopping iterations.")
            break
        if iter_config['stop_on_function_pass'] and pass_rate['function'] == 1.0:
            print("All designs passed function check, stopping iterations.")
            break
        
        if iteration < max_iterations:
            backup_dir = f"../iteration_{iteration}"
            if os.path.exists(current_output_dir):
                if os.path.exists(backup_dir):
                    if os.path.islink(backup_dir):
                        os.unlink(backup_dir)
                    else:
                        shutil.rmtree(backup_dir)
                shutil.move(current_output_dir, backup_dir)
            
            current_input_dir = backup_dir
            current_output_dir = f"../log2verilog_round{iteration + 1}"
            os.makedirs(current_output_dir, exist_ok=True)
            current_phase = f'round{iteration}_done'

    clear_resume_state()
    print("\n=== Auto Evaluation Complete ===")


def load_api_config(filepath):
    config = {}
    with open(filepath, "r") as f:
        for line in f:
            line = line.strip()
            if line and "=" in line:
                key, value = line.split("=", 1)
                config[key.strip()] = value.strip()
    return config

# Save the experimental results
def saveResult():
    config = load_api_config("api.txt")
    model_name = config.get("chat_model_name", "unknown")
    experiment_model_name = model_name.split('/')[-1] if model_name else "unknown"
    experiment_result = os.path.join("../experiment", experiment_model_name)

    # Create experiment result directory inside experiment_result
    os.makedirs(experiment_result, exist_ok=True)

    # Move nl2verilog folder to experiment result directory
    if os.path.exists("../nl2verilog"):
        shutil.move("../nl2verilog", os.path.join(experiment_result, "nl2verilog"))

    # Move log2verilog folder to experiment result directory
    if os.path.exists("../log2verilog"):
        shutil.move("../log2verilog", os.path.join(experiment_result, "log2verilog"))

    # Move iteration folders to experiment result directory
    for item in os.listdir(".."):
        item_path = os.path.join("..", item)
        if os.path.isdir(item_path) and item.startswith("iteration_"):
            shutil.move(item_path, os.path.join(experiment_result, item))
        if os.path.isdir(item_path) and item.startswith("log2verilog_round"):
            shutil.move(item_path, os.path.join(experiment_result, item))

    # Move log folder to experiment result directory
    if os.path.exists("../log"):
        shutil.move("../log", os.path.join(experiment_result, "log"))


def main():
    
    # Performing automated evaluation steps
    autoEval()

    # Save the experimental results
    saveResult()


if __name__ == "__main__":
    main()
