// =========================================================================
// STUDIO MULTIMODAL — APPLICATION UNIFIEE PLEIN ECRAN (PUT-THAT-THERE / IVY)
// Createurs : Louis, Imran et Ferreol  •  UPSSITECH 5A SRI
// =========================================================================

import java.awt.Frame;
import java.awt.Component;
import java.awt.Window;
import java.awt.GraphicsEnvironment;
import java.awt.Rectangle;
import javax.swing.SwingUtilities;

final int SCREEN_MENU = 0;
final int SCREEN_CREDITS = 1;
final int SCREEN_APP = 2;

int currentScreen = SCREEN_MENU;
int returnFromCreditsScreen = SCREEN_MENU;

final float TOP_BAR_H = 44;
final float DEBUG_DRAWER_H = 224;

// Gestion des menus deroulants de la barre superieure
int activeDropdownMenu = -1; // -1: ferme, 0: Menu, 1: Affichage, 2: Debug, 3: Aide
String[] topMenuLabels = { "Menu", "Affichage", "Debug", "Aide" };
float[] topMenuX = new float[4];
float[] topMenuW = new float[4];

// Boutons rapides de la barre superieure
float topBtnNoMicX, topBtnNoMicY, topBtnNoMicW, topBtnNoMicH;
float topBtnFullX, topBtnFullY, topBtnFullW, topBtnFullH;

boolean isBorderlessFullscreen = false;
Frame mainAwtFrame = null;

void settings() {
  // Ouvre directement a la taille maximale utilisable de l'ecran
  Rectangle usable = GraphicsEnvironment.getLocalGraphicsEnvironment().getMaximumWindowBounds();
  int initW = max(1200, usable.width);
  int initH = max(700, usable.height);
  size(initW, initH);
  smooth(4);
}

void setup() {
  surface.setResizable(true);
  surface.setTitle("Studio Multimodal — Put-That-There (Louis, Imran & Férreol)");
  maximizeWindowCleanly();

  initFallingShapes();
  initGesturePad();
  loadUserPreferences();
  initIvyAndVideo();

  // Arret propre garanti des sous-processus SRA5 / Camera a la fermeture de la fenetre
  Runtime.getRuntime().addShutdownHook(new Thread(new Runnable() {
    public void run() {
      stopAllBackgroundServices();
    }
  }));
}

void maximizeWindowCleanly() {
  try {
    Object nativeSurf = surface.getNative();
    if (nativeSurf instanceof Component) {
      Window win = SwingUtilities.getWindowAncestor((Component) nativeSurf);
      if (win instanceof Frame) {
        mainAwtFrame = (Frame) win;
        mainAwtFrame.setLocation(0, 0);
        mainAwtFrame.setExtendedState(Frame.MAXIMIZED_BOTH);
      }
    }
  } catch (Exception e) {}
}

void toggleFullscreenMode() {
  if (mainAwtFrame == null) return;
  try {
    isBorderlessFullscreen = !isBorderlessFullscreen;
    if (isBorderlessFullscreen) {
      mainAwtFrame.setExtendedState(Frame.MAXIMIZED_BOTH);
      GraphicsEnvironment.getLocalGraphicsEnvironment().getDefaultScreenDevice().setFullScreenWindow(mainAwtFrame);
    } else {
      GraphicsEnvironment.getLocalGraphicsEnvironment().getDefaultScreenDevice().setFullScreenWindow(null);
      mainAwtFrame.setExtendedState(Frame.MAXIMIZED_BOTH);
    }
  } catch (Exception e) {
    isBorderlessFullscreen = false;
  }
}

void enterMainApp(boolean launchTutorialNow) {
  currentScreen = SCREEN_APP;
  activeDropdownMenu = -1;
  startBackgroundServicesOnce();
  if (launchTutorialNow) {
    openTutorial();
  }
}

void cleanShutdownAndExit() {
  stopAllBackgroundServices();
  exit();
}

void exit() {
  stopAllBackgroundServices();
  super.exit();
}

// =========================================================================
// BOUCLE PRINCIPALE DE RENDU (60 FPS)
// =========================================================================

