// =========================================================================
// TUTORIEL INTERACTIF DE PREMIERE UTILISATION AVEC DEMONSTRATIONS ANIMEES
// =========================================================================

boolean showTutorial = false;
boolean tutorialCompleted = false;
int tutorialStep = 0;
final int TUTORIAL_TOTAL_STEPS = 6;
int tutorialStepStartMs = 0;

// Boutons du tutoriel
float tutPrevX, tutPrevY, tutPrevW, tutPrevH;
float tutNextX, tutNextY, tutNextW, tutNextH;
float tutSkipX, tutSkipY, tutSkipW, tutSkipH;
float tutModalX, tutModalY, tutModalW, tutModalH;

void openTutorial() {
  showTutorial = true;
  tutorialStep = 0;
  tutorialStepStartMs = millis();
  activeDropdownMenu = -1;
}

void closeTutorial(boolean markDone) {
  showTutorial = false;
  if (markDone && !tutorialCompleted) {
    tutorialCompleted = true;
    saveUserPreferences();
  }
}

void drawTutorialOverlay() {
  // Voile sombre derriere la modale
  noStroke();
  fill(15, 23, 42, 175);
  rect(0, 0, width, height);

  tutModalW = min(900, width - 70);
  tutModalH = min(610, height - 64);
  tutModalX = (width - tutModalW) * 0.5;
  tutModalY = (height - tutModalH) * 0.5;

  // Ombre
  fill(0, 0, 0, 70);
  rect(tutModalX - 4, tutModalY + 10, tutModalW + 8, tutModalH + 4, 24);

  // Corps de la carte
  fill(255);
  stroke(203, 213, 225);
  strokeWeight(1.5);
  rect(tutModalX, tutModalY, tutModalW, tutModalH, 22);
  noStroke();

  // En-tete
  fill(248, 250, 252);
  rect(tutModalX, tutModalY, tutModalW, 64, 22, 22, 0, 0);
  stroke(226, 232, 240);
  strokeWeight(1);
  line(tutModalX, tutModalY + 64, tutModalX + tutModalW, tutModalY + 64);
  noStroke();

  // Barre de progression en haut
  float progW = tutModalW * ((tutorialStep + 1.0) / TUTORIAL_TOTAL_STEPS);
  fill(37, 99, 235);
  rect(tutModalX, tutModalY, progW, 5, 22, 0, 0, 0);

  String[] titles = {
    "1. Bienvenue — Le principe de Fusion Multimodale",
    "2. Gestes 2D ($1) — Dessinez dans n'importe quel sens !",
    "3. Voix (SRA5) & Mode Sans Micro intégré (Debug)",
    "4. Gestes Caméra 3D — Montrez 1 à 4 doigts",
    "5. Pointage (5s) & Copie « de cette couleur »",
    "6. Déplacer avec désambiguïsation, Peindre & Raccourcis"
  };

  textAlign(LEFT, CENTER);
  fill(37, 99, 235);
  textSize(12);
  text("TUTORIEL INTERACTIF  •  ÉTAPE " + (tutorialStep + 1) + " / " + TUTORIAL_TOTAL_STEPS, tutModalX + 26, tutModalY + 22);
  fill(15, 23, 42);
  textSize(20);
  text(titles[tutorialStep], tutModalX + 26, tutModalY + 46);

  // Bouton Passer en haut a droite
  tutSkipW = 110;
  tutSkipH = 30;
  tutSkipX = tutModalX + tutModalW - tutSkipW - 22;
  tutSkipY = tutModalY + 18;
  boolean hoverSkip = pointInRect(mouseX, mouseY, tutSkipX, tutSkipY, tutSkipW, tutSkipH);
  fill(hoverSkip ? color(226, 232, 240) : color(241, 245, 249));
  rect(tutSkipX, tutSkipY, tutSkipW, tutSkipH, 15);
  fill(71, 85, 105);
  textAlign(CENTER, CENTER);
  textSize(12);
  text("Passer  ×", tutSkipX + tutSkipW * 0.5, tutSkipY + tutSkipH * 0.5);

  // Zone de demonstration animee (60 FPS)
  float demoX = tutModalX + 28;
  float demoY = tutModalY + 80;
  float demoW = tutModalW - 56;
  float demoH = tutModalH - 256;

  drawTutorialDemoCanvas(tutorialStep, demoX, demoY, demoW, demoH);

  // Zone d'explications textuelles concises
  float txtY = demoY + demoH + 22;
  drawTutorialStepText(tutorialStep, demoX, txtY, demoW);

  // Pied de page (Navigation)
  float footY = tutModalY + tutModalH - 66;
  stroke(226, 232, 240);
  strokeWeight(1);
  line(tutModalX, footY, tutModalX + tutModalW, footY);
  noStroke();

  // Bouton Precedent
  tutPrevW = 140;
  tutPrevH = 40;
  tutPrevX = tutModalX + 26;
  tutPrevY = footY + 13;
  if (tutorialStep > 0) {
    boolean hoverPrev = pointInRect(mouseX, mouseY, tutPrevX, tutPrevY, tutPrevW, tutPrevH);
    fill(hoverPrev ? color(226, 232, 240) : color(241, 245, 249));
    rect(tutPrevX, tutPrevY, tutPrevW, tutPrevH, 10);
    fill(30, 41, 59);
    textAlign(CENTER, CENTER);
    textSize(14);
    text("← Précédent", tutPrevX + tutPrevW * 0.5, tutPrevY + tutPrevH * 0.5);
  }

  // Points de navigation cliquables au centre
  float dotSpacing = 22;
  float dotsStartX = tutModalX + tutModalW * 0.5 - ((TUTORIAL_TOTAL_STEPS - 1) * dotSpacing) * 0.5;
  float dotsY = footY + 33;
  for (int i = 0; i < TUTORIAL_TOTAL_STEPS; i++) {
    float dx = dotsStartX + i * dotSpacing;
    boolean active = (i == tutorialStep);
    fill(active ? color(37, 99, 235) : color(203, 213, 225));
    ellipse(dx, dotsY, active ? 12 : 8, active ? 12 : 8);
  }

  // Bouton Suivant / Terminer
  tutNextW = 185;
  tutNextH = 40;
  tutNextX = tutModalX + tutModalW - tutNextW - 26;
  tutNextY = footY + 13;
  boolean hoverNext = pointInRect(mouseX, mouseY, tutNextX, tutNextY, tutNextW, tutNextH);
  boolean isLast = (tutorialStep == TUTORIAL_TOTAL_STEPS - 1);
  fill(isLast ? (hoverNext ? color(5, 150, 105) : color(16, 185, 129))
              : (hoverNext ? color(29, 78, 216) : color(37, 99, 235)));
  rect(tutNextX, tutNextY, tutNextW, tutNextH, 10);
  fill(255);
  textAlign(CENTER, CENTER);
  textSize(14.5);
  text(isLast ? "C'est parti ! ✓" : "Suivant →", tutNextX + tutNextW * 0.5, tutNextY + tutNextH * 0.5);
  textAlign(LEFT, BASELINE);
}

