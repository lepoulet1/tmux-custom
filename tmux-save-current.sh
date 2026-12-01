#!/bin/bash
WS_DIR="$HOME/.local/share/tmux/workspaces"
RES_DIR="$HOME/.local/share/tmux/resurrect"

current=""
[ -f "$WS_DIR/.current" ] && current=$(cat "$WS_DIR/.current")

# Verifie qu'il y a du contenu reel avant de sauvegarder
real=$(tmux list-windows -F '#{window_name}' 2>/dev/null | grep -vE '^(menu|__switch_dummy__|__setup__)$' | wc -l)
if [ "$real" -eq 0 ]; then
  echo "Rien a sauvegarder (session vide)"
  exit 0
fi

~/.tmux/plugins/tmux-resurrect/scripts/save.sh 2>/dev/null
sleep 2

if [ -n "$current" ]; then
  latest=$(ls -t "$RES_DIR"/tmux_resurrect_*.txt 2>/dev/null | head -1)
  if [ -n "$latest" ]; then
    cp "$latest" "$WS_DIR/$current.txt"
    touch "$WS_DIR/$current.txt"
  fi
fi
