#!/usr/bin/env python3
"""
Convert dataset from input/output format to OpenAI chat fine-tuning format.

OpenAI chat models require:
{"messages": [
    {"role": "user", "content": "..."},
    {"role": "assistant", "content": "..."}
]}
"""

import json
import sys
from pathlib import Path

def convert_to_chat_format(example):
    """Convert input/output format to messages format."""
    if "input" not in example or "output" not in example:
        return None, "Missing input or output"
    
    # Convert output to JSON string
    output_str = json.dumps(example["output"], ensure_ascii=False)
    
    # Create messages format
    converted = {
        "messages": [
            {"role": "user", "content": example["input"]},
            {"role": "assistant", "content": output_str}
        ]
    }
    
    return converted, None

def convert_dataset(input_file, output_file):
    """Convert entire dataset file."""
    input_path = Path(input_file)
    output_path = Path(output_file)
    
    if not input_path.exists():
        print(f"Error: File not found: {input_path}")
        return False
    
    converted_count = 0
    error_count = 0
    errors = []
    
    with open(input_path, 'r', encoding='utf-8') as f_in:
        with open(output_path, 'w', encoding='utf-8') as f_out:
            for line_num, line in enumerate(f_in, 1):
                line = line.strip()
                if not line:
                    continue
                
                try:
                    example = json.loads(line)
                    converted, error = convert_to_chat_format(example)
                    
                    if error:
                        errors.append(f"Line {line_num}: {error}")
                        error_count += 1
                        continue
                    
                    # Write converted example
                    f_out.write(json.dumps(converted, ensure_ascii=False) + '\n')
                    converted_count += 1
                    
                except json.JSONDecodeError as e:
                    errors.append(f"Line {line_num}: Invalid JSON - {e}")
                    error_count += 1
                except Exception as e:
                    errors.append(f"Line {line_num}: Error - {e}")
                    error_count += 1
    
    print(f"\n✅ Converted {converted_count} example(s)")
    if error_count > 0:
        print(f"❌ {error_count} error(s) encountered:")
        for error in errors[:10]:
            print(f"  {error}")
        if len(errors) > 10:
            print(f"  ... and {len(errors) - 10} more")
    
    return error_count == 0

def main():
    if len(sys.argv) < 2:
        print("Usage: python convert_to_chat_format.py <input_file> [output_file]")
        print("  If output_file is not specified, creates <input_file>.chat.jsonl")
        sys.exit(1)
    
    input_file = sys.argv[1]
    output_file = sys.argv[2] if len(sys.argv) > 2 else f"{input_file}.chat.jsonl"
    
    print(f"Converting {input_file} to chat format → {output_file}...")
    success = convert_dataset(input_file, output_file)
    
    if success:
        print(f"\n✅ Conversion complete! Output saved to: {output_file}")
        print(f"\nNext steps:")
        print(f"1. Review the converted file: {output_file}")
        print(f"2. If valid, replace original: mv {output_file} {input_file}")
        print(f"3. Re-upload and create new fine-tune job")
    else:
        print(f"\n⚠️  Conversion completed with errors. Review {output_file} before using.")
        sys.exit(1)

if __name__ == "__main__":
    main()






