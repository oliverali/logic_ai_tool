# Environment Setup

## Using .env File

Create a `.env` file in the project root with your API key:

```bash
# Create .env file
echo "OPENAI_API_KEY=your-actual-api-key-here" > .env
```

**Important:** The `.env` file is already in `.gitignore` so it won't be committed to git.

## Using Environment Variable

Alternatively, you can set it in your shell:

```bash
export OPENAI_API_KEY="your-actual-api-key-here"
```

Or add it to your `~/.zshrc` or `~/.bashrc`:

```bash
echo 'export OPENAI_API_KEY="your-key-here"' >> ~/.zshrc
source ~/.zshrc
```

## Scripts That Support .env

The following scripts automatically load from `.env` if it exists:
- `model/upload_and_finetune.sh` - Uploads dataset and starts fine-tuning
- `model/check_status.sh` - Checks fine-tuning job status

## Example Usage

```bash
# Create .env file
echo "OPENAI_API_KEY=sk-..." > .env

# Check status (no job ID = list all jobs)
./model/check_status.sh

# Check specific job
./model/check_status.sh ftjob-abc123

# Upload and fine-tune
./model/upload_and_finetune.sh
```