void drawTutorialDemoCanvas(int step, float x, float y, float w, float h) {
  // Fond feuille a carreaux encadre net
  drawGraphPaperBackground(x, y, w, h, false);
  noFill();
  stroke(196, 215, 238);
  strokeWeight(1.5);
  rect(x, y, w, h);
  noStroke();

  float elapsed = (millis() - tutorialStepStartMs) / 1000.0;

  if (step == 0) {
    // DEMO 1 : Fusion de 3 modalites vers la Palette
    float cycle = (elapsed % 5.0) / 5.0;
    float leftX = x + w * 0.17;
    float midX = x + w * 0.48;
    float rightX = x + w * 0.80;
    float cy = y + h * 0.5;

    String[] mods = { "VOIX : \"Créer rouge ici\"", "GESTE : Cercle", "CLIC : (x, y)" };
    color[] mCols = { color(59, 130, 246), color(16, 185, 129), color(249, 115, 22) };
    float[] ys = { cy - 76, cy, cy + 76 };

    for (int i = 0; i < 3; i++) {
      // Ligne vers le centre
      stroke(190, 206, 226);
      strokeWeight(2);
      line(leftX + 95, ys[i], midX - 60, cy);
      noStroke();

      // Paquet anime circulant vers le moteur de fusion
      float p = constrain((cycle - i * 0.14) / 0.35, 0, 1);
      if (p > 0 && p < 1) {
        float px = lerp(leftX + 95, midX - 60, p);
        float py = lerp(ys[i], cy, p);
        fill(mCols[i]);
        ellipse(px, py, 14, 14);
      }

      // Boite modalite
      fill(255);
      stroke(mCols[i]);
      strokeWeight(2);
      rect(leftX - 95, ys[i] - 22, 190, 44, 12);
      noStroke();
      fill(30, 41, 59);
      textAlign(CENTER, CENTER);
      textSize(12.5);
      text(mods[i], leftX, ys[i]);
    }

    // Boite centrale : Moteur de Fusion
    boolean ready = cycle > 0.62;
    fill(ready ? color(30, 41, 59) : color(51, 65, 85));
    rect(midX - 64, cy - 52, 128, 104, 16);
    fill(ready ? color(74, 222, 128) : color(147, 197, 253));
    textSize(13);
    text("FUSION IVY", midX, cy - 22);
    fill(240);
    textSize(11);
    text(cycle > 0.18 ? "Action: CRÉER" : "Action: ...", midX, cy + 2);
    text(cycle > 0.35 ? "Forme: CERCLE" : "Forme: ...", midX, cy + 18);
    text(cycle > 0.52 ? "Modalités: 3/3 ✓" : "Attente >= 2...", midX, cy + 35);

    // Fleche vers mini Palette
    stroke(ready ? color(16, 185, 129) : color(190, 206, 226));
    strokeWeight(2.5);
    line(midX + 64, cy, rightX - 78, cy);
    noStroke();

    // Mini Palette a droite
    fill(255);
    stroke(148, 163, 184);
    strokeWeight(1.5);
    rect(rightX - 78, cy - 78, 156, 156, 14);
    noStroke();
    fill(100, 116, 139);
    textSize(11);
    text("PALETTE", rightX, cy - 60);

    if (cycle > 0.66) {
      float sc = constrain((cycle - 0.66) / 0.16, 0, 1);
      float ease = 1.0 - pow(1.0 - sc, 3);
      fill(239, 68, 68);
      ellipse(rightX, cy + 8, 72 * ease, 72 * ease);
      fill(255);
      textSize(11);
      if (sc > 0.6) text("CRÉÉ !", rightX, cy + 8);
    }
  }
  else if (step == 1) {
    // DEMO 2 : Trace du carre dans LES DEUX SENS (horaire et anti-horaire) !
    float cycle = elapsed % 7.2;
    boolean ccw = (cycle >= 3.6);
    float localT = (cycle % 3.6) / 3.6; // 0..1

    float padX = x + w * 0.28;
    float padY = y + h * 0.5;
    float sqS = min(130, h * 0.52);

    // Mini zone $1
    fill(255);
    stroke(148, 163, 184);
    strokeWeight(1.5);
    rect(padX - 115, padY - 95, 230, 190, 14);
    noStroke();
    fill(71, 85, 105);
    textAlign(CENTER, CENTER);
    textSize(11.5);
    text(ccw ? "Sens ANTI-HORAIRE (depuis bas-droite)" : "Sens HORAIRE (depuis haut-gauche)", padX, padY - 76);

    // Sommets du carre selon le sens
    float half = sqS * 0.5;
    float[][] ptsCW = {
      { padX - half, padY - half + 10 },
      { padX + half, padY - half + 10 },
      { padX + half, padY + half + 10 },
      { padX - half, padY + half + 10 },
      { padX - half, padY - half + 10 }
    };
    float[][] ptsCCW = {
      { padX + half, padY + half + 10 },
      { padX + half, padY - half + 10 },
      { padX - half, padY - half + 10 },
      { padX - half, padY + half + 10 },
      { padX + half, padY + half + 10 }
    };
    float[][] path = ccw ? ptsCCW : ptsCW;

    float drawProg = constrain(localT / 0.68, 0, 1);
    float segFloat = drawProg * 4.0;
    int fullSegs = int(segFloat);
    float segFrac = segFloat - fullSegs;

    // Guide en pointilles
    stroke(220, 230, 242);
    strokeWeight(2);
    for (int i = 0; i < 4; i++) {
      line(path[i][0], path[i][1], path[i + 1][0], path[i + 1][1]);
    }

    // Trace bleu -> vert une fois reconnu
    boolean recognized = (localT >= 0.70);
    stroke(recognized ? color(16, 185, 129) : color(37, 99, 235));
    strokeWeight(4);
    for (int i = 0; i < min(fullSegs, 4); i++) {
      line(path[i][0], path[i][1], path[i + 1][0], path[i + 1][1]);
    }
    float curX = path[min(fullSegs, 4)][0];
    float curY = path[min(fullSegs, 4)][1];
    if (fullSegs < 4) {
      curX = lerp(path[fullSegs][0], path[fullSegs + 1][0], segFrac);
      curY = lerp(path[fullSegs][1], path[fullSegs + 1][1], segFrac);
      line(path[fullSegs][0], path[fullSegs][1], curX, curY);
    }
    noStroke();

    // Point de depart + curseur anime
    fill(249, 115, 22);
    ellipse(path[0][0], path[0][1], 10, 10);
    if (!recognized) {
      fill(37, 99, 235);
      ellipse(curX, curY, 14, 14);
      fill(255);
      ellipse(curX, curY, 6, 6);
    }

    // Resultat a droite
    float resX = x + w * 0.72;
    fill(30, 41, 59);
    rect(resX - 135, padY - 82, 270, 164, 16);
    fill(148, 163, 184);
    textSize(12);
    text("RECONNAISSANCE $1 OMNIDIRECTIONNELLE", resX, padY - 56);

    if (recognized) {
      fill(16, 185, 129);
      rect(resX - 95, padY - 26, 190, 42, 21);
      fill(255);
      textSize(16);
      text(ccw ? "CARRÉ  ✓  97%" : "CARRÉ  ✓  98%", resX, padY - 5);
    } else {
      fill(51, 65, 85);
      rect(resX - 95, padY - 26, 190, 42, 21);
      fill(147, 197, 253);
      textSize(14);
      text("Tracé en cours...", resX, padY - 5);
    }
    fill(203, 213, 225);
    textSize(12);
    text("Horaire, anti-horaire, depuis n'importe", resX, padY + 38);
    text("quel coin : Carré, Cercle, Triangle, Losange !", resX, padY + 56);
  }
  else if (step == 2) {
    // DEMO 3 : Voix SRA5 + Menu Debug Sans Micro
    float cycle = (elapsed % 5.0) / 5.0;
    float leftX = x + w * 0.27;
    float rightX = x + w * 0.72;
    float cy = y + h * 0.5;

    // Gauche : Avec micro
    fill(255);
    stroke(59, 130, 246);
    strokeWeight(1.6);
    rect(leftX - 140, cy - 86, 280, 172, 16);
    noStroke();
    fill(37, 99, 235);
    textAlign(CENTER, CENTER);
    textSize(13);
    text("AVEC MICROPHONE (SRA5)", leftX, cy - 62);

    // Ondes sonores animees
    for (int r = 0; r < 3; r++) {
      float p = (elapsed * 0.9 + r * 0.33) % 1.0;
      noFill();
      stroke(59, 130, 246, (1.0 - p) * 180);
      strokeWeight(2);
      ellipse(leftX, cy - 10, 34 + p * 60, 34 + p * 60);
    }
    noStroke();
    fill(37, 99, 235);
    ellipse(leftX, cy - 10, 42, 42);
    drawMicIcon(leftX, cy - 10, 1.1, color(255));

    fill(30, 41, 59);
    textSize(13);
    text("\"Créer un cercle rouge ici\"", leftX, cy + 52);

    // Milieu : OU
    fill(100, 116, 139);
    textSize(15);
    text("OU", x + w * 0.5, cy);

    // Droite : Sans micro -> Menu Debug
    fill(30, 41, 59);
    stroke(249, 115, 22);
    strokeWeight(1.8);
    rect(rightX - 155, cy - 86, 310, 172, 16);
    noStroke();
    fill(251, 146, 60);
    textSize(13);
    text("SANS MICRO : MENU DEBUG (TOUCHE D)", rightX, cy - 62);

    // Faux boutons du simulateur dont un s'illumine au clic anime
    String[] simBtns = { "Créer carré rouge ici", "Déplacer ce rectangle ici", "Supprimer cette forme" };
    int activeIdx = int(elapsed / 1.6) % 3;
    for (int i = 0; i < 3; i++) {
      boolean hi = (i == activeIdx && cycle > 0.15);
      fill(hi ? color(37, 99, 235) : color(51, 65, 85));
      rect(rightX - 125, cy - 36 + i * 38, 250, 30, 8);
      fill(255);
      textSize(12);
      text("Dire : \"" + simBtns[i] + "\"", rightX, cy - 21 + i * 38);
    }
  }
  else if (step == 3) {
    // DEMO 4 : Camera 3D (1 a 4 doigts)
    float cycle = elapsed % 8.0;
    int fingers = int(cycle / 2.0) + 1; // 1..4
    float holdProg = constrain(((cycle % 2.0) - 0.2) / 1.0, 0, 1);

    String[] names = { "", "CARRÉ", "CERCLE", "TRIANGLE", "LOSANGE" };
    int[] shapeIdx = { 0, 0, 2, 3, 4 };
    color[] cols = { color(0), color(59, 130, 246), color(239, 68, 68), color(34, 197, 94), color(249, 115, 22) };

    float leftX = x + w * 0.32;
    float rightX = x + w * 0.72;
    float cy = y + h * 0.5;

    // Cadre camera simule
    fill(24, 30, 42);
    rect(leftX - 140, cy - 92, 280, 184, 14);

    // Bandeau haut camera
    fill(holdProg >= 1.0 ? color(22, 163, 74) : color(37, 46, 62));
    rect(leftX - 140, cy - 92, 280, 32, 14, 14, 0, 0);
    fill(255);
    textAlign(CENTER, CENTER);
    textSize(12.5);
    text(holdProg >= 1.0 ? ("VALIDE : " + names[fingers] + " !") : (fingers + " DOIGT(S) : " + names[fingers]), leftX, cy - 76);

    // Main stylisee (paume + 4 doigts)
    fill(245, 208, 175);
    rect(leftX - 30, cy + 2, 60, 46, 12);
    for (int f = 0; f < 4; f++) {
      boolean up = (f < fingers);
      float fx = leftX - 24 + f * 16;
      float fh = up ? 44 : 14;
      fill(up ? color(250, 218, 188) : color(195, 160, 135));
      rect(fx - 5, cy + 6 - fh, 10, fh, 5);
      if (up) {
        fill(0, 220, 255);
        ellipse(fx, cy + 8 - fh, 7, 7);
      }
    }

    // Jauge de maintien 1.0s
    fill(51, 65, 85);
    rect(leftX - 115, cy + 64, 230, 12, 6);
    fill(34, 197, 94);
    rect(leftX - 115, cy + 64, 230 * holdProg, 12, 6);

    // Forme correspondante a droite
    fill(255);
    stroke(cols[fingers]);
    strokeWeight(2);
    rect(rightX - 105, cy - 80, 210, 160, 16);
    noStroke();
    pushMatrix();
    translate(rightX, cy - 10);
    scale(holdProg >= 1.0 ? 1.15 : 0.92);
    fill(cols[fingers]);
    drawShapeGeom(shapeIdx[fingers], 64);
    popMatrix();
    fill(30, 41, 59);
    textSize(14);
    text(fingers + " doigt" + (fingers > 1 ? "s" : "") + "  →  " + names[fingers], rightX, cy + 54);
  }
  else if (step == 4) {
    // DEMO 5 : Clic anticipe 5s + "De cette couleur"
    float cycle = (elapsed % 5.5) / 5.5;
    float cx = x + w * 0.5;
    float cy = y + h * 0.5;

    // Forme bleue existante a gauche
    float blueX = cx - 150;
    fill(59, 130, 246);
    rectMode(CENTER);
    rect(blueX, cy, 68, 68, 8);
    rectMode(CORNER);

    // Bulle vocale en haut
    fill(30, 41, 59);
    rect(cx - 210, y + 18, 420, 34, 17);
    fill(255);
    textAlign(CENTER, CENTER);
    textSize(13);
    text("Voix : \"Créer un triangle ici de cette couleur\"", cx, y + 35);

    // Etape 1 : clic position a droite
    float destX = cx + 145;
    if (cycle > 0.15) {
      float rip = constrain((cycle - 0.15) / 0.25, 0, 1);
      noFill();
      stroke(249, 115, 22, (1.0 - rip) * 220);
      strokeWeight(2.5);
      ellipse(destX, cy, 20 + rip * 70, 20 + rip * 70);
      noStroke();
      fill(249, 115, 22);
      ellipse(destX, cy, 10, 10);
      fill(100, 116, 139);
      textSize(11.5);
      text("1. Clic position (\"ici\")", destX, cy + 54);
    }

    // Etape 2 : clic sur le carre bleu pour copier la couleur
    if (cycle > 0.45) {
      float rip2 = constrain((cycle - 0.45) / 0.25, 0, 1);
      noFill();
      stroke(168, 85, 247, (1.0 - rip2) * 230);
      strokeWeight(3);
      ellipse(blueX, cy, 50 + rip2 * 60, 50 + rip2 * 60);
      noStroke();
      fill(126, 34, 206);
      textSize(11.5);
      text("2. Clic couleur copiée !", blueX, cy + 54);
    }

    // Etape 3 : apparition du triangle bleu a la position cliquee !
    if (cycle > 0.70) {
      float sc = constrain((cycle - 0.70) / 0.16, 0, 1);
      pushMatrix();
      translate(destX, cy);
      scale(sc);
      fill(59, 130, 246);
      triangle(0, -36, 38, 30, -38, 30);
      popMatrix();
    }

    // Barre 5s en bas
    float rem = max(0, 1.0 - cycle);
    fill(226, 232, 240);
    rect(cx - 140, y + h - 30, 280, 10, 5);
    fill(rem > 0.4 ? color(34, 197, 94) : color(249, 115, 22));
    rect(cx - 140, y + h - 30, 280 * rem, 10, 5);
  }
  else {
    // DEMO 6 : Deplacement avec desambiguisation sur formes superposees
    float cycle = (elapsed % 5.0) / 5.0;
    float cx = x + w * 0.5;
    float cy = y + h * 0.5 + 10;

    fill(30, 41, 59);
    rect(cx - 215, y + 18, 430, 34, 17);
    fill(255);
    textAlign(CENTER, CENTER);
    textSize(13);
    text("Voix : \"Déplacer ce carré rouge ici\" (Désambiguïsation)", cx, y + 35);

    // Carre bleu fixe (au-dessus au depart)
    float startX = cx - 140;
    float endX = cx + 155;

    // Position animee du carre rouge
    float moveT = constrain((cycle - 0.52) / 0.28, 0, 1);
    float ease = moveT * moveT * (3.0 - 2.0 * moveT);
    float redX = lerp(startX - 14, endX, ease);
    float redY = lerp(cy - 10, cy + 4, ease);

    // Carre rouge
    fill(239, 68, 68);
    if (cycle > 0.22 && cycle < 0.85) {
      stroke(250, 204, 21);
      strokeWeight(4);
    } else {
      noStroke();
    }
    rectMode(CENTER);
    rect(redX, redY, 64, 64, 8);
    noStroke();

    // Carre bleu (reste sur place)
    fill(59, 130, 246, 225);
    rect(startX + 16, cy + 12, 64, 64, 8);
    rectMode(CORNER);

    // Fleche de destination
    if (cycle > 0.35) {
      stroke(34, 197, 94);
      strokeWeight(2.5);
      line(startX + 55, cy, endX - 45, cy);
      noStroke();
      fill(34, 197, 94);
      triangle(endX - 45, cy - 6, endX - 45, cy + 6, endX - 33, cy);
      fill(22, 163, 74);
      textSize(11.5);
      text("Clic 2 : Destination", endX, cy + 56);
    }
    fill(71, 85, 105);
    textSize(11.5);
    text("Clic 1 : Sélectionne le ROUGE", startX, cy + 64);
  }
  textAlign(LEFT, BASELINE);
}

