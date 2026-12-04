// =========================================================================
// ECRAN D'ACCUEIL (MENU START) & ECRAN CREDITS DES CREATEURS
// =========================================================================

// Geometrie dynamique des boutons du menu principal
float menuBtnStartX, menuBtnStartY, menuBtnW, menuBtnH;
float menuBtnTutoX, menuBtnTutoY;
float menuBtnCreditsX, menuBtnCreditsY;
float menuBtnQuitX, menuBtnQuitY;

float creditsBackX, creditsBackY, creditsBackW, creditsBackH;

void drawStartMenu() {
  drawAnimatedMenuBackground();

  // Carte centrale translucide
  float cardW = min(560, width - 60);
  float cardH = min(560, height - 90);
  float cardX = (width - cardW) * 0.5;
  float cardY = (height - cardH) * 0.5 - 12;

  // Ombre douce multi-couches
  noStroke();
  fill(20, 42, 78, 16);
  rect(cardX - 6, cardY + 12, cardW + 12, cardH + 6, 28);
  fill(20, 42, 78, 22);
  rect(cardX - 2, cardY + 6, cardW + 4, cardH + 2, 26);

  // Corps de la carte
  fill(255, 255, 255, 238);
  stroke(204, 219, 238);
  strokeWeight(1.5);
  rect(cardX, cardY, cardW, cardH, 24);
  noStroke();

  // Bandeau d'accent colore en haut de la carte
  fill(43, 127, 255);
  rect(cardX + 36, cardY, cardW - 72, 5, 0, 0, 5, 5);

  // Embleme geometrique anime
  float logoY = cardY + 66;
  drawAnimatedLogoEmblem(width * 0.5, logoY);

  // Badge superieur
  fill(232, 242, 255);
  rect(width * 0.5 - 115, logoY + 40, 230, 24, 12);
  fill(37, 99, 235);
  textAlign(CENTER, CENTER);
  textSize(11.5);
  text("PUT-THAT-THERE  •  BUS IVY", width * 0.5, logoY + 52);

  // Titre principal
  fill(24, 34, 52);
  textSize(34);
  text("Studio Multimodal", width * 0.5, logoY + 92);

  // Sous-titre
  fill(96, 112, 134);
  textSize(14);
  text("Voix (SRA5)  •  Geste 2D ($1)  •  Caméra 3D  •  Pointage", width * 0.5, logoY + 122);

  // Calcul des boutons
  menuBtnW = cardW - 96;
  menuBtnH = 54;
  float startY = logoY + 156;
  float gap = 14;

  menuBtnStartX = cardX + 48;
  menuBtnStartY = startY;

  menuBtnTutoX = menuBtnStartX;
  menuBtnTutoY = startY + (menuBtnH + gap);

  menuBtnCreditsX = menuBtnStartX;
  menuBtnCreditsY = startY + 2 * (menuBtnH + gap);

  menuBtnQuitX = menuBtnStartX;
  menuBtnQuitY = startY + 3 * (menuBtnH + gap);

  // 1. Bouton START (Principal)
  boolean hoverStart = pointInRect(mouseX, mouseY, menuBtnStartX, menuBtnStartY, menuBtnW, menuBtnH);
  float liftStart = hoverStart ? -2 : 0;
  fill(37, 99, 235, hoverStart ? 55 : 35);
  rect(menuBtnStartX, menuBtnStartY + 5, menuBtnW, menuBtnH, 14);
  fill(hoverStart ? color(29, 78, 216) : color(37, 99, 235));
  rect(menuBtnStartX, menuBtnStartY + liftStart, menuBtnW, menuBtnH, 14);
  drawPlayIcon(menuBtnStartX + 34, menuBtnStartY + menuBtnH * 0.5 + liftStart, 1.05, color(255));
  fill(255);
  textSize(18);
  textAlign(CENTER, CENTER);
  text("START — LANCER L'APPLICATION", width * 0.5 + 8, menuBtnStartY + menuBtnH * 0.5 + liftStart);

  // 2. Bouton TUTORIEL
  boolean hoverTuto = pointInRect(mouseX, mouseY, menuBtnTutoX, menuBtnTutoY, menuBtnW, menuBtnH);
  fill(hoverTuto ? color(236, 253, 245) : color(248, 250, 252));
  stroke(hoverTuto ? color(16, 185, 129) : color(203, 213, 225));
  strokeWeight(1.6);
  rect(menuBtnTutoX, menuBtnTutoY, menuBtnW, menuBtnH, 14);
  noStroke();
  drawBookIcon(menuBtnTutoX + 34, menuBtnTutoY + menuBtnH * 0.5, 1.0, hoverTuto ? color(5, 150, 105) : color(51, 65, 85));
  fill(hoverTuto ? color(6, 95, 70) : color(30, 41, 59));
  textSize(16);
  text("TUTORIEL & DÉMONSTRATIONS", width * 0.5 + 4, menuBtnTutoY + menuBtnH * 0.5);
  if (!tutorialCompleted) {
    fill(16, 185, 129);
    rect(menuBtnTutoX + menuBtnW - 86, menuBtnTutoY + 15, 72, 24, 12);
    fill(255);
    textSize(10.5);
    text("1re visite", menuBtnTutoX + menuBtnW - 50, menuBtnTutoY + 27);
  }

  // 3. Bouton CREDITS
  boolean hoverCred = pointInRect(mouseX, mouseY, menuBtnCreditsX, menuBtnCreditsY, menuBtnW, menuBtnH);
  fill(hoverCred ? color(239, 246, 255) : color(248, 250, 252));
  stroke(hoverCred ? color(59, 130, 246) : color(203, 213, 225));
  strokeWeight(1.6);
  rect(menuBtnCreditsX, menuBtnCreditsY, menuBtnW, menuBtnH, 14);
  noStroke();
  drawUsersIcon(menuBtnCreditsX + 34, menuBtnCreditsY + menuBtnH * 0.5, 1.0, hoverCred ? color(37, 99, 235) : color(51, 65, 85));
  fill(hoverCred ? color(30, 64, 175) : color(30, 41, 59));
  textSize(16);
  text("CRÉDITS DES CRÉATEURS", width * 0.5 + 4, menuBtnCreditsY + menuBtnH * 0.5);

  // 4. Bouton QUITTER
  boolean hoverQuit = pointInRect(mouseX, mouseY, menuBtnQuitX, menuBtnQuitY, menuBtnW, menuBtnH - 6);
  fill(hoverQuit ? color(254, 242, 242) : color(248, 250, 252));
  stroke(hoverQuit ? color(239, 68, 68) : color(226, 232, 240));
  strokeWeight(1.4);
  rect(menuBtnQuitX, menuBtnQuitY, menuBtnW, menuBtnH - 6, 14);
  noStroke();
  fill(hoverQuit ? color(185, 28, 28) : color(100, 116, 139));
  textSize(15);
  text("QUITTER", width * 0.5, menuBtnQuitY + (menuBtnH - 6) * 0.5);

  // Barre de signature discrete en bas de l'ecran
  float footW = min(560, width - 80);
  fill(255, 255, 255, 215);
  stroke(204, 219, 238);
  strokeWeight(1);
  rect((width - footW) * 0.5, height - 48, footW, 32, 16);
  noStroke();
  fill(71, 85, 105);
  textSize(12.5);
  text("Créé par Louis, Imran et Férreol  •  UPSSITECH 5A SRI  •  F11 : Plein écran", width * 0.5, height - 32);
  textAlign(LEFT, BASELINE);
}

