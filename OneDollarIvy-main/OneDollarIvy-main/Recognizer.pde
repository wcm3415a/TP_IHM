/*
 * Recognizer - Moteur $1 Omnidirectionnel (tous sens & tous coins)
 * Supporte carre, losange, triangle, cercle dans n'importe quel sens (horaire / anti-horaire)
 * et depuis n'importe quel point de depart, tout en conservant l'import/apprentissage personnalise.
 */

import java.io.*;
import java.util.ArrayList;
import java.util.StringTokenizer;

class Recognizer {
  float Infinity = 1e9;
  Template[] Templates = {};
  ArrayList<OrientedTemplate> CanonicalTemplates = new ArrayList<OrientedTemplate>();

  class OrientedTemplate {
    String Name;
    Point[] Points;
    float AngleRangeRad;
    OrientedTemplate(String name, Point[] pts, float angleRangeRad) {
      Name = name;
      Points = pts;
      AngleRangeRad = angleRangeRad;
    }
  }

  Recognizer() {
    initCanonicalTemplates();
  }

  void initCanonicalTemplates() {
    CanonicalTemplates.clear();
    // 1. CARRE (bords horizontaux/verticaux) : 4 coins + 4 milieux x 2 sens = 16 templates
    Point[] sq = {
      new Point(-1, -1), new Point(1, -1), new Point(1, 1), new Point(-1, 1)
    };
    addPolygonTemplates("carre", sq, radians(18), true);

    // 2. LOSANGE (bords diagonaux 45 deg) : 4 sommets + 4 milieux x 2 sens = 16 templates
    Point[] dia = {
      new Point(0, -1), new Point(1, 0), new Point(0, 1), new Point(-1, 0)
    };
    addPolygonTemplates("losange", dia, radians(16), true);

    // 3. TRIANGLE (pointe en haut et pointe en bas) : tous sommets & milieux x 2 sens
    Point[] triUp = {
      new Point(0, -1), new Point(1, 1), new Point(-1, 1)
    };
    Point[] triDown = {
      new Point(0, 1), new Point(-1, -1), new Point(1, -1)
    };
    addPolygonTemplates("triangle", triUp, radians(45), true);
    addPolygonTemplates("triangle", triDown, radians(45), true);

    // 4. CERCLE : 12 points de depart autour de 360 deg x 2 sens = 24 templates
    for (int deg = 0; deg < 360; deg += 30) {
      Point[] cw = new Point[73];
      Point[] ccw = new Point[73];
      for (int i = 0; i <= 72; i++) {
        float a = radians(deg + i * 5);
        cw[i] = new Point(cos(a), sin(a));
        ccw[72 - i] = new Point(cos(a), sin(a));
      }
      CanonicalTemplates.add(new OrientedTemplate("cercle", NormalizeOriented(cw), radians(18)));
      CanonicalTemplates.add(new OrientedTemplate("cercle", NormalizeOriented(ccw), radians(18)));
    }
  }

  void addPolygonTemplates(String name, Point[] verts, float angleRangeRad, boolean includeMidpoints) {
    int k = verts.length;
    for (int i = 0; i < k; i++) {
      Point[] fwd = new Point[k + 1];
      Point[] rev = new Point[k + 1];
      for (int j = 0; j < k; j++) {
        fwd[j] = verts[(i + j) % k];
      }
      fwd[k] = verts[i];
      for (int j = 0; j <= k; j++) {
        rev[j] = fwd[k - j];
      }
      CanonicalTemplates.add(new OrientedTemplate(name, NormalizeOriented(fwd), angleRangeRad));
      CanonicalTemplates.add(new OrientedTemplate(name, NormalizeOriented(rev), angleRangeRad));
    }

    if (includeMidpoints) {
      for (int i = 0; i < k; i++) {
        Point p1 = verts[i];
        Point p2 = verts[(i + 1) % k];
        Point mid = new Point((p1.X + p2.X) * 0.5, (p1.Y + p2.Y) * 0.5);
        Point[] fwd = new Point[k + 2];
        Point[] rev = new Point[k + 2];
        fwd[0] = mid;
        for (int j = 0; j < k; j++) {
          fwd[j + 1] = verts[(i + 1 + j) % k];
        }
        fwd[k + 1] = mid;
        for (int j = 0; j < fwd.length; j++) {
          rev[j] = fwd[fwd.length - 1 - j];
        }
        CanonicalTemplates.add(new OrientedTemplate(name, NormalizeOriented(fwd), angleRangeRad));
        CanonicalTemplates.add(new OrientedTemplate(name, NormalizeOriented(rev), angleRangeRad));
      }
    }
  }

