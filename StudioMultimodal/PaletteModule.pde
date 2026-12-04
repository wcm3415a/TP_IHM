// =========================================================================
// PALETTE MULTIMODALE INTEGREE (CANEVAS PUR SANS BOUTONS)
// Gere la creation, selection avec desambiguisation type/couleur, deplacement,
// suppression, recoloriage, copie de couleur et glisser-deposer au repos.
// =========================================================================

abstract class FormePalette {
  float cx, cy;
  color fillCol;
  String typeName;
  String colorName;
  int createdMs;

  FormePalette(float x, float y, String tName, String cName) {
    cx = x;
    cy = y;
    typeName = tName;
    colorName = cName;
    fillCol = getNamedColor(cName);
    createdMs = millis();
  }

  void setColorName(String cName) {
    colorName = cName;
    fillCol = getNamedColor(cName);
  }

  void setLocation(float x, float y) {
    cx = x;
    cy = y;
  }

  float spawnScale() {
    float t = constrain((millis() - createdMs) / 220.0, 0, 1);
    return 0.35 + 0.65 * (1.0 - pow(1.0 - t, 3));
  }

  abstract void render(boolean highlighted, boolean selected);
  abstract boolean contains(float px, float py);
}

class FormeCarre extends FormePalette {
  float side = 74;
  FormeCarre(float x, float y, String cName) { super(x, y, "SQUARE", cName); }
  void render(boolean hi, boolean sel) {
    float s = side * spawnScale();
    pushMatrix();
    translate(cx, cy);
    rectMode(CENTER);
    noStroke();
    fill(15, 23, 42, 26);
    rect(3, 5, s, s, 8);
    fill(fillCol);
    if (sel) { stroke(250, 204, 21); strokeWeight(4); }
    else if (hi) { stroke(37, 99, 235); strokeWeight(3); }
    else { stroke(255, 255, 255, 150); strokeWeight(1.5); }
    rect(0, 0, s, s, 8);
    rectMode(CORNER);
    noStroke();
    popMatrix();
  }
  boolean contains(float px, float py) {
    return abs(px - cx) <= side * 0.5 && abs(py - cy) <= side * 0.5;
  }
}

class FormeRectangle extends FormePalette {
  float rw = 108, rh = 66;
  FormeRectangle(float x, float y, String cName) { super(x, y, "RECTANGLE", cName); }
  void render(boolean hi, boolean sel) {
    float sc = spawnScale();
    pushMatrix();
    translate(cx, cy);
    rectMode(CENTER);
    noStroke();
    fill(15, 23, 42, 26);
    rect(3, 5, rw * sc, rh * sc, 8);
    fill(fillCol);
    if (sel) { stroke(250, 204, 21); strokeWeight(4); }
    else if (hi) { stroke(37, 99, 235); strokeWeight(3); }
    else { stroke(255, 255, 255, 150); strokeWeight(1.5); }
    rect(0, 0, rw * sc, rh * sc, 8);
    rectMode(CORNER);
    noStroke();
    popMatrix();
  }
  boolean contains(float px, float py) {
    return abs(px - cx) <= rw * 0.5 && abs(py - cy) <= rh * 0.5;
  }
}

class FormeCercle extends FormePalette {
  float diam = 82;
  FormeCercle(float x, float y, String cName) { super(x, y, "CIRCLE", cName); }
  void render(boolean hi, boolean sel) {
    float d = diam * spawnScale();
    pushMatrix();
    translate(cx, cy);
    noStroke();
    fill(15, 23, 42, 26);
    ellipse(3, 5, d, d);
    fill(fillCol);
    if (sel) { stroke(250, 204, 21); strokeWeight(4); }
    else if (hi) { stroke(37, 99, 235); strokeWeight(3); }
    else { stroke(255, 255, 255, 150); strokeWeight(1.5); }
    ellipse(0, 0, d, d);
    noStroke();
    popMatrix();
  }
  boolean contains(float px, float py) {
    return dist(px, py, cx, cy) <= diam * 0.5;
  }
}

