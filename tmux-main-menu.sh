#!/bin/bash

opts_keys=(  "v"  "s"  "b"  "z"  ""  "r"  "x"  ""  "w"  "e"  "t"  ""  "d"  "k"  "a" )
opts_labels=(
  "Split | (choisir fenetre)"
  "Split - (choisir fenetre)"
  "Separarer ce pane"
  "Zoom / Dezoom"
  ""
  "Renommer cette fenetre"
  "Fermer ce pane"
  ""
  "Workspaces (charger/sauver)"
  "Editer tmux.conf"
  "Test serveur (sudo etat)"
  ""
  "Detacher"
  "Tuer serveur tmux (reset)"
  "Sauvegarder session"
)
valid=(0 1 2 3 5 6 8 9 10 12 13 14)
sel=0

draw() {
  clear
  printf '\n  Menu principal tmux\n\n'
  for i in "${!opts_labels[@]}"; do
    if [ -z "${opts_labels[$i]}" ]; then
      printf '  --------------------------\n'
    elif [ "$i" -eq "$sel" ]; then
      printf '  > [%s] %s\n' "${opts_keys[$i]}" "${opts_labels[$i]}"
    else
      printf '    [%s] %s\n' "${opts_keys[$i]}" "${opts_labels[$i]}"
    fi
  done
}

next_idx() { for i in "${valid[@]}"; do [ "$i" -gt "$1" ] && { echo "$i"; return; }; done; echo "${valid[0]}"; }
prev_idx() { local p="${valid[${#valid[@]}-1]}"; for i in "${valid[@]}"; do [ "$i" -ge "$1" ] && { echo "$p"; return; }; p=$i; done; echo "$p"; }
find_by_key() { for i in "${!opts_keys[@]}"; do [ "${opts_keys[$i]}" = "$1" ] && { echo "$i"; return; }; done; echo ""; }

confirm_yes_no() {
  local msg="$1"
  local cmd="$2"
  local csel=0
  while true; do
    clear
    printf '\n  %s\n\n' "$msg"
    [ "$csel" -eq 0 ] && echo "  > Oui" || echo "    Oui"
    [ "$csel" -eq 1 ] && echo "  > Non" || echo "    Non"
    IFS= read -rsn1 k
    if [ "$k" = $'\x1b' ]; then
      read -rsn2 -t 0.05 r
      case "$r" in
        '[A') csel=$(( (csel - 1 + 2) % 2 )) ;;
        '[B') csel=$(( (csel + 1) % 2 )) ;;
        '')  return ;;
      esac
    elif [ -z "$k" ]; then
      [ "$csel" -eq 0 ] && tmux $cmd
      return
    fi
  done
}

execute() {
  case "$1" in
    0)  tmux choose-window 'join-pane -h -s "%%"' ;;
    1)  tmux choose-window 'join-pane -v -s "%%"' ;;
    2)  tmux break-pane ;;
    3)  tmux resize-pane -Z ;;
    5)  tmux command-prompt -I "#W" { rename-window "%%" } ;;
    6)  confirm_yes_no "Fermer ce pane ?" "kill-pane" ;;
    8)  /home/user/tmux-workspaces.sh ;;
    9)  tmux new-window -n tmux-conf "nano ~/.tmux.conf; tmux source-file ~/.tmux.conf" ;;
    10) tmux new-window -n etat /home/user/etat.sh ;;
    12) tmux detach-client ;;
    13) confirm_yes_no "Tuer le serveur tmux ?" "kill-server" ;;
    14) tmux run-shell -b '/home/user/tmux-save-current.sh' ;;
  esac
}

while true; do
  draw
  IFS= read -rsn1 key
  if [ "$key" = $'\x1b' ]; then
    read -rsn2 -t 0.05 rest
    case "$rest" in
      '[A') sel=$(prev_idx "$sel") ;;
      '[B') sel=$(next_idx "$sel") ;;
      '')   exit 0 ;;
    esac
  elif [ -z "$key" ]; then
    execute "$sel"; exit 0
  else
    idx=$(find_by_key "$key")
    [ -n "$idx" ] && { execute "$idx"; exit 0; }
  fi
done
