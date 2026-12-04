// =========================================================================
// FOND FEUILLE A CARREAUX + FORMES GEOMETRIQUES ANIMEES + ICONES VECTORIELLES
// =========================================================================

class FallingShape {
  float x, y;
  float size;
  float speedY;
  float swayAmp, swayFreq, swayPhase;
  float angle, rotSpeed;
  int type; // 0: carre, 1: rectangle, 2: cercle, 3: triangle, 4: losange
  color fillCol;
  color strokeCol;
  float depth; // 0.45 (loin) .. 1.0 (proche)

  FallingShape(boolean randomY) {
    reset(randomY);
  }

  void reset(boolean randomY) {
    depth = random(0.48, 1.0);
    size = lerp(24, 68, depth);
    x = random(-40, max(1280, width) + 40);
    y = randomY ? random(-100, max(720, height) + 80) : random(-220, -size - 20);
    speedY = lerp(0.55, 1.85, depth);
    swayAmp = random(0.18, 0.75);
    swayFreq = random(0.008, 0.022);
    swayPhase = random(TWO_PI);
    angle = random(TWO_PI);
    rotSpeed = random(-0.014, 0.014) * (0.6 + 0.5 * depth);
    type = int(random(5));

    color[] palette = {
      color(240, 84, 84),   // Rouge corail
      color(43, 127, 255),  // Bleu cobalt
      color(34, 181, 115),  // Vert emeraude
      color(255, 159, 28),  // Orange ambre
      color(142, 84, 233),  // Violet
      color(0, 180, 216),   // Cyan
      color(235, 184, 24)   // Jaune or
    };
    color base = palette[int(random(palette.length))];
    int alphaFill = int(lerp(36, 86, depth));
    int alphaStroke = int(lerp(95, 195, depth));
    fillCol = color(red(base), green(base), blue(base), alphaFill);
    strokeCol = color(red(base), green(base), blue(base), alphaStroke);
  }

  void update(float dt) {
    y += speedY * dt;
    x += sin(frameCount * swayFreq + swayPhase) * swayAmp * dt;
    angle += rotSpeed * dt;

    // Legere interaction douce avec la souris
    float dx = x - mouseX;
    float dy = y - mouseY;
    float d2 = dx * dx + dy * dy;
    if (d2 > 1 && d2 < 24000) {
      float d = sqrt(d2);
      float push = (1.0 - d / 155.0) * 0.65 * depth;
      x += (dx / d) * push;
      y += (dy / d) * push * 0.35;
    }

    if (y - size > height + 80) {
      reset(false);
    }
    if (x < -120) x = width + 80;
    if (x > width + 120) x = -80;
  }

  void display() {
    pushMatrix();
    translate(x, y);
    rotate(angle);

    // Ombre douce projetee sur la feuille
    noStroke();
    fill(30, 55, 90, int(14 * depth));
    pushMatrix();
    translate(5 * depth, 7 * depth);
    drawShapeGeom(type, size);
    popMatrix();

    // Forme principale translucide + contour net
    fill(fillCol);
    stroke(strokeCol);
    strokeWeight(lerp(1.4, 2.5, depth));
    drawShapeGeom(type, size);

    // Petit reflet geometrique interne
    noFill();
    stroke(255, 255, 255, int(90 * depth));
    strokeWeight(1.0);
    drawShapeGeom(type, size * 0.72);
    popMatrix();
  }
}

void drawShapeGeom(int type, float s) {
  float h = s * 0.5;
  if (type == 0) {
    rectMode(CENTER);
    rect(0, 0, s, s, 6);
    rectMode(CORNER);
  } else if (type == 1) {
    rectMode(CENTER);
    rect(0, 0, s * 1.32, s * 0.80, 6);
    rectMode(CORNER);
  } else if (type == 2) {
    ellipse(0, 0, s, s);
  } else if (type == 3) {
    triangle(0, -h * 1.05, h * 1.05, h * 0.88, -h * 1.05, h * 0.88);
  } else {
    quad(0, -h * 1.15, h * 0.92, 0, 0, h * 1.15, -h * 0.92, 0);
  }
}

ArrayList<FallingShape> fallingShapes = new ArrayList<FallingShape>();

void initFallingShapes() {
  fallingShapes.clear();
  for (int i = 0; i < 34; i++) {
    fallingShapes.add(new FallingShape(true));
  }
}

// Dessine un fond feuille a carreaux (cahier) propre sur une zone donnee
void drawGraphPaperBackground(float rx, float ry, float rw, float rh, boolean withRedMargin) {
  // Fond papier lumineux legerement creme-blanc
  noStroke();
  fill(250, 252, 255);
  rect(rx, ry, rw, rh);

  int minorStep = 24;
  int majorStep = 120;

  // Petits carreaux
  stroke(226, 236, 248);
  strokeWeight(1);
  for (float gx = rx + minorStep; gx < rx + rw; gx += minorStep) {
    line(gx, ry, gx, ry + rh);
  }
  for (float gy = ry + minorStep; gy < ry + rh; gy += minorStep) {
    line(rx, gy, rx + rw, gy);
  }

  // Grands carreaux (tous les 5 petits carreaux)
  stroke(196, 215, 238);
  strokeWeight(1.2);
  for (float gx = rx + majorStep; gx < rx + rw; gx += majorStep) {
    line(gx, ry, gx, ry + rh);
  }
  for (float gy = ry + majorStep; gy < ry + rh; gy += majorStep) {
    line(rx, gy, rx + rw, gy);
  }

  // Marge rouge verticale style cahier d'ecolier / bureau d'etude
  if (withRedMargin && rw > 300) {
    float marginX = rx + min(110, rw * 0.085);
    stroke(242, 168, 178, 175);
    strokeWeight(1.8);
    line(marginX, ry, marginX, ry + rh);
    stroke(242, 168, 178, 70);
    strokeWeight(1);
    line(marginX + 4, ry, marginX + 4, ry + rh);
  }
  noStroke();
}

