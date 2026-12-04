# Moteur de Fusion Multimodale — « Put-That-There » (Ivy)

Application interactive d'édition graphique **sans bouton** commandée par **fusion multimodale** (Voix + Geste 2D souris + Geste 3D webcam + Pointage souris), inspirée du système historique *Put-That-There* du MIT et articulée autour du bus logiciel **Ivy**.

📄 **Rapport de conception complet (chronogrammes, diagramme de classes UML, machine à états, matrice états/événements et captures commentées) :** voir **[RAPPORT.docx](RAPPORT.docx)** (format Word éditable) ou **[RAPPORT.md](RAPPORT.md)** (Markdown).  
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

### Ce que fait automatiquement `projet.bat` au premier lancement :
1. **Python 3.12 & `.venv`** : détecte Python 3.12 (ou l'installe via `winget`), crée l'environnement virtuel `.venv` et installe [requirement.txt](requirement.txt) (`mediapipe==0.10.21`, `opencv-contrib-python`, `ivy-python`).
2. **Processing 4.3 portable** : détecte une installation locale de Processing 4 ou télécharge et extrait automatiquement `processing-4.3-windows-x64.zip` dans le dossier du projet.
3. **Compilation automatique des exécutables** : génère les 3 exécutables autonomes Windows (`OneDollarIvy.exe`, `Palette.exe`, `fusion.exe`) s'ils ne sont pas encore présents.
4. **Lancement coordonné des 5 agents** sur le bus Ivy (`127.255.255.255:2010`) :
   - `sra5.exe` (avec `grammar.grxml` chargée et microphone activé `-p on`)
   - `camera_gesture.py` (flux MediaPipe + streaming UDP port `5005`)
   - `OneDollarIvy.exe` (reconnaissance de gestes `$1`)
   - `Palette.exe` (canevas graphique sans bouton)
   - `fusion.exe` (moteur de fusion et Dashboard)

> **Astuce :** Pour installer les dépendances et compiler les exécutables sans ouvrir les fenêtres graphiques, exécutez `.\projet.bat --setup-only`.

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

### Tester sans microphone (Simulateur vocal)
Si vous ne disposez pas de microphone ou d'un moteur SAPI5 français actif, vous pouvez lancer le panneau de simulation vocale **[simu/simu.pde](simu/simu.pde)** dans Processing : chaque bouton émet directement les messages `sra5 Parsed='...'` correspondants sur le bus Ivy.

---

## Structure du dépôt

```text
├── projet.bat                  # Lanceur automatique tout-en-un (Python .venv + Processing + Build + Run)
├── requirement.txt             # Dépendances Python (mediapipe==0.10.21, ivy-python)
├── camera_gesture.py           # Agent Python de reconnaissance des doigts (MediaPipe Hands + UDP 5005)
├── RAPPORT.docx                # Rapport complet de conception au format Word éditable (avec schémas & captures)
├── RAPPORT.md                  # Version Markdown du rapport de conception
├── README.md                   # Documentation et guide d'utilisation
├── Demonstration.mp4           # Vidéo de démonstration de l'application en fonctionnement
├── .gitignore                  # Exclut .venv/, processing-*/, et **/windows-amd64/ du dépôt Git
├── docs/
│   └── screenshots/            # Impressions d'écran illustrant les cas d'usage dans le rapport
├── fusion/
│   ├── fusion.pde              # Moteur de fusion (CommandeMultimodale, MAE) & Dashboard temps réel
│   └── code/ivy-java-1.2.18.jar
├── Palette/Palette/
│   ├── Palette.pde             # Canevas de dessin sans bouton (création, déplacement filtré, etc.)
│   ├── Forme.pde               # Classe abstraite géométrique et sous-classes (Cercle, Rectangle, Triangle, Losange)
│   └── code/ivy-java-1.2.18.jar
├── OneDollarIvy-main/OneDollarIvy-main/
│   ├── OneDollarIvy.pde        # Agent de reconnaissance de gestes 2D ($1 Unistroke Recognizer)
│   ├── data/templates/         # Modèles gestuels pré-appris (carre, cercle, triangle, losange)
│   └── code/ivy-java-1.2.18.jar
├── sra5/sra5/
│   ├── sra5.exe                # Agent Ivy de reconnaissance vocale SAPI5
│   └── grammar.grxml           # Grammaire vocale française au format W3C SRGS
└── simu/
    ├── simu.pde                # Simulateur graphique de commandes vocales SRA5 (tests sans micro)
    └── code/ivy-java-1.2.18.jar
```
