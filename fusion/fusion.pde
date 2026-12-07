import fr.dgac.ivy.*;
import java.net.DatagramSocket;
import java.net.DatagramPacket;
import java.io.ByteArrayInputStream;
import javax.imageio.ImageIO;
import java.awt.image.BufferedImage;

// =========================================================
// 1. STRUCTURE DE DONNÉES ET CONTRÔLEUR DE DIALOGUE (MAE)
// =========================================================
class CommandeMultimodale {
  String action = "none";
  String forme = "none";
  String couleur = "none";

  boolean positionRequise = false;      // Désignation spatiale ("ici", "là", "à cet endroit")
  boolean couleurRequise = false;       // Désignation chromatique ("de cette couleur")
  boolean positionAvantCouleur = true;  // Ordre flexible entre "ici" et "de cette couleur"

  int x = -1, y = -1;
  long tempsClic = 0;
  String derniereCouleurCliquee = "NONE";
  long tempsClicCouleur = 0;
  final int DUREE_VALIDITE_CLIC = 5000; // Fenêtre temporelle de fusion : 5 secondes

  // Suivi des modalités mobilisées (Contrainte n°1 : interdiction du monomodal)
  boolean modVoix = false;
  boolean modGeste = false;
  boolean modPointage = false;
  boolean modePaletteActif = false;

  // États de l'automate (Machine à États Finis)
  int etatCourant = 0;
  final int ETAT_INIT = 0;
  final int ETAT_ATTENTE_INFO = 1;
  final int ETAT_ATTENTE_CLIC = 2;
  final int ETAT_ATTENTE_SELECTION_MOVE = 3;
  final int ETAT_ATTENTE_DESTINATION_MOVE = 4;
  final int ETAT_ATTENTE_DELETE = 5;
  final int ETAT_ATTENTE_COLOR = 6;
  final int ETAT_ATTENTE_COULEUR_DESIGNEE = 7;

  int nbModalites() {
    return (modVoix ? 1 : 0) + (modGeste ? 1 : 0) + (modPointage ? 1 : 0);
  }

  void reinitialiser() {
    action = "none";
    forme = "none";
    couleur = "none";
    positionRequise = false;
    couleurRequise = false;
    positionAvantCouleur = true;
    x = -1;
    y = -1;
    tempsClic = 0;
    derniereCouleurCliquee = "NONE";
    tempsClicCouleur = 0;
    modVoix = false;
    modGeste = false;
    modPointage = false;
    modePaletteActif = false;
    etatCourant = ETAT_INIT;
  }

  void verifierTimeoutClic() {
    if (x != -1 && millis() - tempsClic > DUREE_VALIDITE_CLIC) {
      x = -1;
      y = -1;
      if (!couleurRequise) modPointage = false;
      println("--- TIMEOUT : Clic position expiré (> 5s) ---");
    }
    if (!derniereCouleurCliquee.equals("NONE") && millis() - tempsClicCouleur > DUREE_VALIDITE_CLIC) {
      derniereCouleurCliquee = "NONE";
    }
  }

  void libererModePaletteSiBesoin() {
    if (modePaletteActif && !action.equals("MOVE") && !action.equals("DELETE") && !action.equals("CHANGE_COLOR")) {
      try { bus.sendMsg("Palette AnnulerAction"); } catch (Exception e) {}
      modePaletteActif = false;
    }
  }