void drawTutorialStepText(int step, float x, float y, float w) {
  String[][] lines = {
    {
      "• Combinez librement Voix, Geste 2D ($1), Caméra (1–4 doigts) et Pointage Souris dans n'importe quel ordre.",
      "• Règle d'or : au moins 2 modalités sont requises (une commande vocale seule attend un clic ou un geste)."
    },
    {
      "• Dans la zone Geste 2D (en haut à droite), tracez un Carré, Cercle, Triangle ou Losange à la souris.",
      "• Nouveau moteur omnidirectionnel : le carré et toutes les formes fonctionnent dans TOUS les sens !"
    },
    {
      "• Avec un micro, SRA5 reconnaît vos phrases françaises automatiquement en arrière-plan.",
      "• Pas de microphone ? Ouvrez le menu Debug (ou appuyez sur la touche D) pour afficher le Simulateur Vocal."
    },
    {
      "• Devant votre webcam, maintenez 1 doigt (Carré), 2 (Cercle), 3 (Triangle) ou 4 (Losange) pendant 1 seconde.",
      "• Le retour vidéo MediaPipe s'affiche directement dans le panneau latéral droit."
    },
    {
      "• Un clic sur la Palette reste mémorisé pendant 5 secondes (vous pouvez cliquer AVANT ou APRÈS avoir parlé).",
      "• Dites « de cette couleur » puis cliquez sur une forme existante pour copier automatiquement sa couleur."
    },
    {
      "• « Déplacer ce carré rouge ici » filtre les formes superposées • « Modifier en bleu » peint • « Supprimer » efface.",
      "• Raccourcis utiles : [D] Mode sans micro (Debug)  •  [R] Annuler  •  [F11] Plein écran  •  [Aide] Revoir ce tuto."
    }
  };

  fill(30, 41, 59);
  textAlign(LEFT, TOP);
  textSize(14);
  text(lines[step][0], x + 4, y, w - 8, 42);
  fill(71, 85, 105);
  textSize(13.5);
  text(lines[step][1], x + 4, y + 44, w - 8, 42);
  textAlign(LEFT, BASELINE);
}

