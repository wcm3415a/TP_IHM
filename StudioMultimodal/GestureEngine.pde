// =========================================================================
// MOTEUR DE GESTES 2D ($1 OMNIDIRECTIONNEL) + ZONE DE TRACE INTEGREE
// Fonctionne dans TOUS les sens (horaire / anti-horaire) et depuis n'importe
// quel coin ou bord pour : carre, losange, triangle, cercle.
// =========================================================================

class GPoint {
  float X, Y;
  GPoint(float x, float y) { X = x; Y = y; }
  float distance(GPoint o) { return dist(X, Y, o.X, o.Y); }
}

class GBBox {
  float X, Y, Width, Height;
  GBBox(float x, float y, float w, float h) { X = x; Y = y; Width = w; Height = h; }
}

class GResult {
  String Name;
  float Score;
  GResult(String n, float s) { Name = n; Score = s; }
}

class OrientedTemplate {
  String Name;
  GPoint[] Points;
  float AngleRangeRad;
  OrientedTemplate(String name, GPoint[] pts, float rng) {
    Name = name;
    Points = pts;
    AngleRangeRad = rng;
  }
}

class OmniGestureRecognizer {
  final int NUM_POINTS = 64;
  final float SQUARE_SIZE = 250.0;
  final float PHI = 0.5 * (-1.0 + sqrt(5.0));
  final float INF = 1e9;

  ArrayList<OrientedTemplate> templates = new ArrayList<OrientedTemplate>();

  OmniGestureRecognizer() {
    initTemplates();
  }

  void initTemplates() {
    templates.clear();

    // 1. CARRE (bords horizontaux/verticaux) : 4 coins + 4 milieux x 2 sens = 16 templates
    GPoint[] sq = {
      new GPoint(-1, -1), new GPoint(1, -1), new GPoint(1, 1), new GPoint(-1, 1)
    };
    addPolygonTemplates("carre", sq, radians(18), true);

    // 2. LOSANGE (diagonales 45 deg) : 4 sommets + 4 milieux x 2 sens = 16 templates
    GPoint[] dia = {
      new GPoint(0, -1), new GPoint(1, 0), new GPoint(0, 1), new GPoint(-1, 0)
    };
    addPolygonTemplates("losange", dia, radians(16), true);

    // 3. TRIANGLE (pointe haut + pointe bas) : tous sommets & milieux x 2 sens
    GPoint[] triUp = { new GPoint(0, -1), new GPoint(1, 1), new GPoint(-1, 1) };
    GPoint[] triDown = { new GPoint(0, 1), new GPoint(-1, -1), new GPoint(1, -1) };
    addPolygonTemplates("triangle", triUp, radians(45), true);
    addPolygonTemplates("triangle", triDown, radians(45), true);

    // 4. CERCLE : 12 points de depart x 2 sens = 24 templates
    for (int deg = 0; deg < 360; deg += 30) {
      GPoint[] cw = new GPoint[73];
      GPoint[] ccw = new GPoint[73];
      for (int i = 0; i <= 72; i++) {
        float a = radians(deg + i * 5);
        cw[i] = new GPoint(cos(a), sin(a));
        ccw[72 - i] = new GPoint(cos(a), sin(a));
      }
      templates.add(new OrientedTemplate("cercle", normalizeOriented(cw), radians(18)));
      templates.add(new OrientedTemplate("cercle", normalizeOriented(ccw), radians(18)));
    }
  }

  void addPolygonTemplates(String name, GPoint[] verts, float angleRangeRad, boolean includeMidpoints) {
    int k = verts.length;
    for (int i = 0; i < k; i++) {
      GPoint[] fwd = new GPoint[k + 1];
      GPoint[] rev = new GPoint[k + 1];
      for (int j = 0; j < k; j++) fwd[j] = verts[(i + j) % k];
      fwd[k] = verts[i];
      for (int j = 0; j <= k; j++) rev[j] = fwd[k - j];
      templates.add(new OrientedTemplate(name, normalizeOriented(fwd), angleRangeRad));
      templates.add(new OrientedTemplate(name, normalizeOriented(rev), angleRangeRad));
    }

    if (includeMidpoints) {
      for (int i = 0; i < k; i++) {
        GPoint p1 = verts[i];
        GPoint p2 = verts[(i + 1) % k];
        GPoint mid = new GPoint((p1.X + p2.X) * 0.5, (p1.Y + p2.Y) * 0.5);
        GPoint[] fwd = new GPoint[k + 2];
        GPoint[] rev = new GPoint[k + 2];
        fwd[0] = mid;
        for (int j = 0; j < k; j++) fwd[j + 1] = verts[(i + 1 + j) % k];
        fwd[k + 1] = mid;
        for (int j = 0; j < fwd.length; j++) rev[j] = fwd[fwd.length - 1 - j];
        templates.add(new OrientedTemplate(name, normalizeOriented(fwd), angleRangeRad));
        templates.add(new OrientedTemplate(name, normalizeOriented(rev), angleRangeRad));
      }
    }
  }

