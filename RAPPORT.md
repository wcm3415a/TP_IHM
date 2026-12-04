# Rapport de Conception — Moteur de Fusion Multimodale (« Put-That-There »)

**Bureau d'Étude IHM — Fusion Multimodale sur Bus Logiciel Ivy**  
**Technologies :** Processing 4 (Java), Python 3.12 (MediaPipe Hands & OpenCV), SRA5 (SRGS XML), OneDollarIvy ($1 Recognizer), Middleware Ivy & UDP.

---

## Table des matières

1. [Introduction et cadre théorique](#1-introduction-et-cadre-théorique)
2. [Architecture logicielle globale et Diagramme de classes](#2-architecture-logicielle-globale-et-diagramme-de-classes)
3. [Spécification des modalités et des grammaires](#3-spécification-des-modalités-et-des-grammaires)
4. [Aspects temporels de la fusion multimodale (Chronogrammes)](#4-aspects-temporels-de-la-fusion-multimodale-chronogrammes)
5. [Conception du contrôleur de dialogue : Machine à États et Structure de données](#5-conception-du-contrôleur-de-dialogue--machine-à-états-et-structure-de-données)
6. [Validation du cahier des charges et illustrations d'utilisation](#6-validation-du-cahier-des-charges-et-illustrations-dutilisation)
7. [Déploiement automatisé et conclusion](#7-déploiement-automatisé-et-conclusion)

---

## 1. Introduction et cadre théorique

### 1.1 Objectif du projet
Ce bureau d'étude vise à spécifier, concevoir et implémenter un **moteur de fusion multimodale** inspiré du paradigme fondateur ***« Put-That-There »*** proposé par Richard Bolt au MIT Media Lab en 1980. L'utilisateur interagit avec une **palette graphique dépourvue de tout bouton ou menu** afin d'y créer, déplacer, recolorier ou supprimer des formes géométriques en combinant naturellement la parole, le geste et le pointage.

Au-delà des trois modalités classiques demandées par le cahier des charges, notre implémentation intègre **quatre canaux d'entrée complémentaires et équivalents** ainsi qu'un **tableau de bord visuel temps réel** :

1. **Reconnaissance vocale (`SRA5`)** : interprétation d'énoncés français via une grammaire formelle SRGS (`grammar.grxml`), accompagnée d'un **simulateur graphique (`simu.pde`)** permettant les tests sans microphone.
2. **Reconnaissance de gestes 2D tracés (`OneDollarIvy`)** : implémentation de l'algorithme *$1 Unistroke Recognizer* reconnaissant les tracés souris de quatre formes (`carre`, `cercle`, `triangle`, `losange`).
3. **Reconnaissance gestuelle 3D par vision (`camera_gesture.py`)** : agent Python basé sur **MediaPipe Hands** détectant en temps réel le nombre de doigts levés devant la webcam (1 à 4 doigts) et diffusant un retour vidéo direct dans l'interface du moteur de fusion.
4. **Pointage déictique (`Palette`)** : capture des clics souris sur le canevas de dessin pour résoudre les expressions déictiques spatiales (*« ici »*, *« là »*, *« à cet endroit »*) et chromatiques (*« de cette couleur »*), ainsi que la sélection d'objets.

### 1.2 Propriétés CARE et type de fusion
Selon le cadre conceptuel **CARE** (*Complémentarité, Assignation, Redondance, Équivalence*) de Coutaz et Nigay et la taxonomie de Lalanne et al. (2009) :

- **Fusion tardive (sémantique / par *slots*)** : chaque capteur interprète localement son signal brut (audio, nuage de points 2D, squelette de la main 21 points, coordonnées écran) et publie un concept symbolique sur le bus Ivy. Le moteur de fusion agrège ces concepts dans une structure à *slots* (`CommandeMultimodale`).
- **Complémentarité** : une commande telle que *« Créer en rouge ici »* (voix) + tracé d'un cercle (geste) + clic sur le canevas (pointage) répartit les paramètres sémantiques sur trois modalités distinctes.
- **Équivalence** : la forme d'un objet peut être fournie indifféremment par un tracé `$1`, par un geste de la main face caméra (1 à 4 doigts) ou par la voix (sous réserve qu'une autre modalité complète l'interaction).
- **Assignation** : conformément au cahier des charges, la désignation d'une couleur explicite (*« rouge »*, *« bleu »*…) est assignée à la modalité vocale, tandis que les coordonnées spatiales exactes relèvent exclusivement du pointage sur la palette.
- **Non-monomodalité stricte** : le moteur comptabilise les modalités distinctes ayant contribué à la commande courante (`modVoix`, `modGeste`, `modPointage`) et bloque toute exécution qui reposerait sur une unique modalité ($N_{\text{modalités}} < 2$).

---

## 2. Architecture logicielle globale et Diagramme de classes

### 2.1 Architecture distribuée (Middleware Ivy & Flux UDP)

L'ensemble du système repose sur une architecture multi-agents faiblement couplée articulée autour du bus logiciel **Ivy** (`127.255.255.255:2010`), complétée par un socket **UDP** local (`127.0.0.1:5005`) dédié au flux d'images JPEG de la caméra afin de ne pas saturer le bus textuel Ivy.

```mermaid
flowchart LR
    subgraph Entrees["Agents d'Entrée (Capteurs Multimodaux)"]
        SRA5["SRA5 (Voix SAPI5)\ngrammar.grxml"]
        SIMU["Simulateur Vocal\nsimu.pde (Optionnel)"]
        OD["OneDollarIvy\nGeste souris $1"]
        CAM["CameraGesture (Python)\nMediaPipe Hands"]
    end

    subgraph Bus["Middleware Réseau Local"]
        IVY(("Bus Ivy\n127.255.255.255:2010"))
        UDP(("Flux Vidéo UDP\n127.0.0.1:5005"))
    end

    subgraph Coeur["Contrôleur de Dialogue & Rendu"]
        FUSION["Moteur de Fusion & Dashboard\nfusion.pde\n(CommandeMultimodale + MAE)"]
        PAL["Palette Graphique\nPalette.pde\n(Canevas sans bouton)"]
    end

    SRA5 -- "sra5 Text=... Confidence=..." --> IVY
    SIMU -. "sra5 Parsed='...' Confidence=..." .-> IVY
    OD -- "OneDollarIvy Template=... Confidence=..." --> IVY
    CAM -- "OneDollarIvy Template=... Confidence=0.98" --> IVY
    CAM -- "Trames JPEG 320x180" --> UDP
    UDP --> FUSION

    IVY --> FUSION
    FUSION -- "Palette CreerObjet / ModeDeplacement /\nModeSuppression / ModeCouleur / AnnulerAction" --> IVY
    IVY --> PAL
    PAL -- "Palette MouseClicked x=... y=... couleur=... type=...\nPalette FormeSelectionnee / ActionTerminee" --> IVY
```

### 2.2 Protocole de communication sur le bus Ivy

Le tableau suivant récapitule l'ensemble des messages échangés entre les agents sur le bus Ivy :

| Émetteur | Récepteur | Expression régulière / Format du message | Rôle sémantique |
|---|---|---|---|
| `SRA5` | `MoteurFusion` | `^sra5 Text=(.*) Confidence=(.*)` | Énoncé vocal reconnu et score de confiance SAPI5 ($\ge 0.55$) |
| `SimulateurVocal` | `MoteurFusion` | `^sra5 Parsed='(.*)' Confidence=([^ ]+)` | Énoncé vocal simulé par clic dans `simu.pde` |
| `OneDollarIvy` / `CameraGesture` | `MoteurFusion` | `^OneDollarIvy Template=([^ ]+) Confidence=(.*)` | Forme ou action reconnue par tracé `$1` ou par vision MediaPipe |
| `Palette` | `MoteurFusion` | `^Palette MouseClicked x=([0-9]+) y=([0-9]+) couleur=([^ ]+) type=([^ ]+)` | Pointage souris avec contexte de l'objet éventuellement situé sous le curseur |
| `Palette` | `MoteurFusion` | `^Palette FormeSelectionnee type=(.*) couleur=(.*)` | Confirmation de sélection d'une forme à déplacer (étape 1/2 du *Move*) |
| `Palette` | `MoteurFusion` | `^Palette ActionTerminee` | Confirmation de fin d'opération (déplacement, suppression, peinture) |
| `MoteurFusion` | `Palette` | `Palette CreerObjet type=<T> x=<X> y=<Y> couleur=<C>` | Ordre final fusionné de création d'une forme sur le canevas |
| `MoteurFusion` | `Palette` | `Palette ModeDeplacement type=<T> couleur=<C>` | Passage en sélection de déplacement avec filtres de désambiguïsation |
| `MoteurFusion` | `Palette` | `Palette ModeSuppression` | Passage en mode suppression au prochain clic sur une forme |
| `MoteurFusion` | `Palette` | `Palette ModeCouleur couleur=<C>` | Passage en mode recoloriage avec la couleur cible `<C>` |
| `MoteurFusion` | `Palette` | `Palette AnnulerAction` | Réinitialisation immédiate du mode actif de la Palette |

### 2.3 Diagramme de classes UML global

La conception orientée objet sépare clairement :
- la **logique de fusion et le contrôleur de dialogue** (`CommandeMultimodale` encapsulée dans l'agent `fusion`),
- le **modèle graphique polymorphique** de la `Palette` autour de la classe abstraite `Forme` et de ses quatre spécialisations géométriques (`Rectangle`, `Cercle`, `Triangle`, `Losange`),
- le **moteur de reconnaissance gestuelle** `OneDollarIvy` (`Recognizer`, `Recorder`, `Template`, `Result`).

```mermaid
classDiagram
    class FusionApp {
        +Ivy bus
        +CommandeMultimodale cmd
        +PImage camFrame
        +long lastCamTime
        +DatagramSocket videoSocket
        +float SEUIL_CONFIANCE_VOIX
        +setup() void
        +draw() void
        +keyPressed() void
        +analyserCommandeVocale(String phrase, String conf) void
        +contientMot(String phrase, String mot) boolean
        +lancerServeurVideoUDP() void
    }

    class CommandeMultimodale {
        +String action
        +String forme
        +String couleur
        +boolean positionRequise
        +boolean couleurRequise
        +boolean positionAvantCouleur
        +int x
        +int y
        +long tempsClic
        +String derniereCouleurCliquee
        +int DUREE_VALIDITE_CLIC
        +boolean modVoix
        +boolean modGeste
        +boolean modPointage
        +int etatCourant
        +nbModalites() int
        +reinitialiser() void
        +verifierTimeoutClic() void
        +mettreAJourEtat() void
        +traiterClicPalette(int x, int y, String coul, String type) void
        +envoyerCreation(int posX, int posY) void
        +dessinerInterface() void
    }

    class PaletteApp {
        +Ivy bus
        +ArrayList~Forme~ formes
        +ArrayList~String~ typesFormes
        +ArrayList~String~ couleursFormes
        +int mode_palette
        +int indice_forme
        +String filtre_type_deplacement
        +String filtre_couleur_deplacement
        +setup() void
        +draw() void
        +mousePressed() void
        +correspondFiltreType(String t, String f) boolean
        +correspondFiltreCouleur(String c, String f) boolean
        +applyColorToForme(Forme f, String c) void
    }

    class Forme {
        <<abstract>>
        #Point origin
        #color c
        +setColor(color c) void
        +getColor() color
        +getLocation() Point
        +setLocation(Point p) void
        +update()* void
        +isClicked(Point p)* boolean
        #distance(Point A, Point B) double
        #perimetre()* double
        #aire()* double
    }

    class Rectangle {
        ~int longueur
        ~int largeur
        +update() void
        +isClicked(Point p) boolean
    }

    class Cercle {
        ~int rayon
        +update() void
        +isClicked(Point p) boolean
    }

    class Triangle {
        ~Point A
        ~Point B
        ~Point C
        +update() void
        +isClicked(Point p) boolean
    }

    class Losange {
        ~Point A
        ~Point B
        ~Point C
        ~Point D
        +update() void
        +isClicked(Point p) boolean
    }

    class OneDollarIvyApp {
        +Ivy bus
        +FSM mae
        +Recognizer recognizer
        +Recorder recorder
        +Result result
    }

    class Recognizer {
        +Template[] Templates
        +Recognize(Point[] points) Result
        +AddTemplate(String name, Point[] points) int
        +Import() void
        +Export() void
    }

    class CameraGesturePy {
        +Hands hands
        +dict FORMES_PAR_DOIGTS
        +float DUREE_MAINTIEN
        +float COOLDOWN
        +compter_doigts(hand_landmarks) int
    }

    FusionApp *-- "1" CommandeMultimodale : contient
    PaletteApp o-- "*" Forme : affiche et gère
    Forme <|-- Rectangle
    Forme <|-- Cercle
    Forme <|-- Triangle
    Forme <|-- Losange
    OneDollarIvyApp *-- "1" Recognizer : utilise
    FusionApp ..> PaletteApp : Bus Ivy
    OneDollarIvyApp ..> FusionApp : Bus Ivy
    CameraGesturePy ..> FusionApp : Bus Ivy + UDP 5005
```

---

## 3. Spécification des modalités et des grammaires

### 3.1 Grammaire vocale SRGS (`sra5/sra5/grammar.grxml`)
La grammaire vocale au format W3C SRGS XML (`xml:lang="fr-FR"`) a été conçue selon trois principes directeurs :
1. **Flexibilité syntaxique et incrémentalité** : la règle racine `Speech_Recognition` autorise aussi bien une phrase complète initiée par un verbe d'action (*« créer un rectangle rouge ici »*, *« déplacer ce triangle bleu là »*) qu'un complément vocal isolé (*« rouge »*, *« ici »*, *« de cette couleur »*, *« cercle »*) venant enrichir une commande déjà amorcée.
2. **Ordre libre entre couleur et localisation** : la sous-règle `#complement` modélise explicitement la permutation `(couleur → localisation?) | (localisation → couleur?)`, rendant équivalents *« créer un cercle rouge ici »*, *« créer un cercle ici en rouge »*, *« créer un cercle ici de cette couleur »* et *« créer un cercle de cette couleur ici »*.
3. **Robustesse au bruit ambiant** : suppression des jokers `<ruleref special="GARBAGE"/>` internes susceptibles d'absorber du bruit de fond et filtrage côté moteur de fusion via un seuil de confiance `SEUIL_CONFIANCE_VOIX = 0.55`.

| Catégorie | Vocabulaire reconnu dans `grammar.grxml` | Valeurs normalisées (Slots) |
|---|---|---|
| **Actions** | *créer, dessiner, tracer, ajouter* / *déplacer, bouger* / *supprimer, effacer, détruire* / *modifier, changer, colorier, peindre* / *annuler, quitter, arrêter* | `CREATE`, `MOVE`, `DELETE`, `CHANGE_COLOR`, `CANCEL` |
| **Déterminants** | *un, une, le, la, ce, cet, cette, cette forme, cet objet, ça, ceci* | `NONE` / `THIS` |
| **Formes** | *rectangle* / *carré* / *cercle, rond* / *triangle* / *losange* | `RECTANGLE`, `SQUARE`, `CIRCLE`, `TRIANGLE`, `DIAMOND` |
| **Couleurs** | *(en) rouge, vert, bleu, jaune, orange, violet, noir* / *de cette couleur* | `RED`, `GREEN`, `BLUE`, `YELLOW`, `ORANGE`, `PURPLE`, `DARK`, `THIS_COLOR` |
| **Localisation** | *ici, là, à cet endroit* | `THERE` (`positionRequise = true`) |

### 3.2 Grammaires gestuelles ($1 Recognizer et Caméra MediaPipe)
Deux modalités gestuelles complémentaires publient leurs résultats selon le même contrat Ivy (`OneDollarIvy Template=<nom> Confidence=<score>`), assurant un découplage complet vis-à-vis du moteur de fusion :

- **Geste souris 2D (`OneDollarIvy`)** : quatre modèles pré-entraînés stockés dans `data/templates/` (`carre.dat`, `cercle.dat`, `triangle.dat`, `losange.dat`) sont chargés automatiquement dès le `setup()` avec passage direct dans l'état `FSM.RECOGNITION`. Le moteur supporte également un geste d'action (`deplacer` / `move`) permettant d'initier un déplacement par le geste conformément au cahier des charges.
- **Geste main webcam (`camera_gesture.py`)** : l'agent compare l'ordonnée `y` du bout des quatre doigts longs (`tips = [8, 12, 16, 20]`) à celle de leur articulation intermédiaire (`pips = [6, 10, 14, 18]`) :
  - **1 doigt** → `carre` (`SQUARE`)
  - **2 doigts** → `cercle` (`CIRCLE`)
  - **3 doigts** → `triangle` (`TRIANGLE`)
  - **4 doigts** → `losange` (`DIAMOND`)
  - Afin d'éliminer les gestes transitoires involontaires, la posture doit être maintenue pendant **`DUREE_MAINTIEN = 1.0 s`** (avec barre de progression visuelle sur le retour vidéo), suivie d'une période réfractaire **`COOLDOWN = 1.5 s`**.

---

## 4. Aspects temporels de la fusion multimodale (Chronogrammes)

Dans une interaction naturelle de type *« Put-That-There »*, les événements issus de capteurs asynchrones n'arrivent jamais au même instant exact : un utilisateur peut pointer **avant**, **pendant** ou **après** avoir parlé ou tracé son geste. Notre moteur gère cette asynchronie grâce à :
- une **fenêtre de validité temporelle de 5 secondes** (`DUREE_VALIDITE_CLIC = 5000 ms`) sur les clics souris reçus de manière anticipée, matérialisée par une jauge décroissante (verte → orange → rouge) dans le Dashboard ;
- la **persistance des slots sémantiques** (`action`, `forme`, `couleur`) dans `ETAT_ATTENTE_INFO` jusqu'à complétion des informations obligatoires ou réinitialisation explicite.

### Chronogramme 1 — Création multimodale séquentielle (Voix + Geste `$1` + Pointage)
*Scénario : l'utilisateur dit « Créer en rouge ici », trace un cercle dans OneDollarIvy, puis clique sur la Palette.*

```mermaid
sequenceDiagram
    participant U as Utilisateur
    participant SRA as SRA5 (Voix)
    participant OD as OneDollarIvy ($1)
    participant F as MoteurFusion
    participant P as Palette

    U->>SRA: Dit "Créer en rouge ici"
    SRA->>F: sra5 Text=créer en rouge ici Confidence=0.91
    Note over F: action=CREATE, couleur=RED, posRequise=true<br/>modVoix=true → ETAT_ATTENTE_INFO (manque forme)

    U->>OD: Trace un cercle à la souris
    OD->>F: OneDollarIvy Template=cercle Confidence=0.89
    Note over F: forme=CIRCLE, modGeste=true<br/>posRequise=true et x=-1 → ETAT_ATTENTE_CLIC

    U->>P: Clique à (320, 240)
    P->>F: Palette MouseClicked x=320 y=240 couleur=NONE type=NONE
    Note over F: x=320, y=240, modPointage=true (3 modalités)<br/>Commande complète !
    F->>P: Palette CreerObjet type=CIRCLE x=320 y=240 couleur=RED
    Note over F: reinitialiser() → ETAT_INIT
```

### Chronogramme 2 — Inversion d'ordre : Clic anticipé (< 5 s) + Geste Caméra + Voix
*Scénario : l'utilisateur clique d'abord un emplacement sur la Palette, lève 3 doigts devant la caméra pendant 1 seconde, puis dit simplement « Créer ici » avant l'expiration des 5 secondes.*

```mermaid
sequenceDiagram
    participant U as Utilisateur
    participant P as Palette
    participant CAM as CameraGesture
    participant SRA as SRA5 (Voix)
    participant F as MoteurFusion

    U->>P: Clique à (500, 180) à t = 0.0 s
    P->>F: Palette MouseClicked x=500 y=180 couleur=NONE type=NONE
    Note over F: x=500, y=180 mémorisés (valide 5s)<br/>modPointage=true, ETAT_INIT

    U->>CAM: Maintient 3 doigts levés (t = 1.0 s → 2.0 s)
    CAM->>F: OneDollarIvy Template=triangle Confidence=0.98
    Note over F: forme=TRIANGLE, modGeste=true<br/>action=none → ETAT_ATTENTE_INFO

    U->>SRA: Dit "Créer bleu ici" à t = 3.4 s (< 5.0 s !)
    SRA->>F: sra5 Text=créer bleu ici Confidence=0.88
    Note over F: action=CREATE, couleur=BLUE, posRequise=true<br/>x=500 toujours valide (3.4s < 5s) !
    F->>P: Palette CreerObjet type=TRIANGLE x=500 y=180 couleur=BLUE
    Note over F: reinitialiser() → ETAT_INIT
```

### Chronogramme 3 — Double désignation déictique flexible (*« ici »* + *« de cette couleur »*)
*Scénario : l'utilisateur dit « Créer un losange ici de cette couleur » (ou dans l'ordre inverse « de cette couleur ici »). L'attribut `positionAvantCouleur` aiguille automatiquement chacun des deux clics successifs.*

```mermaid
sequenceDiagram
    participant U as Utilisateur
    participant SRA as SRA5 (Voix)
    participant F as MoteurFusion
    participant P as Palette

    U->>SRA: Dit "Créer un losange ici de cette couleur"
    SRA->>F: sra5 Text=créer un losange ici de cette couleur Confidence=0.90
    Note over F: action=CREATE, forme=DIAMOND<br/>posRequise=true, coulRequise=true, posAvantCoul=true<br/>→ ETAT_ATTENTE_CLIC (attend d'abord "ici")

    U->>P: Clic 1 sur le fond blanc en (220, 310)
    P->>F: Palette MouseClicked x=220 y=310 couleur=NONE type=NONE
    Note over F: x=220, y=310 enregistrés<br/>→ ETAT_ATTENTE_COULEUR_DESIGNEE

    U->>P: Clic 2 sur un rectangle VERT existant en (610, 150)
    P->>F: Palette MouseClicked x=610 y=150 couleur=GREEN type=RECTANGLE
    Note over F: couleur=GREEN extraite de l'objet pointé !<br/>coulRequise=false, modPointage=true
    F->>P: Palette CreerObjet type=DIAMOND x=220 y=310 couleur=GREEN
    Note over F: reinitialiser() → ETAT_INIT
```

### Chronogramme 4 — Garde-fou contre une interaction monomodale (Contrainte n°1)
*Scénario : l'utilisateur prononce l'intégralité des paramètres à la voix (« Créer un rectangle rouge ») sans mot déictique « ici » ni geste préalable.*

```mermaid
sequenceDiagram
    participant U as Utilisateur
    participant SRA as SRA5 (Voix)
    participant F as MoteurFusion
    participant P as Palette

    U->>SRA: Dit "Créer un rectangle rouge"
    SRA->>F: sra5 Text=créer un rectangle rouge Confidence=0.94
    Note over F: action=CREATE, forme=RECTANGLE, couleur=RED<br/>modVoix=true uniquement → nbModalites() = 1 (< 2 !)<br/>Exécution bloquée → ETAT_ATTENTE_CLIC ("CONTRAINTE MULTIMODALE")

    U->>P: Clique en (400, 300) pour compléter par pointage
    P->>F: Palette MouseClicked x=400 y=300 couleur=NONE type=NONE
    Note over F: modPointage=true → nbModalites() = 2 !<br/>Validation multimodale acquise
    F->>P: Palette CreerObjet type=RECTANGLE x=400 y=300 couleur=RED
```

### Chronogramme 5 — Déplacement multimodal avec désambiguïsation par couleur
*Scénario : deux rectangles (un bleu au premier plan, un rouge juste en dessous) se superposent partiellement. L'utilisateur dit « Déplacer ce rectangle rouge ici ».*

```mermaid
sequenceDiagram
    participant U as Utilisateur
    participant SRA as SRA5 (Voix)
    participant F as MoteurFusion
    participant P as Palette

    U->>SRA: Dit "Déplacer ce rectangle rouge ici"
    SRA->>F: sra5 Text=déplacer ce rectangle rouge ici Confidence=0.92
    Note over F: action=MOVE, forme=RECTANGLE, couleur=RED<br/>→ ETAT_ATTENTE_SELECTION_MOVE
    F->>P: Palette ModeDeplacement type=RECTANGLE couleur=RED

    U->>P: Clic 1 sur la zone où les rectangles bleu et rouge se chevauchent
    Note over P: Parcourt les formes sous le clic :<br/>ignore le rectangle BLEU (filtre couleur=RED),<br/>sélectionne le rectangle ROUGE !
    P->>F: Palette FormeSelectionnee type=RECTANGLE couleur=RED
    Note over F: → ETAT_ATTENTE_DESTINATION_MOVE

    U->>P: Clic 2 à la destination (650, 420)
    Note over P: Déplace le rectangle ROUGE en (650, 420)
    P->>F: Palette ActionTerminee
    Note over F: reinitialiser() → ETAT_INIT
```

---

## 5. Conception du contrôleur de dialogue : Machine à États et Structure de données

Conformément à la méthodologie systématique de conception d'un contrôleur de dialogue multimodal (cours de M. Serrano), nous définissons successivement les événements et actions élémentaires, l'automate à états finis, la matrice États / Événements et la structure de données associée.

### 5.1 Événements d'entrée ($E$) et Actions de sortie ($A$)

**Événements entrants :**
- $E_{\text{voix}}(\text{act}, \text{forme}, \text{coul}, \text{ici}, \text{cetteCoul})$ : message vocal valide ($\text{confiance} \ge 0.55$).
- $E_{\text{geste}}(\text{forme} \mid \text{act})$ : reconnaissance d'un tracé `$1` ou d'un geste caméra MediaPipe.
- $E_{\text{clic}}(x, y, \text{coulObj})$ : clic souris sur la Palette en mode normal (`MouseClicked`).
- $E_{\text{sel}}(\text{type}, \text{coul})$ : notification `Palette FormeSelectionnee` après sélection d'un objet à déplacer.
- $E_{\text{fin}}$ : notification `Palette ActionTerminee` après exécution d'un déplacement, d'une suppression ou d'un coloriage.
- $E_{\text{timeout}}$ : expiration du délai `DUREE_VALIDITE_CLIC` ($> 5\text{ s}$) sur un clic mémorisé.
- $E_{\text{reset}}$ : appui clavier `R` ou commande vocale *« Annuler / Quitter »*.

**Actions du moteur de fusion :**
- $A_{\text{majSlots}}$ : mise à jour des attributs de `CommandeMultimodale` et des drapeaux `modVoix` / `modGeste` / `modPointage`.
- $A_{\text{creer}}(x, y)$ : émission de `Palette CreerObjet` puis appel immédiat à `reinitialiser()`.
- $A_{\text{modeMove}}$ : émission de `Palette ModeDeplacement type=... couleur=...`.
- $A_{\text{modeDel}}$ : émission de `Palette ModeSuppression`.
- $A_{\text{modeCol}}$ : émission de `Palette ModeCouleur couleur=...`.
- $A_{\text{reset}}$ : appel à `reinitialiser()` et émission de `Palette AnnulerAction`.

### 5.2 Diagramme de la Machine à États Finis (MAE)

```mermaid
stateDiagram-v2
    [*] --> ETAT_INIT

    ETAT_INIT --> ETAT_INIT : E_clic (mémorise x,y pendant 5s)\nE_timeout (efface x,y)
    ETAT_INIT --> ETAT_ATTENTE_INFO : E_geste(forme) [action=none]\nE_voix(CREATE) [forme=none]\nE_voix(CHANGE_COLOR) [couleur=none]
    ETAT_INIT --> ETAT_ATTENTE_CLIC : E_voix/geste [CREATE & forme!=none & (ici sans clic OU nbMod<2)]
    ETAT_INIT --> ETAT_ATTENTE_COULEUR_DESIGNEE : E_voix [CREATE & forme!=none & cetteCouleur]
    ETAT_INIT --> ETAT_INIT : E_voix+geste [CREATE complet & nbMod>=2] / A_creer

    ETAT_ATTENTE_INFO --> ETAT_ATTENTE_INFO : Complément partiel (couleur, geste...)
    ETAT_ATTENTE_INFO --> ETAT_ATTENTE_CLIC : Forme reçue mais clic requis (ici ou nbMod<2)
    ETAT_ATTENTE_INFO --> ETAT_ATTENTE_COULEUR_DESIGNEE : Forme reçue & cetteCouleur actif
    ETAT_ATTENTE_INFO --> ETAT_INIT : Informations complètes & nbMod>=2 / A_creer
    ETAT_ATTENTE_INFO --> ETAT_ATTENTE_COLOR : Couleur reçue [action=CHANGE_COLOR] / A_modeCol

    ETAT_ATTENTE_CLIC --> ETAT_ATTENTE_COULEUR_DESIGNEE : E_clic(x,y) [cetteCouleur encore requis]
    ETAT_ATTENTE_CLIC --> ETAT_INIT : E_clic(x,y) ou E_geste [commande complète & nbMod>=2] / A_creer

    ETAT_ATTENTE_COULEUR_DESIGNEE --> ETAT_ATTENTE_CLIC : E_clic(coulObj!=NONE) [ici encore requis]
    ETAT_ATTENTE_COULEUR_DESIGNEE --> ETAT_INIT : E_clic(coulObj!=NONE) [position prête ou aléatoire] / A_creer

    ETAT_INIT --> ETAT_ATTENTE_SELECTION_MOVE : action=MOVE / A_modeMove
    ETAT_ATTENTE_INFO --> ETAT_ATTENTE_SELECTION_MOVE : action=MOVE / A_modeMove
    ETAT_ATTENTE_SELECTION_MOVE --> ETAT_ATTENTE_SELECTION_MOVE : Précision forme/couleur / A_modeMove
    ETAT_ATTENTE_SELECTION_MOVE --> ETAT_ATTENTE_DESTINATION_MOVE : E_sel (FormeSelectionnee)
    ETAT_ATTENTE_DESTINATION_MOVE --> ETAT_INIT : E_fin (ActionTerminee) / A_reset

    ETAT_INIT --> ETAT_ATTENTE_DELETE : action=DELETE / A_modeDel
    ETAT_ATTENTE_DELETE --> ETAT_INIT : E_fin (ActionTerminee) / A_reset

    ETAT_INIT --> ETAT_ATTENTE_COLOR : action=CHANGE_COLOR & couleur!=none / A_modeCol
    ETAT_ATTENTE_COLOR --> ETAT_INIT : E_fin (ActionTerminee) / A_reset

    ETAT_ATTENTE_INFO --> ETAT_INIT : E_reset / A_reset
    ETAT_ATTENTE_CLIC --> ETAT_INIT : E_reset / A_reset
    ETAT_ATTENTE_COULEUR_DESIGNEE --> ETAT_INIT : E_reset / A_reset
    ETAT_ATTENTE_SELECTION_MOVE --> ETAT_INIT : E_reset / A_reset
    ETAT_ATTENTE_DESTINATION_MOVE --> ETAT_INIT : E_reset / A_reset
    ETAT_ATTENTE_DELETE --> ETAT_INIT : E_reset / A_reset
    ETAT_ATTENTE_COLOR --> ETAT_INIT : E_reset / A_reset
```

### 5.3 Matrice États / Événements

| État courant \ Événement | `E_voix` (Parole) | `E_geste` ($1 / Caméra) | `E_clic` (`MouseClicked`) | `E_sel` (`FormeSelectionnee`) | `E_fin` (`ActionTerminee`) | `E_timeout` (> 5 s) | `E_reset` (`R` / *Annuler*) |
|---|---|---|---|---|---|---|---|
| **`0: INIT`** | Maj slots → `ATT_INFO`, `ATT_CLIC`, `ATT_COUL_DES`, `ATT_SEL_MOVE`, `ATT_DEL`, `ATT_COL`, ou `A_creer` → `INIT` | Si forme : `forme=F` → `ATT_INFO` ; si `move` → `ATT_SEL_MOVE` | Stocke `x,y` (5s), `modPointage=1` → `INIT` | — | — | Efface `x,y` → `INIT` | `A_reset` → `INIT` |
| **`1: ATTENTE_INFO`** | Complète slots → évalue garde : reste `ATT_INFO`, va vers `ATT_CLIC` / `ATT_COUL_DES` / `ATT_COL`, ou `A_creer` → `INIT` | Maj `forme` (`modGeste=1`) → `A_creer` → `INIT` ou `ATT_CLIC` / `ATT_COUL_DES` | Stocke `x,y` (5s) → reste `ATT_INFO` | — | — | Efface `x,y` → `ATT_INFO` | `A_reset` → `INIT` |
| **`2: ATTENTE_CLIC`** | Modifie couleur / forme / ordre → réévalue garde | `modGeste=1`, maj `forme` → si `!posRequise` et `nbMod>=2` : `A_creer` → `INIT` | Stocke `x,y` ; si `coulRequise` → `ATT_COUL_DES`, sinon `A_creer(x,y)` → `INIT` | — | — | Efface ancien `x,y` → `ATT_CLIC` | `A_reset` → `INIT` |
| **`7: ATTENTE_COUL_DES`** | Modifie action / forme / localisation | Maj `forme` → reste `ATT_COUL_DES` | Si `coulObj != NONE` : copie couleur ; si `posRequise && x==-1` → `ATT_CLIC`, sinon `A_creer` → `INIT` | — | — | Efface `x,y` si expiré | `A_reset` → `INIT` |
| **`3: ATT_SEL_MOVE`** | Affine filtre `forme`/`couleur` → `A_modeMove` ; ou change d'action (`AnnulerAction`) | Affine `forme` du filtre → `A_modeMove` | Géré côté Palette (sélection filtrée) | Maj `forme`, `couleur` → `ATT_DEST_MOVE` | — | — | `A_reset` → `INIT` |
| **`4: ATT_DEST_MOVE`** | — | — | Géré côté Palette (dépôt à destination) | — | `A_reset` → `INIT` | — | `A_reset` → `INIT` |
| **`5: ATT_DELETE`** | Peut changer d'action (`AnnulerAction`) | — | Géré côté Palette (destruction objet) | — | `A_reset` → `INIT` | — | `A_reset` → `INIT` |
| **`6: ATT_COLOR`** | Peut changer la couleur cible → `A_modeCol` | — | Géré côté Palette (peinture objet) | — | `A_reset` → `INIT` | — | `A_reset` → `INIT` |

### 5.4 Structure de données de fusion (`CommandeMultimodale`)

La fusion des informations est encapsulée dans la classe dédiée `CommandeMultimodale` ([fusion.pde](fusion/fusion.pde)) :

- **Slots sémantiques principaux** :
  - `action` (`"none"`, `"CREATE"`, `"MOVE"`, `"DELETE"`, `"CHANGE_COLOR"`)
  - `forme` (`"none"`, `"SQUARE"`, `"RECTANGLE"`, `"CIRCLE"`, `"TRIANGLE"`, `"DIAMOND"`)
  - `couleur` (`"none"`, `"RED"`, `"GREEN"`, `"BLUE"`, `"YELLOW"`, `"ORANGE"`, `"PURPLE"`, `"DARK"`, `"GRAY"` par défaut à l'envoi)
- **Drapeaux déictiques et temporels** :
  - `positionRequise` (`boolean`), `couleurRequise` (`boolean`), `positionAvantCouleur` (`boolean`) pour gérer sans ambiguïté les doubles désignations dans n'importe quel ordre.
  - `x`, `y`, `tempsClic`, `derniereCouleurCliquee`, `tempsClicCouleur`, `DUREE_VALIDITE_CLIC = 5000`.
- **Traceurs de multimodalité** :
  - `modVoix`, `modGeste`, `modPointage` et la méthode `nbModalites()` garantissant $N_{\text{modalités}} \ge 2$ avant toute création.
- **Politique de réinitialisation** :
  1. **Automatique complète (`reinitialiser()`)** dès l'émission d'un ordre `CreerObjet` ou à réception de `Palette ActionTerminee`.
  2. **Partielle sur timeout (`verifierTimeoutClic()`)** : appelée à chaque cycle `draw()` ($60\text{ Hz}$), elle invalide uniquement les coordonnées `(x, y)` au bout de $5\text{ s}$ sans détruire les slots vocaux ou gestuels déjà remplis.
  3. **Explicite (`R` ou voix *« Annuler »*)** : vide tous les slots et envoie `Palette AnnulerAction` pour resynchroniser immédiatement la Palette.

---

## 6. Validation du cahier des charges et illustrations d'utilisation

### 6.1 Vérification exhaustive des contraintes du cahier des charges

| Exigence du cahier des charges | Statut | Justification technique dans l'implémentation |
|---|---|---|
| Palette sans aucun bouton | **Validé** | Canevas `800x600` pur dans `Palette.pde` ; seul un bandeau supérieur non cliquable affiche le feedback de mode. |
| Aucune interaction monomodale | **Validé** | Vérification stricte `nbModalites() >= 2` dans `mettreAJourEtat()` avant tout envoi d'ordre `CreerObjet`. |
| Création combinant voix et geste | **Validé** | Support complet de `$1 Recognizer` ET de `MediaPipe Hands` (1 à 4 doigts) dans n'importe quel ordre avec la voix. |
| Couleur et position optionnelles, ordre flexible | **Validé** | Couleur par défaut `GRAY`, position aléatoire `(100..700, 100..500)` si non requise, règle SRGS `#complement` bidirectionnelle + `positionAvantCouleur`. |
| Couleur explicite spécifiée à la voix | **Validé** | Seule la reconnaissance vocale renseigne directement un nom de couleur (`RED`, `GREEN`, `BLUE`, etc.). |
| Désignations *« ici »* et *« de cette couleur »* complétées par clic | **Validé** | États dédiés `ETAT_ATTENTE_CLIC` et `ETAT_ATTENTE_COULEUR_DESIGNEE` consommant `Palette MouseClicked`. |
| Déplacement par geste ou parole + désambiguïsation couleur | **Validé** | `Palette ModeDeplacement type=<T> couleur=<C>` filtre les formes superposées sous le curseur selon leur type et leur couleur. |
| Actions additionnelles (bonus) | **Validé** | Suppression (`DELETE`), changement de couleur (`CHANGE_COLOR`), caméra temps réel MediaPipe en UDP, annulation vocale/clavier. |

### 6.2 Illustrations commentées de l'application en cours d'utilisation

Les captures suivantes montrent les cinq agents fonctionnant simultanément lors d'une session réelle (Tableau de bord de Fusion en haut à gauche, Palette multimodale à droite, OneDollarIvy en bas à gauche, SRA5 en bas au centre et flux caméra MediaPipe intégré en haut à droite du Dashboard).

#### Exemple 1 — Vue d'ensemble au repos après création de formes variées
![État de repos et formes créées sur la Palette](docs/screenshots/01_etat_repos_et_palette.png)
*Figure 1 — État `ETAT_INIT` (« Système prêt - En écoute... ») après plusieurs créations multimodales (carrés bleu, vert, orange et triangle gris).*

#### Exemple 2 — Création multimodale par geste caméra (MediaPipe) + voix + attente de pointage
![Création par caméra MediaPipe en attente de clic](docs/screenshots/02_creation_camera_attente_clic.png)
*Figure 2 — L'utilisateur lève 2 doigts devant la caméra (`VALIDE : CERCLE !` avec squelette MediaPipe détecté). Combiné à la couleur orange et à la désignation spatiale, les slots affichent `Action: CRÉER`, `Forme: CERCLE`, `Couleur: ORANGE`, `Position: Attente clic palette...` avec prévisualisation animée du cercle orange avant le clic final.*

#### Exemple 3 — Reconnaissance gestuelle `$1` (`OneDollarIvy`) et modification chromatique
![Reconnaissance OneDollarIvy et mode peinture](docs/screenshots/04_reconnaissance_onedollar_et_couleur.png)
*Figure 3 — Tracé d'un carré à la souris dans `OneDollarIvy` reconnu avec un score de `0.90` (`Template: carre`), et passage de la Palette en `MODE PEINTURE` suite à une commande vocale de recoloriage.*

#### Exemple 4 — Déplacement multimodal avec filtrage sémantique
![Mode déplacement multimodal](docs/screenshots/03_deplacement_geste_et_voix.png)
*Figure 4 — Commande vocale `bouger triangle` reconnue par `SRA5` avec une confiance de `0.93`, associée à la détection gestuelle `TRIANGLE` : le Dashboard passe en `MODE DÉPLACEMENT (1/2)` et la Palette invite l'utilisateur à cliquer sur la forme cible puis sur sa nouvelle destination.*

*(Une démonstration vidéo complète est également fournie dans le fichier `Demonstration.mp4` à la racine du projet.)*

---

## 7. Déploiement automatisé et conclusion

Afin de garantir la reproductibilité immédiate du projet depuis un dépôt Git (sans versionner d'exécutables lourds ni d'environnement virtuel), le script **[projet.bat](projet.bat)** automatise l'intégralité de la chaîne d'installation, de compilation et d'exécution sous Windows :
1. Détection (ou installation via `winget`) de **Python 3.12**, création de l'environnement virtuel `.venv` et installation automatique de `mediapipe==0.10.21`, `opencv-contrib-python` et `ivy-python`.
2. Détection locale ou téléchargement et extraction automatiques de **Processing 4.3 portable** (`processing-java.exe`).
3. Compilation et export autonomes (`windows-amd64`) des trois applications Processing (`OneDollarIvy.exe`, `Palette.exe`, `fusion.exe`).
4. Lancement coordonné des 5 processus (`sra5.exe` préconfiguré avec `grammar.grxml`, `camera_gesture.py`, `OneDollarIvy`, `Palette`, et le Dashboard `Fusion`).

Ce projet démontre concrètement la richesse du paradigme *« Put-That-There »* : l'association d'une architecture découplée sur bus Ivy, d'une fenêtre temporelle de fusion explicite et d'une machine à états déterministe offre une interaction fluide, tolérante à l'ordre des modalités et visuellement transparente pour l'utilisateur grâce au tableau de bord temps réel.