  /* ===================================================== */
  Result Recognize(Point[] rawPoints) {
    if (rawPoints == null || rawPoints.length < 5) {
      return new Result("NONE", 0.0, 1.0);
    }

    Rectangle rawBox = BoundingBox(rawPoints);
    float maxDim = max(rawBox.Width, rawBox.Height);
    float minDim = min(rawBox.Width, rawBox.Height);
    if (PathLength(rawPoints) < 35.0 || maxDim < 20.0) {
      return new Result("NONE", 0.0, 1.0);
    }

    // 1. Reconnaissance canonique omnidirectionnelle (si forme non filiforme)
    String bestName = "NONE";
    float bestDist = Infinity;
    float sndBestDist = Infinity;

    if (minDim / maxDim >= 0.12) {
      Point[] pts = NormalizeOriented(rawPoints);
      String[] shapeNames = { "carre", "losange", "triangle", "cercle" };
      float[] bestPerShape = { Infinity, Infinity, Infinity, Infinity };

      for (int i = 0; i < CanonicalTemplates.size(); i++) {
        OrientedTemplate tpl = CanonicalTemplates.get(i);
        float d = DistanceAtBestAnglePts(pts, tpl.Points, -tpl.AngleRangeRad, tpl.AngleRangeRad, radians(2.0));
        int idx = shapeIndex(tpl.Name);
        if (idx >= 0 && d < bestPerShape[idx]) {
          bestPerShape[idx] = d;
        }
      }

      // Discriminateur geometrique invariant au sens de trace :
      // - Variance radiale (distingue cercle lisse vs polygone anguleux)
      // - Alignement axial cos(4*theta) : +1 pour carre (0/90 deg), -1 pour losange (45 deg), ~0 pour cercle
      float cv = RadialCV(pts);
      float ax = AxisAlignmentScore(pts);

      if (cv > 0.085) {
        bestPerShape[3] += (cv - 0.085) * 140.0;
      }
      if (abs(ax) > 0.28) {
        bestPerShape[3] += (abs(ax) - 0.28) * 35.0;
      }
      if (ax > 0.10) {
        bestPerShape[1] += ax * 40.0;
      } else if (ax < -0.10) {
        bestPerShape[0] += (-ax) * 40.0;
      }

      for (int s = 0; s < shapeNames.length; s++) {
        if (bestPerShape[s] < bestDist) {
          sndBestDist = bestDist;
          bestDist = bestPerShape[s];
          bestName = shapeNames[s];
        } else if (bestPerShape[s] < sndBestDist) {
          sndBestDist = bestPerShape[s];
        }
      }
    }

    // 2. Support des templates personnalises (ex: deplacer, supprimer, gestes appris via 'L')
    if (Templates.length > 0) {
      Point[] fwdClassic = NormalizeClassic(rawPoints);
      Point[] revRaw = ReversePoints(rawPoints);
      Point[] revClassic = NormalizeClassic(revRaw);
      float radRange = radians(45.0);
      float radPrec = radians(2.0);
      for (int i = 0; i < Templates.length; i++) {
        String tName = Templates[i].Name;
        if (shapeIndex(tName) >= 0) continue; // Les 4 formes de base sont gerees par le moteur omnidirectionnel
        float d1 = DistanceAtBestAngle(fwdClassic, Templates[i], -radRange, radRange, radPrec);
        float d2 = DistanceAtBestAngle(revClassic, Templates[i], -radRange, radRange, radPrec);
        float dNorm = min(d1, d2) * (141.42 / HalfDiagonal);
        if (dNorm < bestDist) {
          sndBestDist = bestDist;
          bestDist = dNorm;
          bestName = tName;
        } else if (dNorm < sndBestDist) {
          sndBestDist = dNorm;
        }
      }
    }

    float score = constrain(1.0 - (bestDist / 141.42), 0.0, 1.0);
    float otherScore = constrain(1.0 - (sndBestDist / 141.42), 0.0, 1.0);
    float ratio = (score > 0.001) ? (otherScore / score) : 1.0;

    if (!bestName.equals("NONE") && score > 0.65) {
      return new Result(bestName, score, ratio);
    }
    return new Result("NONE", score, 1.0);
  }

