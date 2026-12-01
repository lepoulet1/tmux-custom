#!/bin/bash
# Demande confirmation avant de lancer une commande
DESC="$1"
shift
read -p "Lancer $DESC ? (y/N) " answer
if [[ "$answer" =~ ^[yY]$ ]]; then
  echo "Lancement de $DESC..."
  exec "$@"
else
  echo "Annulé."
fi