class FormeTriangle extends FormePalette {
  float r = 46;
  FormeTriangle(float x, float y, String cName) { super(x, y, "TRIANGLE", cName); }
  void render(boolean hi, boolean sel) {
    float sc = spawnScale();
    float ax = 0, ay = -r * sc;
    float bx = r * 0.96 * sc, by = r * 0.78 * sc;
    float ccx = -r * 0.96 * sc, ccy = r * 0.78 * sc;
    pushMatrix();
    translate(cx, cy);
    noStroke();
    fill(15, 23, 42, 26);
    triangle(ax + 3, ay + 5, bx + 3, by + 5, ccx + 3, ccy + 5);
    fill(fillCol);
    if (sel) { stroke(250, 204, 21); strokeWeight(4); }
    else if (hi) { stroke(37, 99, 235); strokeWeight(3); }
    else { stroke(255, 255, 255, 150); strokeWeight(1.5); }
    triangle(ax, ay, bx, by, ccx, ccy);
    noStroke();
    popMatrix();
  }
  boolean contains(float px, float py) {
    float x1 = cx, y1 = cy - r;
    float x2 = cx + r * 0.96, y2 = cy + r * 0.78;
    float x3 = cx - r * 0.96, y3 = cy + r * 0.78;
    float d1 = signTri(px, py, x1, y1, x2, y2);
    float d2 = signTri(px, py, x2, y2, x3, y3);
    float d3 = signTri(px, py, x3, y3, x1, y1);
    boolean hasNeg = (d1 < 0) || (d2 < 0) || (d3 < 0);
    boolean hasPos = (d1 > 0) || (d2 > 0) || (d3 > 0);
    return !(hasNeg && hasPos);
  }
  float signTri(float px, float py, float x1, float y1, float x2, float y2) {
    return (px - x2) * (y1 - y2) - (x1 - x2) * (py - y2);
  }
}

class FormeLosange extends FormePalette {
  float rx = 44, ry = 56;
  FormeLosange(float x, float y, String cName) { super(x, y, "DIAMOND", cName); }
  void render(boolean hi, boolean sel) {
    float sx = rx * spawnScale();
    float sy = ry * spawnScale();
    pushMatrix();
    translate(cx, cy);
    noStroke();
    fill(15, 23, 42, 26);
    quad(3, -sy + 5, sx + 3, 5, 3, sy + 5, -sx + 3, 5);
    fill(fillCol);
    if (sel) { stroke(250, 204, 21); strokeWeight(4); }
    else if (hi) { stroke(37, 99, 235); strokeWeight(3); }
    else { stroke(255, 255, 255, 150); strokeWeight(1.5); }
    quad(0, -sy, sx, 0, 0, sy, -sx, 0);
    noStroke();
    popMatrix();
  }
  boolean contains(float px, float py) {
    return (abs(px - cx) / rx + abs(py - cy) / ry) <= 1.0;
  }
}

// =========================================================================
// ETAT ET CONTROLEUR DE LA PALETTE
// =========================================================================

class PaletteController {
  final int MODE_AFFICHER = 0;
  final int MODE_DEPLACER_SEL = 1;
  final int MODE_DEPLACER_DEST = 2;
  final int MODE_SUPPRIMER = 3;
  final int MODE_CHANGER_COULEUR = 4;

  ArrayList<FormePalette> formes = new ArrayList<FormePalette>();
  int mode = MODE_AFFICHER;
  int selectedIdx = -1;
  int draggedIdx = -1;
  String pendingColor = "BLUE";
  String filterType = "none";
  String filterColor = "none";

  // Zone d'affichage de la Palette (en coordonnees fenetre)
  float vx = 0, vy = 44, vw = 800, vh = 600;
  boolean useGridPaper = true;

  // Retour visuel du dernier clic (jauge 5s sur le canevas)
  float lastClickX = -1, lastClickY = -1;
  int lastClickMs = -9999;

  void setViewport(float x, float y, float w, float h) {
    vx = x; vy = y; vw = max(200, w); vh = max(200, h);
  }

  void clearAll() {
    formes.clear();
    resetMode();
  }

  void resetMode() {
    mode = MODE_AFFICHER;
    selectedIdx = -1;
    draggedIdx = -1;
    filterType = "none";
    filterColor = "none";
  }

  void creerObjet(String typeForme, int lx, int ly, String couleurForme) {
    float px = constrain(lx, 55, max(60, vw - 55));
    float py = constrain(ly, 65, max(70, vh - 55));
    FormePalette f = null;
    if (typeForme.equals("SQUARE")) f = new FormeCarre(px, py, couleurForme);
    else if (typeForme.equals("RECTANGLE")) f = new FormeRectangle(px, py, couleurForme);
    else if (typeForme.equals("CIRCLE")) f = new FormeCercle(px, py, couleurForme);
    else if (typeForme.equals("TRIANGLE")) f = new FormeTriangle(px, py, couleurForme);
    else if (typeForme.equals("DIAMOND")) f = new FormeLosange(px, py, couleurForme);
    if (f != null) {
      formes.add(f);
      mode = MODE_AFFICHER;
    }
  }

  void activerModeDeplacement(String fType, String fColor) {
    filterType = fType;
    filterColor = fColor;
    if (mode != MODE_DEPLACER_DEST) {
      mode = MODE_DEPLACER_SEL;
    }
  }

