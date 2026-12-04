// =========================================================================
// PANNEAU DEBUG INTEGRE : SIMULATEUR VOCAL (SANS MICRO), CONSTRUCTEUR LIBRE,
// SIMULATION CAMERA & JOURNAL BUS IVY + GUIDE DES COMMANDES VOCALES
// =========================================================================

boolean showDebugPanel = false;
boolean showVoiceGuide = false;

// Etat du constructeur vocal modulaire & saisie libre
String simSelectedAction = "créer";
String simSelectedForm = "";
String simSelectedColor = "";
boolean simSelectedHere = true;
String customVoiceInput = "";
boolean customInputFocused = false;

// Liste dynamique des zones cliquables enregistrees a chaque frame du tiroir Debug
class ClickZone {
  float x, y, w, h;
  String kind;
  String payload;
  ClickZone(float x, float y, float w, float h, String kind, String payload) {
    this.x = x; this.y = y; this.w = w; this.h = h;
    this.kind = kind; this.payload = payload;
  }
}

ArrayList<ClickZone> debugZones = new ArrayList<ClickZone>();
float debugInputX, debugInputY, debugInputW, debugInputH;
float debugCloseX, debugCloseY, debugCloseW, debugCloseH;
float guideCloseX, guideCloseY, guideCloseW, guideCloseH;

