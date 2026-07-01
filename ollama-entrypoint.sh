#!/bin/bash
set -e

/bin/ollama serve &
OLLAMA_PID=$!

sleep 5

echo "Pulling llama3:8b model..."
/bin/ollama pull llama3:8b
echo "Model pull complete."

wait $OLLAMA_PID