  void mettreAJourEtat() {
    libererModePaletteSiBesoin();

    // 1. CAS CRÉATION
    if (action.equals("CREATE")) {
      if (forme.equals("none")) {
        etatCourant = ETAT_ATTENTE_INFO;
        return;
      }

      // A. Résolution éventuelle de "de cette couleur" si un objet coloré vient d'être cliqué
      if (couleurRequise && !derniereCouleurCliquee.equals("NONE") && (!positionRequise || !positionAvantCouleur)) {
        couleur = derniereCouleurCliquee;
        derniereCouleurCliquee = "NONE";
        couleurRequise = false;
        modPointage = true;
      }

      // B. Attente des désignations ("ici" et/ou "de cette couleur") selon l'ordre choisi
      if (positionRequise && couleurRequise) {
        if (positionAvantCouleur) {
          if (x == -1 || y == -1) {
            etatCourant = ETAT_ATTENTE_CLIC;
            return;
          } else {
            etatCourant = ETAT_ATTENTE_COULEUR_DESIGNEE;
            return;
          }
        } else {
          etatCourant = ETAT_ATTENTE_COULEUR_DESIGNEE;
          return;
        }
      }

      if (couleurRequise) {
        etatCourant = ETAT_ATTENTE_COULEUR_DESIGNEE;
        return;
      }

      if (positionRequise) {
        if (x != -1 && y != -1) {
          envoyerCreation(x, y);
        } else {
          etatCourant = ETAT_ATTENTE_CLIC;
        }
        return;
      }

      // C. Contrainte n°1 du cahier des charges : AUCUNE interaction monomodale !
      if (nbModalites() < 2) {
        etatCourant = ETAT_ATTENTE_CLIC;
        return;
      }

      int posX = (x != -1) ? x : int(random(100, 700));
      int posY = (y != -1) ? y : int(random(100, 500));
      envoyerCreation(posX, posY);
    }
    // 2. CAS FORME SEULE (Geste souris $1 ou Caméra reçu en premier)
    else if (action.equals("none") && !forme.equals("none")) {
      etatCourant = ETAT_ATTENTE_INFO;
    }
    // 3. CAS DÉPLACEMENT (Voix ou Geste, avec désambiguïsation forme/couleur)
    else if (action.equals("MOVE")) {
      if (etatCourant != ETAT_ATTENTE_DESTINATION_MOVE) {
        etatCourant = ETAT_ATTENTE_SELECTION_MOVE;
        modePaletteActif = true;
        try {
          bus.sendMsg("Palette ModeDeplacement type=" + forme + " couleur=" + couleur);
        } catch (IvyException e) {}
      }
    }
    // 4. CAS SUPPRESSION
    else if (action.equals("DELETE")) {
      if (etatCourant != ETAT_ATTENTE_DELETE) {
        etatCourant = ETAT_ATTENTE_DELETE;
        modePaletteActif = true;
        try { bus.sendMsg("Palette ModeSuppression"); } catch (IvyException e) {}
      }
    }
    // 5. CAS MODIFIER COULEUR
    else if (action.equals("CHANGE_COLOR")) {
      if (!couleur.equals("none")) {
        if (etatCourant != ETAT_ATTENTE_COLOR) {
          etatCourant = ETAT_ATTENTE_COLOR;
          modePaletteActif = true;
          try { bus.sendMsg("Palette ModeCouleur couleur=" + couleur); } catch (IvyException e) {}
        }
      } else {
        etatCourant = ETAT_ATTENTE_INFO;
      }
    }
  }

  void traiterClicPalette(int clicX, int clicY, String couleurObjet, String typeObjet) {
    // 1. Si on attend spécifiquement une désignation "de cette couleur"
    if (etatCourant == ETAT_ATTENTE_COULEUR_DESIGNEE ||
        (couleurRequise && (!positionRequise || !positionAvantCouleur || (x != -1 && y != -1)))) {
      if (!couleurObjet.equals("NONE")) {
        couleur = couleurObjet;
        couleurRequise = false;
        derniereCouleurCliquee = "NONE";
        modPointage = true;
        println("--- COULEUR DÉSIGNÉE CAPTURÉE : " + couleur + " ---");
        mettreAJourEtat();
      } else {
        println("--- INFO : Cliquez sur une forme existante pour copier sa couleur ---");
      }
      return;
    }

    // 2. Mémorisation du clic spatial (valable 5s) + couleur éventuelle sous le curseur
    if (etatCourant == ETAT_INIT || etatCourant == ETAT_ATTENTE_INFO || etatCourant == ETAT_ATTENTE_CLIC) {
      x = clicX;
      y = clicY;
      tempsClic = millis();
      modPointage = true;
      if (!couleurObjet.equals("NONE")) {
        derniereCouleurCliquee = couleurObjet;
        tempsClicCouleur = millis();
      }
      println("\n--- CLIC REÇU : X=" + x + " Y=" + y + " (Objet=" + typeObjet + ", Couleur=" + couleurObjet + ", Valide 5s) ---");
      mettreAJourEtat();
    }
  }

  void envoyerCreation(int posX, int posY) {
    try {
      String c = couleur.equals("none") ? "GRAY" : couleur;
      String ordre = "Palette CreerObjet type=" + forme + " x=" + posX + " y=" + posY + " couleur=" + c;
      bus.sendMsg(ordre);
      println(">>> ORDRE MULTIMODAL ENVOYÉ (" + nbModalites() + " modalités) : " + ordre);
    } catch (IvyException e) {
      println("Erreur Ivy : " + e.getMessage());
    }
    reinitialiser();
  }

