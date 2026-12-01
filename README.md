# tmux-custom
Petit project, c'est un tmux custom.
j'en suis plutot content, il est très personnalisé pour mon utilsation.
il y'a 9 fichiers customs compris, dont harbor-lauch.sh qui n'a pas grand chose à voir avec tmux mais qui fait partie de ma config.

c'est pas très complexe et la logique peut etre expliqué ici: 

tmux.conf règle l'apparence et les raccourcis : la barre de statut avec l'heure, la souris et le zoom, F2 pour activer ou couper la souris, l'aide sur Ctrl+B h, et le menu sur Ctrl+B k ou au clic droit. 

Ce menu est tmux-main-menu.sh : le menu principal qui regroupe les actions courantes sur les panes et les fenêtres, et donne accès aux workspaces.
<img width="1245" height="756" alt="tmux" src="https://github.com/user-attachments/assets/b78c5b92-6341-48c8-98ea-67b98053f767" />


Les workspaces passent par trois scripts. 
tmux-workspaces.sh est l'écran où on choisit, crée ou supprime un workspace. 
<img width="979" height="512" alt="tmux menu" src="https://github.com/user-attachments/assets/49e44252-8915-479b-b43e-f5887ba679ce" />

tmux-switch.sh permet de passer entre workplaces rapidement : il sauvegarde le workspace en cours, recrée l'autre avec tmux-resurrect et relance. 

tmux-save-current.sh est la sauvegarde manuelle du menu, sans changer de workspace.

confirm-run.sh demande « y/N » avant de lancer une commande, pour que la restauration d'un workspace ne démarre pas socat ou harbor sans que je le dise. 

etat.sh affiche l'état de ma machine 

harbor-launch.sh attend que vLLM réponde, puis propose de lancer un benchmark Harbor.

j'ajoute une vidéo qui montre le fonctionnement réel.