void draw() {
  drainUiEvents();
  fusionCmd.verifierTimeoutClic();

  if (currentScreen == SCREEN_MENU) {
    drawStartMenu();
    return;
  }
  if (currentScreen == SCREEN_CREDITS) {
    drawCreditsScreen();
    return;
  }

  // --- ECRAN PRINCIPAL DE L'APPLICATION UNIFIEE ---
  background(24, 29, 40);

  float drawerH = showDebugPanel ? min(DEBUG_DRAWER_H, height * 0.34) : 0;
  float workY = TOP_BAR_H;
  float workH = max(300, height - TOP_BAR_H - drawerH);

  // Repartition harmonieuse : ~63% Palette a gauche, ~37% panneau lateral a droite
  float sideW = constrain(width * 0.36, 370, 500);
  float palW = max(320, width - sideW);

  // 1. Palette Multimodale (gauche, sans boutons)
  paletteCtrl.setViewport(0, workY, palW, workH);
  paletteCtrl.render();

  // 2. Panneau lateral droit (3 cartes empilees : Geste 2D, Camera 3D, Fusion Slots)
  float pad = 12;
  float cardX = palW + pad;
  float cardW = sideW - pad * 2;
  float usableH = workH - pad * 4;

  float gestH = usableH * 0.30;
  float camH = usableH * 0.30;
  float fusH = usableH - gestH - camH;

  float y1 = workY + pad;
  float y2 = y1 + gestH + pad;
  float y3 = y2 + camH + pad;

  drawGesturePadCard(cardX, y1, cardW, gestH);
  drawCameraCard(cardX, y2, cardW, camH);
  drawFusionCard(cardX, y3, cardW, fusH);

  // 3. Tiroir Debug / Mode Sans Micro (repliable en bas)
  if (showDebugPanel) {
    drawDebugDrawer(0, workY + workH, width, drawerH);
  }

  // 4. Barre de menus superieure + menus deroulants
  drawTopMenuBar();
  if (activeDropdownMenu != -1) {
    drawActiveDropdown();
  }

  // 5. Overlays modaux (Tutoriel de 1re utilisation ou Guide Vocal)
  if (showVoiceGuide) {
    drawVoiceGuideOverlay();
  }
  if (showTutorial) {
    drawTutorialOverlay();
  }
}

// =========================================================================
// BARRE DE MENUS SUPERIEURE & MENUS DEROULANTS
// =========================================================================

void drawTopMenuBar() {
  noStroke();
  fill(22, 27, 38);
  rect(0, 0, width, TOP_BAR_H);
  fill(45, 55, 72);
  rect(0, TOP_BAR_H - 1, width, 1);

  // Mini logo a gauche
  fill(59, 130, 246);
  rect(14, 12, 20, 20, 5);
  fill(255);
  ellipse(24, 22, 8, 8);

  // Menus principaux avec chevron vectoriel net (zero glyphe manquant)
  float curX = 46;
  textAlign(LEFT, CENTER);
  textSize(13);
  for (int i = 0; i < topMenuLabels.length; i++) {
    float labelW = textWidth(topMenuLabels[i]);
    float w = labelW + 30;
    topMenuX[i] = curX;
    topMenuW[i] = w;
    boolean open = (activeDropdownMenu == i);
    boolean hov = pointInRect(mouseX, mouseY, curX, 6, w, TOP_BAR_H - 12);
    if (open || hov) {
      fill(open ? color(37, 99, 235) : color(45, 55, 72));
      rect(curX, 6, w, TOP_BAR_H - 12, 7);
    }
    fill(open ? 255 : 226);
    text(topMenuLabels[i], curX + 10, TOP_BAR_H * 0.5);
    // Petit chevron vectoriel vers le bas
    float cxTri = curX + 10 + labelW + 9;
    float cyTri = TOP_BAR_H * 0.5 + 1;
    triangle(cxTri - 3.5, cyTri - 2, cxTri + 3.5, cyTri - 2, cxTri, cyTri + 2.5);
    curX += w + 4;
  }
  textAlign(CENTER, CENTER);

  // Cote droit : indicateurs d'etat + bouton Mode Sans Micro + Plein ecran
  float rightX = width - 12;

  // Bouton Plein ecran [F11]
  topBtnFullW = 54;
  topBtnFullH = 28;
  topBtnFullX = rightX - topBtnFullW;
  topBtnFullY = 8;
  boolean hovFull = pointInRect(mouseX, mouseY, topBtnFullX, topBtnFullY, topBtnFullW, topBtnFullH);
  fill(hovFull ? color(56, 68, 88) : color(39, 46, 61));
  rect(topBtnFullX, topBtnFullY, topBtnFullW, topBtnFullH, 7);
  fill(226, 232, 240);
  textSize(11.5);
  text("F11", topBtnFullX + topBtnFullW * 0.5, topBtnFullY + topBtnFullH * 0.5);
  rightX = topBtnFullX - 8;

  // Bouton rapide Mode Sans Micro (Debug)
  topBtnNoMicW = 168;
  topBtnNoMicH = 28;
  topBtnNoMicX = rightX - topBtnNoMicW;
  topBtnNoMicY = 8;
  boolean hovNoMic = pointInRect(mouseX, mouseY, topBtnNoMicX, topBtnNoMicY, topBtnNoMicW, topBtnNoMicH);
  if (showDebugPanel) {
    fill(hovNoMic ? color(217, 119, 6) : color(234, 88, 12));
  } else if (!sra5ProcessRunning) {
    fill(hovNoMic ? color(234, 88, 12) : color(180, 83, 9));
  } else {
    fill(hovNoMic ? color(56, 68, 88) : color(39, 46, 61));
  }
  rect(topBtnNoMicX, topBtnNoMicY, topBtnNoMicW, topBtnNoMicH, 14);
  drawMicIcon(topBtnNoMicX + 18, topBtnNoMicY + 14, 0.72, color(255));
  fill(255);
  textSize(11.5);
  text(showDebugPanel ? "Sans Micro : OUVERT" : "Mode Sans Micro [D]", topBtnNoMicX + topBtnNoMicW * 0.5 + 8, topBtnNoMicY + 14);
  rightX = topBtnNoMicX - 12;

  // Pastilles de statut en direct (si largeur suffisante)
  if (rightX - curX > 260) {
    boolean camLive = (camFrame != null && millis() - lastCamTime < 3000);
    rightX = drawStatusPill(rightX, "Caméra", camLive ? color(34, 197, 94) : color(100, 116, 139));
    rightX = drawStatusPill(rightX, "Micro: " + sra5StatusText, sra5ProcessRunning ? color(34, 197, 94) : color(245, 158, 11));
    rightX = drawStatusPill(rightX, ivyConnected ? "Ivy OK" : "Local", ivyConnected ? color(34, 197, 94) : color(96, 165, 250));
  }

  textAlign(LEFT, BASELINE);
}