void drawDebugDrawer(float dx, float dy, float dw, float dh) {
  debugZones.clear();

  // Fond sombre studio + bordure superieure lumineuse
  noStroke();
  fill(22, 27, 38);
  rect(dx, dy, dw, dh);
  fill(59, 130, 246);
  rect(dx, dy, dw, 3);

  // En-tete du tiroir Debug
  drawBugIcon(dx + 22, dy + 20, 0.85, color(251, 146, 60));
  fill(251, 146, 60);
  textAlign(LEFT, CENTER);
  textSize(12.5);
  text("DEBUG — SIMULATEUR VOCAL (MODE SANS MICRO) & BUS IVY", dx + 38, dy + 20);

  fill(148, 163, 184);
  textSize(11);
  text("Émet de vrais messages sra5 Parsed='...' sur le bus Ivy  •  Raccourci : touche [D]", dx + 425, dy + 20);

  // Bouton fermer tiroir
  debugCloseW = 86;
  debugCloseH = 24;
  debugCloseX = dx + dw - debugCloseW - 14;
  debugCloseY = dy + 8;
  boolean hoverClose = pointInRect(mouseX, mouseY, debugCloseX, debugCloseY, debugCloseW, debugCloseH);
  fill(hoverClose ? color(71, 85, 105) : color(45, 55, 72));
  rect(debugCloseX, debugCloseY, debugCloseW, debugCloseH, 6);
  fill(226, 232, 240);
  textAlign(CENTER, CENTER);
  textSize(11);
  text("Masquer  ×", debugCloseX + debugCloseW * 0.5, debugCloseY + debugCloseH * 0.5);

  float bodyY = dy + 38;
  float bodyH = dh - 48;
  float pad = 12;

  float col1W = (dw - pad * 4) * 0.34;
  float col2W = (dw - pad * 4) * 0.40;
  float col3W = (dw - pad * 4) * 0.26;

  float col1X = dx + pad;
  float col2X = col1X + col1W + pad;
  float col3X = col2X + col2W + pad;

  // -----------------------------------------------------------------------
  // COLONNE 1 : COMMANDES VOCALES RAPIDES (1 CLIC)
  // -----------------------------------------------------------------------
  fill(32, 39, 54);
  rect(col1X, bodyY, col1W, bodyH, 10);
  fill(147, 197, 253);
  textAlign(LEFT, CENTER);
  textSize(11);
  text("COMMANDES RAPIDES (1 CLIC)", col1X + 10, bodyY + 14);

  String[][] quickCmds = {
    { "Créer", "créer" },
    { "Créer ici", "créer ici" },
    { "Carré rouge ici", "créer carré rouge ici" },
    { "Cercle cette couleur", "créer cercle de cette couleur" },
    { "Triangle ici + couleur", "créer triangle ici de cette couleur" },
    { "Déplacer rect. rouge", "déplacer ce rectangle rouge ici" },
    { "Modifier en bleu", "modifier en bleu" },
    { "Supprimer forme", "supprimer cette forme" },
    { "Annuler (R)", "annuler" }
  };

  int qCols = 3;
  int qRows = 3;
  float qGap = 6;
  float qW = (col1W - 20 - qGap * (qCols - 1)) / qCols;
  float qH = (bodyH - 34 - qGap * (qRows - 1)) / qRows;

  for (int i = 0; i < quickCmds.length; i++) {
    int r = i / qCols;
    int c = i % qCols;
    float bx = col1X + 10 + c * (qW + qGap);
    float by = bodyY + 26 + r * (qH + qGap);
    boolean isCancel = quickCmds[i][1].equals("annuler");
    boolean hov = pointInRect(mouseX, mouseY, bx, by, qW, qH);
    fill(isCancel ? (hov ? color(220, 38, 38) : color(127, 29, 29))
                  : (hov ? color(37, 99, 235) : color(48, 58, 78)));
    rect(bx, by, qW, qH, 7);
    fill(245);
    textAlign(CENTER, CENTER);
    textSize(11);
    text(quickCmds[i][0], bx + qW * 0.5, by + qH * 0.5);
    debugZones.add(new ClickZone(bx, by, qW, qH, "VOICE", quickCmds[i][1]));
  }

  // -----------------------------------------------------------------------
  // COLONNE 2 : CONSTRUCTEUR MODULAIRE & SAISIE TEXTE LIBRE
  // -----------------------------------------------------------------------
  fill(32, 39, 54);
  rect(col2X, bodyY, col2W, bodyH, 10);
  fill(147, 197, 253);
  textAlign(LEFT, CENTER);
  textSize(11);
  text("CONSTRUCTEUR DE PHRASE & SAISIE CLAVIER", col2X + 10, bodyY + 14);

  float rowY = bodyY + 26;
  float chipH = 24;
  float chipGap = 5;

  // Ligne 1 : Actions
  String[][] acts = { { "Créer", "créer" }, { "Déplacer", "déplacer" }, { "Modifier", "modifier" }, { "Supprimer", "supprimer" } };
  float aW = (col2W - 20 - chipGap * 3) / 4.0;
  for (int i = 0; i < acts.length; i++) {
    float bx = col2X + 10 + i * (aW + chipGap);
    boolean sel = simSelectedAction.equals(acts[i][1]);
    boolean hov = pointInRect(mouseX, mouseY, bx, rowY, aW, chipH);
    fill(sel ? color(37, 99, 235) : (hov ? color(65, 78, 100) : color(45, 54, 72)));
    rect(bx, rowY, aW, chipH, 6);
    fill(245);
    textAlign(CENTER, CENTER);
    textSize(11);
    text(acts[i][0], bx + aW * 0.5, rowY + chipH * 0.5);
    debugZones.add(new ClickZone(bx, rowY, aW, chipH, "BUILD_ACT", acts[i][1]));
  }

  // Ligne 2 : Formes
  rowY += chipH + 6;
  String[][] forms = {
    { "Aucune", "" }, { "Carré", "carré" }, { "Rectangle", "rectangle" },
    { "Cercle", "cercle" }, { "Triangle", "triangle" }, { "Losange", "losange" }
  };
  float fW = (col2W - 20 - chipGap * 5) / 6.0;
  for (int i = 0; i < forms.length; i++) {
    float bx = col2X + 10 + i * (fW + chipGap);
    boolean sel = simSelectedForm.equals(forms[i][1]);
    boolean hov = pointInRect(mouseX, mouseY, bx, rowY, fW, chipH);
    fill(sel ? color(16, 185, 129) : (hov ? color(65, 78, 100) : color(45, 54, 72)));
    rect(bx, rowY, fW, chipH, 6);
    fill(245);
    textAlign(CENTER, CENTER);
    textSize(10.5);
    text(forms[i][0], bx + fW * 0.5, rowY + chipH * 0.5);
    debugZones.add(new ClickZone(bx, rowY, fW, chipH, "BUILD_FORM", forms[i][1]));
  }

  // Ligne 3 : Couleurs + "Ici"
  rowY += chipH + 6;
  String[][] cols = {
    { "—", "", "GRAY" }, { "Rouge", "rouge", "RED" }, { "Vert", "vert", "GREEN" },
    { "Bleu", "bleu", "BLUE" }, { "Jaune", "jaune", "YELLOW" }, { "Orange", "orange", "ORANGE" },
    { "Violet", "violet", "PURPLE" }, { "Noir", "noir", "DARK" }, { "Cette coul.", "de cette couleur", "PURPLE" }
  };
  float hereW = 52;
  float cAreaW = col2W - 20 - hereW - chipGap;
  float cW = (cAreaW - chipGap * (cols.length - 1)) / cols.length;
  for (int i = 0; i < cols.length; i++) {
    float bx = col2X + 10 + i * (cW + chipGap);
    boolean sel = simSelectedColor.equals(cols[i][1]);
    boolean hov = pointInRect(mouseX, mouseY, bx, rowY, cW, chipH);
    fill(sel ? color(147, 51, 234) : (hov ? color(65, 78, 100) : color(45, 54, 72)));
    rect(bx, rowY, cW, chipH, 6);
    if (i > 0 && i < cols.length - 1) {
      fill(getNamedColor(cols[i][2]));
      ellipse(bx + 7, rowY + chipH * 0.5, 6.5, 6.5);
    }
    fill(245);
    textAlign(CENTER, CENTER);
    textSize(9.5);
    text(cols[i][0], bx + cW * 0.5 + ((i > 0 && i < cols.length - 1) ? 4.5 : 0), rowY + chipH * 0.5);
    debugZones.add(new ClickZone(bx, rowY, cW, chipH, "BUILD_COL", cols[i][1]));
  }
  // Toggle "Ici"
  float hx = col2X + col2W - 10 - hereW;
  fill(simSelectedHere ? color(234, 88, 12) : color(45, 54, 72));
  rect(hx, rowY, hereW, chipH, 6);
  fill(255);
  textAlign(CENTER, CENTER);
  textSize(10.5);
  text("+ Ici", hx + hereW * 0.5, rowY + chipH * 0.5);
  debugZones.add(new ClickZone(hx, rowY, hereW, chipH, "TOGGLE_HERE", ""));

  // Ligne 4 : Champ texte libre + Bouton Envoyer phrase construite / saisie
  rowY += chipH + 8;
  float sendBtnW = 104;
  debugInputX = col2X + 10;
  debugInputY = rowY;
  debugInputW = col2W - 20 - sendBtnW - 6;
  debugInputH = max(28, bodyY + bodyH - rowY - 8);

  fill(18, 22, 32);
  stroke(customInputFocused ? color(59, 130, 246) : color(71, 85, 105));
  strokeWeight(customInputFocused ? 1.8 : 1.1);
  rect(debugInputX, debugInputY, debugInputW, debugInputH, 7);
  noStroke();

  String previewPhrase = customVoiceInput.length() > 0 ? customVoiceInput : buildConstructedPhrase();
  boolean isTyping = customVoiceInput.length() > 0 || customInputFocused;
  fill(isTyping ? color(248, 250, 252) : color(148, 163, 184));
  textAlign(LEFT, CENTER);
  textSize(12);
  String cursor = (customInputFocused && (millis() / 500) % 2 == 0) ? "|" : "";
  String displayTxt = customVoiceInput.length() > 0 ? (customVoiceInput + cursor)
                    : (customInputFocused ? cursor : ("\"" + previewPhrase + "\" (ou tapez ici...)"));
  text(displayTxt, debugInputX + 10, debugInputY + debugInputH * 0.5);

  float sx = debugInputX + debugInputW + 6;
  boolean hovSend = pointInRect(mouseX, mouseY, sx, debugInputY, sendBtnW, debugInputH);
  fill(hovSend ? color(22, 163, 74) : color(16, 185, 129));
  rect(sx, debugInputY, sendBtnW, debugInputH, 7);
  fill(255);
  textAlign(CENTER, CENTER);
  textSize(12);
  text("Envoyer ▶", sx + sendBtnW * 0.5, debugInputY + debugInputH * 0.5);
  debugZones.add(new ClickZone(sx, debugInputY, sendBtnW, debugInputH, "SEND_BUILT", ""));

  // -----------------------------------------------------------------------
  // COLONNE 3 : SIMULATION GESTES CAMERA + JOURNAL IVY EN DIRECT
  // -----------------------------------------------------------------------
  fill(32, 39, 54);
  rect(col3X, bodyY, col3W, bodyH, 10);
  fill(147, 197, 253);
  textAlign(LEFT, CENTER);
  textSize(11);
  text("SIMULER GESTE & JOURNAL IVY", col3X + 10, bodyY + 14);

  // 4 boutons geste sans camera
  String[][] simGest = { { "1:Carré", "carre" }, { "2:Cercle", "cercle" }, { "3:Tri.", "triangle" }, { "4:Los.", "losange" } };
  float gW = (col3W - 20 - 15) / 4.0;
  for (int i = 0; i < 4; i++) {
    float bx = col3X + 10 + i * (gW + 5);
    float by = bodyY + 26;
    boolean hov = pointInRect(mouseX, mouseY, bx, by, gW, 24);
    fill(hov ? color(234, 88, 12) : color(51, 65, 85));
    rect(bx, by, gW, 24, 6);
    fill(245);
    textAlign(CENTER, CENTER);
    textSize(10.5);
    text(simGest[i][0], bx + gW * 0.5, by + 12);
    debugZones.add(new ClickZone(bx, by, gW, 24, "GESTURE", simGest[i][1]));
  }

  // Journal Ivy live
  float logX = col3X + 10;
  float logY = bodyY + 56;
  float logW = col3W - 20;
  float logH = bodyH - 64;
  fill(17, 21, 30);
  rect(logX, logY, logW, logH, 7);

  clip(logX, logY, logW, logH);
  textAlign(LEFT, TOP);
  textSize(10.5);
  synchronized (ivyLogLines) {
    int maxShow = min(ivyLogLines.size(), max(3, int((logH - 8) / 16)));
    for (int i = 0; i < maxShow; i++) {
      fill(i == 0 ? color(134, 239, 172) : color(148, 163, 184));
      text(ivyLogLines.get(i), logX + 7, logY + 5 + i * 16);
    }
  }
  noClip();
  textAlign(LEFT, BASELINE);
}

