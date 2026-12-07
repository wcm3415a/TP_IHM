// =========================================================================
// MOTEUR DE FUSION MULTIMODALE (MAE), BUS IVY & STREAM VIDEO CAMERA UDP
// =========================================================================

import fr.dgac.ivy.*;
import java.net.DatagramSocket;
import java.net.DatagramPacket;
import java.io.ByteArrayInputStream;
import javax.imageio.ImageIO;
import java.awt.image.BufferedImage;
import java.util.Locale;
import java.util.concurrent.ConcurrentLinkedQueue;

class CommandeMultimodale {
  String action = "none";
  String forme = "none";
  String couleur = "none";

  boolean positionRequise = false;
  boolean couleurRequise = false;
  boolean positionAvantCouleur = true;

  int x = -1, y = -1;
  long tempsClic = 0;
  String derniereCouleurCliquee = "NONE";
  long tempsClicCouleur = 0;
  final int DUREE_VALIDITE_CLIC = 5000;

  // Suivi strict des modalites (interdiction du monomodal : >= 2 modalites)
  boolean modVoix = false;
  boolean modGeste = false;
  boolean modPointage = false;
  boolean modePaletteActif = false;

  String dernierePhraseVoix = "";
  int dernierePhraseMs = -9999;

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
      logIvyEvent("Timeout : clic position expiré (> 5 s)");
    }
    if (!derniereCouleurCliquee.equals("NONE") && millis() - tempsClicCouleur > DUREE_VALIDITE_CLIC) {
      derniereCouleurCliquee = "NONE";
    }
  }

  void libererModePaletteSiBesoin() {
    if (modePaletteActif && !action.equals("MOVE") && !action.equals("DELETE") && !action.equals("CHANGE_COLOR")) {
      envoyerAnnulationPalette();
      modePaletteActif = false;
    }
  }

  void mettreAJourEtat() {
    libererModePaletteSiBesoin();

    // 1. CREATION
    if (action.equals("CREATE")) {
      if (forme.equals("none")) {
        etatCourant = ETAT_ATTENTE_INFO;
        return;
      }

      if (couleurRequise && !derniereCouleurCliquee.equals("NONE") && (!positionRequise || !positionAvantCouleur)) {
        couleur = derniereCouleurCliquee;
        derniereCouleurCliquee = "NONE";
        couleurRequise = false;
        modPointage = true;
      }

      if (positionRequise && couleurRequise) {
        if (positionAvantCouleur) {
          etatCourant = (x == -1 || y == -1) ? ETAT_ATTENTE_CLIC : ETAT_ATTENTE_COULEUR_DESIGNEE;
          return;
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

      // Garde-fou multimodal strict (>= 2 modalites)
      if (nbModalites() < 2) {
        etatCourant = ETAT_ATTENTE_CLIC;
        return;
      }

      int posX = (x != -1) ? x : int(random(90, max(160, paletteCtrl.vw - 90)));
      int posY = (y != -1) ? y : int(random(90, max(160, paletteCtrl.vh - 90)));
      envoyerCreation(posX, posY);
    }
    // 2. FORME SEULE (geste recu en premier)
    else if (action.equals("none") && !forme.equals("none")) {
      etatCourant = ETAT_ATTENTE_INFO;
    }
    // 3. DEPLACEMENT (avec desambiguisation type/couleur)
    else if (action.equals("MOVE")) {
      if (etatCourant != ETAT_ATTENTE_DESTINATION_MOVE) {
        etatCourant = ETAT_ATTENTE_SELECTION_MOVE;
        modePaletteActif = true;
        envoyerModeDeplacement(forme, couleur);
      }
    }
    // 4. SUPPRESSION
    else if (action.equals("DELETE")) {
      if (etatCourant != ETAT_ATTENTE_DELETE) {
        etatCourant = ETAT_ATTENTE_DELETE;
        modePaletteActif = true;
        envoyerModeSuppression();
      }
    }
    // 5. CHANGER COULEUR
    else if (action.equals("CHANGE_COLOR")) {
      if (!couleur.equals("none")) {
        if (etatCourant != ETAT_ATTENTE_COLOR) {
          etatCourant = ETAT_ATTENTE_COLOR;
          modePaletteActif = true;
          envoyerModeCouleur(couleur);
        }
      } else {
        etatCourant = ETAT_ATTENTE_INFO;
      }
    }
  }

  void traiterClicPalette(int clicX, int clicY, String couleurObjet, String typeObjet) {
    if (etatCourant == ETAT_ATTENTE_COULEUR_DESIGNEE ||
        (couleurRequise && (!positionRequise || !positionAvantCouleur || (x != -1 && y != -1)))) {
      if (!couleurObjet.equals("NONE")) {
        couleur = couleurObjet;
        couleurRequise = false;
        derniereCouleurCliquee = "NONE";
        modPointage = true;
        logIvyEvent("Couleur copiée depuis objet : " + traduireCouleurFR(couleur));
        mettreAJourEtat();
      } else {
        logIvyEvent("Info : cliquez sur une forme existante pour copier sa couleur");
      }
      return;
    }

    if (etatCourant == ETAT_INIT || etatCourant == ETAT_ATTENTE_INFO || etatCourant == ETAT_ATTENTE_CLIC) {
      x = clicX;
      y = clicY;
      tempsClic = millis();
      modPointage = true;
      if (!couleurObjet.equals("NONE")) {
        derniereCouleurCliquee = couleurObjet;
        tempsClicCouleur = millis();
      }
      mettreAJourEtat();
    }
  }

  void envoyerCreation(int posX, int posY) {
    String c = couleur.equals("none") ? "GRAY" : couleur;
    String ordre = "Palette CreerObjet type=" + forme + " x=" + posX + " y=" + posY + " couleur=" + c;
    envoyerBusIvy(ordre);
    paletteCtrl.creerObjet(forme, posX, posY, c);
    logIvyEvent("CRÉÉ : " + traduireForme(forme) + " " + traduireCouleurFR(c) + " (" + nbModalites() + " mod.)");
    reinitialiser();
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
    if (a.equals("CHANGE_COLOR")) return "PEINDRE";
    return a;
  }
}

// =========================================================================
// VARIABLES GLOBALES IVY, FUSION & CAMERA UDP
// =========================================================================

Ivy ivyBus;
boolean ivyConnected = false;
CommandeMultimodale fusionCmd = new CommandeMultimodale();
final float SEUIL_CONFIANCE_VOIX = 0.55;

volatile PImage camFrame = null;
volatile long lastCamTime = 0;
DatagramSocket videoSocket;
volatile boolean videoThreadRunning = false;

ConcurrentLinkedQueue<Runnable> uiEventQueue = new ConcurrentLinkedQueue<Runnable>();
ArrayList<String> ivyLogLines = new ArrayList<String>();
final int MAX_IVY_LOGS = 40;

void logIvyEvent(String msg) {
  String stamp = nf(hour(), 2) + ":" + nf(minute(), 2) + ":" + nf(second(), 2);
  synchronized (ivyLogLines) {
    ivyLogLines.add(0, "[" + stamp + "] " + msg);
    while (ivyLogLines.size() > MAX_IVY_LOGS) {
      ivyLogLines.remove(ivyLogLines.size() - 1);
    }
  }
}

void envoyerBusIvy(String msg) {
  if (ivyBus != null && ivyConnected) {
    try {
      ivyBus.sendMsg(msg);
    } catch (Exception e) {}
  }
}

void envoyerAnnulationPalette() {
  envoyerBusIvy("Palette AnnulerAction");
  paletteCtrl.resetMode();
}

void envoyerModeDeplacement(String formeFiltre, String coulFiltre) {
  envoyerBusIvy("Palette ModeDeplacement type=" + formeFiltre + " couleur=" + coulFiltre);
  paletteCtrl.activerModeDeplacement(formeFiltre, coulFiltre);
}

void envoyerModeSuppression() {
  envoyerBusIvy("Palette ModeSuppression");
  paletteCtrl.activerModeSuppression();
}

void envoyerModeCouleur(String coul) {
  envoyerBusIvy("Palette ModeCouleur couleur=" + coul);
  paletteCtrl.activerModeCouleur(coul);
}

// Dispatch unifie des evenements locaux (publie sur Ivy + execute localement)
void emitGestureEvent(String templateName, float score, String sourceLabel) {
  String scoreStr = String.format(Locale.US, "%.2f", score);
  envoyerBusIvy("OneDollarIvy Template=" + templateName + " Confidence=" + scoreStr);
  traiterGesteRecu(templateName, sourceLabel + " (" + int(score * 100) + "%)");
}

void emitSimulatedVoice(String phrase) {
  if (phrase == null || phrase.trim().equals("")) return;
  String clean = phrase.trim();
  String msg = "sra5 Parsed='" + clean + "' Confidence=0.95 NP=1 Num_A=0";
  envoyerBusIvy(msg);
  analyserCommandeVocale(clean, "0.95", "Simu");
}

void emitPaletteClick(int lx, int ly, String couleurObj, String typeObj) {
  envoyerBusIvy("Palette MouseClicked x=" + lx + " y=" + ly + " couleur=" + couleurObj + " type=" + typeObj);
  fusionCmd.traiterClicPalette(lx, ly, couleurObj, typeObj);
}

void emitPaletteSelected(String typeObj, String couleurObj) {
  envoyerBusIvy("Palette FormeSelectionnee type=" + typeObj + " couleur=" + couleurObj);
  fusionCmd.forme = typeObj;
  fusionCmd.couleur = couleurObj;
  fusionCmd.modPointage = true;
  fusionCmd.etatCourant = fusionCmd.ETAT_ATTENTE_DESTINATION_MOVE;
  logIvyEvent("Sélectionné : " + fusionCmd.traduireForme(typeObj) + " " + traduireCouleurFR(couleurObj));
}

void emitPaletteActionDone() {
  envoyerBusIvy("Palette ActionTerminee");
  logIvyEvent("Action terminée sur la Palette");
  fusionCmd.reinitialiser();
}

void initIvyAndVideo() {
  startVideoUdpServer();
  try {
    ivyBus = new Ivy("StudioMultimodal", "StudioMultimodal prêt", null);
    ivyBus.start("127.255.255.255:2010");
    ivyConnected = true;
    logIvyEvent("Bus Ivy connecté (127.255.255.255:2010)");

    // Voix reelle SRA5 en mode -p off (texte brut)
    ivyBus.bindMsg("^sra5 Text=(.*) Confidence=([^ ]+)", new IvyMessageListener() {
      public void receive(IvyClient client, final String[] args) {
        uiEventQueue.add(new Runnable() {
          public void run() {
            analyserCommandeVocale(args[0], args[1], "SRA5");
          }
        });
      }
    });

    // Voix reelle SRA5 en mode -p on (tags semantiques) ET simulateur externe simu.pde
    ivyBus.bindMsg("^sra5 Parsed=(.*) Confidence=([^ ]+)", new IvyMessageListener() {
      public void receive(IvyClient client, final String[] args) {
        uiEventQueue.add(new Runnable() {
          public void run() {
            traiterMessageSra5Parsed(args[0], args[1]);
          }
        });
      }
    });

    // Evenements de diagnostic SRA5 (grammaire chargee / parole rejetee)
    ivyBus.bindMsg("^sra5 Event=(.*)", new IvyMessageListener() {
      public void receive(IvyClient client, final String[] args) {
        uiEventQueue.add(new Runnable() {
          public void run() {
            String evt = args[0].trim();
            if (evt.equals("Speech_Rejected")) {
              logIvyEvent("SRA5 : parole non reconnue");
            } else if (evt.equals("Grammar_Loaded")) {
              sra5StatusText = "Actif";
              logIvyEvent("SRA5 : grammaire chargée");
            } else if (evt.equals("Grammar_Error")) {
              sra5StatusText = "Erreur";
              logIvyEvent("SRA5 : erreur de grammaire");
            }
          }
        });
      }
    });

    // Gestes externes (camera_gesture.py ou OneDollarIvy externe)
    ivyBus.bindMsg("^OneDollarIvy Template=([^ ]+) Confidence=(.*)", new IvyMessageListener() {
      public void receive(IvyClient client, final String[] args) {
        uiEventQueue.add(new Runnable() {
          public void run() {
            traiterGesteRecu(args[0].trim(), "Caméra/Ivy");
          }
        });
      }
    });

    // Compatibilite avec agents externes Palette si jamais lances
    ivyBus.bindMsg("^Palette MouseClicked x=([0-9]+) y=([0-9]+) couleur=([^ ]+) type=([^ ]+)", new IvyMessageListener() {
      public void receive(IvyClient client, final String[] args) {
        uiEventQueue.add(new Runnable() {
          public void run() {
            fusionCmd.traiterClicPalette(int(args[0]), int(args[1]), args[2].trim(), args[3].trim());
          }
        });
      }
    });

    ivyBus.bindMsg("^Palette FormeSelectionnee type=(.*) couleur=(.*)", new IvyMessageListener() {
      public void receive(IvyClient client, final String[] args) {
        uiEventQueue.add(new Runnable() {
          public void run() {
            fusionCmd.forme = args[0].trim();
            fusionCmd.couleur = args[1].trim();
            fusionCmd.modPointage = true;
            fusionCmd.etatCourant = fusionCmd.ETAT_ATTENTE_DESTINATION_MOVE;
          }
        });
      }
    });

    ivyBus.bindMsg("^Palette ActionTerminee", new IvyMessageListener() {
      public void receive(IvyClient client, final String[] args) {
        uiEventQueue.add(new Runnable() {
          public void run() {
            fusionCmd.reinitialiser();
          }
        });
      }
    });

  } catch (Exception e) {
    ivyConnected = false;
    logIvyEvent("Bus Ivy hors-ligne (mode local actif)");
  }
}

void drainUiEvents() {
  Runnable r;
  while ((r = uiEventQueue.poll()) != null) {
    try { r.run(); } catch (Exception e) {}
  }
}

void traiterGesteRecu(String geste, String source) {
  if (geste == null || geste.equals("") || geste.equalsIgnoreCase("NONE")) return;
  fusionCmd.modGeste = true;

  if (geste.equalsIgnoreCase("deplacer") || geste.equalsIgnoreCase("move") || geste.equalsIgnoreCase("fleche")) {
    fusionCmd.action = "MOVE";
  } else if (geste.equalsIgnoreCase("supprimer") || geste.equalsIgnoreCase("delete")) {
    fusionCmd.action = "DELETE";
  } else if (geste.equalsIgnoreCase("rectangle") || geste.equalsIgnoreCase("rect")) {
    fusionCmd.forme = "RECTANGLE";
  } else if (geste.equalsIgnoreCase("circle") || geste.equalsIgnoreCase("cercle")) {
    fusionCmd.forme = "CIRCLE";
  } else if (geste.equalsIgnoreCase("triangle")) {
    fusionCmd.forme = "TRIANGLE";
  } else if (geste.equalsIgnoreCase("diamond") || geste.equalsIgnoreCase("losange")) {
    fusionCmd.forme = "DIAMOND";
  } else if (geste.equalsIgnoreCase("square") || geste.equalsIgnoreCase("carre")) {
    fusionCmd.forme = "SQUARE";
  }

  logIvyEvent("Geste [" + source + "] : " + geste);
  fusionCmd.mettreAJourEtat();
}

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

  // Format semantique emis par sra5.exe -p on :
  // action=CREATE where=NONE form=SQUARE color=RED localisation=THERE
  if (clean.contains("action=") || clean.contains("form=") || clean.contains("color=") || clean.contains("localisation=")) {
    analyserCommandeSemantique(clean, confStr, "SRA5");
  } else {
    // Format phrase naturelle emis par simu.pde ou Debug
    analyserCommandeVocale(clean, confStr, "SimuExterne");
  }
}

