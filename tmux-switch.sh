#!/bin/bash
target="$1"
save_as="$2"
WS_DIR="$HOME/.local/share/tmux/workspaces"
RES_DIR="$HOME/.local/share/tmux/resurrect"
OLD="work"
NEW="work-new"
WS_FILE="$WS_DIR/$target.txt"

# 1. Sauvegarde si demandé
if [ -n "$save_as" ]; then
  real=$(tmux list-windows -t "$OLD" -F '#{window_name}' 2>/dev/null | grep -vE '^(menu|__switch_dummy__|__setup__|__restore__)$' | wc -l)
  if [ "$real" -gt 0 ]; then
    tmux run-shell -b '~/.tmux/plugins/tmux-resurrect/scripts/save.sh 2>/dev/null'
    sleep 1
    latest=$(ls -t "$RES_DIR"/tmux_resurrect_*.txt 2>/dev/null | head -1)
    if [ -n "$latest" ]; then
      cp "$latest" "$WS_DIR/$save_as.txt"
      [ -f "$WS_DIR/$save_as.meta" ] || echo "created=$(date +%Y%m%d)" > "$WS_DIR/$save_as.meta"
      touch "$WS_DIR/$save_as.txt"
    fi
  fi
fi

echo "$target" > "$WS_DIR/.current"

# 2. Adapte le fichier pour work-new
awk 'BEGIN{FS=OFS="\t"} {if (($1=="pane"||$1=="window"||$1=="state") && $2=="work") $2="work-new"; print}' "$WS_FILE" > "$RES_DIR/last"

# 3. Sauvegarde display-time et baisse a 200ms
OLD_DTIME=$(tmux show-options -gv display-time 2>/dev/null)
tmux set -g display-time 200

# 4. Tue work-new si existe et recrée
tmux kill-session -t "$NEW" 2>/dev/null
tmux new-session -d -s "$NEW" -n __setup__ -c "$HOME"

# 5. Lance restore avec marker
tmux send-keys -t "$NEW:__setup__" "~/.tmux/plugins/tmux-resurrect/scripts/restore.sh; echo DONE_XYZ" Enter

# 6. Poll rapide
for i in $(seq 1 75); do
  win_count=$(tmux list-windows -t "$NEW" 2>/dev/null | wc -l)
  if [ "$win_count" -gt 1 ]; then break; fi
  sleep 0.2
done
sleep 0.5

# 7. Restaure display-time original
[ -n "$OLD_DTIME" ] && tmux set -g display-time "$OLD_DTIME"

# 8. Nettoie __setup__
tmux kill-window -t "$NEW:__setup__" 2>/dev/null

# 9. Bascule les clients
for c in $(tmux list-clients -t "$OLD" -F '#{client_tty}' 2>/dev/null); do
  tmux switch-client -c "$c" -t "$NEW" 2>/dev/null
done

# 10. Tue OLD et renomme NEW
tmux kill-session -t "$OLD" 2>/dev/null
tmux rename-session -t "$NEW" "$OLD" 2>/dev/null

# 11. Lance les commandes
tmux send-keys -t "$OLD:nvtop" "nvtop" Enter 2>/dev/null
tmux send-keys -t "$OLD:vllm" "cd ~/vLLM-2080Ti-Definitive-v2 && NCCL_P2P_DISABLE=1 ./launcher.sh" Enter 2>/dev/null
tmux send-keys -t "$OLD:socat" "~/confirm-run.sh socat socat TCP-LISTEN:8090,fork,reuseaddr TCP:127.0.0.1:8080" Enter 2>/dev/null
tmux send-keys -t "$OLD:harbor-view" "~/confirm-run.sh 'harbor view' harbor view jobs" Enter 2>/dev/null
tmux send-keys -t "$OLD:harbor" "~/harbor-launch.sh" Enter 2>/dev/null