String buildConstructedPhrase() {
  String p = simSelectedAction;
  if (!simSelectedForm.equals("")) p += " " + simSelectedForm;
  if (!simSelectedColor.equals("")) p += " " + simSelectedColor;
  if (simSelectedHere) p += " ici";
  return p.trim();
}

boolean handleDebugDrawerClick(float mx, float my) {
  if (!showDebugPanel) return false;

  if (pointInRect(mx, my, debugCloseX, debugCloseY, debugCloseW, debugCloseH)) {
    showDebugPanel = false;
    customInputFocused = false;
    return true;
  }

  if (pointInRect(mx, my, debugInputX, debugInputY, debugInputW, debugInputH)) {
    customInputFocused = true;
    return true;
  } else {
    customInputFocused = false;
  }

  for (int i = 0; i < debugZones.size(); i++) {
    ClickZone z = debugZones.get(i);
    if (pointInRect(mx, my, z.x, z.y, z.w, z.h)) {
      if (z.kind.equals("VOICE")) {
        emitSimulatedVoice(z.payload);
      } else if (z.kind.equals("BUILD_ACT")) {
        simSelectedAction = z.payload;
        customVoiceInput = "";
      } else if (z.kind.equals("BUILD_FORM")) {
        simSelectedForm = z.payload;
        customVoiceInput = "";
      } else if (z.kind.equals("BUILD_COL")) {
        simSelectedColor = z.payload;
        customVoiceInput = "";
      } else if (z.kind.equals("TOGGLE_HERE")) {
        simSelectedHere = !simSelectedHere;
        customVoiceInput = "";
      } else if (z.kind.equals("SEND_BUILT")) {
        String toSend = customVoiceInput.trim().length() > 0 ? customVoiceInput.trim() : buildConstructedPhrase();
        emitSimulatedVoice(toSend);
        customVoiceInput = "";
      } else if (z.kind.equals("GESTURE")) {
        emitGestureEvent(z.payload, 0.98, "DebugCam");
      }
      return true;
    }
  }
  return false;
}