  void activerModeSuppression() {
    mode = MODE_SUPPRIMER;
    selectedIdx = -1;
  }

  void activerModeCouleur(String col) {
    pendingColor = col;
    mode = MODE_CHANGER_COULEUR;
    selectedIdx = -1;
  }

  boolean correspondFiltreType(String t, String f) {
    if (f == null || f.equals("none") || f.equals("")) return true;
    if (f.equals(t)) return true;
    if ((f.equals("RECTANGLE") || f.equals("SQUARE")) &&
        (t.equals("RECTANGLE") || t.equals("SQUARE"))) return true;
    return false;
  }

  boolean correspondFiltreCouleur(String c, String f) {
    if (f == null || f.equals("none") || f.equals("")) return true;
    return f.equals(c);
  }

  void render() {
    pushMatrix();
    translate(vx, vy);

    // Clipping propre sur la zone de la Palette (en coordonnees locales apres translate)
    clip(0, 0, vw, vh);

    if (useGridPaper) {
      drawGraphPaperBackground(0, 0, vw, vh, true);
    } else {
      noStroke();
      fill(255);
      rect(0, 0, vw, vh);
    }

    // Filigrane discret si la palette est vide
    if (formes.size() == 0) {
      fill(148, 163, 184, 170);
      textAlign(CENTER, CENTER);
      textSize(18);
      text("Palette Multimodale", vw * 0.5, vh * 0.5 - 16);
      textSize(13);
      fill(148, 163, 184, 145);
      text("Combinez Voix (ou Menu Debug), Geste 2D ($1), Caméra et Clic ici", vw * 0.5, vh * 0.5 + 12);
      textAlign(LEFT, BASELINE);
    }

    // Ondulation visuelle du clic memorise (valable 5s)
    int ageClic = millis() - lastClickMs;
    if (lastClickX >= 0 && ageClic >= 0 && ageClic < 5000 && fusionCmd.x != -1) {
      float p = ageClic / 5000.0;
      float pulse = (millis() % 1100) / 1100.0;
      noFill();
      stroke(37, 99, 235, (1.0 - pulse) * 140);
      strokeWeight(2);
      ellipse(lastClickX, lastClickY, 16 + pulse * 44, 16 + pulse * 44);
      stroke(37, 99, 235, 190);
      strokeWeight(2);
      arc(lastClickX, lastClickY, 26, 26, -HALF_PI, -HALF_PI + TWO_PI * (1.0 - p));
      noStroke();
      fill(37, 99, 235);
      ellipse(lastClickX, lastClickY, 7, 7);
    }

    // Survol intelligent pour surligner la forme cible
    float localMx = mouseX - vx;
    float localMy = mouseY - vy;
    boolean mouseInside = pointInRect(mouseX, mouseY, vx, vy, vw, vh) && !showTutorial && !showVoiceGuide && activeDropdownMenu == -1;
    int hoveredIdx = -1;
    if (mouseInside) {
      for (int i = formes.size() - 1; i >= 0; i--) {
        FormePalette f = formes.get(i);
        if (f.contains(localMx, localMy)) {
          if (mode == MODE_DEPLACER_SEL) {
            if (correspondFiltreType(f.typeName, filterType) && correspondFiltreCouleur(f.colorName, filterColor)) {
              hoveredIdx = i;
              break;
            }
          } else {
            hoveredIdx = i;
            break;
          }
        }
      }
    }

    // Rendu de toutes les formes
    for (int i = 0; i < formes.size(); i++) {
      FormePalette f = formes.get(i);
      boolean isHi = (i == hoveredIdx) && (mode != MODE_AFFICHER || fusionCmd.etatCourant == fusionCmd.ETAT_ATTENTE_COULEUR_DESIGNEE);
      boolean isSel = (i == selectedIdx);
      f.render(isHi, isSel);
    }

    // Bandeau de feedback non cliquable en haut de la Palette (conforme cahier des charges)
    if (mode == MODE_DEPLACER_SEL) {
      String detail = "";
      if (!filterType.equals("none")) detail += " [" + fusionCmd.traduireForme(filterType) + "]";
      if (!filterColor.equals("none")) detail += " [" + traduireCouleurFR(filterColor).toUpperCase() + "]";
      drawBanner("MODE DÉPLACEMENT (1/2) : Cliquez sur la forme à attraper" + detail, color(234, 88, 12));
    } else if (mode == MODE_DEPLACER_DEST) {
      drawBanner("MODE DÉPLACEMENT (2/2) : Cliquez au nouvel emplacement", color(22, 163, 74));
    } else if (mode == MODE_SUPPRIMER) {
      drawBanner("MODE SUPPRESSION : Cliquez sur la forme à détruire", color(220, 38, 38));
    } else if (mode == MODE_CHANGER_COULEUR) {
      drawBanner("MODE PEINTURE : Cliquez sur une forme pour la colorier en " + traduireCouleurFR(pendingColor).toUpperCase(), color(37, 99, 235));
    } else if (fusionCmd.etatCourant == fusionCmd.ETAT_ATTENTE_COULEUR_DESIGNEE) {
      drawBanner("COPIE DE COULEUR : Cliquez sur une forme existante pour reprendre sa couleur", color(147, 51, 234));
    } else if (fusionCmd.etatCourant == fusionCmd.ETAT_ATTENTE_CLIC) {
      drawBanner("POINTAGE ATTENDU : Cliquez sur la Palette pour poser votre " + fusionCmd.traduireForme(fusionCmd.forme), color(217, 119, 6));
    }

    // Compteur discret en bas a gauche
    fill(100, 116, 139, 175);
    textAlign(LEFT, CENTER);
    textSize(11.5);
    text("Formes : " + formes.size() + "   •   Zone de pointage sans bouton (clic mémorisé 5 s)", 16, vh - 16);
    textAlign(LEFT, BASELINE);

    noClip();
    popMatrix();

    // Ligne de separation droite
    stroke(51, 65, 85);
    strokeWeight(1.5);
    line(vx + vw, vy, vx + vw, vy + vh);
    noStroke();
  }