  // =========================================================
  // INTERFACE DU DASHBOARD (AVEC RETOUR CAMÉRA EN DIRECT)
  // =========================================================
  void dessinerInterface() {
    color cardBg = color(45, 52, 64);
    color textLight = color(240);
    color textMuted = color(165);
    color blueAccent = color(66, 165, 245);
    color greenAccent = color(76, 175, 80);

    // --- 1. HAUT-GAUCHE : COMMANDES VOCALES ---
    fill(cardBg); noStroke(); rect(20, 70, 345, 240, 14);
    dessinerIconeMicro(42, 95, blueAccent);
    fill(blueAccent); textSize(16); textAlign(LEFT);
    text("1. COMMANDES VOCALES", 60, 101);

    fill(textLight); textSize(13);
    text("• Créer : \"Créer [forme] [couleur] (ici)\"", 35, 132);
    text("• Copier couleur : \"... de cette couleur\"", 35, 156);
    text("• Déplacer : \"Déplacer ce [forme] [couleur] ici\"", 35, 180);
    text("• Supprimer / Peindre : \"Supprimer\", \"Modifier...\"", 35, 204);
    fill(textMuted); textSize(12);
    text("Couleurs : Rouge, Vert, Bleu, Jaune, Orange, Noir...", 35, 242);
    text("Astuce : Geste ($1/Caméra) + \"Créer ici\" + Clic !", 35, 268);

    // --- 2. HAUT-MILIEU : GESTES SOURIS ($1) ---
    fill(cardBg); rect(385, 70, 345, 240, 14);
    dessinerIconeCrayon(407, 95, blueAccent);
    fill(blueAccent); textSize(16);
    text("2. GESTES SOURIS ($1)", 425, 101);

    fill(textLight); textSize(13);
    text("Tracez une forme dans OneDollar :", 400, 135);

    noFill(); stroke(textLight); strokeWeight(2);
    rect(405, 160, 36, 36);
    ellipse(498, 178, 38, 38);
    triangle(578, 160, 558, 196, 598, 196);
    quad(665, 158, 645, 178, 665, 198, 685, 178);
    noStroke();

    fill(textMuted); textSize(12); textAlign(CENTER);
    text("Carré", 423, 218);
    text("Cercle", 498, 218);
    text("Triangle", 578, 218);
    text("Losange", 665, 218);
    textAlign(LEFT);
    fill(textLight); textSize(13);
    text("La forme tracée est stockée dans", 400, 252);
    text("les Slots en attente de \"Créer\".", 400, 274);

    // --- 3. HAUT-DROITE : CAMÉRA TEMPS RÉEL (DOIGTS) ---
    fill(cardBg); rect(750, 70, 350, 240, 14);
    dessinerIconeCamera(772, 95, blueAccent);
    fill(blueAccent); textSize(16);
    text("3. CAMÉRA (GESTES MAINS)", 795, 101);

    if (camFrame != null && millis() - lastCamTime < 3000) {
      image(camFrame, 765, 112, 320, 172);
    } else {
      fill(30, 35, 45);
      rect(765, 112, 320, 172, 8);
      fill(130); textSize(13); textAlign(CENTER);
      text("Caméra non connectée", 925, 190);
      textSize(11); fill(100);
      text("(Lancez camera_gesture.py)", 925, 210);
      textAlign(LEFT);
    }
    fill(textMuted); textSize(11); textAlign(CENTER);
    text("1:Carré  |  2:Cercle  |  3:Triangle  |  4:Losange", 925, 300);
    textAlign(LEFT);

    // --- 4. BAS-GAUCHE : MÉMOIRE (SLOTS) ---
    fill(cardBg); rect(20, 330, 520, 240, 14);
    dessinerIconeMemoire(42, 355, greenAccent);
    fill(greenAccent); textSize(17);
    text("MÉMOIRE DE FUSION (SLOTS)", 62, 362);

    // Badges de modalités actives
    dessinerBadgeModalite("Voix", modVoix, 330, 344);
    dessinerBadgeModalite("Geste", modGeste, 392, 344);
    dessinerBadgeModalite("Clic", modPointage, 462, 344);

    textSize(14);
    dessinerSlot("Action", traduireAction(action), !action.equals("none"), 40, 405);
    dessinerSlot("Forme", traduireForme(forme), !forme.equals("none"), 40, 445);

    String texteCouleur = couleurRequise ? "Attente clic forme..." : couleur;
    boolean coulActive = couleurRequise || !couleur.equals("none");
    dessinerSlot("Couleur", texteCouleur, coulActive, 40, 485);

    String textePos = "Non définie";
    boolean posActive = false;
    if (x != -1) {
      int restant = max(0, (DUREE_VALIDITE_CLIC - (millis() - (int)tempsClic)) / 1000 + 1);
      textePos = x + ", " + y + " (" + restant + "s)";
      posActive = true;
    } else if (positionRequise) {
      textePos = "Attente clic palette...";
      posActive = true;
    }
    dessinerSlot("Position", textePos, posActive, 40, 525);

    // --- 5. BAS-DROITE : FEEDBACK & TIMER ---
    fill(cardBg); rect(560, 330, 540, 240, 14);
    dessinerFeedbackActif(830, 365);
  }

  void dessinerBadgeModalite(String label, boolean actif, int px, int py) {
    fill(actif ? color(76, 175, 80) : color(60, 68, 82));
    rect(px, py, 56, 22, 11);
    fill(actif ? 255 : 130);
    textSize(11);
    textAlign(CENTER, CENTER);
    text(label, px + 28, py + 11);
    textAlign(LEFT, BASELINE);
  }