  int shapeIndex(String name) {
    if (name.equalsIgnoreCase("carre") || name.equalsIgnoreCase("square") || name.equalsIgnoreCase("rectangle")) return 0;
    if (name.equalsIgnoreCase("losange") || name.equalsIgnoreCase("diamond")) return 1;
    if (name.equalsIgnoreCase("triangle")) return 2;
    if (name.equalsIgnoreCase("cercle") || name.equalsIgnoreCase("circle")) return 3;
    return -1;
  }

  int AddTemplate(String name, Point[] points) {
    if (name == null || name.trim().equals("")) return 0;
    Templates = (Template[]) append(Templates, new Template(name.trim(), points));
    int num = 0;
    for (int i = 0; i < Templates.length; i++) {
      if (Templates[i].Name.equals(name.trim())) num++;
    }
    return num;
  }

  void DeleteUserTemplates() {
    Templates = new Template[0];
  }

  Point[] ReversePoints(Point[] pts) {
    Point[] rev = new Point[pts.length];
    for (int i = 0; i < pts.length; i++) {
      rev[i] = pts[pts.length - 1 - i];
    }
    return rev;
  }

  Point[] AutoClose(Point[] pts) {
    Rectangle box = BoundingBox(pts);
    float diag = sqrt(box.Width * box.Width + box.Height * box.Height);
    float gap = pts[0].distance(pts[pts.length - 1]);
    if (gap > 2.0 && gap < 0.45 * diag) {
      Point[] closed = new Point[pts.length + 1];
      arrayCopy(pts, closed, pts.length);
      closed[pts.length] = new Point(pts[0].X, pts[0].Y);
      return closed;
    }
    return pts;
  }

  Point[] NormalizeOriented(Point[] raw) {
    Point[] p = AutoClose(raw);
    p = ScaleToSquare(p, SquareSize);
    p = Resample(p, NumPoints);
    p = TranslateToOrigin(p);
    p = NormalizeRMS(p, 100.0);
    return p;
  }

  Point[] NormalizeClassic(Point[] raw) {
    Point[] p = Resample(raw, NumPoints);
    p = RotateToZero(p);
    p = ScaleToSquare(p, SquareSize);
    p = TranslateToOrigin(p);
    return p;
  }

  Point[] NormalizeRMS(Point[] points, float targetRms) {
    float sumSq = 0.0;
    for (int i = 0; i < points.length; i++) {
      sumSq += points[i].X * points[i].X + points[i].Y * points[i].Y;
    }
    float rms = sqrt(sumSq / max(1, points.length));
    if (rms < 1e-5) return points;
    float s = targetRms / rms;
    Point[] out = new Point[points.length];
    for (int i = 0; i < points.length; i++) {
      out[i] = new Point(points[i].X * s, points[i].Y * s);
    }
    return out;
  }

  float RadialCV(Point[] pts) {
    float[] rs = new float[pts.length];
    float mean = 0.0;
    for (int i = 0; i < pts.length; i++) {
      rs[i] = sqrt(pts[i].X * pts[i].X + pts[i].Y * pts[i].Y);
      mean += rs[i];
    }
    mean /= max(1, pts.length);
    float variance = 0.0;
    for (int i = 0; i < pts.length; i++) {
      float diff = rs[i] - mean;
      variance += diff * diff;
    }
    return sqrt(variance / max(1, pts.length)) / max(mean, 1e-5);
  }