  GResult recognize(ArrayList<GPoint> rawList) {
    if (rawList == null || rawList.size() < 6) return new GResult("NONE", 0.0);
    GPoint[] raw = rawList.toArray(new GPoint[0]);
    GBBox box = boundingBox(raw);
    float maxDim = max(box.Width, box.Height);
    float minDim = min(box.Width, box.Height);
    if (pathLength(raw) < 35.0 || maxDim < 20.0 || (minDim / maxDim) < 0.12) {
      return new GResult("NONE", 0.0);
    }

    GPoint[] pts = normalizeOriented(raw);
    String[] names = { "carre", "losange", "triangle", "cercle" };
    float[] bestPerShape = { INF, INF, INF, INF };

    for (int i = 0; i < templates.size(); i++) {
      OrientedTemplate tpl = templates.get(i);
      float d = distAtBestAngle(pts, tpl.Points, -tpl.AngleRangeRad, tpl.AngleRangeRad, radians(2.0));
      int idx = shapeIdx(tpl.Name);
      if (idx >= 0 && d < bestPerShape[idx]) bestPerShape[idx] = d;
    }

    // Discriminateur invariant au sens : circularite radiale + alignement axial cos(4*theta)
    float cv = radialCV(pts);
    float ax = axisAlignmentScore(pts);

    if (cv > 0.085) bestPerShape[3] += (cv - 0.085) * 140.0;
    if (abs(ax) > 0.28) bestPerShape[3] += (abs(ax) - 0.28) * 35.0;
    if (ax > 0.10) bestPerShape[1] += ax * 40.0;
    else if (ax < -0.10) bestPerShape[0] += (-ax) * 40.0;

    String bestName = "NONE";
    float bestD = INF;
    for (int i = 0; i < names.length; i++) {
      if (bestPerShape[i] < bestD) {
        bestD = bestPerShape[i];
        bestName = names[i];
      }
    }

    float score = constrain(1.0 - (bestD / 141.42), 0.0, 1.0);
    if (score > 0.65) return new GResult(bestName, score);
    return new GResult("NONE", score);
  }

  int shapeIdx(String n) {
    if (n.equals("carre")) return 0;
    if (n.equals("losange")) return 1;
    if (n.equals("triangle")) return 2;
    if (n.equals("cercle")) return 3;
    return -1;
  }

  GPoint[] autoClose(GPoint[] pts) {
    GBBox box = boundingBox(pts);
    float diag = sqrt(box.Width * box.Width + box.Height * box.Height);
    float gap = pts[0].distance(pts[pts.length - 1]);
    if (gap > 2.0 && gap < 0.45 * diag) {
      GPoint[] out = new GPoint[pts.length + 1];
      arrayCopy(pts, out, pts.length);
      out[pts.length] = new GPoint(pts[0].X, pts[0].Y);
      return out;
    }
    return pts;
  }

  GPoint[] normalizeOriented(GPoint[] raw) {
    GPoint[] p = autoClose(raw);
    p = scaleToSquare(p, SQUARE_SIZE);
    p = resample(p, NUM_POINTS);
    p = translateToOrigin(p);
    p = normalizeRMS(p, 100.0);
    return p;
  }