boolean handleDebugKeyTyped(char k, int kCode) {
  if (!showDebugPanel || !customInputFocused) return false;
  if (kCode == ENTER || kCode == RETURN) {
    String toSend = customVoiceInput.trim().length() > 0 ? customVoiceInput.trim() : buildConstructedPhrase();
    emitSimulatedVoice(toSend);
    customVoiceInput = "";
    return true;
  }
  if (kCode == BACKSPACE) {
    if (customVoiceInput.length() > 0) {
      customVoiceInput = customVoiceInput.substring(0, customVoiceInput.length() - 1);
    }
    return true;
  }
  if (kCode == ESC) {
    customInputFocused = false;
    return true;
  }
  if (k >= 32 && k != CODED && customVoiceInput.length() < 64) {
    customVoiceInput += k;
    return true;
  }
  return true;
}

// =========================================================================
// MODALE AIDE : LISTE COMPLETE DES COMMANDES VOCALES
// =========================================================================

void drawVoiceGuideOverlay() {
  noStroke();
  fill(15, 23, 42, 175);
  rect(0, 0, width, height);

  float mw = min(740, width - 80);
  float mh = min(490, height - 80);
  float mx = (width - mw) * 0.5;
  float my = (height - mh) * 0.5;

  fill(255);
  stroke(203, 213, 225);
  strokeWeight(1.5);
  rect(mx, my, mw, mh, 20);
  noStroke();

  fill(37, 99, 235);
  rect(mx + 36, my, mw - 72, 4, 0, 0, 4, 4);

  fill(15, 23, 42);
  textAlign(LEFT, CENTER);
  textSize(20);
  text("Guide des Commandes Vocales & Multimodales", mx + 28, my + 38);

  String[][] rows = {
    { "Créer (Voix + Geste)", "Tracez une forme sur $1 (ou 1–4 doigts) + dites « Créer en rouge »" },
    { "Créer ici (Pointage)", "Dites « Créer un carré bleu ici » puis cliquez sur la Palette (ou clic avant < 5s)" },
    { "Copier une couleur", "Dites « Créer un cercle de cette couleur » puis cliquez sur une forme existante" },
    { "Double désignation", "« Créer un triangle ici de cette couleur » (ou « de cette couleur ici »)" },
    { "Déplacer + Filtre", "« Déplacer ce rectangle rouge ici » → Clic 1 (objet) → Clic 2 (destination)" },
    { "Modifier la couleur", "« Modifier en jaune » / « Peindre en violet » puis cliquez sur une forme" },
    { "Supprimer", "« Supprimer cette forme » puis cliquez sur l'objet à effacer" },
    { "Annuler / Mode Debug", "Dites « Annuler » ou touche [R]  •  Sans micro : touche [D] (Menu Debug)" }
  };

  float ry = my + 74;
  for (int i = 0; i < rows.length; i++) {
    fill(i % 2 == 0 ? color(248, 250, 252) : color(255));
    rect(mx + 22, ry, mw - 44, 40, 8);
    fill(37, 99, 235);
    textSize(12.5);
    text(rows[i][0], mx + 34, ry + 20);
    fill(51, 65, 85);
    textSize(12);
    text(rows[i][1], mx + 210, ry + 20);
    ry += 42;
  }

  guideCloseW = 160;
  guideCloseH = 38;
  guideCloseX = mx + (mw - guideCloseW) * 0.5;
  guideCloseY = my + mh - 54;
  boolean hov = pointInRect(mouseX, mouseY, guideCloseX, guideCloseY, guideCloseW, guideCloseH);
  fill(hov ? color(29, 78, 216) : color(37, 99, 235));
  rect(guideCloseX, guideCloseY, guideCloseW, guideCloseH, 10);
  fill(255);
  textAlign(CENTER, CENTER);
  textSize(14);
  text("Fermer", guideCloseX + guideCloseW * 0.5, guideCloseY + guideCloseH * 0.5);
  textAlign(LEFT, BASELINE);
}

void handleVoiceGuideClick(float mx, float my) {
  if (pointInRect(mx, my, guideCloseX, guideCloseY, guideCloseW, guideCloseH)) {
    showVoiceGuide = false;
  }
}
