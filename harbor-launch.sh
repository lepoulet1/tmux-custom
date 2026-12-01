#!/bin/bash
# Attend que vLLM soit prêt, puis demande confirmation avant de lancer Harbor

echo "Attente de vLLM sur http://127.0.0.1:8000..."
while ! curl -sf http://127.0.0.1:8000/v1/models >/dev/null 2>&1; do
  sleep 5
done
echo "vLLM prêt."

read -p "Lancer Harbor ? (y/N) " answer
if [[ "$answer" =~ ^[yY]$ ]]; then
  echo "Lancement de Harbor..."
  OPENAI_API_KEY=dummy harbor run -d terminal-bench/terminal-bench@4.0.0 \
    --agent terminus-2 \
    --model openai/Qwen3.8-27B-INT4-RedHat \
    --agent-kwarg api_base=http://127.0.0.1:8000/v1 \
    --n-concurrent 1
else
  echo "Annulé."
fi