  float AxisAlignmentScore(Point[] pts) {
    float num = 0.0;
    float den = 0.0;
    int step = 3;
    for (int i = 0; i < pts.length - step; i++) {
      float dx = pts[i + step].X - pts[i].X;
      float dy = pts[i + step].Y - pts[i].Y;
      float L = sqrt(dx * dx + dy * dy);
      if (L > 1e-4) {
        float ang = atan2(dy, dx);
        num += L * cos(4.0 * ang);
        den += L;
      }
    }
    return num / max(den, 1e-5);
  }

  /* ---------------------------------- */
  Point[] Resample(Point[] points, int n) {
    float totalLen = PathLength(points);
    if (totalLen < 1e-5) {
      Point[] flat = new Point[n];
      for (int i = 0; i < n; i++) flat[i] = new Point(points[0].X, points[0].Y);
      return flat;
    }
    float I = totalLen / (float)(n - 1);
    float D = 0.0;
    ArrayList<Point> src = new ArrayList<Point>();
    for (int i = 0; i < points.length; i++) {
      src.add(new Point(points[i].X, points[i].Y));
    }
    ArrayList<Point> out = new ArrayList<Point>();
    out.add(src.get(0));

    int idx = 1;
    while (idx < src.size()) {
      Point p1 = src.get(idx - 1);
      Point p2 = src.get(idx);
      float d = p1.distance(p2);
      if ((D + d) >= I && d > 1e-6) {
        float t = (I - D) / d;
        Point q = new Point(p1.X + t * (p2.X - p1.X), p1.Y + t * (p2.Y - p1.Y));
        out.add(q);
        src.add(idx, q);
        D = 0.0;
      } else {
        D += d;
      }
      idx++;
    }
    while (out.size() < n) {
      Point last = src.get(src.size() - 1);
      out.add(new Point(last.X, last.Y));
    }
    Point[] res = new Point[n];
    for (int i = 0; i < n; i++) res[i] = out.get(i);
    return res;
  }

  Point[] RotateToZero(Point[] points) {
    Point c = Centroid(points);
    float theta = atan2(c.Y - points[0].Y, c.X - points[0].X);
    return RotateBy(points, -theta);
  }

  Point[] ScaleToSquare(Point[] points, float sz) {
    Rectangle B = BoundingBox(points);
    float bw = max(B.Width, 1.0);
    float bh = max(B.Height, 1.0);
    Point[] newpoints = new Point[points.length];
    for (int i = 0; i < points.length; i++) {
      float qx = (points[i].X - B.X) * (sz / bw);
      float qy = (points[i].Y - B.Y) * (sz / bh);
      newpoints[i] = new Point(qx, qy);
    }
    return newpoints;
  }

  Point[] TranslateToOrigin(Point[] points) {
    Point c = Centroid(points);
    Point[] newpoints = new Point[points.length];
    for (int i = 0; i < points.length; i++) {
      newpoints[i] = new Point(points[i].X - c.X, points[i].Y - c.Y);
    }
    return newpoints;
  }

  Point[] RotateBy(Point[] points, float theta) {
    Point c = Centroid(points);
    float Cos = cos(theta);
    float Sin = sin(theta);
    Point[] newpoints = new Point[points.length];
    for (int i = 0; i < points.length; i++) {
      float dx = points[i].X - c.X;
      float dy = points[i].Y - c.Y;
      newpoints[i] = new Point(dx * Cos - dy * Sin + c.X, dx * Sin + dy * Cos + c.Y);
    }
    return newpoints;
  }

  float DistanceAtAngle(Point[] points, Template T, float theta) {
    return PathDistance(RotateBy(points, theta), T.Points);
  }

  float DistanceAtBestAngle(Point[] points, Template T, float a, float b, float threshold) {
    return DistanceAtBestAnglePts(points, T.Points, a, b, threshold);
  }