void drawAnimatedMenuBackground() {
  drawGraphPaperBackground(0, 0, width, height, true);

  float dt = constrain(60.0 / max(15.0, frameRate), 0.5, 2.0);
  for (int i = 0; i < fallingShapes.size(); i++) {
    FallingShape fs = fallingShapes.get(i);
    fs.update(dt);
    fs.display();
  }
}

// =========================================================================
// COULEURS ET ICONES VECTORIELLES PARTAGEES (ZERO EMOJI MANQUANT WINDOWS)
// =========================================================================

color getNamedColor(String cName) {
  if (cName == null) return color(158, 158, 158);
  if (cName.equals("RED")) return color(239, 68, 68);
  if (cName.equals("GREEN")) return color(34, 197, 94);
  if (cName.equals("BLUE")) return color(59, 130, 246);
  if (cName.equals("YELLOW")) return color(250, 204, 21);
  if (cName.equals("ORANGE")) return color(249, 115, 22);
  if (cName.equals("PURPLE")) return color(168, 85, 247);
  if (cName.equals("DARK")) return color(30, 41, 59);
  return color(148, 163, 184);
}

String traduireCouleurFR(String cName) {
  if (cName == null || cName.equals("none") || cName.equals("NONE")) return "Vide";
  if (cName.equals("RED")) return "Rouge";
  if (cName.equals("GREEN")) return "Vert";
  if (cName.equals("BLUE")) return "Bleu";
  if (cName.equals("YELLOW")) return "Jaune";
  if (cName.equals("ORANGE")) return "Orange";
  if (cName.equals("PURPLE")) return "Violet";
  if (cName.equals("DARK")) return "Noir";
  if (cName.equals("GRAY")) return "Gris";
  return cName;
}

boolean pointInRect(float px, float py, float rx, float ry, float rw, float rh) {
  return px >= rx && px <= rx + rw && py >= ry && py <= ry + rh;
}

void drawMicIcon(float cx, float cy, float sc, color col) {
  pushMatrix();
  translate(cx, cy);
  scale(sc);
  noStroke();
  fill(col);
  rect(-3.5, -9, 7, 11.5, 3.5);
  noFill();
  stroke(col);
  strokeWeight(1.8);
  arc(0, -1, 13, 13, 0, PI);
  line(0, 5.5, 0, 9.5);
  line(-4.5, 9.5, 4.5, 9.5);
  noStroke();
  popMatrix();
}

void drawPenIcon(float cx, float cy, float sc, color col) {
  pushMatrix();
  translate(cx, cy);
  scale(sc);
  rotate(radians(40));
  noStroke();
  fill(col);
  rect(-2.8, -9, 5.6, 13, 1.5);
  triangle(-2.8, 4.5, 2.8, 4.5, 0, 9.5);
  popMatrix();
}

void drawCamIcon(float cx, float cy, float sc, color col) {
  pushMatrix();
  translate(cx, cy);
  scale(sc);
  noStroke();
  fill(col);
  rect(-9, -6, 13.5, 12, 3);
  triangle(4.5, 0, 10.5, -5, 10.5, 5);
  popMatrix();
}

void drawSlotsIcon(float cx, float cy, float sc, color col) {
  pushMatrix();
  translate(cx, cy);
  scale(sc);
  noFill();
  stroke(col);
  strokeWeight(1.8);
  rect(-7.5, -7.5, 15, 15, 3.5);
  noStroke();
  fill(col);
  rect(-3.5, -3.5, 7, 7, 1.5);
  popMatrix();
}

void drawPlayIcon(float cx, float cy, float sc, color col) {
  pushMatrix();
  translate(cx, cy);
  scale(sc);
  noStroke();
  fill(col);
  triangle(-5, -7, -5, 7, 8, 0);
  popMatrix();
}

void drawBookIcon(float cx, float cy, float sc, color col) {
  pushMatrix();
  translate(cx, cy);
  scale(sc);
  noFill();
  stroke(col);
  strokeWeight(1.8);
  rect(-8, -6.5, 8, 13, 1.5);
  rect(0, -6.5, 8, 13, 1.5);
  noStroke();
  popMatrix();
}

void drawUsersIcon(float cx, float cy, float sc, color col) {
  pushMatrix();
  translate(cx, cy);
  scale(sc);
  noStroke();
  fill(col);
  ellipse(0, -4.5, 6.5, 6.5);
  arc(0, 7.5, 14, 11, PI, TWO_PI);
  popMatrix();
}

void drawBugIcon(float cx, float cy, float sc, color col) {
  pushMatrix();
  translate(cx, cy);
  scale(sc);
  noFill();
  stroke(col);
  strokeWeight(1.7);
  ellipse(0, 1, 9, 11);
  line(-4.5, -2, -8, -4);
  line(4.5, -2, 8, -4);
  line(-5, 2, -8.5, 2);
  line(5, 2, 8.5, 2);
  line(-4.5, 5.5, -7.5, 7.5);
  line(4.5, 5.5, 7.5, 7.5);
  line(-2, -4.5, -4, -8);
  line(2, -4.5, 4, -8);
  noStroke();
  popMatrix();
}
