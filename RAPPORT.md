# Rapport de conception — Moteur de fusion multimodale (« Put-That-There »)

**Bureau d'étude IHM  |  Louis, Imran et Férreol (UPSSITECH 5A SRI)  |  8 décembre 2026**

## 1. Objectif et fonctionnement de chaque modalité

Ce bureau d'étude réalise un moteur de fusion multimodale pour une palette sans bouton. Il reprend le principe « Put-That-There » proposé par Richard Bolt en 1980. Le moteur rassemble des symboles dans CommandeMultimodale et refuse toute action utilisant une seule modalité.

**La parole (SRA5 et simulateur vocal) : **le module SRA5 reconnaît les mots français définis dans sra5/sra5/grammar.grxml. Il extrait l'action, la forme, la couleur et le lieu dans n'importe quel ordre. Le moteur rejette les phrases dont la confiance est inférieure à 0,55, et un panneau sans micro (touche D) simule ces messages.

**Le geste tracé à la souris ($1) : **l'utilisateur dessine un carré, un cercle, un triangle ou un losange dans la zone dédiée. L'algorithme reconnaît le tracé dans tous les sens de rotation et depuis tout sommet. Le module envoie ensuite le nom de la forme sur le bus Ivy.

**Le geste de la main devant la caméra (MediaPipe Hands) : **le programme Python camera_gesture.py compte les doigts levés devant la webcam. Un doigt donne un carré, deux un cercle, trois un triangle et quatre un losange. L'utilisateur maintient la main une seconde puis attend une pause de 1,5 seconde.

**Le pointage à la souris sur la palette : **l'utilisateur clique directement sur le canevas pour placer une forme (« ici »). Un clic sur un objet existant permet aussi de copier sa couleur (« de cette couleur »). Enfin, le clic désigne la forme cible lors d'un déplacement, d'une suppression ou d'un coloriage.

## 2. Aspects temporels et chronogrammes

La parole, le geste et le pointage arrivent souvent à des moments différents. Un clic effectué avant la parole reste valide pendant cinq secondes grâce à DUREE_VALIDITE_CLIC. Une jauge visuelle affiche en direct ce délai restant avant suppression.

![Figure 1 — Chronogrammes de conception des commandes multimodales.](TP_IHM_Chronogramme.jpg)
*Figure 1 — Chronogrammes de conception des commandes multimodales.*

Les chronogrammes ci-contre montrent les cas d'usage prévus dès la conception. Le cas Créer 1 associe « Créer cercle Bleu ici » à un clic avant ou après sous cinq secondes.

Les cas Créer 2 et 3 unissent la parole « Créer » à un dessin sur $1 ou à un doigt devant la caméra. Aucun clic n'est exigé lorsque ces deux modalités suffisent.

Le cas Supprimer associe « Supprimer » à un clic sur l'objet. Le cas Déplacer 1 combine « Déplacer » avec un clic de sélection puis un clic de destination.

Le cas Déplacer 2 permet de glisser une forme à la souris au repos. Le cas Changer couleur unit « Changer en Rouge » au clic sur la forme cible.

Le moteur traite aussi trois cas avancés. Il ordonne deux clics pour « ici de cette couleur » avec positionAvantCouleur. Il bloque aussi une voix isolée et filtre le déplacement par type et couleur.

## 3. Conception logicielle globale

Le projet suit une architecture multi-agents sur le bus logiciel Ivy (127.255.255.255:2010), complétée par un flux vidéo UDP sur le port 5005. Les capteurs publient sra5 Text, sra5 Parsed ou OneDollarIvy Template, tandis que la palette envoie MouseClicked, FormeSelectionnee et ActionTerminee.

Le moteur répond par CreerObjet, ModeDeplacement, ModeSuppression, ModeCouleur ou AnnulerAction. L'application principale StudioMultimodal réunit tous les modules graphiques dans une interface unique. L'option --legacy permet toujours de lancer les cinq fenêtres indépendantes.

```mermaid
flowchart TB
    subgraph ENT["1. Entrées"]
        direction LR
        CAM["Caméra 3D<br/>MediaPipe"]
        SRA["SRA5 (Voix)<br/>grammar.grxml"]
        SIMU["Simulateur<br/>Debug / simu"]
        OD["Geste 2D ($1)<br/>OneDollarIvy"]
    end

    subgraph BUS["2. Réseau local"]
        direction LR
        UDP(["Flux UDP :5005"])
        IVY(["Bus Ivy<br/>127.255.255.255:2010"])
    end

    subgraph APP["3. StudioMultimodal"]
        direction LR
        FUS["Moteur de fusion<br/>CommandeMultimodale"]
        PAL["Palette graphique<br/>Sans bouton"]
    end

    CAM -->|"JPEG"| UDP
    CAM -->|"Template"| IVY
    SRA -->|"Text / Parsed"| IVY
    SIMU -->|"Parsed"| IVY
    OD -->|"Template"| IVY

    UDP -->|"Vidéo"| FUS
    IVY -->|"Événements"| FUS
    FUS -->|"Ordres"| IVY
    IVY -->|"Creer / Mode"| PAL
    PAL -.->|"Clic / Fin"| IVY
```