  void dessinerFeedbackActif(int centerX, int topY) {
    if (etatCourant == ETAT_ATTENTE_INFO && !forme.equals("none") && action.equals("none")) {
      afficherTexteFeedback("FORME EN ATTENTE", "Dites \"Créer\" (ou \"Créer en rouge ici\")", "pour placer votre " + traduireForme(forme), color(66, 165, 245), centerX);
      dessinerFormeVibrante(centerX, 495);
    }
    else if (etatCourant == ETAT_ATTENTE_INFO && forme.equals("none") && action.equals("CREATE")) {
      afficherTexteFeedback("QUELLE FORME ?", "Montrez 1 à 4 doigts à la caméra, tracez sur $1", "ou dites son nom + pointez sur la Palette", color(66, 165, 245), centerX);
    }
    else if (etatCourant == ETAT_ATTENTE_INFO && action.equals("CHANGE_COLOR")) {
      afficherTexteFeedback("QUELLE COULEUR ?", "Dites une couleur (ex: \"Bleu\", \"Rouge\")", "pour passer en mode peinture", color(66, 165, 245), centerX);
    }
    else if (etatCourant == ETAT_ATTENTE_COULEUR_DESIGNEE) {
      afficherTexteFeedback("DE CETTE COULEUR", "Cliquez sur une forme existante dans la Palette", "pour copier sa couleur sur votre " + traduireForme(forme), color(186, 104, 200), centerX);
      dessinerFormeVibrante(centerX, 495);
    }
    else if (etatCourant == ETAT_ATTENTE_CLIC && !forme.equals("none") && !positionRequise && nbModalites() < 2) {
      afficherTexteFeedback("CONTRAINTE MULTIMODALE", "Commande vocale seule : cliquez sur la Palette", "ou faites un geste ($1 / caméra) pour valider", color(255, 193, 7), centerX);
      dessinerFormeVibrante(centerX, 495);
    }
    else if (etatCourant == ETAT_ATTENTE_CLIC && !forme.equals("none")) {
      afficherTexteFeedback("CLIQUEZ SUR LA PALETTE", "Cliquez à l'endroit voulu pour poser", "votre " + traduireForme(forme), color(255, 193, 7), centerX);
      dessinerFormeVibrante(centerX, 495);
    }
    else if (etatCourant == ETAT_ATTENTE_SELECTION_MOVE) {
      String precision = "";
      if (!forme.equals("none")) precision += traduireForme(forme) + " ";
      if (!couleur.equals("none")) precision += couleur;
      String sousTitre = precision.trim().isEmpty() ? "Cliquez sur une forme dans la Palette" : "Cliquez sur : " + precision.trim();
      afficherTexteFeedback("MODE DÉPLACEMENT (1/2)", sousTitre, "pour la sélectionner", color(255, 152, 0), centerX);
    }
    else if (etatCourant == ETAT_ATTENTE_DESTINATION_MOVE) {
      afficherTexteFeedback("MODE DÉPLACEMENT (2/2)", "Cliquez sur la nouvelle position", "dans la Palette pour la déposer", color(76, 175, 80), centerX);
      dessinerFormeVibrante(centerX, 495);
    }
    else if (etatCourant == ETAT_ATTENTE_DELETE) {
      afficherTexteFeedback("MODE SUPPRESSION", "Cliquez sur une forme dans la Palette", "pour la détruire immédiatement", color(244, 67, 54), centerX);
    }
    else if (etatCourant == ETAT_ATTENTE_COLOR) {
      afficherTexteFeedback("MODE PEINTURE (" + couleur + ")", "Cliquez sur une forme dans la Palette", "pour lui appliquer cette couleur", color(33, 150, 243), centerX);
    }
    else {
      fill(160); textSize(16); textAlign(CENTER);
      text("Système prêt - En écoute...", centerX, 435);
      textSize(13); fill(120);
      text("Voix (SRA5)  •  Geste ($1)  •  Caméra (Doigts)  •  Souris (Palette)", centerX, 460);
      textAlign(LEFT);
    }

    // --- JAUGE TEMPORELLE DU CLIC MÉMORISÉ ---
    if (x != -1) {
      int ecoule = millis() - (int)tempsClic;
      int restant = DUREE_VALIDITE_CLIC - ecoule;
      if (restant > 0) {
        float ratio = constrain((float)restant / DUREE_VALIDITE_CLIC, 0, 1);

        fill(30, 35, 45);
        rect(centerX - 180, 535, 360, 12, 6);

        if (ratio > 0.5) fill(76, 175, 80);
        else if (ratio > 0.25) fill(255, 193, 7);
        else fill(244, 67, 54);

        rect(centerX - 180, 535, 360 * ratio, 12, 6);

        fill(220); textSize(12); textAlign(CENTER);
        text("Pointage (" + x + ", " + y + ") actif pendant " + nf(restant / 1000.0, 1, 1) + "s", centerX, 562);
        textAlign(LEFT);
      }
    }
  }