  void drawBanner(String msg, color bg) {
    noStroke();
    fill(red(bg), green(bg), blue(bg), 235);
    rect(16, 12, vw - 32, 38, 10);
    fill(255);
    textAlign(CENTER, CENTER);
    textSize(14);
    text(msg, vw * 0.5, 31);
    textAlign(LEFT, BASELINE);
  }

  boolean handlePressed(float mx, float my) {
    if (!pointInRect(mx, my, vx, vy, vw, vh)) return false;
    float lx = mx - vx;
    float ly = my - vy;

    // A. Mode Deplacement 1/2 (selection filtree par type et couleur)
    if (mode == MODE_DEPLACER_SEL) {
      for (int i = formes.size() - 1; i >= 0; i--) {
        FormePalette f = formes.get(i);
        if (f.contains(lx, ly) &&
            correspondFiltreType(f.typeName, filterType) &&
            correspondFiltreCouleur(f.colorName, filterColor)) {
          selectedIdx = i;
          mode = MODE_DEPLACER_DEST;
          emitPaletteSelected(f.typeName, f.colorName);
          return true;
        }
      }
      return true;
    }

    // B. Mode Deplacement 2/2 (destination)
    if (mode == MODE_DEPLACER_DEST) {
      if (selectedIdx >= 0 && selectedIdx < formes.size()) {
        formes.get(selectedIdx).setLocation(lx, ly);
      }
      resetMode();
      emitPaletteActionDone();
      return true;
    }

    // C. Mode Suppression
    if (mode == MODE_SUPPRIMER) {
      for (int i = formes.size() - 1; i >= 0; i--) {
        if (formes.get(i).contains(lx, ly)) {
          formes.remove(i);
          resetMode();
          emitPaletteActionDone();
          return true;
        }
      }
      return true;
    }

    // D. Mode Peinture / Changement de couleur
    if (mode == MODE_CHANGER_COULEUR) {
      for (int i = formes.size() - 1; i >= 0; i--) {
        if (formes.get(i).contains(lx, ly)) {
          formes.get(i).setColorName(pendingColor);
          resetMode();
          emitPaletteActionDone();
          return true;
        }
      }
      return true;
    }

    // E. Mode normal : capture coordonnees + forme eventuelle sous le clic ("de cette couleur")
    String clickedColor = "NONE";
    String clickedType = "NONE";
    draggedIdx = -1;
    for (int i = formes.size() - 1; i >= 0; i--) {
      if (formes.get(i).contains(lx, ly)) {
        draggedIdx = i;
        clickedColor = formes.get(i).colorName;
        clickedType = formes.get(i).typeName;
        break;
      }
    }

    lastClickX = lx;
    lastClickY = ly;
    lastClickMs = millis();
    emitPaletteClick(int(lx), int(ly), clickedColor, clickedType);
    return true;
  }

  void handleDragged(float mx, float my) {
    if (mode == MODE_AFFICHER && draggedIdx >= 0 && draggedIdx < formes.size()) {
      float lx = constrain(mx - vx, 20, vw - 20);
      float ly = constrain(my - vy, 20, vh - 20);
      formes.get(draggedIdx).setLocation(lx, ly);
    }
  }

  void handleReleased() {
    draggedIdx = -1;
  }
}

PaletteController paletteCtrl = new PaletteController();
