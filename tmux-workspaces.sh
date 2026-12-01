#!/bin/bash

WS_DIR="$HOME/.local/share/tmux/workspaces"
mkdir -p "$WS_DIR"

# --- Test : créer 3 workspaces factices si vide ---
if [ -z "$(ls "$WS_DIR"/*.txt 2>/dev/null)" ]; then
  touch "$WS_DIR/dev.txt"   ; echo "created=20261002" > "$WS_DIR/dev.meta"
  touch "$WS_DIR/tests.txt" ; echo "created=20261001" > "$WS_DIR/tests.meta"
  touch "$WS_DIR/prod.txt"  ; echo "created=20260930" > "$WS_DIR/prod.meta"
  touch -d "2026-10-02 16:30" "$WS_DIR/dev.txt"
  touch -d "2026-10-01 19:45" "$WS_DIR/tests.txt"
  touch -d "2026-09-30 20:00" "$WS_DIR/prod.txt"
fi

# --- Crée les .meta manquants ---
for f in "$WS_DIR"/*.txt; do
  [ -f "$f" ] || continue
  n=$(basename "$f" .txt)
  [ -f "$WS_DIR/$n.meta" ] || echo "created=$(date -d "@$(stat -c %Y "$f")" +%Y%m%d)" > "$WS_DIR/$n.meta"
done

read -t 0.2 -n 100 -s _ 2>/dev/null || true

reload() {
  NAMES=(); CREATED=(); MODIFIED=()
  CURRENT=""
  [ -f "$WS_DIR/.current" ] && CURRENT=$(cat "$WS_DIR/.current")
  while IFS= read -r f; do
    [ -f "$f" ] || continue
    name=$(basename "$f" .txt)
    ts=$(stat -c %Y "$f")
    mdate=$(date -d "@$ts" "+%d/%m %H:%M")
    craw=$(sed -n 's/^created=//p' "$WS_DIR/$name.meta" 2>/dev/null)
    if [ -n "$craw" ]; then
      cdate="${craw:6:2}/${craw:4:2}"
    else
      cdate="??/??"
    fi
    NAMES+=("$name")
    CREATED+=("$cdate")
    MODIFIED+=("$mdate")
  done < <(ls -t "$WS_DIR"/*.txt 2>/dev/null | grep -v '_template\.txt$')
}

# --- Crée un nouveau workspace en copiant un template ---
create_new() {
  clear
  printf '
  Creation d un nouveau workspace

'
  printf '  Nom : '
  read -r newname
  newname=$(echo "$newname" | tr -cd '[:alnum:]_-')
  if [ -z "$newname" ]; then
    printf '
  Nom invalide. Entree pour revenir...'
    read -rsn1
    return
  fi
  if [ -f "$WS_DIR/$newname.txt" ]; then
    printf '
  "%s" existe deja. Entree pour revenir...' "$newname"
    read -rsn1
    return
  fi

  local ref="$WS_DIR/_template.txt"
  if [ ! -f "$ref" ]; then
    printf '
  Fichier de reference manquant : _template.txt
'
    printf '  Entree pour revenir...'
    read -rsn1
    return
  fi

  cp "$ref" "$WS_DIR/$newname.txt"
  echo "created=$(date +%Y%m%d)" > "$WS_DIR/$newname.meta"
  printf '
  Workspace "%s" cree. Entree pour revenir...' "$newname"
  read -rsn1
}

# --- Confirmation Oui/Non (flèches + Entrée) ---
confirm_yes_no() {
  local msg="$1"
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
        '')  return 1 ;;
      esac
    elif [ -z "$k" ]; then
      [ "$csel" -eq 0 ] && return 0 || return 1
    fi
  done
}

# --- Bascule vers un workspace (auto-save si déjà dans un workspace) ---
switch_to() {
  local target="$1"
  local save_as=""

  # Si on est dans un workspace (`.current` existe) → auto-save sous ce nom
  # Sinon → bypass total, rien à sauvegarder
  local current=""
  [ -f "$WS_DIR/.current" ] && current=$(cat "$WS_DIR/.current")
  if [ -n "$current" ] && [ -f "$WS_DIR/$current.txt" ]; then
    save_as="$current"
  fi

  tmux run-shell -b "/home/user/tmux-switch.sh \"$target\" \"$save_as\""
  exit 0
}
# --- Suppression d'un workspace (multi-sélection, Entrée = cocher) ---
delete_mode() {
  [ "${#NAMES[@]}" -eq 0 ] && return
  declare -a checked
  for i in "${!NAMES[@]}"; do checked[$i]=0; done
  local dsel=0
  local action_row=${#NAMES[@]}

  while true; do
    clear
    printf '\n  Supprimer des workspaces\n\n'
    for i in "${!NAMES[@]}"; do
      local box="[ ]"
      [ "${checked[$i]}" -eq 1 ] && box="[x]"
      if [ "$i" -eq "$dsel" ]; then
        printf '  > %s %s\n' "$box" "${NAMES[$i]}"
      else
        printf '    %s %s\n' "$box" "${NAMES[$i]}"
      fi
    done
    printf '\n  --------------------------\n'
    if [ "$dsel" -eq "$action_row" ]; then
      printf '  > [ Supprimer ]\n'
    else
      printf '    [ Supprimer ]\n'
    fi
    printf '\n  Entree = cocher / valider    Esc = annuler\n'

    IFS= read -rsn1 k
    if [ "$k" = $'\x1b' ]; then
      read -rsn2 -t 0.05 r
      case "$r" in
        '[A') dsel=$(( (dsel - 1 + action_row + 1) % (action_row + 1) )) ;;
        '[B') dsel=$(( (dsel + 1) % (action_row + 1) )) ;;
        '')  return ;;
      esac
    elif [ -z "$k" ]; then
      if [ "$dsel" -eq "$action_row" ]; then
        local count=0
        for i in "${!checked[@]}"; do [ "${checked[$i]}" -eq 1 ] && count=$((count + 1)); done
        if [ "$count" -eq 0 ]; then continue; fi
        if confirm_yes_no "Supprimer $count workspace(s) ?"; then
          for i in "${!checked[@]}"; do
            [ "${checked[$i]}" -eq 1 ] && rm -f "$WS_DIR/${NAMES[$i]}.txt" "$WS_DIR/${NAMES[$i]}.meta"
          done
        fi
        return
      else
        [ "${checked[$dsel]}" -eq 0 ] && checked[$dsel]=1 || checked[$dsel]=0
      fi
    fi
  done
}

reload
sel=0

while true; do
  clear
  printf '\n  Workspaces tmux\n\n'
  printf '    %-2s %-14s %-8s %s\n' "" "Nom" "Cree" "Modifie"
  printf '    %-2s %-14s %-8s %s\n' "" "--------------" "--------" "-----------"
  if [ "${#NAMES[@]}" -eq 0 ]; then
    printf '    (aucun workspace)\n'
  else
    for i in "${!NAMES[@]}"; do
      marker=" "
      [ "${NAMES[$i]}" = "$CURRENT" ] && marker="*"
      if [ "$i" -eq "$sel" ]; then
        printf '  > %s %-14s %-8s %s\n' "$marker" "${NAMES[$i]}" "${CREATED[$i]}" "${MODIFIED[$i]}"
      else
        printf '    %s %-14s %-8s %s\n' "$marker" "${NAMES[$i]}" "${CREATED[$i]}" "${MODIFIED[$i]}"
      fi
    done
  fi
  printf '\n  --------------------------\n'
  printf '    [n] Nouveau   [d] Supprimer   [q] Quitter\n'
  printf '\n  Entree = charger  Esc = retour\n'

  IFS= read -rsn1 key
  if [ "$key" = $'\x1b' ]; then
    read -rsn2 -t 0.05 rest
    case "$rest" in
      '[A') [ "${#NAMES[@]}" -gt 0 ] && sel=$(( (sel - 1 + ${#NAMES[@]}) % ${#NAMES[@]} )) ;;
      '[B') [ "${#NAMES[@]}" -gt 0 ] && sel=$(( (sel + 1) % ${#NAMES[@]} )) ;;
      '') exit 0 ;;
    esac
  elif [ -z "$key" ]; then
    if [ "${#NAMES[@]}" -gt 0 ]; then
      switch_to "${NAMES[$sel]}"
    fi
  elif [ "$key" = "n" ] || [ "$key" = "N" ]; then
    create_new
    reload
    for i in "${!NAMES[@]}"; do
      [ "${NAMES[$i]}" = "$newname" ] && sel=$i
    done
  elif [ "$key" = "d" ] || [ "$key" = "D" ]; then
    delete_mode
    reload
    [ "$sel" -ge "${#NAMES[@]}" ] && sel=$(( ${#NAMES[@]} - 1 ))
    [ "$sel" -lt 0 ] && sel=0
  elif [ "$key" = "q" ] || [ "$key" = "Q" ]; then
    exit 0
  fi
done