  // --- ICÔNES VECTORIELLES ---
  void dessinerIconeMicro(int cx, int cy, color c) {
    noStroke(); fill(c);
    rect(cx - 4, cy - 10, 8, 13, 4);
    noFill(); stroke(c); strokeWeight(2);
    arc(cx, cy - 2, 14, 14, 0, PI);
    line(cx, cy + 5, cx, cy + 9);
    line(cx - 5, cy + 9, cx + 5, cy + 9);
    noStroke();
  }

  void dessinerIconeCrayon(int cx, int cy, color c) {
    pushMatrix(); translate(cx, cy); rotate(radians(45));
    noStroke(); fill(c);
    rect(-3, -10, 6, 14);
    triangle(-3, 4, 3, 4, 0, 9);
    popMatrix();
  }

  void dessinerIconeCamera(int cx, int cy, color c) {
    noStroke(); fill(c);
    rect(cx - 9, cy - 6, 14, 12, 3);
    triangle(cx + 5, cy, cx + 11, cy - 5, cx + 11, cy + 5);
  }

  void dessinerIconeMemoire(int cx, int cy, color c) {
    noFill(); stroke(c); strokeWeight(2);
    rect(cx - 7, cy - 7, 14, 14, 3);
    fill(c); noStroke();
    rect(cx - 3, cy - 3, 6, 6);
  }

  void afficherTexteFeedback(String titre, String l1, String l2, color c, int centerX) {
    fill(c, 40);
    rect(centerX - 220, 345, 440, 36, 8);
    fill(c); textSize(16); textAlign(CENTER);
    text(titre, centerX, 369);
    fill(240); textSize(14);
    text(l1, centerX, 405);
    fill(180); textSize(13);
    text(l2, centerX, 428);
    textAlign(LEFT);
  }

  void dessinerSlot(String nom, String valeur, boolean actif, int px, int py) {
    fill(190); textAlign(LEFT); text(nom + " :", px, py);
    if (actif) {
      fill(66, 165, 245);
      rect(px + 100, py - 16, textWidth(valeur) + 28, 24, 12);
      fill(255);
      text(valeur, px + 114, py + 1);
    } else {
      fill(60, 68, 82);
      rect(px + 100, py - 16, 80, 24, 12);
      fill(130);
      text("Vide", px + 124, py + 1);
    }
  }

  String traduireForme(String f) {
    if (f.equals("SQUARE")) return "CARRÉ";
    if (f.equals("RECTANGLE")) return "RECTANGLE";
    if (f.equals("CIRCLE")) return "CERCLE";
    if (f.equals("TRIANGLE")) return "TRIANGLE";
    if (f.equals("DIAMOND")) return "LOSANGE";
    return f;
  }

  String traduireAction(String a) {
    if (a.equals("CREATE")) return "CRÉER";
    if (a.equals("MOVE")) return "DÉPLACER";
    if (a.equals("DELETE")) return "SUPPRIMER";
    if (a.equals("CHANGE_COLOR")) return "COULEUR";
    return a;
  }

  void dessinerFormeVibrante(int cx, int cy) {
    pushMatrix(); translate(cx + random(-1.5, 1.5), cy + random(-1.5, 1.5));
    if (couleur.equals("RED")) fill(244, 67, 54);
    else if (couleur.equals("GREEN")) fill(76, 175, 80);
    else if (couleur.equals("BLUE")) fill(33, 150, 243);
    else if (couleur.equals("YELLOW")) fill(255, 235, 59);
    else if (couleur.equals("ORANGE")) fill(255, 152, 0);
    else if (couleur.equals("PURPLE")) fill(156, 39, 176);
    else if (couleur.equals("DARK")) fill(33, 33, 33);
    else fill(158, 158, 158);

    stroke(255, 120); strokeWeight(2); rectMode(CENTER);
    if (forme.equals("RECTANGLE")) rect(0, 0, 70, 44, 4);
    else if (forme.equals("SQUARE")) rect(0, 0, 52, 52, 4);
    else if (forme.equals("CIRCLE")) ellipse(0, 0, 56, 56);
    else if (forme.equals("TRIANGLE")) triangle(-28, 24, 0, -24, 28, 24);
    else if (forme.equals("DIAMOND")) quad(0, -30, 24, 0, 0, 30, -24, 0);
    noStroke(); rectMode(CORNER); popMatrix();
  }
}

// =========================================================
// 2. PROGRAMME PRINCIPAL ET RÉCEPTION VIDÉO UDP
// =========================================================
Ivy bus;
CommandeMultimodale cmd;

final float SEUIL_CONFIANCE_VOIX = 0.55;

volatile PImage camFrame = null;
volatile long lastCamTime = 0;
DatagramSocket videoSocket;

boolean contientMot(String phraseNormalisee, String mot) {
  return (" " + phraseNormalisee + " ").contains(" " + mot + " ");
}

float parserConfiance(String confStr) {
  if (confStr == null) return 1.0;
  try {
    return Float.parseFloat(confStr.replace(',', '.').replace("'", "").trim());
  } catch (Exception e) {
    return 1.0;
  }
}