float drawStatusPill(float rightEdge, String label, color dotCol) {
  textSize(11);
  float pw = textWidth(label) + 28;
  float px = rightEdge - pw;
  fill(32, 39, 54);
  rect(px, 10, pw, 24, 12);
  fill(dotCol);
  ellipse(px + 11, 22, 8, 8);
  fill(203, 213, 225);
  textAlign(LEFT, CENTER);
  text(label, px + 20, 22);
  return px - 8;
}

String[][] getDropdownItems(int menuIdx) {
  if (menuIdx == 0) { // Menu
    return new String[][] {
      { "Retour à l'écran d'accueil", "GO_MENU" },
      { "Réinitialiser la commande en cours  [R]", "RESET_CMD" },
      { "Effacer toutes les formes de la Palette", "CLEAR_PALETTE" },
      { "Crédits des créateurs", "OPEN_CREDITS" },
      { "Quitter l'application", "QUIT_APP" }
    };
  }
  if (menuIdx == 1) { // Affichage
    return new String[][] {
      { (showDebugPanel ? "✓ " : "   ") + "Panneau Debug / Sans Micro  [D]", "TOGGLE_DEBUG" },
      { (paletteCtrl.useGridPaper ? "✓ " : "   ") + "Fond Palette : Feuille à carreaux", "TOGGLE_GRID" },
      { (isBorderlessFullscreen ? "✓ " : "   ") + "Plein écran sans bordure  [F11]", "TOGGLE_FULL" }
    };
  }
  if (menuIdx == 2) { // Debug
    return new String[][] {
      { (showDebugPanel ? "Masquer" : "Ouvrir") + " le Simulateur Vocal (Sans micro)  [D]", "TOGGLE_DEBUG" },
      { "Relancer le module Vocal SRA5 (Micro)", "RESTART_SRA5" },
      { "Relancer le module Caméra MediaPipe", "RESTART_CAM" },
      { "Simuler Geste : Carré (1 doigt)", "SIM_CARRE" },
      { "Simuler Geste : Cercle (2 doigts)", "SIM_CERCLE" },
      { "Simuler Geste : Triangle (3 doigts)", "SIM_TRIANGLE" },
      { "Simuler Geste : Losange (4 doigts)", "SIM_LOSANGE" },
      { "Réinitialiser le tutoriel 1re utilisation", "RESET_TUTO" }
    };
  }
  // Aide
  return new String[][] {
    { "Revoir le Tutoriel animé", "OPEN_TUTO" },
    { "Guide des commandes vocales", "OPEN_GUIDE" },
    { "Crédits (Louis, Imran & Férreol)", "OPEN_CREDITS" }
  };
}