void drawAnimatedLogoEmblem(float cx, float cy) {
  float t = millis() * 0.0014;
  // Cercle central doux
  fill(239, 246, 255);
  stroke(191, 219, 254);
  strokeWeight(1.5);
  ellipse(cx, cy, 62, 62);
  noStroke();

  // 4 mini formes colorees en orbite harmonieuse
  float r = 20;
  // Carre bleu
  pushMatrix();
  translate(cx + cos(t) * r, cy + sin(t) * r);
  rotate(t * 0.8);
  fill(59, 130, 246);
  rectMode(CENTER);
  rect(0, 0, 13, 13, 3);
  rectMode(CORNER);
  popMatrix();

  // Cercle rouge
  fill(239, 68, 68);
  ellipse(cx + cos(t + HALF_PI) * r, cy + sin(t + HALF_PI) * r, 13, 13);

  // Triangle vert
  pushMatrix();
  translate(cx + cos(t + PI) * r, cy + sin(t + PI) * r);
  rotate(-t * 0.7);
  fill(34, 197, 94);
  triangle(0, -7, 7, 6, -7, 6);
  popMatrix();

  // Losange orange
  pushMatrix();
  translate(cx + cos(t + PI + HALF_PI) * r, cy + sin(t + PI + HALF_PI) * r);
  fill(249, 115, 22);
  quad(0, -7.5, 6, 0, 0, 7.5, -6, 0);
  popMatrix();
}

void handleStartMenuClick(float mx, float my) {
  if (pointInRect(mx, my, menuBtnStartX, menuBtnStartY, menuBtnW, menuBtnH)) {
    enterMainApp(!tutorialCompleted);
    return;
  }
  if (pointInRect(mx, my, menuBtnTutoX, menuBtnTutoY, menuBtnW, menuBtnH)) {
    enterMainApp(true);
    return;
  }
  if (pointInRect(mx, my, menuBtnCreditsX, menuBtnCreditsY, menuBtnW, menuBtnH)) {
    currentScreen = SCREEN_CREDITS;
    return;
  }
  if (pointInRect(mx, my, menuBtnQuitX, menuBtnQuitY, menuBtnW, menuBtnH - 6)) {
    cleanShutdownAndExit();
    return;
  }
}