void traiterMessageSra5Parsed(String payloadBrut, String confStr) {
  if (payloadBrut == null) return;
  String clean = payloadBrut.trim();
  if ((clean.startsWith("'") && clean.endsWith("'")) || (clean.startsWith("\"") && clean.endsWith("\""))) {
    if (clean.length() >= 2) clean = clean.substring(1, clean.length() - 1).trim();
  }
  if (clean.equals("")) return;

  if (clean.contains("action=") || clean.contains("form=") || clean.contains("color=") || clean.contains("localisation=")) {
    analyserCommandeSemantique(clean, confStr);
  } else {
    analyserCommandeVocale(clean, confStr);
  }
}

void analyserCommandeSemantique(String payload, String confStr) {
  float conf = parserConfiance(confStr);
  if (conf < SEUIL_CONFIANCE_VOIX) {
    println("--- VOIX IGNORÉE (Confiance " + nf(conf, 1, 2) + " < " + SEUIL_CONFIANCE_VOIX + ") : " + payload + " ---");
    return;
  }

  String actionVoc = "none";
  String formVoc = "none";
  String colorVoc = "none";
  String locVoc = "none";

  String[] tokens = splitTokens(payload, " \t");
  for (int i = 0; i < tokens.length; i++) {
    String tok = tokens[i];
    int eq = tok.indexOf('=');
    if (eq <= 0 || eq >= tok.length() - 1) continue;
    String k = tok.substring(0, eq).trim().toLowerCase();
    String v = tok.substring(eq + 1).trim();
    if (k.equals("action")) actionVoc = v;
    else if (k.equals("form") || k.equals("forme")) formVoc = v;
    else if (k.equals("color") || k.equals("couleur")) colorVoc = v;
    else if (k.equals("localisation") || k.equals("loc")) locVoc = v;
  }

  println("\n--- VOIX SÉMANTIQUE REÇUE (conf=" + nf(conf, 1, 2) + ") : " + payload + " ---");

  if (actionVoc.equalsIgnoreCase("CANCEL") || actionVoc.equalsIgnoreCase("QUIT")) {
    cmd.reinitialiser();
    try { bus.sendMsg("Palette AnnulerAction"); } catch (Exception e) {}
    return;
  }

  cmd.modVoix = true;

  if (!actionVoc.equalsIgnoreCase("none")) {
    if (actionVoc.equalsIgnoreCase("SWITCH")) cmd.action = "CHANGE_COLOR";
    else cmd.action = actionVoc.toUpperCase();
  }

  if (!formVoc.equalsIgnoreCase("none")) {
    String f = formVoc.toUpperCase();
    if (f.equals("CERCLE")) f = "CIRCLE";
    else if (f.equals("CARRE")) f = "SQUARE";
    else if (f.equals("LOSANGE")) f = "DIAMOND";
    cmd.forme = f;
  }

  boolean ditCetteCouleur = colorVoc.equalsIgnoreCase("THIS_COLOR");
  if (ditCetteCouleur) {
    cmd.couleurRequise = true;
    cmd.couleur = "none";
  } else if (!colorVoc.equalsIgnoreCase("none")) {
    cmd.couleur = colorVoc.toUpperCase();
    cmd.couleurRequise = false;
  }

  boolean ditIci = locVoc.equalsIgnoreCase("THERE");
  if (ditIci) {
    if (!cmd.positionRequise && cmd.couleurRequise && !ditCetteCouleur) {
      cmd.positionAvantCouleur = false;
    } else {
      cmd.positionAvantCouleur = true;
    }
    cmd.positionRequise = true;
  } else if (ditCetteCouleur && cmd.positionRequise) {
    cmd.positionAvantCouleur = true;
  }

  cmd.mettreAJourEtat();
}