  GPoint[] resample(GPoint[] points, int n) {
    float totalLen = pathLength(points);
    if (totalLen < 1e-5) {
      GPoint[] flat = new GPoint[n];
      for (int i = 0; i < n; i++) flat[i] = new GPoint(points[0].X, points[0].Y);
      return flat;
    }
    float I = totalLen / (float)(n - 1);
    float D = 0.0;
    ArrayList<GPoint> src = new ArrayList<GPoint>();
    for (int i = 0; i < points.length; i++) src.add(new GPoint(points[i].X, points[i].Y));
    ArrayList<GPoint> out = new ArrayList<GPoint>();
    out.add(src.get(0));
    int idx = 1;
    while (idx < src.size()) {
      GPoint p1 = src.get(idx - 1);
      GPoint p2 = src.get(idx);
      float d = p1.distance(p2);
      if ((D + d) >= I && d > 1e-6) {
        float t = (I - D) / d;
        GPoint q = new GPoint(p1.X + t * (p2.X - p1.X), p1.Y + t * (p2.Y - p1.Y));
        out.add(q);
        src.add(idx, q);
        D = 0.0;
      } else {
        D += d;
      }
      idx++;
    }
    while (out.size() < n) {
      GPoint last = src.get(src.size() - 1);
      out.add(new GPoint(last.X, last.Y));
    }
    GPoint[] res = new GPoint[n];
    for (int i = 0; i < n; i++) res[i] = out.get(i);
    return res;
  }

  GPoint[] scaleToSquare(GPoint[] pts, float sz) {
    GBBox b = boundingBox(pts);
    float bw = max(b.Width, 1.0);
    float bh = max(b.Height, 1.0);
    GPoint[] out = new GPoint[pts.length];
    for (int i = 0; i < pts.length; i++) {
      out[i] = new GPoint((pts[i].X - b.X) * (sz / bw), (pts[i].Y - b.Y) * (sz / bh));
    }
    return out;
  }

  GPoint[] translateToOrigin(GPoint[] pts) {
    GPoint c = centroid(pts);
    GPoint[] out = new GPoint[pts.length];
    for (int i = 0; i < pts.length; i++) out[i] = new GPoint(pts[i].X - c.X, pts[i].Y - c.Y);
    return out;
  }

  GPoint[] normalizeRMS(GPoint[] pts, float target) {
    float sumSq = 0;
    for (int i = 0; i < pts.length; i++) sumSq += pts[i].X * pts[i].X + pts[i].Y * pts[i].Y;
    float rms = sqrt(sumSq / max(1, pts.length));
    if (rms < 1e-5) return pts;
    float s = target / rms;
    GPoint[] out = new GPoint[pts.length];
    for (int i = 0; i < pts.length; i++) out[i] = new GPoint(pts[i].X * s, pts[i].Y * s);
    return out;
  }

  GPoint[] rotateBy(GPoint[] pts, float theta) {
    float c = cos(theta), s = sin(theta);
    GPoint[] out = new GPoint[pts.length];
    for (int i = 0; i < pts.length; i++) {
      out[i] = new GPoint(pts[i].X * c - pts[i].Y * s, pts[i].X * s + pts[i].Y * c);
    }
    return out;
  }

  float distAtBestAngle(GPoint[] pts, GPoint[] tpl, float a, float b, float thresh) {
    float x1 = PHI * a + (1.0 - PHI) * b;
    float f1 = pathDistance(rotateBy(pts, x1), tpl);
    float x2 = (1.0 - PHI) * a + PHI * b;
    float f2 = pathDistance(rotateBy(pts, x2), tpl);
    while (abs(b - a) > thresh) {
      if (f1 < f2) {
        b = x2; x2 = x1; f2 = f1;
        x1 = PHI * a + (1.0 - PHI) * b;
        f1 = pathDistance(rotateBy(pts, x1), tpl);
      } else {
        a = x1; x1 = x2; f1 = f2;
        x2 = (1.0 - PHI) * a + PHI * b;
        f2 = pathDistance(rotateBy(pts, x2), tpl);
      }
    }
    return min(f1, f2);
  }

  float pathLength(GPoint[] pts) {
    float d = 0;
    for (int i = 1; i < pts.length; i++) d += pts[i - 1].distance(pts[i]);
    return d;
  }

  float pathDistance(GPoint[] a, GPoint[] b) {
    float d = 0;
    for (int i = 0; i < a.length; i++) d += a[i].distance(b[i]);
    return d / max(1, a.length);
  }

  GBBox boundingBox(GPoint[] pts) {
    float minX = INF, maxX = -INF, minY = INF, maxY = -INF;
    for (int i = 0; i < pts.length; i++) {
      minX = min(minX, pts[i].X); maxX = max(maxX, pts[i].X);
      minY = min(minY, pts[i].Y); maxY = max(maxY, pts[i].Y);
    }
    return new GBBox(minX, minY, maxX - minX, maxY - minY);
  }

  GPoint centroid(GPoint[] pts) {
    float sx = 0, sy = 0;
    for (int i = 0; i < pts.length; i++) { sx += pts[i].X; sy += pts[i].Y; }
    return new GPoint(sx / max(1, pts.length), sy / max(1, pts.length));
  }