*Figure 2 — Architecture logicielle globale et échanges sur le bus Ivy et en UDP.*

La conception orientée objet sépare la fusion, l'affichage et la capture des gestes. CommandeMultimodale gère les slots et les états de l'automate. La classe abstraite Forme (ou FormePalette dans StudioMultimodal) unifie Rectangle, Cercle, Triangle, Losange et Carre autour des méthodes update() et isClicked().

```mermaid
classDiagram
    direction LR

    class OneDollarIvy {
        +Recognizer recognizer
        +emitGestureEvent()
    }

    class CameraGesturePy {
        +Hands hands
        +float DUREE_MAINTIEN
        +compter_doigts() int
    }

    class FusionApp {
        +Ivy bus
        +CommandeMultimodale cmd
        +float SEUIL_CONFIANCE_VOIX
        +analyserCommandeVocale()
        +analyserCommandeSemantique()
        +lancerServeurVideoUDP()
    }

    class CommandeMultimodale {
        +String action, forme, couleur
        +boolean positionRequise, couleurRequise
        +boolean positionAvantCouleur
        +int x, y, etatCourant
        +boolean modVoix, modGeste, modPointage
        +nbModalites() int
        +mettreAJourEtat()
        +traiterClicPalette()
        +reinitialiser()
    }

    class PaletteController {
        +ArrayList~Forme~ formes
        +int mode
        +String filterType, filterColor
        +creerObjet()
        +activerModeDeplacement()
        +correspondFiltreType() boolean
    }

    class Forme {
        <<abstract>>
        #Point origin
        #color c
        +setColor(color c)
        +setLocation(Point p)
        +update()*
        +isClicked(Point p)* boolean
    }

    class Rectangle {
        +int longueur
        +update()
        +isClicked()
    }
    class Cercle {
        +int rayon
        +update()
        +isClicked()
    }
    class Triangle {
        +Point A, B, C
        +update()
        +isClicked()
    }
    class Losange {
        +Point A, B, C, D
        +update()
        +isClicked()
    }

    OneDollarIvy ..> FusionApp : Ivy
    CameraGesturePy ..> FusionApp : Ivy + UDP
    FusionApp *-- "1" CommandeMultimodale : compose
    FusionApp ..> PaletteController : Ivy
    PaletteController o-- "*" Forme : gère
    Forme <|-- Rectangle
    Forme <|-- Cercle
    Forme <|-- Triangle
    Forme <|-- Losange
```

*Figure 3 — Diagramme de classes UML global du système.*

## 4. Contrôleur de dialogue : machine à états et structure de données

Nous recensons d'abord les événements et les actions du contrôleur. Les événements d'entrée sont E_voix, E_geste, E_clic, E_sel, E_fin, E_timeout (cinq secondes) et E_reset (touche R ou « Annuler »). Les actions de sortie sont A_majSlots, A_creer, A_modeMove, A_modeDel, A_modeCol et A_reset.

La classe CommandeMultimodale stocke action, forme, couleur, les désignations déictiques, les coordonnées (x, y) et les indicateurs de modalités. Elle se réinitialise totalement après envoi ou fin d'action, partiellement après cinq secondes pour un clic, ou manuellement via la touche R.

