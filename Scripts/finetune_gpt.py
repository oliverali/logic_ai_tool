#!/usr/bin/env python3
"""
Fine-tuning script for GPT-3.5-Turbo
Creates a fine-tuning job and saves the model ID to Config/finetuned_model.txt
"""

import os
import sys
import json
import time
from pathlib import Path
from openai import OpenAI

def load_env_file():
    """Load environment variables from .env file if it exists"""
    env_path = Path(__file__).parent.parent / ".env"
    if env_path.exists():
        print("📁 Loading API key from .env file...")
        with open(env_path) as f:
            for line in f:
                line = line.strip()
                if line and not line.startswith("#"):
                    key, value = line.split("=", 1)
                    os.environ[key.strip()] = value.strip()

def main():
    if len(sys.argv) < 2:
        print("Usage: python Scripts/finetune_gpt.py <dataset_path> [eval_set_path]")
        print("Example: python Scripts/finetune_gpt.py model/finetune_dataset.jsonl")
        sys.exit(1)
    
    dataset_path = sys.argv[1]
    eval_set_path = sys.argv[2] if len(sys.argv) > 2 else None
    
    # Load API key from .env or environment
    load_env_file()
    api_key = os.environ.get("OPENAI_API_KEY")
    
    if not api_key:
        print("❌ ERROR: OPENAI_API_KEY not set!")
        print("   Create a .env file with: OPENAI_API_KEY=your-key-here")
        print("   Or run: export OPENAI_API_KEY='your-key-here'")
        sys.exit(1)
    
    print("✅ API key found")
    print("")
    
    # Initialize OpenAI client
    client = OpenAI(api_key=api_key)
    
    # Resolve dataset path relative to project root
    project_root = Path(__file__).parent.parent
    dataset_file = project_root / dataset_path
    
    if not dataset_file.exists():
        print(f"❌ ERROR: Dataset file not found: {dataset_file}")
        sys.exit(1)
    
    print(f"📤 Uploading training dataset: {dataset_file}")
    
    # Upload training file
    try:
        with open(dataset_file, "rb") as f:
            training_file = client.files.create(
                file=f,
                purpose="fine-tune"
            )
        print(f"✅ Training file uploaded: {training_file.id}")
    except Exception as e:
        print(f"❌ Failed to upload training dataset: {e}")
        sys.exit(1)
    
    # Upload eval set if provided
    eval_file_id = None
    if eval_set_path:
        eval_file = project_root / eval_set_path
        if eval_file.exists():
            print(f"📤 Uploading evaluation set: {eval_file}")
            try:
                with open(eval_file, "rb") as f:
                    eval_file_obj = client.files.create(
                        file=f,
                        purpose="fine-tune"
                    )
                eval_file_id = eval_file_obj.id
                print(f"✅ Eval file uploaded: {eval_file_id}")
            except Exception as e:
                print(f"⚠️  Failed to upload eval set (continuing without it): {e}")
        else:
            print(f"⚠️  Eval set file not found: {eval_file} (continuing without it)")
    
    print("")
    
    # Create fine-tuning job
    model_name = "gpt-3.5-turbo"
    print(f"🔧 Creating fine-tune job with model: {model_name}...")
    
    try:
        if eval_file_id:
            job = client.fine_tuning.jobs.create(
                training_file=training_file.id,
                validation_file=eval_file_id,
                model=model_name,
                suffix="logic-voice-control",
                hyperparameters={"n_epochs": 2}
            )
        else:
            job = client.fine_tuning.jobs.create(
                training_file=training_file.id,
                model=model_name,
                suffix="logic-voice-control",
                hyperparameters={"n_epochs": 2}
            )
        
        print(f"✅ Fine-tune job created: {job.id}")
        print("")
        
        # Poll for completion (optional - can be done separately)
        print("📊 Monitoring job progress...")
        print("   (You can also check status with: openai api fine_tuning.jobs.retrieve -i <job_id>)")
        print("")
        
        while True:
            job_status = client.fine_tuning.jobs.retrieve(job.id)
            status = job_status.status
            
            print(f"   Status: {status}")
            
            if status == "succeeded":
                fine_tuned_model = job_status.fine_tuned_model
                print(f"")
                print(f"🎉 Fine-tuning completed!")
                print(f"   Model ID: {fine_tuned_model}")
                
                # Save model ID to Config/finetuned_model.txt
                config_dir = project_root / "Config"
                config_dir.mkdir(exist_ok=True)
                model_file = config_dir / "finetuned_model.txt"
                
                with open(model_file, "w") as f:
                    f.write(fine_tuned_model)
                
                print(f"✅ Model ID saved to: {model_file}")
                print("")
                print("You can now use this fine-tuned model in LogicVoiceControl!")
                break
            elif status in ["failed", "cancelled"]:
                print(f"❌ Job {status}")
                if hasattr(job_status, "error"):
                    print(f"   Error: {job_status.error}")
                sys.exit(1)
            else:
                # Still processing
                time.sleep(10)
    
    except Exception as e:
        print(f"❌ Failed to create fine-tune job: {e}")
        sys.exit(1)

if __name__ == "__main__":
    main()