  float radialCV(GPoint[] pts) {
    float[] rs = new float[pts.length];
    float mean = 0;
    for (int i = 0; i < pts.length; i++) {
      rs[i] = sqrt(pts[i].X * pts[i].X + pts[i].Y * pts[i].Y);
      mean += rs[i];
    }
    mean /= max(1, pts.length);
    float variance = 0;
    for (int i = 0; i < pts.length; i++) { float df = rs[i] - mean; variance += df * df; }
    return sqrt(variance / max(1, pts.length)) / max(mean, 1e-5);
  }

  float axisAlignmentScore(GPoint[] pts) {
    float num = 0, den = 0;
    int step = 3;
    for (int i = 0; i < pts.length - step; i++) {
      float dx = pts[i + step].X - pts[i].X;
      float dy = pts[i + step].Y - pts[i].Y;
      float L = sqrt(dx * dx + dy * dy);
      if (L > 1e-4) {
        num += L * cos(4.0 * atan2(dy, dx));
        den += L;
      }
    }
    return num / max(den, 1e-5);
  }
}

// =========================================================================
// WIDGET ZONE DE DESSIN $1 INTEGRE DANS LA BARRE LATERALE
// =========================================================================

OmniGestureRecognizer gestureRecognizer;
ArrayList<GPoint> activeStroke = new ArrayList<GPoint>();
ArrayList<GPoint> lastStroke = new ArrayList<GPoint>();
boolean isDrawingGesture = false;
String lastGestureLabel = "";
float lastGestureScore = 0.0;
int lastGestureTimeMs = -9999;
boolean lastGestureSuccess = false;

// Rectangle courant de la zone de trace (mis a jour a chaque frame selon la taille ecran)
float padBoxX, padBoxY, padBoxW, padBoxH;

void initGesturePad() {
  gestureRecognizer = new OmniGestureRecognizer();
}

void drawGesturePadCard(float cx, float cy, float cw, float ch) {
  // Carte conteneur
  noStroke();
  fill(39, 46, 61);
  rect(cx, cy, cw, ch, 14);

  // En-tete
  drawPenIcon(cx + 22, cy + 22, 0.9, color(96, 165, 250));
  fill(96, 165, 250);
  textAlign(LEFT, CENTER);
  textSize(13.5);
  text("GESTE 2D ($1 TOUS SENS)", cx + 38, cy + 22);

  // Petites icones des 4 formes supportees a droite de l'en-tete
  float icoY = cy + 22;
  float icoX = cx + cw - 92;
  noFill();
  stroke(148, 163, 184);
  strokeWeight(1.5);
  rect(icoX, icoY - 6, 12, 12, 2);
  ellipse(icoX + 26, icoY, 12, 12);
  triangle(icoX + 46, icoY - 6, icoX + 40, icoY + 6, icoX + 52, icoY + 6);
  quad(icoX + 68, icoY - 7, icoX + 74, icoY, icoX + 68, icoY + 7, icoX + 62, icoY);
  noStroke();

  // Zone de dessin feuille a carreaux
  padBoxX = cx + 12;
  padBoxY = cy + 40;
  padBoxW = cw - 24;
  padBoxH = ch - 52;

  drawGraphPaperBackground(padBoxX, padBoxY, padBoxW, padBoxH, false);
  noFill();
  stroke(isDrawingGesture ? color(59, 130, 246) : color(180, 198, 222));
  strokeWeight(isDrawingGesture ? 2.2 : 1.4);
  rect(padBoxX, padBoxY, padBoxW, padBoxH);
  noStroke();

  // Texte d'indice discret si aucun trace recent
  boolean showRecent = (millis() - lastGestureTimeMs < 3500) && lastStroke.size() > 1;
  if (!isDrawingGesture && !showRecent) {
    fill(148, 163, 184);
    textAlign(CENTER, CENTER);
    textSize(12.5);
    text("Tracez ici : Carré, Cercle, Triangle ou Losange", padBoxX + padBoxW * 0.5, padBoxY + padBoxH * 0.5 - 8);
    textSize(11);
    fill(165, 180, 198);
    text("(Horaire ou anti-horaire, depuis n'importe quel coin)", padBoxX + padBoxW * 0.5, padBoxY + padBoxH * 0.5 + 12);
  }

  // Affichage du dernier trace ou trace en cours
  ArrayList<GPoint> strokeToDraw = isDrawingGesture ? activeStroke : (showRecent ? lastStroke : null);
  if (strokeToDraw != null && strokeToDraw.size() > 1) {
    color sc = isDrawingGesture ? color(37, 99, 235) : (lastGestureSuccess ? color(16, 185, 129) : color(239, 68, 68));
    // Lueur douce
    stroke(red(sc), green(sc), blue(sc), 55);
    strokeWeight(8);
    noFill();
    beginShape();
    for (int i = 0; i < strokeToDraw.size(); i++) {
      GPoint p = strokeToDraw.get(i);
      vertex(constrain(padBoxX + p.X, padBoxX + 3, padBoxX + padBoxW - 3),
             constrain(padBoxY + p.Y, padBoxY + 3, padBoxY + padBoxH - 3));
    }
    endShape();

    // Ligne principale nette
    stroke(sc);
    strokeWeight(3.2);
    beginShape();
    for (int i = 0; i < strokeToDraw.size(); i++) {
      GPoint p = strokeToDraw.get(i);
      vertex(constrain(padBoxX + p.X, padBoxX + 3, padBoxX + padBoxW - 3),
             constrain(padBoxY + p.Y, padBoxY + 3, padBoxY + padBoxH - 3));
    }
    endShape();
    noStroke();

    // Point de depart
    GPoint p0 = strokeToDraw.get(0);
    fill(249, 115, 22);
    ellipse(constrain(padBoxX + p0.X, padBoxX + 4, padBoxX + padBoxW - 4),
            constrain(padBoxY + p0.Y, padBoxY + 4, padBoxY + padBoxH - 4), 8, 8);
  }

  // Pastille de resultat en bas a droite de la zone
  if (millis() - lastGestureTimeMs < 3500 && !lastGestureLabel.equals("")) {
    String pill = lastGestureSuccess
      ? (traduireTemplateFR(lastGestureLabel) + "  •  " + int(lastGestureScore * 100) + "%")
      : "Non reconnu — réessayez";
    textSize(11.5);
    float pw = textWidth(pill) + 22;
    float px = padBoxX + padBoxW - pw - 8;
    float py = padBoxY + padBoxH - 30;
    fill(lastGestureSuccess ? color(16, 185, 129, 235) : color(239, 68, 68, 220));
    rect(px, py, pw, 22, 11);
    fill(255);
    textAlign(CENTER, CENTER);
    text(pill, px + pw * 0.5, py + 11);
  }
  textAlign(LEFT, BASELINE);
}