void drawActiveDropdown() {
  String[][] items = getDropdownItems(activeDropdownMenu);
  float dx = topMenuX[activeDropdownMenu];
  float dy = TOP_BAR_H + 2;
  float dw = 315;
  float itemH = 34;
  float dh = items.length * itemH + 10;

  if (dx + dw > width - 8) dx = width - dw - 8;

  // Ombre
  noStroke();
  fill(0, 0, 0, 95);
  rect(dx + 3, dy + 5, dw, dh, 10);

  fill(32, 39, 54);
  stroke(71, 85, 105);
  strokeWeight(1.2);
  rect(dx, dy, dw, dh, 10);
  noStroke();

  textAlign(LEFT, CENTER);
  textSize(12.5);
  for (int i = 0; i < items.length; i++) {
    float iy = dy + 5 + i * itemH;
    boolean hov = pointInRect(mouseX, mouseY, dx + 5, iy, dw - 10, itemH);
    if (hov) {
      fill(37, 99, 235);
      rect(dx + 5, iy + 1, dw - 10, itemH - 2, 7);
    }
    fill(hov ? 255 : 226);
    text(items[i][0], dx + 14, iy + itemH * 0.5);
  }
  textAlign(LEFT, BASELINE);
}

void executeMenuAction(String code) {
  activeDropdownMenu = -1;
  if (code.equals("GO_MENU")) {
    currentScreen = SCREEN_MENU;
  } else if (code.equals("RESET_CMD")) {
    fusionCmd.reinitialiser();
    envoyerAnnulationPalette();
    logIvyEvent("Commande réinitialisée");
  } else if (code.equals("CLEAR_PALETTE")) {
    paletteCtrl.clearAll();
    fusionCmd.reinitialiser();
    logIvyEvent("Palette vidée");
  } else if (code.equals("OPEN_CREDITS")) {
    returnFromCreditsScreen = SCREEN_APP;
    currentScreen = SCREEN_CREDITS;
  } else if (code.equals("QUIT_APP")) {
    cleanShutdownAndExit();
  } else if (code.equals("TOGGLE_DEBUG")) {
    showDebugPanel = !showDebugPanel;
    if (!showDebugPanel) customInputFocused = false;
  } else if (code.equals("TOGGLE_GRID")) {
    paletteCtrl.useGridPaper = !paletteCtrl.useGridPaper;
    saveUserPreferences();
  } else if (code.equals("TOGGLE_FULL")) {
    toggleFullscreenMode();
  } else if (code.equals("RESTART_SRA5")) {
    startSra5Service();
  } else if (code.equals("RESTART_CAM")) {
    startCameraService();
  } else if (code.equals("SIM_CARRE")) {
    emitGestureEvent("carre", 0.99, "MenuDebug");
  } else if (code.equals("SIM_CERCLE")) {
    emitGestureEvent("cercle", 0.99, "MenuDebug");
  } else if (code.equals("SIM_TRIANGLE")) {
    emitGestureEvent("triangle", 0.99, "MenuDebug");
  } else if (code.equals("SIM_LOSANGE")) {
    emitGestureEvent("losange", 0.99, "MenuDebug");
  } else if (code.equals("RESET_TUTO")) {
    tutorialCompleted = false;
    saveUserPreferences();
    openTutorial();
  } else if (code.equals("OPEN_TUTO")) {
    openTutorial();
  } else if (code.equals("OPEN_GUIDE")) {
    showVoiceGuide = true;
  }
}

// =========================================================================
// EVENEMENTS SOURIS & CLAVIER
// =========================================================================