void analyserCommandeVocale(String phraseBrute, String confStr) {
  float conf = parserConfiance(confStr);

  if (conf < SEUIL_CONFIANCE_VOIX) {
    println("--- VOIX IGNORÉE (Confiance " + nf(conf, 1, 2) + " < " + SEUIL_CONFIANCE_VOIX + ") : " + phraseBrute + " ---");
    return;
  }

  String phrase = phraseBrute.toLowerCase().replace("'", " ").replace(",", " ").replace(".", " ").trim();
  while (phrase.contains("  ")) phrase = phrase.replace("  ", " ");
  println("\n--- VOIX REÇUE (conf=" + nf(conf, 1, 2) + ") : " + phrase + " ---");

  // Annulation / Réinitialisation vocale
  if (contientMot(phrase, "annuler") || contientMot(phrase, "quitter") || contientMot(phrase, "arrêter") || contientMot(phrase, "arreter")) {
    cmd.reinitialiser();
    try { bus.sendMsg("Palette AnnulerAction"); } catch (Exception e) {}
    return;
  }

  cmd.modVoix = true;

  // 1. Action
  if (contientMot(phrase, "créer") || contientMot(phrase, "creer") || contientMot(phrase, "dessiner") || contientMot(phrase, "tracer") || contientMot(phrase, "ajouter")) {
    cmd.action = "CREATE";
  } else if (contientMot(phrase, "supprimer") || contientMot(phrase, "effacer") || contientMot(phrase, "détruire") || contientMot(phrase, "detruire")) {
    cmd.action = "DELETE";
  } else if (contientMot(phrase, "déplacer") || contientMot(phrase, "deplacer") || contientMot(phrase, "bouger")) {
    cmd.action = "MOVE";
  } else if (contientMot(phrase, "modifier") || contientMot(phrase, "changer") || contientMot(phrase, "colorier") || contientMot(phrase, "peindre")) {
    cmd.action = "CHANGE_COLOR";
  }

  // 2. Forme
  if (contientMot(phrase, "rectangle")) cmd.forme = "RECTANGLE";
  else if (contientMot(phrase, "cercle") || contientMot(phrase, "rond") || contientMot(phrase, "ellipse")) cmd.forme = "CIRCLE";
  else if (contientMot(phrase, "triangle")) cmd.forme = "TRIANGLE";
  else if (contientMot(phrase, "losange")) cmd.forme = "DIAMOND";
  else if (contientMot(phrase, "carré") || contientMot(phrase, "carre")) cmd.forme = "SQUARE";

  // 3. Couleur explicite OU désignation "de cette couleur"
  int idxCetteCouleur = phrase.indexOf("cette couleur");
  if (idxCetteCouleur != -1) {
    cmd.couleurRequise = true;
    cmd.couleur = "none";
  } else {
    if (contientMot(phrase, "rouge")) { cmd.couleur = "RED"; cmd.couleurRequise = false; }
    else if (contientMot(phrase, "vert")) { cmd.couleur = "GREEN"; cmd.couleurRequise = false; }
    else if (contientMot(phrase, "bleu")) { cmd.couleur = "BLUE"; cmd.couleurRequise = false; }
    else if (contientMot(phrase, "jaune")) { cmd.couleur = "YELLOW"; cmd.couleurRequise = false; }
    else if (contientMot(phrase, "noir")) { cmd.couleur = "DARK"; cmd.couleurRequise = false; }
    else if (contientMot(phrase, "orange")) { cmd.couleur = "ORANGE"; cmd.couleurRequise = false; }
    else if (contientMot(phrase, "violet") || contientMot(phrase, "mauve")) { cmd.couleur = "PURPLE"; cmd.couleurRequise = false; }
  }

  // 4. Désignation spatiale ("ici", "là", "à cet endroit") et ordre relatif avec "de cette couleur"
  int idxIci = -1;
  if (contientMot(phrase, "ici")) idxIci = phrase.indexOf("ici");
  else if (contientMot(phrase, "là")) idxIci = phrase.indexOf("là");
  else if (phrase.contains("cet endroit")) idxIci = phrase.indexOf("cet endroit");

  if (idxIci != -1) {
    if (!cmd.positionRequise && cmd.couleurRequise && idxCetteCouleur == -1) {
      // "de cette couleur" avait été dit dans un énoncé précédent, "ici" arrive après
      cmd.positionAvantCouleur = false;
    } else if (idxCetteCouleur != -1) {
      cmd.positionAvantCouleur = (idxIci < idxCetteCouleur);
    } else {
      cmd.positionAvantCouleur = true;
    }
    cmd.positionRequise = true;
  } else if (idxCetteCouleur != -1 && cmd.positionRequise) {
    // "ici" avait été dit dans un énoncé précédent, "de cette couleur" arrive après
    cmd.positionAvantCouleur = true;
  }

  cmd.mettreAJourEtat();
}