```mermaid
flowchart LR
    START(( )) --> INIT["<b>0 : INIT</b><br/>Système prêt<br/>(clic gardé 5 s)"]

    INIT -->|"Manque info"| INFO["<b>1 : INFO</b><br/>Forme ou action"]
    INIT -->|"CREATE + ici<br/>ou 1 modalité"| CLIC["<b>2 : CLIC</b><br/>Position / 2e mod."]
    INIT -->|"cetteCouleur"| COUL["<b>7 : COULEUR</b><br/>Clic sur forme"]

    INFO -->|"Clic requis"| CLIC
    INFO -->|"cetteCouleur"| COUL
    CLIC <-->|"E_clic"| COUL

    INFO -->|"Complet / A_creer"| RET_C(["<b>Retour</b><br/>0 : INIT"])
    CLIC -->|"E_clic / A_creer"| RET_C
    COUL -->|"E_clic / A_creer"| RET_C

    INIT -->|"MOVE"| SELM["<b>3 : MOVE 1</b><br/>Sélection filtrée"]
    SELM -->|"E_sel"| DESTM["<b>4 : MOVE 2</b><br/>Destination"]
    DESTM -->|"E_fin / A_reset"| RET_E(["<b>Retour</b><br/>0 : INIT"])

    INIT -->|"DELETE"| DEL["<b>5 : DELETE</b><br/>Clic sur forme"]
    DEL -->|"E_fin / A_reset"| RET_E

    INIT -->|"COLOR"| COL["<b>6 : COLOR</b><br/>Clic sur forme"]
    COL -->|"E_fin / A_reset"| RET_E

    style INIT fill:#DCFCE7,stroke:#15803D,stroke-width:2px,color:#111827
    style RET_C fill:#DCFCE7,stroke:#15803D,stroke-width:2px,color:#111827
    style RET_E fill:#DCFCE7,stroke:#15803D,stroke-width:2px,color:#111827
    style INFO fill:#E0F2FE,stroke:#0369A1,stroke-width:2px,color:#111827
    style CLIC fill:#E0F2FE,stroke:#0369A1,stroke-width:2px,color:#111827
    style COUL fill:#E0F2FE,stroke:#0369A1,stroke-width:2px,color:#111827
    style SELM fill:#FEF3C7,stroke:#B45309,stroke-width:2px,color:#111827
    style DESTM fill:#FEF3C7,stroke:#B45309,stroke-width:2px,color:#111827
    style DEL fill:#FEE2E2,stroke:#B91C1C,stroke-width:2px,color:#111827
    style COL fill:#F3E8FF,stroke:#7E22CE,stroke-width:2px,color:#111827
```

*Figure 4 — Machine à états simplifiée (depuis tout état, E_reset exécute A_reset et ramène à 0 : INIT).*

| État | E_voix | E_geste | E_clic | E_sel | E_fin | E_timeout | E_reset |
|---|---|---|---|---|---|---|---|
| 0 : INIT | INFO / CLIC / MOVE / DEL | Forme -> INFO | Stocke x, y (5 s) | — | — | Efface x, y | A_reset -> INIT |
| 1 : INFO | CLIC / COUL / A_creer | A_creer / CLIC | Stocke x, y (5 s) | — | — | Efface x, y | A_reset -> INIT |
| 2 : CLIC | Maj couleur / forme | A_creer si prêt | COUL / A_creer | — | — | Efface x, y | A_reset -> INIT |
| 7 : COULEUR | Maj action / forme | Maj forme | CLIC / A_creer | — | — | Efface x, y | A_reset -> INIT |
| 3 : MOVE 1 | Maj filtre -> A_modeMove | Maj forme | Sélection filtrée | MOVE 2 | — | — | A_reset -> INIT |
| 4 : MOVE 2 | — | — | Dépôt objet | — | A_reset | — | A_reset -> INIT |
| 5 : DELETE | Change action | — | Supprime objet | — | A_reset | — | A_reset -> INIT |
| 6 : COLOR | Maj couleur -> A_modeCol | — | Colorie objet | — | A_reset | — | A_reset -> INIT |

## 5. Illustrations d'utilisation

Les trois captures ci-dessous proviennent de la vidéo Demonstration.mp4 sur la version unifiée StudioMultimodal. Elles montrent la création par caméra et voix, le déplacement filtré et le panneau de simulation vocale.

![Figure 5 — StudioMultimodal : geste caméra (4 doigts, losange) et voix (« jaune »).](docs/screenshots/02_creation_camera_attente_clic.png)
*Figure 5 — StudioMultimodal : geste caméra (4 doigts, losange) et voix (« jaune »).*

![Figure 6 — StudioMultimodal : mode déplacement filtré sur le cercle rouge.](docs/screenshots/03_deplacement_geste_et_voix.png)
*Figure 6 — StudioMultimodal : mode déplacement filtré sur le cercle rouge.*

![Figure 7 — StudioMultimodal : mode peinture, panneau Debug sans microphone (touche D) et journal du bus Ivy.](docs/screenshots/04_reconnaissance_onedollar_et_couleur.png)
*Figure 7 — StudioMultimodal : mode peinture, panneau Debug sans microphone (touche D) et journal du bus Ivy.*

## 6. Mode d'utilisation et conclusion

Le script Windows projet.bat installe Python 3.12 et Processing 4.3, puis compile et lance StudioMultimodal. Il accepte les options --setup-only, --rebuild et --legacy. La touche D ouvre le simulateur sans micro, la touche R annule l'action et Demonstration.mp4 présente le fonctionnement complet.

Ce travail répond à toutes les exigences du cahier des charges grâce à une architecture modulaire sur bus Ivy. Il s'appuie sur les travaux fondateurs de Richard Bolt (1980), Denis Lalanne et Laurence Nigay (2009) et Marcos Serrano (2010).
