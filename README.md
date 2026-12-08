# Moteur de Fusion Multimodale — « Put-That-There » (Ivy)

Application interactive d'édition graphique **sans bouton** commandée par **fusion multimodale** (Voix + Geste 2D souris + Geste 3D webcam + Pointage souris), inspirée du système historique *Put-That-There* du MIT et articulée autour du bus logiciel **Ivy**.

📄 **Rapport de conception complet (chronogrammes, diagramme de classes UML, machine à états, matrice états/événements et captures commentées) :** voir **[RAPPORT.docx](RAPPORT.docx)** ou **[RAPPORT.md](RAPPORT.md)** (Markdown).  
🎬 **Vidéo de démonstration :** voir **[Demonstration.mp4](Demonstration.mp4)**.

![Aperçu global de l'application](docs/screenshots/02_creation_camera_attente_clic.png)

---

## Fonctionnalités principales

- **4 modalités d'entrée combinables dans n'importe quel ordre** :
  1. **Voix (`SRA5`)** : grammaire française SRGS (`sra5/sra5/grammar.grxml`) reconnaissant les actions, formes, couleurs et désignations déictiques (*« ici »*, *« là »*, *« de cette couleur »*) avec filtrage de confiance (`>= 0.55`).
  2. **Geste 2D souris (`OneDollarIvy`)** : algorithme *$1 Recognizer* avec modèles pré-chargés (`carre`, `cercle`, `triangle`, `losange`).
  3. **Geste 3D main par vision (`camera_gesture.py`)** : reconnaissance temps réel des doigts levés via **MediaPipe Hands** (`1`: Carré, `2`: Cercle, `3`: Triangle, `4`: Losange, maintien `1.0 s`) + retour vidéo direct en UDP dans le Dashboard.
  4. **Pointage souris (`Palette`)** : désignation spatiale avec **fenêtre temporelle de 5 secondes** (jauge visuelle temps réel), copie de couleur d'un objet existant (*« de cette couleur »*) et sélection filtrée.
- **Respect strict de la multimodalité** : toute commande purement monomodale ($< 2$ modalités) est mise en attente d'une modalité complémentaire (pointage ou geste) avec guidage visuel explicite.
- **Opérations supportées** :
  - **Création** multimodale de formes (`carré`, `rectangle`, `cercle`, `triangle`, `losange`) avec couleur et position optionnelles dans un ordre libre.
  - **Déplacement** (*« Déplacer ce rectangle rouge ici »*) avec **désambiguïsation automatique** par type et par couleur lorsque plusieurs formes se superposent.
  - **Suppression** (*« Supprimer cette forme »* + clic) et **Recoloriage** (*« Modifier en bleu »* + clic).
- **Tableau de bord temps réel (`fusion.pde`)** : visualisation en direct des **Slots de fusion**, des badges de modalités actives (`Voix`, `Geste`, `Clic`), du compte à rebours temporel et du flux caméra.

---

## Démarrage rapide (1 clic sous Windows)

Aucune installation manuelle préalable de Processing ni création manuelle d'exécutables n'est requise : lancez simplement **`projet.bat`** (double-clic ou terminal) :

```bat
.\projet.bat
```

### Ce que lance `projet.bat` :
1. **Application unifiée plein écran (`StudioMultimodal`)** :
   - **Écran d'accueil animé** sur fond feuille à carreaux avec formes géométriques qui tombent (**Start**, **Tutoriel**, **Crédits : Louis, Imran et Férreol**, **Quitter**).
   - **Tutoriel interactif animé à la première utilisation** (rejouable via `Aide > Revoir le Tutoriel animé`).
   - **Espace de travail unifié** regroupant proprement la **Palette multimodale sans bouton**, la zone de **Geste 2D `$1` omnidirectionnel** (carré, cercle, triangle et losange reconnus dans tous les sens), le retour **Caméra MediaPipe**, et le **Tableau de bord de Fusion**.
   - **Menu `Debug` / Mode Sans Micro (`D`)** : intègre directement le simulateur vocal (commandes rapides, constructeur modulaire, saisie libre), la simulation caméra et le journal bus Ivy en direct.
2. **Gestion automatique et silencieuse** en arrière-plan de `sra5.exe` (microphone SAPI5 + `grammar.grxml`) et `camera_gesture.py` (MediaPipe Hands + UDP `5005`) sur le bus Ivy (`127.255.255.255:2010`), sans fenêtres parasites.

> **Astuces :**
> - Pour installer les dépendances et compiler sans ouvrir l'interface : `.\projet.bat --setup-only`.
> - Pour forcer la recompilation de `StudioMultimodal.exe` : `.\projet.bat --rebuild`.
> - Pour lancer l'ancien mode multi-fenêtres (5 fenêtres séparées) : `.\projet.bat --legacy`.

---

## Exemples de commandes multimodales

| Objectif | Combinaison multimodale (ordre flexible) |
|---|---|
| **Créer par Geste + Voix** | Tracer un cercle sur `$1` (ou lever **2 doigts** face caméra 1 s) + dire *« Créer en rouge »* |
| **Créer par Voix + Geste + Clic** | Dire *« Créer en bleu ici »* + lever **3 doigts** (triangle) + cliquer sur la Palette |
| **Créer avec clic anticipé (< 5 s)** | Cliquer d'abord un point sur la Palette + dire *« Créer un losange vert ici »* dans les 5 s |
| **Copier la couleur d'un objet** | Dire *« Créer un cercle de cette couleur »* + cliquer sur une forme déjà présente |
| **Double désignation (ordre libre)** | Dire *« Créer un carré ici de cette couleur »* → Clic 1 (position) + Clic 2 (forme modèle) *(ou l'inverse avec « de cette couleur ici »)* |
| **Déplacer (avec désambiguïsation)** | Dire *« Déplacer ce rectangle rouge ici »* → Clic 1 sur les formes superposées (sélectionne le rectangle rouge) → Clic 2 à la destination |
| **Modifier la couleur d'un objet** | Dire *« Modifier en jaune »* (ou *« Peindre en violet »*) + cliquer sur la forme |
| **Supprimer un objet** | Dire *« Supprimer cette forme »* + cliquer sur la forme à détruire |
| **Annuler l'action en cours** | Appuyer sur la touche **`R`** dans le Dashboard ou dire *« Annuler »* |

### Utiliser l'application sans microphone (Menu Debug intégré)
Si vous ne disposez pas de microphone ou d'un moteur SAPI5 français actif :
- Ouvrez directement le **Menu `Debug` → `Simulateur Vocal (Sans micro)`** (ou appuyez sur la touche **`D`**, ou cliquez sur le bouton **`Mode Sans Micro [D]`** en haut à droite).
- Vous pouvez déclencher des commandes en 1 clic, combiner librement Action + Forme + Couleur + *Ici*, ou taper n'importe quelle phrase française au clavier : chaque commande publie un vrai message `sra5 Parsed='...'` sur le bus Ivy.
- *(Le simulateur autonome [simu/simu.pde](simu/simu.pde) reste également disponible pour le mode `--legacy`.)*

---

## Structure du dépôt

```text
├── projet.bat                  # Lanceur automatique (lance directement StudioMultimodal en plein écran)
├── StudioMultimodal/           # Application unifiée plein écran (Menu Start, Crédits, Tutoriel, Palette, $1, Fusion, Debug)
│   ├── StudioMultimodal.pde    # Fenêtre principale maximisée/plein écran, barre de menus et raccourcis
│   ├── BackgroundAnimation.pde # Fond feuille à carreaux + formes géométriques animées qui tombent
│   ├── StartMenu.pde           # Écran d'accueil (Start, Tutoriel, Crédits : Louis, Imran & Férreol)
│   ├── TutorialOverlay.pde     # Tutoriel interactif animé de première utilisation (6 étapes)
│   ├── GestureEngine.pde       # Reconnaissance $1 omnidirectionnelle (carré/cercle/triangle/losange tous sens)
│   ├── PaletteModule.pde       # Canevas graphique multimodal pur sans bouton
│   ├── FusionModule.pde        # Moteur de fusion MAE, bus Ivy et flux caméra UDP 5005
│   ├── DebugVoicePanel.pde     # Panneau Debug sans micro (commandes rapides, constructeur, clavier, log Ivy)
│   └── ProcessManager.pde      # Lancement silencieux et arrêt propre de SRA5 et camera_gesture.py
├── requirement.txt             # Dépendances Python (mediapipe==0.10.21, ivy-python)
├── camera_gesture.py           # Agent Python de reconnaissance des doigts (MediaPipe Hands + UDP 5005)
├── RAPPORT.docx                # Rapport complet de conception au format Word éditable (avec schémas & captures)
├── RAPPORT.md                  # Version Markdown du rapport de conception
├── README.md                   # Documentation et guide d'utilisation
├── Demonstration.mp4           # Vidéo de démonstration de l'application en fonctionnement
├── .gitignore                  # Exclut .venv/, processing-*/, et **/windows-amd64/ du dépôt Git
├── docs/
│   └── screenshots/            # Impressions d'écran illustrant les cas d'usage dans le rapport
├── fusion/                     # Module autonome legacy (mode --legacy)
├── Palette/Palette/            # Module autonome legacy (mode --legacy)
├── OneDollarIvy-main/          # Module autonome legacy (reconnaissance $1 omnidirectionnelle corrigée)
├── sra5/sra5/
│   ├── sra5.exe                # Agent Ivy de reconnaissance vocale SAPI5
│   └── grammar.grxml           # Grammaire vocale française au format W3C SRGS
└── simu/                       # Simulateur vocal autonome legacy
```

---

## Utilisation de l'intelligence artificielle générative

Dans le respect de la **Charte du bon usage des IA génératives à l'Université de Toulouse** (principes de transparence, de responsabilité et d'intégrité académique), nous déclarons avoir recouru à un outil d'intelligence artificielle générative (**Google Gemini**, via l'environnement **Antigravity**) en tant qu'assistant au cours de ce bureau d'étude. Cet outil a apporté une aide ponctuelle pour l'assistance au débogage et à l'intégration technique (notamment le script de déploiement `projet.bat`, l'interface `StudioMultimodal` et le traitement des messages sur le bus Ivy) ainsi que pour la mise en forme de la documentation (`README.md`, `RAPPORT.md`, `RAPPORT.docx`) et des schémas Mermaid. L'ensemble de la démarche de conception (spécification des modalités et des grammaires, chronogrammes, architecture, machine à états), les tests en conditions réelles, ainsi que la relecture critique, la vérification des sources et la validation finale du code et du rapport ont été entièrement assurés et assumés par les auteurs (Louis, Imran et Férreol).