void setup() {
  size(1120, 600);
  surface.setTitle("Tableau de Bord - Moteur de Fusion Multimodale");
  cmd = new CommandeMultimodale();

  // Lancement du récepteur vidéo UDP en arrière-plan (Port 5005)
  lancerServeurVideoUDP();

  try {
    bus = new Ivy("MoteurFusion", "Moteur prêt", null);
    bus.start("127.255.255.255:2010");

    // --- A1. ÉCOUTE DE LA VOIX RÉELLE (SRA5 -p off) ---
    bus.bindMsg("^sra5 Text=(.*) Confidence=([^ ]+)", new IvyMessageListener() {
      public void receive(IvyClient client, String[] args) {
        analyserCommandeVocale(args[0], args[1]);
      }
    });

    // --- A2. ÉCOUTE DE SRA5 (-p on) ET DU SIMULATEUR VOCAL (simu.pde) ---
    bus.bindMsg("^sra5 Parsed=(.*) Confidence=([^ ]+)", new IvyMessageListener() {
      public void receive(IvyClient client, String[] args) {
        traiterMessageSra5Parsed(args[0], args[1]);
      }
    });

    // --- B. ÉCOUTE DES GESTES ($1 ET CAMÉRA PYTHON) ---
    bus.bindMsg("^OneDollarIvy Template=([^ ]+) Confidence=(.*)", new IvyMessageListener() {
      public void receive(IvyClient client, String[] args) {
        String geste = args[0].trim();
        println("\n--- GESTE REÇU : " + geste + " ---");
        cmd.modGeste = true;

        if (geste.equalsIgnoreCase("deplacer") || geste.equalsIgnoreCase("move") || geste.equalsIgnoreCase("fleche")) {
          cmd.action = "MOVE";
        } else if (geste.equalsIgnoreCase("supprimer") || geste.equalsIgnoreCase("delete")) {
          cmd.action = "DELETE";
        } else if (geste.equalsIgnoreCase("rectangle") || geste.equalsIgnoreCase("rect")) {
          cmd.forme = "RECTANGLE";
        } else if (geste.equalsIgnoreCase("circle") || geste.equalsIgnoreCase("cercle")) {
          cmd.forme = "CIRCLE";
        } else if (geste.equalsIgnoreCase("triangle")) {
          cmd.forme = "TRIANGLE";
        } else if (geste.equalsIgnoreCase("diamond") || geste.equalsIgnoreCase("losange")) {
          cmd.forme = "DIAMOND";
        } else if (geste.equalsIgnoreCase("square") || geste.equalsIgnoreCase("carre")) {
          cmd.forme = "SQUARE";
        }

        cmd.mettreAJourEtat();
      }
    });

    // --- C. RETOURS D'ACTIONS DE LA PALETTE ---
    bus.bindMsg("^Palette FormeSelectionnee type=(.*) couleur=(.*)", new IvyMessageListener() {
      public void receive(IvyClient client, String[] args) {
        cmd.forme = args[0].trim();
        cmd.couleur = args[1].trim();
        cmd.modPointage = true;
        cmd.etatCourant = cmd.ETAT_ATTENTE_DESTINATION_MOVE;
      }
    });

    bus.bindMsg("^Palette ActionTerminee", new IvyMessageListener() {
      public void receive(IvyClient client, String[] args) {
        cmd.reinitialiser();
      }
    });

    // --- D. ÉCOUTE DES CLICS SOURIS SUR LA PALETTE ---
    bus.bindMsg("^Palette MouseClicked x=([0-9]+) y=([0-9]+) couleur=([^ ]+) type=([^ ]+)", new IvyMessageListener() {
      public void receive(IvyClient client, String[] args) {
        cmd.traiterClicPalette(int(args[0]), int(args[1]), args[2].trim(), args[3].trim());
      }
    });

    bus.bindMsg("^Palette MouseClicked x=([0-9]+) y=([0-9]+)$", new IvyMessageListener() {
      public void receive(IvyClient client, String[] args) {
        cmd.traiterClicPalette(int(args[0]), int(args[1]), "NONE", "NONE");
      }
    });

  } catch (IvyException ie) {
    println("Erreur Ivy : " + ie.getMessage());
  }
}

// Thread dédié à la réception des images JPEG envoyées par camera_gesture.py
void lancerServeurVideoUDP() {
  Thread t = new Thread(new Runnable() {
    public void run() {
      try {
        videoSocket = new DatagramSocket(5005);
        byte[] buffer = new byte[65507];
        while (true) {
          DatagramPacket packet = new DatagramPacket(buffer, buffer.length);
          videoSocket.receive(packet);
          ByteArrayInputStream bais = new ByteArrayInputStream(packet.getData(), 0, packet.getLength());
          BufferedImage bimg = ImageIO.read(bais);
          if (bimg != null) {
            PImage img = new PImage(bimg.getWidth(), bimg.getHeight(), RGB);
            bimg.getRGB(0, 0, img.width, img.height, img.pixels, 0, img.width);
            img.updatePixels();
            camFrame = img;
            lastCamTime = millis();
          }
        }
      } catch (Exception e) {
        println("Info Serveur Vidéo UDP : " + e.getMessage());
      }
    }
  });
  t.setDaemon(true);
  t.start();
}

void draw() {
  background(28, 32, 42);

  cmd.verifierTimeoutClic();

  fill(255); textSize(22); textAlign(CENTER);
  text("MOTEUR DE FUSION MULTIMODALE", width/2, 34);
  textSize(13); fill(165);
  text("Combinez la Voix, le Geste ($1), la Caméra (Doigts) et le Pointage Souris", width/2, 54);
  textAlign(LEFT);

  cmd.dessinerInterface();

  fill(120); textSize(12); textAlign(CENTER);
  text("Appuyez sur la touche 'R' (ou dites \"Annuler\") pour réinitialiser l'action en cours", width/2, 590);
  textAlign(LEFT);
}

void keyPressed() {
  if (key == 'r' || key == 'R') {
    cmd.reinitialiser();
    try { bus.sendMsg("Palette AnnulerAction"); } catch (Exception e) {}
    println("--- AUTOMATE RÉINITIALISÉ ---");
  }
}