// =========================================================================
// ECRAN CREDITS DES CREATEURS
// =========================================================================

void drawCreditsScreen() {
  drawAnimatedMenuBackground();

  float cardW = min(680, width - 60);
  float cardH = min(560, height - 80);
  float cardX = (width - cardW) * 0.5;
  float cardY = (height - cardH) * 0.5;

  // Ombre
  noStroke();
  fill(20, 42, 78, 22);
  rect(cardX - 4, cardY + 8, cardW + 8, cardH + 4, 26);

  // Carte principale
  fill(255, 255, 255, 242);
  stroke(204, 219, 238);
  strokeWeight(1.5);
  rect(cardX, cardY, cardW, cardH, 24);
  noStroke();

  fill(43, 127, 255);
  rect(cardX + 40, cardY, cardW - 80, 5, 0, 0, 5, 5);

  textAlign(CENTER, CENTER);
  fill(37, 99, 235);
  textSize(12);
  text("BUREAU D'ÉTUDE IHM  •  FUSION MULTIMODALE", width * 0.5, cardY + 42);

  fill(24, 34, 52);
  textSize(30);
  text("Crédits des Créateurs", width * 0.5, cardY + 78);

  // 3 cartes createurs cote a cote : Louis, Imran, Ferreol
  String[] names = { "Louis", "Imran", "Férreol" };
  String[] roles = { "Conception & Fusion", "Multimodalité & Vision", "Interface & Architecture" };
  color[] accents = { color(59, 130, 246), color(34, 197, 94), color(249, 115, 22) };
  int[] shapeTypes = { 0, 2, 3 };

  float gap = 18;
  float pad = 40;
  float memberW = (cardW - pad * 2 - gap * 2) / 3.0;
  float memberH = 158;
  float memberY = cardY + 124;

  for (int i = 0; i < 3; i++) {
    float mx = cardX + pad + i * (memberW + gap);
    fill(248, 250, 253);
    stroke(218, 228, 242);
    strokeWeight(1.3);
    rect(mx, memberY, memberW, memberH, 16);
    noStroke();

    // Pastille avatar geometrique
    fill(red(accents[i]), green(accents[i]), blue(accents[i]), 35);
    ellipse(mx + memberW * 0.5, memberY + 50, 56, 56);
    pushMatrix();
    translate(mx + memberW * 0.5, memberY + 50);
    rotate(millis() * 0.0008 * (i % 2 == 0 ? 1 : -1));
    fill(accents[i]);
    drawShapeGeom(shapeTypes[i], 26);
    popMatrix();

    fill(24, 34, 52);
    textSize(20);
    text(names[i], mx + memberW * 0.5, memberY + 104);

    fill(100, 116, 139);
    textSize(12);
    text(roles[i], mx + memberW * 0.5, memberY + 130);
  }

  // Encadre Formation & Technologies
  float infoY = memberY + memberH + 24;
  float infoH = 156;
  fill(241, 246, 253);
  stroke(212, 226, 245);
  strokeWeight(1.2);
  rect(cardX + pad, infoY, cardW - pad * 2, infoH, 16);
  noStroke();

  fill(30, 41, 59);
  textSize(14.5);
  text("UPSSITECH — 5A SRI  •  Encadrants : Philippe Truillet & Victor Brehault", width * 0.5, infoY + 34);

  fill(71, 85, 105);
  textSize(13);
  text("Paradigme « Put-That-There » (MIT) sur bus logiciel Ivy", width * 0.5, infoY + 66);
  text("Processing 4 (Java)  •  SRA5 (Grammaire SRGS)  •  $1 Omnidirectionnel", width * 0.5, infoY + 94);
  text("Python 3.12  •  MediaPipe Hands & OpenCV (Streaming UDP 5005)", width * 0.5, infoY + 122);

  // Bouton Retour
  creditsBackW = 240;
  creditsBackH = 46;
  creditsBackX = (width - creditsBackW) * 0.5;
  creditsBackY = cardY + cardH - 68;

  boolean hoverBack = pointInRect(mouseX, mouseY, creditsBackX, creditsBackY, creditsBackW, creditsBackH);
  fill(hoverBack ? color(29, 78, 216) : color(37, 99, 235));
  rect(creditsBackX, creditsBackY, creditsBackW, creditsBackH, 13);
  fill(255);
  textSize(15);
  text("← Retour au Menu", width * 0.5, creditsBackY + creditsBackH * 0.5);
  textAlign(LEFT, BASELINE);
}

void handleCreditsClick(float mx, float my) {
  if (pointInRect(mx, my, creditsBackX, creditsBackY, creditsBackW, creditsBackH)) {
    currentScreen = returnFromCreditsScreen;
  }
}