void handleTutorialClick(float mx, float my) {
  // Passer
  if (pointInRect(mx, my, tutSkipX, tutSkipY, tutSkipW, tutSkipH)) {
    closeTutorial(true);
    return;
  }
  // Precedent
  if (tutorialStep > 0 && pointInRect(mx, my, tutPrevX, tutPrevY, tutPrevW, tutPrevH)) {
    tutorialStep--;
    tutorialStepStartMs = millis();
    return;
  }
  // Suivant / Fin
  if (pointInRect(mx, my, tutNextX, tutNextY, tutNextW, tutNextH)) {
    if (tutorialStep < TUTORIAL_TOTAL_STEPS - 1) {
      tutorialStep++;
      tutorialStepStartMs = millis();
    } else {
      closeTutorial(true);
    }
    return;
  }
  // Clic sur un point de progression
  float footY = tutModalY + tutModalH - 66;
  float dotSpacing = 22;
  float dotsStartX = tutModalX + tutModalW * 0.5 - ((TUTORIAL_TOTAL_STEPS - 1) * dotSpacing) * 0.5;
  float dotsY = footY + 33;
  for (int i = 0; i < TUTORIAL_TOTAL_STEPS; i++) {
    float dx = dotsStartX + i * dotSpacing;
    if (dist(mx, my, dx, dotsY) <= 10) {
      tutorialStep = i;
      tutorialStepStartMs = millis();
      return;
    }
  }
}
