#!/usr/bin/env python3
"""
Dataset validation script for Unified Intent Engine fine-tuning dataset.

Validates JSONL format and schema compliance.
"""

import json
import sys
from pathlib import Path

def validate_jsonl(file_path):
    """Validate a JSONL file for correct format and schema."""
    errors = []
    warnings = []
    line_num = 0
    
    with open(file_path, 'r', encoding='utf-8') as f:
        for line in f:
            line_num += 1
            line = line.strip()
            
            if not line:
                continue
            
            try:
                # Parse JSON
                data = json.loads(line)
                
                # Check required fields
                if "input" not in data:
                    errors.append(f"Line {line_num}: Missing 'input' field")
                    continue
                
                if "output" not in data:
                    errors.append(f"Line {line_num}: Missing 'output' field")
                    continue
                
                # Validate input
                if not isinstance(data["input"], str):
                    errors.append(f"Line {line_num}: 'input' must be a string")
                
                # Validate output structure
                output = data["output"]
                if not isinstance(output, dict):
                    errors.append(f"Line {line_num}: 'output' must be an object")
                    continue
                
                if "action" not in output:
                    errors.append(f"Line {line_num}: Missing 'action' in output")
                    continue
                
                if "instructions" not in output:
                    errors.append(f"Line {line_num}: Missing 'instructions' in output")
                    continue
                
                # Validate action structure
                action = output["action"]
                if not isinstance(action, dict):
                    errors.append(f"Line {line_num}: 'action' must be an object")
                    continue
                
                if "intent" not in action:
                    errors.append(f"Line {line_num}: Missing 'intent' in action")
                    continue
                
                if not isinstance(action["intent"], str):
                    errors.append(f"Line {line_num}: 'intent' must be a string")
                
                # Validate target (optional, can be null or string)
                if "target" in action and action["target"] is not None:
                    if not isinstance(action["target"], str):
                        errors.append(f"Line {line_num}: 'target' must be a string or null")
                
                # Validate parameters (optional, can be null or object)
                if "parameters" in action and action["parameters"] is not None:
                    if not isinstance(action["parameters"], dict):
                        errors.append(f"Line {line_num}: 'parameters' must be an object or null")
                    else:
                        # Check all parameter values are strings
                        for key, value in action["parameters"].items():
                            if not isinstance(value, str):
                                warnings.append(f"Line {line_num}: Parameter '{key}' value is not a string (found {type(value).__name__})")
                
                # Validate instructions
                if not isinstance(output["instructions"], str):
                    errors.append(f"Line {line_num}: 'instructions' must be a string")
                
            except json.JSONDecodeError as e:
                errors.append(f"Line {line_num}: Invalid JSON - {e}")
            except Exception as e:
                errors.append(f"Line {line_num}: Unexpected error - {e}")
    
    return errors, warnings

def main():
    if len(sys.argv) < 2:
        print("Usage: python validate_dataset.py <jsonl_file>")
        sys.exit(1)
    
    file_path = Path(sys.argv[1])
    
    if not file_path.exists():
        print(f"Error: File not found: {file_path}")
        sys.exit(1)
    
    print(f"Validating {file_path}...")
    errors, warnings = validate_jsonl(file_path)
    
    if warnings:
        print(f"\n⚠️  Warnings ({len(warnings)}):")
        for warning in warnings:
            print(f"  {warning}")
    
    if errors:
        print(f"\n❌ Errors ({len(errors)}):")
        for error in errors:
            print(f"  {error}")
        print(f"\nValidation FAILED with {len(errors)} error(s)")
        sys.exit(1)
    else:
        print(f"\n✅ Validation PASSED")
        if warnings:
            print(f"   ({len(warnings)} warning(s) found)")
        sys.exit(0)

if __name__ == "__main__":
    main()