void analyserCommandeSemantique(String payload, String confStr, String source) {
  float conf = parserConfiance(confStr);
  if (conf < SEUIL_CONFIANCE_VOIX) {
    logIvyEvent("Voix ignorée (conf=" + nf(conf, 1, 2) + ") : " + payload);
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

  ArrayList<String> parts = new ArrayList<String>();
  if (!actionVoc.equalsIgnoreCase("none")) {
    if (actionVoc.equalsIgnoreCase("CANCEL")) parts.add("annuler");
    else if (actionVoc.equalsIgnoreCase("QUIT")) parts.add("quitter");
    else if (actionVoc.equalsIgnoreCase("SWITCH")) parts.add("modifier");
    else parts.add(fusionCmd.traduireAction(actionVoc.toUpperCase()).toLowerCase());
  }
  if (!formVoc.equalsIgnoreCase("none")) {
    parts.add(fusionCmd.traduireForme(formVoc.toUpperCase()).toLowerCase());
  }
  if (colorVoc.equalsIgnoreCase("THIS_COLOR")) {
    parts.add("de cette couleur");
  } else if (!colorVoc.equalsIgnoreCase("none")) {
    parts.add(traduireCouleurFR(colorVoc.toUpperCase()).toLowerCase());
  }
  if (locVoc.equalsIgnoreCase("THERE")) {
    parts.add("ici");
  }
  String resume = parts.size() > 0 ? join(parts.toArray(new String[0]), " ") : payload;

  fusionCmd.dernierePhraseVoix = resume;
  fusionCmd.dernierePhraseMs = millis();
  logIvyEvent("Voix [" + source + " " + int(conf * 100) + "%] : \"" + resume + "\"");

  // Annulation
  if (actionVoc.equalsIgnoreCase("CANCEL") || actionVoc.equalsIgnoreCase("QUIT")) {
    fusionCmd.reinitialiser();
    envoyerAnnulationPalette();
    return;
  }

  fusionCmd.modVoix = true;

  // 1. Action
  if (!actionVoc.equalsIgnoreCase("none")) {
    if (actionVoc.equalsIgnoreCase("SWITCH")) fusionCmd.action = "CHANGE_COLOR";
    else fusionCmd.action = actionVoc.toUpperCase();
  }

  // 2. Forme
  if (!formVoc.equalsIgnoreCase("none")) {
    String f = formVoc.toUpperCase();
    if (f.equals("CERCLE")) f = "CIRCLE";
    else if (f.equals("CARRE")) f = "SQUARE";
    else if (f.equals("LOSANGE")) f = "DIAMOND";
    fusionCmd.forme = f;
  }

  // 3. Couleur explicite ou "de cette couleur"
  boolean ditCetteCouleur = colorVoc.equalsIgnoreCase("THIS_COLOR");
  if (ditCetteCouleur) {
    fusionCmd.couleurRequise = true;
    fusionCmd.couleur = "none";
  } else if (!colorVoc.equalsIgnoreCase("none")) {
    fusionCmd.couleur = colorVoc.toUpperCase();
    fusionCmd.couleurRequise = false;
  }

  // 4. Localisation ("ici", "la", "a cet endroit")
  boolean ditIci = locVoc.equalsIgnoreCase("THERE");
  if (ditIci) {
    if (!fusionCmd.positionRequise && fusionCmd.couleurRequise && !ditCetteCouleur) {
      fusionCmd.positionAvantCouleur = false;
    } else {
      fusionCmd.positionAvantCouleur = true;
    }
    fusionCmd.positionRequise = true;
  } else if (ditCetteCouleur && fusionCmd.positionRequise) {
    fusionCmd.positionAvantCouleur = true;
  }

  fusionCmd.mettreAJourEtat();
}

void analyserCommandeVocale(String phraseBrute, String confStr, String source) {
  float conf = parserConfiance(confStr);

  if (conf < SEUIL_CONFIANCE_VOIX) {
    logIvyEvent("Voix ignorée (conf=" + nf(conf, 1, 2) + ") : " + phraseBrute);
    return;
  }

  String phrase = phraseBrute.toLowerCase().replace("'", " ").replace(",", " ").replace(".", " ").trim();
  while (phrase.contains("  ")) phrase = phrase.replace("  ", " ");
  fusionCmd.dernierePhraseVoix = phraseBrute.trim();
  fusionCmd.dernierePhraseMs = millis();
  logIvyEvent("Voix [" + source + "] : \"" + phrase + "\"");

  // Annulation
  if (contientMot(phrase, "annuler") || contientMot(phrase, "quitter") || contientMot(phrase, "arrêter") || contientMot(phrase, "arreter")) {
    fusionCmd.reinitialiser();
    envoyerAnnulationPalette();
    return;
  }

  fusionCmd.modVoix = true;

  // 1. Action
  if (contientMot(phrase, "créer") || contientMot(phrase, "creer") || contientMot(phrase, "dessiner") || contientMot(phrase, "tracer") || contientMot(phrase, "ajouter")) {
    fusionCmd.action = "CREATE";
  } else if (contientMot(phrase, "supprimer") || contientMot(phrase, "effacer") || contientMot(phrase, "détruire") || contientMot(phrase, "detruire")) {
    fusionCmd.action = "DELETE";
  } else if (contientMot(phrase, "déplacer") || contientMot(phrase, "deplacer") || contientMot(phrase, "bouger")) {
    fusionCmd.action = "MOVE";
  } else if (contientMot(phrase, "modifier") || contientMot(phrase, "changer") || contientMot(phrase, "colorier") || contientMot(phrase, "peindre")) {
    fusionCmd.action = "CHANGE_COLOR";
  }

  // 2. Forme
  if (contientMot(phrase, "rectangle")) fusionCmd.forme = "RECTANGLE";
  else if (contientMot(phrase, "cercle") || contientMot(phrase, "rond") || contientMot(phrase, "ellipse")) fusionCmd.forme = "CIRCLE";
  else if (contientMot(phrase, "triangle")) fusionCmd.forme = "TRIANGLE";
  else if (contientMot(phrase, "losange")) fusionCmd.forme = "DIAMOND";
  else if (contientMot(phrase, "carré") || contientMot(phrase, "carre")) fusionCmd.forme = "SQUARE";

  // 3. Couleur explicite ou "de cette couleur"
  int idxCetteCouleur = phrase.indexOf("cette couleur");
  if (idxCetteCouleur != -1) {
    fusionCmd.couleurRequise = true;
    fusionCmd.couleur = "none";
  } else {
    if (contientMot(phrase, "rouge")) { fusionCmd.couleur = "RED"; fusionCmd.couleurRequise = false; }
    else if (contientMot(phrase, "vert") || contientMot(phrase, "verte")) { fusionCmd.couleur = "GREEN"; fusionCmd.couleurRequise = false; }
    else if (contientMot(phrase, "bleu") || contientMot(phrase, "bleue")) { fusionCmd.couleur = "BLUE"; fusionCmd.couleurRequise = false; }
    else if (contientMot(phrase, "jaune")) { fusionCmd.couleur = "YELLOW"; fusionCmd.couleurRequise = false; }
    else if (contientMot(phrase, "noir") || contientMot(phrase, "noire")) { fusionCmd.couleur = "DARK"; fusionCmd.couleurRequise = false; }
    else if (contientMot(phrase, "orange")) { fusionCmd.couleur = "ORANGE"; fusionCmd.couleurRequise = false; }
    else if (contientMot(phrase, "violet") || contientMot(phrase, "violette") || contientMot(phrase, "mauve")) { fusionCmd.couleur = "PURPLE"; fusionCmd.couleurRequise = false; }
  }

  // 4. Localisation ("ici", "la", "a cet endroit") + ordre relatif
  int idxIci = -1;
  if (contientMot(phrase, "ici")) idxIci = phrase.indexOf("ici");
  else if (contientMot(phrase, "là") || contientMot(phrase, "la")) {
    // Eviter de confondre l'article "la" devant un nom ("la forme") avec l'adverbe "là"
    if (contientMot(phrase, "là")) idxIci = phrase.indexOf("là");
  } else if (phrase.contains("cet endroit")) {
    idxIci = phrase.indexOf("cet endroit");
  }

  if (idxIci != -1) {
    if (!fusionCmd.positionRequise && fusionCmd.couleurRequise && idxCetteCouleur == -1) {
      fusionCmd.positionAvantCouleur = false;
    } else if (idxCetteCouleur != -1) {
      fusionCmd.positionAvantCouleur = (idxIci < idxCetteCouleur);
    } else {
      fusionCmd.positionAvantCouleur = true;
    }
    fusionCmd.positionRequise = true;
  } else if (idxCetteCouleur != -1 && fusionCmd.positionRequise) {
    fusionCmd.positionAvantCouleur = true;
  }

  fusionCmd.mettreAJourEtat();
}

void startVideoUdpServer() {
  if (videoThreadRunning) return;
  videoThreadRunning = true;
  Thread t = new Thread(new Runnable() {
    public void run() {
      try {
        videoSocket = new DatagramSocket(5005);
        byte[] buffer = new byte[65507];
        while (videoThreadRunning) {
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
        // Arret propre a la fermeture
      }
    }
  });
  t.setDaemon(true);
  t.start();
}

// =========================================================================
// CARTES LATERALES : CAMERA 3D & MEMOIRE DE FUSION (SLOTS + FEEDBACK)
// =========================================================================

void drawCameraCard(float cx, float cy, float cw, float ch) {
  noStroke();
  fill(39, 46, 61);
  rect(cx, cy, cw, ch, 14);

  drawCamIcon(cx + 22, cy + 21, 0.9, color(96, 165, 250));
  fill(96, 165, 250);
  textAlign(LEFT, CENTER);
  textSize(13.5);
  text("CAMÉRA 3D (DOIGTS)", cx + 38, cy + 21);

  boolean camLive = (camFrame != null && millis() - lastCamTime < 3000);
  fill(camLive ? color(34, 197, 94) : color(100, 116, 139));
  ellipse(cx + cw - 72, cy + 21, 8, 8);
  fill(camLive ? color(134, 239, 172) : color(148, 163, 184));
  textSize(11);
  text(camLive ? "En direct" : "Inactif", cx + cw - 62, cy + 21);

  float vidAreaX = cx + 12;
  float vidAreaY = cy + 38;
  float vidAreaW = cw - 24;
  float vidAreaH = ch - 64;

  // Respect du ratio 16:9 sans deformation
  float drawW = vidAreaW;
  float drawH = drawW * 9.0 / 16.0;
  if (drawH > vidAreaH) {
    drawH = vidAreaH;
    drawW = drawH * 16.0 / 9.0;
  }
  float drawX = vidAreaX + (vidAreaW - drawW) * 0.5;
  float drawY = vidAreaY + (vidAreaH - drawH) * 0.5;

  fill(22, 27, 38);
  rect(vidAreaX, vidAreaY, vidAreaW, vidAreaH, 10);

  if (camLive) {
    image(camFrame, drawX, drawY, drawW, drawH);
  } else {
    drawCamIcon(vidAreaX + vidAreaW * 0.5, vidAreaY + vidAreaH * 0.5 - 12, 1.35, color(71, 85, 105));
    fill(148, 163, 184);
    textAlign(CENTER, CENTER);
    textSize(12);
    text(cameraProcessRunning ? "Connexion à la webcam..." : "Aucune webcam détectée", vidAreaX + vidAreaW * 0.5, vidAreaY + vidAreaH * 0.5 + 14);
  }

  fill(148, 163, 184);
  textAlign(CENTER, CENTER);
  textSize(11);
  text("1: Carré   |   2: Cercle   |   3: Triangle   |   4: Losange", cx + cw * 0.5, cy + ch - 13);
  textAlign(LEFT, BASELINE);
}

void drawFusionCard(float cx, float cy, float cw, float ch) {
  noStroke();
  fill(39, 46, 61);
  rect(cx, cy, cw, ch, 14);

  // En-tete + badges modalites actives
  drawSlotsIcon(cx + 22, cy + 22, 0.9, color(74, 222, 128));
  fill(74, 222, 128);
  textAlign(LEFT, CENTER);
  textSize(13.5);
  text("MÉMOIRE DE FUSION", cx + 38, cy + 22);

  float badgeW = 50;
  float bx = cx + cw - (badgeW * 3 + 22);
  drawModalityPill("Voix", fusionCmd.modVoix, bx, cy + 11, badgeW, 22);
  drawModalityPill("Geste", fusionCmd.modGeste, bx + badgeW + 6, cy + 11, badgeW, 22);
  drawModalityPill("Clic", fusionCmd.modPointage, bx + (badgeW + 6) * 2, cy + 11, badgeW, 22);

  // 4 Slots en grille 2x2 compacte et tres lisible
  float pad = 12;
  float colW = (cw - pad * 3) * 0.5;
  float rowH = 34;
  float sY1 = cy + 44;
  float sY2 = sY1 + rowH + 8;

  drawSlotBox("Action", fusionCmd.traduireAction(fusionCmd.action), !fusionCmd.action.equals("none"), "none",
              cx + pad, sY1, colW, rowH);
  drawSlotBox("Forme", fusionCmd.traduireForme(fusionCmd.forme), !fusionCmd.forme.equals("none"), "none",
              cx + pad * 2 + colW, sY1, colW, rowH);

  String txtCol = fusionCmd.couleurRequise ? "Clic forme..." : traduireCouleurFR(fusionCmd.couleur);
  boolean colAct = fusionCmd.couleurRequise || !fusionCmd.couleur.equals("none");
  drawSlotBox("Couleur", txtCol, colAct, fusionCmd.couleur,
              cx + pad, sY2, colW, rowH);

  String txtPos = "Auto";
  boolean posAct = false;
  if (fusionCmd.x != -1) {
    int rem = max(0, (fusionCmd.DUREE_VALIDITE_CLIC - (millis() - (int)fusionCmd.tempsClic)) / 1000 + 1);
    txtPos = fusionCmd.x + "," + fusionCmd.y + " (" + rem + "s)";
    posAct = true;
  } else if (fusionCmd.positionRequise) {
    txtPos = "Clic palette...";
    posAct = true;
  }
  drawSlotBox("Position", txtPos, posAct, "none",
              cx + pad * 2 + colW, sY2, colW, rowH);

  // Zone Feedback dynamique + Apercu forme vibrante + Jauge 5s
  float fbX = cx + pad;
  float fbY = sY2 + rowH + 10;
  float fbW = cw - pad * 2;
  float fbH = max(72, ch - (fbY - cy) - 12);

  fill(28, 34, 47);
  rect(fbX, fbY, fbW, fbH, 10);

  drawFusionFeedbackBox(fbX, fbY, fbW, fbH);
}

void drawModalityPill(String label, boolean actif, float px, float py, float pw, float ph) {
  noStroke();
  fill(actif ? color(22, 163, 74) : color(56, 66, 84));
  rect(px, py, pw, ph, ph * 0.5);
  fill(actif ? 255 : 148);
  textAlign(CENTER, CENTER);
  textSize(11);
  text(label, px + pw * 0.5, py + ph * 0.5);
  textAlign(LEFT, BASELINE);
}

void drawSlotBox(String label, String val, boolean actif, String colorSwatch, float sx, float sy, float sw, float sh) {
  noStroke();
  fill(actif ? color(30, 58, 105) : color(31, 37, 50));
  stroke(actif ? color(59, 130, 246) : color(55, 65, 81));
  strokeWeight(1.2);
  rect(sx, sy, sw, sh, 9);
  noStroke();

  fill(148, 163, 184);
  textAlign(LEFT, CENTER);
  textSize(10.5);
  text(label, sx + 8, sy + sh * 0.5);

  float rightEdge = sx + sw - 8;
  if (actif && !colorSwatch.equals("none") && !colorSwatch.equals("NONE")) {
    fill(getNamedColor(colorSwatch));
    stroke(255, 180);
    strokeWeight(1);
    ellipse(rightEdge - 7, sy + sh * 0.5, 12, 12);
    noStroke();
    rightEdge -= 18;
  }

  fill(actif ? color(248, 250, 252) : color(100, 116, 139));
  textAlign(RIGHT, CENTER);
  textSize(12);
  text(actif ? val : "Vide", rightEdge, sy + sh * 0.5);
  textAlign(LEFT, BASELINE);
}

void drawFusionFeedbackBox(float x, float y, float w, float h) {
  String title = "Système prêt — En écoute";
  String hint = "Combinez Voix / Debug [D], Geste 2D, Caméra ou Clic";
  color accent = color(148, 163, 184);
  boolean showPreview = false;

  int st = fusionCmd.etatCourant;
  if (st == fusionCmd.ETAT_ATTENTE_INFO && !fusionCmd.forme.equals("none") && fusionCmd.action.equals("none")) {
    title = "FORME EN ATTENTE : " + fusionCmd.traduireForme(fusionCmd.forme);
    hint = "Dites \"Créer\" (ou \"Créer en rouge ici\")";
    accent = color(96, 165, 250);
    showPreview = true;
  } else if (st == fusionCmd.ETAT_ATTENTE_INFO && fusionCmd.forme.equals("none") && fusionCmd.action.equals("CREATE")) {
    title = "QUELLE FORME ?";
    hint = "Tracez sur $1, montrez 1–4 doigts ou dites une forme";
    accent = color(96, 165, 250);
  } else if (st == fusionCmd.ETAT_ATTENTE_INFO && fusionCmd.action.equals("CHANGE_COLOR")) {
    title = "QUELLE COULEUR ?";
    hint = "Dites une couleur (Rouge, Bleu, Vert, Jaune...)";
    accent = color(96, 165, 250);
  } else if (st == fusionCmd.ETAT_ATTENTE_COULEUR_DESIGNEE) {
    title = "COPIE « DE CETTE COULEUR »";
    hint = "Cliquez sur une forme existante de la Palette";
    accent = color(192, 132, 252);
    showPreview = true;
  } else if (st == fusionCmd.ETAT_ATTENTE_CLIC && !fusionCmd.positionRequise && fusionCmd.nbModalites() < 2) {
    title = "CONTRAINTE MULTIMODALE (< 2)";
    hint = "Voix seule : cliquez sur la Palette ou faites un geste";
    accent = color(251, 191, 36);
    showPreview = true;
  } else if (st == fusionCmd.ETAT_ATTENTE_CLIC) {
    title = "CLIQUEZ SUR LA PALETTE";
    hint = "Pointez où placer votre " + fusionCmd.traduireForme(fusionCmd.forme);
    accent = color(251, 191, 36);
    showPreview = true;
  } else if (st == fusionCmd.ETAT_ATTENTE_SELECTION_MOVE) {
    title = "DÉPLACEMENT (1/2) — SÉLECTION";
    hint = "Cliquez sur la forme cible dans la Palette";
    accent = color(251, 146, 60);
  } else if (st == fusionCmd.ETAT_ATTENTE_DESTINATION_MOVE) {
    title = "DÉPLACEMENT (2/2) — DESTINATION";
    hint = "Cliquez où déposer la forme sur la Palette";
    accent = color(74, 222, 128);
    showPreview = true;
  } else if (st == fusionCmd.ETAT_ATTENTE_DELETE) {
    title = "MODE SUPPRESSION";
    hint = "Cliquez sur la forme à détruire";
    accent = color(248, 113, 113);
  } else if (st == fusionCmd.ETAT_ATTENTE_COLOR) {
    title = "MODE PEINTURE (" + traduireCouleurFR(fusionCmd.couleur).toUpperCase() + ")";
    hint = "Cliquez sur la forme à colorier";
    accent = color(96, 165, 250);
  }

  float textAreaW = showPreview ? (w - 76) : (w - 20);
  float textCX = x + 10 + textAreaW * 0.5;

  // Bandeau titre
  fill(red(accent), green(accent), blue(accent), 38);
  rect(x + 10, y + 8, textAreaW, 24, 6);
  fill(accent);
  textAlign(CENTER, CENTER);
  textSize(12);
  text(title, textCX, y + 20);

  fill(226, 232, 240);
  textSize(11.5);
  text(hint, textCX, y + 45);

  // Derniere phrase vocale reconnue (si recente)
  if (!fusionCmd.dernierePhraseVoix.equals("") && millis() - fusionCmd.dernierePhraseMs < 6000) {
    fill(148, 163, 184);
    textSize(10.5);
    text("Dernière voix : \"" + fusionCmd.dernierePhraseVoix + "\"", textCX, y + 63);
  }

  // Apercu vibrant de la forme en cours
  if (showPreview && !fusionCmd.forme.equals("none")) {
    float px = x + w - 38;
    float py = y + h * 0.5 - (fusionCmd.x != -1 ? 8 : 0);
    pushMatrix();
    translate(px + random(-1.0, 1.0), py + random(-1.0, 1.0));
    fill(getNamedColor(fusionCmd.couleur));
    stroke(255, 160);
    strokeWeight(1.5);
    int stype = 0;
    if (fusionCmd.forme.equals("RECTANGLE")) stype = 1;
    else if (fusionCmd.forme.equals("CIRCLE")) stype = 2;
    else if (fusionCmd.forme.equals("TRIANGLE")) stype = 3;
    else if (fusionCmd.forme.equals("DIAMOND")) stype = 4;
    drawShapeGeom(stype, 34);
    noStroke();
    popMatrix();
  }

  // Jauge temporelle 5s du clic memorise
  if (fusionCmd.x != -1) {
    int restant = fusionCmd.DUREE_VALIDITE_CLIC - (millis() - (int)fusionCmd.tempsClic);
    if (restant > 0) {
      float ratio = constrain((float)restant / fusionCmd.DUREE_VALIDITE_CLIC, 0, 1);
      float barY = y + h - 18;
      fill(45, 55, 72);
      rect(x + 12, barY, w - 24, 8, 4);
      if (ratio > 0.5) fill(34, 197, 94);
      else if (ratio > 0.25) fill(250, 204, 21);
      else fill(239, 68, 68);
      rect(x + 12, barY, (w - 24) * ratio, 8, 4);
    }
  }
  textAlign(LEFT, BASELINE);
}