void mousePressed() {
  if (currentScreen == SCREEN_MENU) {
    returnFromCreditsScreen = SCREEN_MENU;
    handleStartMenuClick(mouseX, mouseY);
    return;
  }
  if (currentScreen == SCREEN_CREDITS) {
    handleCreditsClick(mouseX, mouseY);
    return;
  }

  // Modales prioritaires
  if (showTutorial) {
    handleTutorialClick(mouseX, mouseY);
    return;
  }
  if (showVoiceGuide) {
    handleVoiceGuideClick(mouseX, mouseY);
    return;
  }

  // 1. Clic dans un menu deroulant ouvert
  if (activeDropdownMenu != -1) {
    String[][] items = getDropdownItems(activeDropdownMenu);
    float dx = topMenuX[activeDropdownMenu];
    float dy = TOP_BAR_H + 2;
    float dw = 315;
    float itemH = 34;
    if (dx + dw > width - 8) dx = width - dw - 8;
    for (int i = 0; i < items.length; i++) {
      float iy = dy + 5 + i * itemH;
      if (pointInRect(mouseX, mouseY, dx + 5, iy, dw - 10, itemH)) {
        executeMenuAction(items[i][1]);
        return;
      }
    }
  }

  // 2. Clic dans la barre superieure
  if (mouseY <= TOP_BAR_H) {
    for (int i = 0; i < topMenuLabels.length; i++) {
      if (pointInRect(mouseX, mouseY, topMenuX[i], 0, topMenuW[i], TOP_BAR_H)) {
        activeDropdownMenu = (activeDropdownMenu == i) ? -1 : i;
        return;
      }
    }
    activeDropdownMenu = -1;
    if (pointInRect(mouseX, mouseY, topBtnNoMicX, topBtnNoMicY, topBtnNoMicW, topBtnNoMicH)) {
      showDebugPanel = !showDebugPanel;
      if (!showDebugPanel) customInputFocused = false;
      return;
    }
    if (pointInRect(mouseX, mouseY, topBtnFullX, topBtnFullY, topBtnFullW, topBtnFullH)) {
      toggleFullscreenMode();
      return;
    }
    return;
  }

  // Fermer le menu si clic ailleurs
  if (activeDropdownMenu != -1) {
    activeDropdownMenu = -1;
    return;
  }

  // 3. Tiroir Debug
  if (showDebugPanel && mouseY >= height - min(DEBUG_DRAWER_H, height * 0.34)) {
    handleDebugDrawerClick(mouseX, mouseY);
    return;
  } else {
    customInputFocused = false;
  }

  // 4. Zone de Geste 2D ($1)
  if (handleGesturePadPressed(mouseX, mouseY)) return;

  // 5. Palette Multimodale
  paletteCtrl.handlePressed(mouseX, mouseY);
}

void mouseDragged() {
  if (currentScreen != SCREEN_APP || showTutorial || showVoiceGuide) return;
  if (isDrawingGesture) {
    handleGesturePadDragged(mouseX, mouseY);
    return;
  }
  paletteCtrl.handleDragged(mouseX, mouseY);
}

void mouseReleased() {
  if (currentScreen != SCREEN_APP) return;
  if (isDrawingGesture) {
    handleGesturePadReleased();
  }
  paletteCtrl.handleReleased();
}

void keyPressed() {
  // Empecher Echap de fermer brutalement Processing
  if (key == ESC) {
    key = 0;
    if (showTutorial) {
      closeTutorial(true);
    } else if (showVoiceGuide) {
      showVoiceGuide = false;
    } else if (activeDropdownMenu != -1) {
      activeDropdownMenu = -1;
    } else if (customInputFocused) {
      customInputFocused = false;
    } else if (currentScreen == SCREEN_CREDITS) {
      currentScreen = returnFromCreditsScreen;
    } else if (currentScreen == SCREEN_APP) {
      currentScreen = SCREEN_MENU;
    }
    return;
  }

  // F11 : basculer plein ecran sans bordure (code Java VK_F11 = 122)
  if (keyCode == 122) {
    toggleFullscreenMode();
    return;
  }

  if (currentScreen == SCREEN_MENU) {
    if (keyCode == ENTER || keyCode == RETURN) {
      enterMainApp(!tutorialCompleted);
    }
    return;
  }

  if (currentScreen != SCREEN_APP) return;

  if (showTutorial) {
    if (keyCode == RIGHT && tutorialStep < TUTORIAL_TOTAL_STEPS - 1) {
      tutorialStep++;
      tutorialStepStartMs = millis();
    } else if (keyCode == LEFT && tutorialStep > 0) {
      tutorialStep--;
      tutorialStepStartMs = millis();
    }
    return;
  }

  // Saisie clavier dans le champ texte du panneau Debug
  if (handleDebugKeyTyped(key, keyCode)) return;

  if (key == 'r' || key == 'R') {
    fusionCmd.reinitialiser();
    envoyerAnnulationPalette();
    logIvyEvent("Commande réinitialisée [R]");
  } else if (key == 'd' || key == 'D') {
    showDebugPanel = !showDebugPanel;
    if (!showDebugPanel) customInputFocused = false;
  }
}
