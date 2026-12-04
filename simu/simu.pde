import fr.dgac.ivy.*;

Ivy bus;

String[] labels = {
  "Créer",
  "Créer rectangle rouge ici",
  "Créer cercle de cette couleur",
  "Créer triangle ici de cette couleur",
  "Rouge",
  "Bleu",
  "Ici",
  "Déplacer ce rectangle rouge ici",
  "Supprimer cette forme",
  "Annuler"
};

String[] commandes = {
  "créer",
  "créer rectangle rouge ici",
  "créer cercle de cette couleur",
  "créer triangle ici de cette couleur",
  "rouge",
  "bleu",
  "ici",
  "déplacer ce rectangle rouge ici",
  "supprimer cette forme",
  "annuler"
};

void setup() {
  size(420, 480);
  surface.setTitle("Simulateur Vocal SRA5 (Ivy)");
  textSize(14);
  try {
    bus = new Ivy("SimulateurVocal", "Simulateur SRA5 prêt", null);
    bus.start("127.255.255.255:2010");
  } catch (IvyException ie) {
    println("Erreur Ivy : " + ie.getMessage());
  }
}

void draw() {
  background(32, 38, 48);
  fill(66, 165, 245);
  textAlign(CENTER, CENTER);
  textSize(16);
  text("SIMULATEUR VOCAL (SRA5)", width / 2, 24);
  textSize(13);

  for (int i = 0; i < labels.length; i++) {
    int bx = 30;
    int by = 52 + i * 41;
    int bw = width - 60;
    int bh = 34;
    boolean survol = mouseX >= bx && mouseX <= bx + bw && mouseY >= by && mouseY <= by + bh;
    fill(survol ? color(66, 165, 245) : color(52, 60, 74));
    noStroke();
    rect(bx, by, bw, bh, 8);
    fill(245);
    text("Dire : \"" + labels[i] + "\"", width / 2, by + bh / 2);
  }
}

void mousePressed() {
  for (int i = 0; i < labels.length; i++) {
    int bx = 30;
    int by = 52 + i * 41;
    int bw = width - 60;
    int bh = 34;
    if (mouseX >= bx && mouseX <= bx + bw && mouseY >= by && mouseY <= by + bh) {
      try {
        String msg = "sra5 Parsed='" + commandes[i] + "' Confidence=0.95 NP=1 Num_A=0";
        bus.sendMsg(msg);
        println(">>> Envoyé : " + msg);
      } catch (IvyException ie) {
        println("Erreur d'envoi : " + ie.getMessage());
      }
      return;
    }
  }
}