  float DistanceAtBestAnglePts(Point[] points, Point[] tplPts, float a, float b, float threshold) {
    float x1 = Phi * a + (1.0 - Phi) * b;
    float f1 = PathDistance(RotateBy(points, x1), tplPts);
    float x2 = (1.0 - Phi) * a + Phi * b;
    float f2 = PathDistance(RotateBy(points, x2), tplPts);
    while (abs(b - a) > threshold) {
      if (f1 < f2) {
        b = x2;
        x2 = x1;
        f2 = f1;
        x1 = Phi * a + (1.0 - Phi) * b;
        f1 = PathDistance(RotateBy(points, x1), tplPts);
      } else {
        a = x1;
        x1 = x2;
        f1 = f2;
        x2 = (1.0 - Phi) * a + Phi * b;
        f2 = PathDistance(RotateBy(points, x2), tplPts);
      }
    }
    return min(f1, f2);
  }

  float PathLength(Point[] points) {
    float d = 0.0;
    for (int i = 1; i < points.length; i++) {
      d += points[i - 1].distance(points[i]);
    }
    return d;
  }

  float PathDistance(Point[] pts1, Point[] pts2) {
    if (pts1.length != pts2.length) return Infinity;
    float d = 0.0;
    for (int i = 0; i < pts1.length; i++) {
      d += pts1[i].distance(pts2[i]);
    }
    return d / (float) pts1.length;
  }

  Rectangle BoundingBox(Point[] points) {
    float minX = Infinity;
    float maxX = -Infinity;
    float minY = Infinity;
    float maxY = -Infinity;
    for (int i = 0; i < points.length; i++) {
      minX = min(points[i].X, minX);
      maxX = max(points[i].X, maxX);
      minY = min(points[i].Y, minY);
      maxY = max(points[i].Y, maxY);
    }
    return new Rectangle(minX, minY, maxX - minX, maxY - minY);
  }

  Point Centroid(Point[] points) {
    float sx = 0.0;
    float sy = 0.0;
    for (int i = 0; i < points.length; i++) {
      sx += points[i].X;
      sy += points[i].Y;
    }
    return new Point(sx / max(1, points.length), sy / max(1, points.length));
  }

  void Export() {
    for (int i = 0; i < Templates.length; i++) {
      try {
        FileOutputStream fos = new FileOutputStream(dataPath("") + "/templates/" + Templates[i].Name + ".dat");
        DataOutputStream dos = new DataOutputStream(fos);
        for (int j = 0; j < Templates[i].Points.length; j++) {
          dos.writeFloat(Templates[i].Points[j].X);
          dos.writeFloat(Templates[i].Points[j].Y);
        }
        fos.close();
      } catch (Exception e) {}
    }
  }

  void Import() {
    Templates = new Template[0];
    try {
      File dir = new File(dataPath("") + "/templates");
      File[] liste = dir.listFiles();
      if (liste == null) return;
      for (File item : liste) {
        if (item.isFile() && item.getName().endsWith(".dat")) {
          StringTokenizer st = new StringTokenizer(item.getName(), ".");
          String filename = st.nextToken();
          FileInputStream fis = new FileInputStream(item);
          DataInputStream dis = new DataInputStream(fis);
          Point[] points = new Point[64];
          for (int i = 0; i < 64; i++) {
            float x = dis.readFloat();
            float y = dis.readFloat();
            points[i] = new Point(x, y);
          }
          fis.close();
          this.AddTemplate(filename, points);
        }
      }
    } catch (Exception e) {}
  }

  String[] getTemplatesName() {
    ArrayList<String> names = new ArrayList<String>();
    names.add("carre (omnidirectionnel)");
    names.add("losange (omnidirectionnel)");
    names.add("triangle (omnidirectionnel)");
    names.add("cercle (omnidirectionnel)");
    for (int i = 0; i < Templates.length; i++) {
      if (shapeIndex(Templates[i].Name) < 0) {
        names.add(Templates[i].Name);
      }
    }
    return names.toArray(new String[0]);
  }
}
