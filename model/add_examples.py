#!/usr/bin/env python3
"""
Helper script to add examples to the fine-tuning dataset.

Usage:
    python add_examples.py batch1.jsonl
    python add_examples.py --interactive
"""

import json
import sys
import argparse
from pathlib import Path

DATASET_FILE = Path(__file__).parent / "finetune_dataset.jsonl"

def validate_example(example):
    """Validate a single example before adding."""
    errors = []
    
    if "input" not in example:
        errors.append("Missing 'input' field")
    elif not isinstance(example["input"], str):
        errors.append("'input' must be a string")
    
    if "output" not in example:
        errors.append("Missing 'output' field")
    elif not isinstance(example["output"], dict):
        errors.append("'output' must be an object")
    else:
        output = example["output"]
        if "action" not in output:
            errors.append("Missing 'action' in output")
        elif not isinstance(output["action"], dict):
            errors.append("'action' must be an object")
        elif "intent" not in output["action"]:
            errors.append("Missing 'intent' in action")
        
        if "instructions" not in output:
            errors.append("Missing 'instructions' in output")
        elif not isinstance(output["instructions"], str):
            errors.append("'instructions' must be a string")
    
    return errors

def add_examples_from_file(file_path):
    """Add examples from a JSONL file to the dataset."""
    file_path = Path(file_path)
    
    if not file_path.exists():
        print(f"Error: File not found: {file_path}")
        return False
    
    examples_added = 0
    errors = []
    
    with open(file_path, 'r', encoding='utf-8') as f:
        for line_num, line in enumerate(f, 1):
            line = line.strip()
            if not line:
                continue
            
            try:
                example = json.loads(line)
                validation_errors = validate_example(example)
                
                if validation_errors:
                    errors.append(f"Line {line_num}: {', '.join(validation_errors)}")
                    continue
                
                # Append to dataset
                with open(DATASET_FILE, 'a', encoding='utf-8') as dataset:
                    dataset.write(line + '\n')
                
                examples_added += 1
                
            except json.JSONDecodeError as e:
                errors.append(f"Line {line_num}: Invalid JSON - {e}")
            except Exception as e:
                errors.append(f"Line {line_num}: Error - {e}")
    
    if errors:
        print(f"\n⚠️  Errors encountered ({len(errors)}):")
        for error in errors:
            print(f"  {error}")
    
    print(f"\n✅ Added {examples_added} example(s) to {DATASET_FILE}")
    return len(errors) == 0

def add_example_interactive():
    """Interactively add a single example."""
    print("Enter example (JSON format, single line):")
    try:
        line = input().strip()
        example = json.loads(line)
        
        validation_errors = validate_example(example)
        if validation_errors:
            print(f"❌ Validation errors: {', '.join(validation_errors)}")
            return False
        
        # Append to dataset
        with open(DATASET_FILE, 'a', encoding='utf-8') as dataset:
            dataset.write(line + '\n')
        
        print(f"✅ Example added to {DATASET_FILE}")
        return True
        
    except json.JSONDecodeError as e:
        print(f"❌ Invalid JSON: {e}")
        return False
    except Exception as e:
        print(f"❌ Error: {e}")
        return False

def main():
    parser = argparse.ArgumentParser(description="Add examples to fine-tuning dataset")
    parser.add_argument("file", nargs="?", help="JSONL file containing examples to add")
    parser.add_argument("--interactive", "-i", action="store_true", help="Add example interactively")
    
    args = parser.parse_args()
    
    if args.interactive:
        add_example_interactive()
    elif args.file:
        add_examples_from_file(args.file)
    else:
        parser.print_help()

if __name__ == "__main__":
    main()