String traduireTemplateFR(String t) {
  if (t.equalsIgnoreCase("carre") || t.equalsIgnoreCase("square")) return "CARRÉ ✓";
  if (t.equalsIgnoreCase("cercle") || t.equalsIgnoreCase("circle")) return "CERCLE ✓";
  if (t.equalsIgnoreCase("triangle")) return "TRIANGLE ✓";
  if (t.equalsIgnoreCase("losange") || t.equalsIgnoreCase("diamond")) return "LOSANGE ✓";
  return t.toUpperCase();
}

boolean handleGesturePadPressed(float mx, float my) {
  if (pointInRect(mx, my, padBoxX, padBoxY, padBoxW, padBoxH)) {
    isDrawingGesture = true;
    activeStroke.clear();
    activeStroke.add(new GPoint(mx - padBoxX, my - padBoxY));
    return true;
  }
  return false;
}

void handleGesturePadDragged(float mx, float my) {
  if (isDrawingGesture) {
    float lx = constrain(mx - padBoxX, 2, padBoxW - 2);
    float ly = constrain(my - padBoxY, 2, padBoxH - 2);
    if (activeStroke.size() == 0 || activeStroke.get(activeStroke.size() - 1).distance(new GPoint(lx, ly)) >= 3.0) {
      activeStroke.add(new GPoint(lx, ly));
    }
  }
}

void handleGesturePadReleased() {
  if (!isDrawingGesture) return;
  isDrawingGesture = false;

  lastStroke = new ArrayList<GPoint>(activeStroke);
  GResult res = gestureRecognizer.recognize(activeStroke);
  lastGestureTimeMs = millis();

  if (!res.Name.equals("NONE")) {
    lastGestureLabel = res.Name;
    lastGestureScore = res.Score;
    lastGestureSuccess = true;
    emitGestureEvent(res.Name, res.Score, "Geste $1");
  } else {
    lastGestureLabel = "NONE";
    lastGestureScore = res.Score;
    lastGestureSuccess = false;
  }
}
