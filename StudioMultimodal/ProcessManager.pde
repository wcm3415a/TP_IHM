// =========================================================================
// GESTIONNAIRE SILENCIEUX DES AGENTS ARRIERE-PLAN (SRA5 + CAMERA MEDIAPIPE)
// + PERSISTANCE DES PREFERENCES UTILISATEUR (TUTORIEL PREMIERE UTILISATION)
// =========================================================================

import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.BufferedReader;
import java.io.InputStreamReader;
import java.util.Properties;

File projectRootDir = null;
Process sra5Process = null;
Process cameraProcess = null;

volatile boolean sra5ProcessRunning = false;
volatile boolean cameraProcessRunning = false;
volatile boolean backgroundServicesStarted = false;
volatile String sra5StatusText = "Arrêté";

File resolveProjectRoot() {
  if (projectRootDir != null) return projectRootDir;

  File[] candidates = {
    new File(sketchPath("")),
    new File(sketchPath("")).getParentFile(),
    new File(sketchPath("")).getParentFile() != null ? new File(sketchPath("")).getParentFile().getParentFile() : null,
    new File(System.getProperty("user.dir")),
    new File(System.getProperty("user.dir")).getParentFile(),
    new File(System.getProperty("user.dir")).getParentFile() != null ? new File(System.getProperty("user.dir")).getParentFile().getParentFile() : null
  };

  for (int i = 0; i < candidates.length; i++) {
    File c = candidates[i];
    if (c != null && c.exists()) {
      if (new File(c, "sra5").exists() || new File(c, "camera_gesture.py").exists() || new File(c, "projet.bat").exists()) {
        projectRootDir = c;
        return projectRootDir;
      }
    }
  }
  projectRootDir = new File(sketchPath(""));
  return projectRootDir;
}

File getPrefsFile() {
  return new File(resolveProjectRoot(), "studio_prefs.properties");
}

void loadUserPreferences() {
  File pf = getPrefsFile();
  if (!pf.exists()) {
    tutorialCompleted = false;
    return;
  }
  try {
    Properties props = new Properties();
    FileInputStream fis = new FileInputStream(pf);
    props.load(fis);
    fis.close();
    tutorialCompleted = "true".equalsIgnoreCase(props.getProperty("tutorial_done", "false"));
    paletteCtrl.useGridPaper = !"false".equalsIgnoreCase(props.getProperty("palette_grid", "true"));
  } catch (Exception e) {
    tutorialCompleted = false;
  }
}

void saveUserPreferences() {
  try {
    Properties props = new Properties();
    props.setProperty("tutorial_done", tutorialCompleted ? "true" : "false");
    props.setProperty("palette_grid", paletteCtrl.useGridPaper ? "true" : "false");
    FileOutputStream fos = new FileOutputStream(getPrefsFile());
    props.store(fos, "StudioMultimodal - Preferences utilisateur");
    fos.close();
  } catch (Exception e) {}
}

void startBackgroundServicesOnce() {
  if (backgroundServicesStarted) return;
  backgroundServicesStarted = true;
  startSra5Service();
  startCameraService();
}

void startSra5Service() {
  stopSra5Service();
  File root = resolveProjectRoot();
  final File sraDir = new File(root, "sra5" + File.separator + "sra5");
  final File sraExe = new File(sraDir, "sra5.exe");

  if (!sraExe.exists()) {
    sra5ProcessRunning = false;
    sra5StatusText = "Introuvable";
    logIvyEvent("SRA5 introuvable — activez Debug [D] pour le mode sans micro");
    return;
  }

  Thread t = new Thread(new Runnable() {
    public void run() {
      try {
        ProcessBuilder pb = new ProcessBuilder(
          sraExe.getAbsolutePath(),
          "-b", "127.255.255.255:2010",
          "-g", "grammar.grxml",
          "-p", "on"
        );
        pb.directory(sraDir);
        pb.redirectErrorStream(true);
        sra5Process = pb.start();
        sra5ProcessRunning = true;
        sra5StatusText = "Actif";
        logIvyEvent("SRA5 démarré silencieusement en arrière-plan");

        BufferedReader br = new BufferedReader(new InputStreamReader(sra5Process.getInputStream()));
        String line;
        while ((line = br.readLine()) != null) {
          String low = line.toLowerCase();
          if (low.contains("error") || low.contains("failed") || low.contains("no audio") || low.contains("recognizer")) {
            sra5StatusText = "Vérifier";
          }
        }
        int code = sra5Process.waitFor();
        sra5ProcessRunning = false;
        sra5StatusText = (code == 0) ? "Arrêté" : "Absent";
        logIvyEvent("SRA5 arrêté (code " + code + ") — utilisez Debug [D] sans micro");
      } catch (Exception e) {
        sra5ProcessRunning = false;
        sra5StatusText = "Indisponible";
        logIvyEvent("Impossible de démarrer SRA5 : utilisez Debug [D] sans micro");
      }
    }
  });
  t.setDaemon(true);
  t.start();
}

void startCameraService() {
  stopCameraService();
  File root = resolveProjectRoot();
  final File camScript = new File(root, "camera_gesture.py");
  if (!camScript.exists()) {
    cameraProcessRunning = false;
    return;
  }

  // Preferer pythonw.exe (sans fenetre console) sinon python.exe du .venv
  File pyExe = new File(root, ".venv" + File.separator + "Scripts" + File.separator + "pythonw.exe");
  if (!pyExe.exists()) {
    pyExe = new File(root, ".venv" + File.separator + "Scripts" + File.separator + "python.exe");
  }
  final String pythonPath = pyExe.exists() ? pyExe.getAbsolutePath() : "python";
  final File workDir = root;

  Thread t = new Thread(new Runnable() {
    public void run() {
      try {
        ProcessBuilder pb = new ProcessBuilder(pythonPath, camScript.getAbsolutePath());
        pb.directory(workDir);
        pb.redirectErrorStream(true);
        cameraProcess = pb.start();
        cameraProcessRunning = true;
        logIvyEvent("Caméra MediaPipe démarrée en arrière-plan");

        BufferedReader br = new BufferedReader(new InputStreamReader(cameraProcess.getInputStream()));
        while (br.readLine() != null) {
          // Consomme silencieusement la sortie pour eviter tout blocage buffer
        }
        cameraProcess.waitFor();
        cameraProcessRunning = false;
      } catch (Exception e) {
        cameraProcessRunning = false;
      }
    }
  });
  t.setDaemon(true);
  t.start();
}

void stopSra5Service() {
  sra5ProcessRunning = false;
  if (sra5Process != null) {
    try { sra5Process.destroyForcibly(); } catch (Exception e) {}
    sra5Process = null;
  }
}

void stopCameraService() {
  cameraProcessRunning = false;
  if (cameraProcess != null) {
    try { cameraProcess.destroyForcibly(); } catch (Exception e) {}
    cameraProcess = null;
  }
}

void stopAllBackgroundServices() {
  videoThreadRunning = false;
  if (videoSocket != null) {
    try { videoSocket.close(); } catch (Exception e) {}
    videoSocket = null;
  }
  stopSra5Service();
  stopCameraService();
  if (ivyBus != null) {
    try { ivyBus.stop(); } catch (Exception e) {}
    ivyBus = null;
  }
}
