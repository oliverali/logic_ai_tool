#!/usr/bin/env python3
"""
Convert dataset to correct format for fine-tuning.

Handles multiple input formats:
1. {"output": {"intent": "..."}} → adds action wrapper and generates instructions
2. {"output": "..."} → converts to manual_only with instructions
3. {"output": {"action": {...}, "instructions": "..."}} → keeps as-is
"""

import json
import sys
from pathlib import Path

def generate_instructions_for_intent(intent):
    """Generate basic instructions for simple intents."""
    instructions_map = {
        "play": "To play in Logic Pro:\n1. Press the Spacebar or click the Play button in the transport bar.\n2. Playback will start from the playhead position.",
        "stop": "To stop playback in Logic Pro:\n1. Press the Spacebar or click the Stop button in the transport bar.\n2. Playback will stop and the playhead will return to the start position.",
        "record": "To start recording in Logic Pro:\n1. Press the R key or click the Record button in the transport bar.\n2. Recording will begin immediately. Press Spacebar to stop.",
        "mute": "To mute a track in Logic Pro:\n1. Select the track by clicking on it in the track list.\n2. Press the M key or click the Mute button on the channel strip.\n3. The track will be muted and the M button will light up.",
        "solo": "To solo a track in Logic Pro:\n1. Select the track by clicking on it in the track list.\n2. Press the S key or click the Solo button on the channel strip.\n3. All other tracks will be muted, and only the selected track will play.",
        "undo": "To undo in Logic Pro:\n1. Press Command+Z or go to Edit > Undo.\n2. The last action will be reversed.",
        "clarify": "This command is ambiguous. Please provide more specific details about what you want to do."
    }
    return instructions_map.get(intent, f"To perform {intent} in Logic Pro, use the appropriate command or menu option.")

def convert_example(example):
    """Convert a single example to the correct format."""
    if "input" not in example:
        return None, "Missing 'input' field"
    
    if "output" not in example:
        return None, "Missing 'output' field"
    
    output = example["output"]
    
    # Case 1: Already in correct format
    if isinstance(output, dict) and "action" in output and "instructions" in output:
        # Validate it's correct
        if "intent" in output["action"]:
            return example, None  # Already correct
        else:
            return None, "Missing 'intent' in action"
    
    # Case 2: output is just a string (instructions only)
    if isinstance(output, str):
        converted = {
            "input": example["input"],
            "output": {
                "action": {
                    "intent": "manual_only",
                    "target": None,
                    "parameters": None
                },
                "instructions": output
            }
        }
        return converted, None
    
    # Case 3: output is {"intent": "..."} or similar
    if isinstance(output, dict):
        if "intent" in output:
            intent = output["intent"]
            target = output.get("target", None)
            parameters = output.get("parameters", None)
            
            # Generate instructions if not provided
            instructions = output.get("instructions", generate_instructions_for_intent(intent))
            
            converted = {
                "input": example["input"],
                "output": {
                    "action": {
                        "intent": intent,
                        "target": target,
                        "parameters": parameters
                    },
                    "instructions": instructions
                }
            }
            return converted, None
        
        # Case 4: output has "action" but missing "instructions"
        if "action" in output:
            action = output["action"]
            if "intent" not in action:
                return None, "Missing 'intent' in action"
            
            instructions = output.get("instructions", generate_instructions_for_intent(action["intent"]))
            
            converted = {
                "input": example["input"],
                "output": {
                    "action": action,
                    "instructions": instructions
                }
            }
            return converted, None
    
    return None, f"Unknown output format: {type(output)}"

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
                    converted, error = convert_example(example)
                    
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
        for error in errors[:10]:  # Show first 10 errors
            print(f"  {error}")
        if len(errors) > 10:
            print(f"  ... and {len(errors) - 10} more")
    
    return error_count == 0

def main():
    if len(sys.argv) < 2:
        print("Usage: python convert_dataset.py <input_file> [output_file]")
        print("  If output_file is not specified, creates <input_file>.converted.jsonl")
        sys.exit(1)
    
    input_file = sys.argv[1]
    output_file = sys.argv[2] if len(sys.argv) > 2 else f"{input_file}.converted.jsonl"
    
    print(f"Converting {input_file} → {output_file}...")
    success = convert_dataset(input_file, output_file)
    
    if success:
        print(f"\n✅ Conversion complete! Output saved to: {output_file}")
        print(f"\nNext steps:")
        print(f"1. Review the converted file: {output_file}")
        print(f"2. Validate: python validate_dataset.py {output_file}")
        print(f"3. If valid, replace original: mv {output_file} {input_file}")
    else:
        print(f"\n⚠️  Conversion completed with errors. Review {output_file} before using.")
        sys.exit(1)

if __name__ == "__main__":
    main()






