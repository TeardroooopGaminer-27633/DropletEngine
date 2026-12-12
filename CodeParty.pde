import processing.net.*;

// =========================================================
// CODEPARTY - 10 Contests -> Phase 2 Hard Contests + Finale
// Requires: Sketch -> Import Library -> Net
// =========================================================

int screenState = 0;
// 0 = Username -> Friend Code (saved to codeparty_save.txt)
// 1 = Party Menu (Create / Join)
// 2 = Lobby
// 3 = Platformer Contest
// 4 = Score Results
// 5 = Wheel of Gain or Loss (Phase 1 only)
// 6 = Contest Time Wheel
// 7 = Phase 2 Intro Banner
// 8 = Phase 2 Final Results

String saveFileName = "codeparty_save.txt";
String username = "";
String myFriendCode = "";
String activePartyId = "";
String joinInput = "";
boolean typingName = true;
boolean typingJoin = false;
int defaultPort = 5204;
String statusMsg = "Username & Friend Code save automatically.";

// Network
boolean isHost = false;
boolean isClient = false;
Server hostServer;
Client netClient;
HashMap<String, NetPlayer> players = new HashMap<String, NetPlayer>();
String myId = "";

// Phase & Contest tracking (10 contests per phase)
int phase = 1; // 1 = Normal (10 contests), 2 = Hard Final Phase (10 contests)
int contestsCompletedInPhase = 0;
int maxContestsPerPhase = 10;

// Contest IDs:
// Phase 1 (0..6):
//   0 = COIN CLIMB
//   1 = SPIKE HOPPER
//   2 = LEDGE DASH
//   3 = BUILD A BUNKER
//   4 = BOTTLE SPIN
//   5 = BOUNCE TOWER
//   6 = LASER DODGE
// Phase 2 Hard (7..10):
//   7 = BUILD DREAM ISLAND
//   8 = MAKE PIG FALL IN LOVE WITH ELEPHANT
//   9 = HYPER LASER GAUNTLET
//   10 = BLAZE BUNKER INFERNO
int contestType = 0;
float roundTimer = 22.0;
int lastMillis = 0;

ArrayList<Platform> platforms = new ArrayList<Platform>();
ArrayList<SpringPad> springs = new ArrayList<SpringPad>();
ArrayList<Coin> coins = new ArrayList<Coin>();
ArrayList<SpikeHazard> spikes = new ArrayList<SpikeHazard>();
ArrayList<BunkerBlock> bunkerBlocks = new ArrayList<BunkerBlock>();
ArrayList<BlastOrb> blasts = new ArrayList<BlastOrb>();
ArrayList<LaserBeam> lasers = new ArrayList<LaserBeam>();
ArrayList<IslandSlot> islandSlots = new ArrayList<IslandSlot>();

float gemX = 430;
float gemY = 120;

// Bottle Spin state
float bottleAngle = 0;
float bottleSpinSpeed = 0.045;

// Phase 2: Pig & Elephant love state
float pigX = 220;
float pigY = 450;
float pigVx = 2.4;
float pigVy = 0;
float elephantX = 640;
float elephantY = 230;
float elephantVx = -1.6;
float elephantVy = 0;
int loveCooldown = 0;

// Wheel of Gain or Loss state (Phase 1 only)
String winnerId = "";
String winnerName = "";
float prizeAngle = 0;
float prizeVel = 0;
boolean prizeSpinning = false;
boolean prizeFinished = false;
int chosenPrizeIndex = 0;
boolean prizeApplied = false;

String[] prizeSlices = {
  "+5 PTS",
  "-3 PTS",
  "SPEED BOOST",
  "SUPER JUMP",
  "+5 PTS",
  "-3 PTS"
};
color[] prizeColors = {
  color(255, 220, 60),
  color(240, 75, 85),
  color(70, 225, 255),
  color(170, 110, 255),
  color(90, 255, 135),
  color(255, 130, 55)
};

// Contest Time Wheel state
String spinnerId = "";
String spinnerName = "";
float wheelAngle = 0;
float wheelSpinVel = 0;
boolean wheelSpinning = false;
boolean wheelFinished = false;
int chosenContestIndex = 0;
boolean contestWheelApplied = false;

String[] p1WheelSlices = {
  "COIN CLIMB",
  "SPIKE HOPPER",
  "LEDGE DASH",
  "BUILD A BUNKER",
  "BOTTLE SPIN",
  "BOUNCE TOWER",
  "LASER DODGE"
};

String[] p2WheelSlices = {
  "BUILD DREAM ISLAND",
  "MAKE PIG FALL IN LOVE WITH ELEPHANT",
  "HYPER LASER GAUNTLET",
  "BLAZE BUNKER INFERNO",
  "BUILD DREAM ISLAND",
  "MAKE PIG FALL IN LOVE WITH ELEPHANT"
};

color[] wheelColors = {
  color(255, 205, 50),
  color(255, 75, 85),
  color(70, 220, 255),
  color(120, 200, 90),
  color(185, 110, 255),
  color(60, 245, 180),
  color(255, 115, 185)
};

void setup() {
  size(860, 640);
  textAlign(CENTER, CENTER);
  loadSavedProfile();
  updateFriendCode();
  setupContestLayout(0);
}

void loadSavedProfile() {
  java.io.File f = new java.io.File(sketchPath(saveFileName));
  if (f.exists()) {
    String[] lines = loadStrings(saveFileName);
    if (lines != null && lines.length >= 1) {
      username = trim(lines[0]);
      if (lines.length >= 2 && trim(lines[1]).length() > 0) {
        myFriendCode = trim(lines[1]);
      }
    }
  }
}

void saveProfile() {
  String cleanName = getActiveName();
  String[] out = { cleanName, myFriendCode };
  saveStrings(saveFileName, out);
}

void updateFriendCode() {
  String shown = username.trim().length() == 0 ? "PLAYER" : username.trim();
  String prefix = shown.toUpperCase().replaceAll("[^A-Z0-9]", "");
  if (prefix.length() == 0) prefix = "PLY";
  if (prefix.length() > 4) prefix = prefix.substring(0, 4);
  int num = abs(shown.hashCode()) % 9000 + 1000;
  myFriendCode = prefix + "-" + num;
}

String getActiveName() {
  String clean = username.trim();
  return clean.length() == 0 ? "Player" : clean;
}

// Removes at least 2% of current points (minimum 1 point if score > 0)
int applyTwoPercentPenalty(int currentScore) {
  if (currentScore <= 0) return 0;
  int loss = max(1, ceil(currentScore * 0.02));
  return max(0, currentScore - loss);
}

void draw() {
  background(16, 18, 30);

  if (screenState == 0) {
    drawNameScreen();
  } else if (screenState == 1) {
    drawPartyMenu();
  } else if (screenState == 2) {
    pollNetwork();
    drawLobbyScreen();
  } else if (screenState == 3) {
    pollNetwork();
    updateAndDrawContest();
  } else if (screenState == 4) {
    pollNetwork();
    drawScoreResults();
  } else if (screenState == 5) {
    pollNetwork();
    updateAndDrawPrizeWheel();
  } else if (screenState == 6) {
    pollNetwork();
    updateAndDrawContestWheel();
  } else if (screenState == 7) {
    pollNetwork();
    drawPhase2Banner();
  } else if (screenState == 8) {
    pollNetwork();
    drawFinaleResults();
  }
}

// ---------- SCREENS ----------

void drawNameScreen() {
  fill(255, 220, 80);
  textSize(46);
  text("CODEPARTY", width / 2, 78);

  fill(255);
  textSize(23);
  text("USERNAME & FRIEND CODE", width / 2, 128);

  fill(170, 195, 240);
  textSize(15);
  text("Saved locally in codeparty_save.txt — no account or login needed:", width / 2, 162);

  rectMode(CENTER);
  stroke(typingName ? color(80, 255, 140) : color(110));
  strokeWeight(2.5);
  fill(30, 34, 54);
  rect(width / 2, 215, 340, 48, 8);

  String cursor = (typingName && (frameCount / 25) % 2 == 0) ? "_" : "";
  fill(username.length() == 0 ? color(130) : color(255));
  textSize(22);
  text((username.length() == 0 && !typingName ? "Your username" : username) + cursor, width / 2, 215);

  noStroke();
  fill(28, 42, 68);
  rect(width / 2, 326, 380, 92, 10);

  fill(145, 210, 255);
  textSize(14);
  text("SAVED FRIEND CODE (PARTY ID)", width / 2, 299);

  fill(255, 220, 80);
  textSize(28);
  text(myFriendCode, width / 2, 337);

  fill(120, 255, 160);
  textSize(18);
  text("Press [ENTER] to save & continue", width / 2, 438);

  fill(220);
  textSize(15);
  text(statusMsg, width / 2, 478);
}

void drawPartyMenu() {
  fill(255, 220, 80);
  textSize(40);
  text("CODEPARTY", width / 2, 70);

  fill(255);
  textSize(22);
  text("PARTY MENU", width / 2, 110);

  fill(180, 220, 255);
  textSize(16);
  text(getActiveName() + "   •   Friend Code: " + myFriendCode, width / 2, 144);

  rectMode(CENTER);

  boolean hoverCreate = overBox(width / 2 - 195, 298, 295, 125);
  stroke(hoverCreate ? color(80, 255, 140) : color(80, 180, 255));
  strokeWeight(2.5);
  fill(hoverCreate ? color(38, 62, 85) : color(28, 36, 58));
  rect(width / 2 - 195, 298, 295, 125, 12);

  fill(255);
  textSize(24);
  text("CREATE PARTY", width / 2 - 195, 276);
  fill(255, 220, 80);
  textSize(15);
  text("Party ID: " + myFriendCode, width / 2 - 195, 306);
  fill(180, 220, 255);
  textSize(13);
  text("Port " + defaultPort, width / 2 - 195, 329);

  stroke(typingJoin ? color(255, 220, 80) : color(110));
  strokeWeight(2);
  fill(30, 34, 54);
  rect(width / 2 + 195, 263, 295, 44, 8);

  String jCursor = (typingJoin && (frameCount / 25) % 2 == 0) ? "_" : "";
  fill(joinInput.length() == 0 && !typingJoin ? color(130) : color(255));
  textSize(17);
  text((joinInput.length() == 0 && !typingJoin ? "Host Friend Code" : joinInput) + jCursor, width / 2 + 195, 263);

  boolean hoverJoin = overBox(width / 2 + 195, 329, 295, 56);
  stroke(hoverJoin ? color(80, 255, 140) : color(255, 180, 60));
  strokeWeight(2.5);
  fill(hoverJoin ? color(65, 58, 35) : color(45, 38, 28));
  rect(width / 2 + 195, 329, 295, 56, 10);

  fill(255, 225, 90);
  textSize(20);
  text("JOIN PARTY", width / 2 + 195, 329);

  fill(170, 190, 230);
  textSize(13);
  text("Enter host Friend Code (optional: CODE@127.0.0.1:5204)", width / 2 + 195, 375);

  boolean hoverName = overBox(width / 2, 448, 210, 40);
  stroke(130);
  strokeWeight(1.5);
  fill(hoverName ? color(52) : color(32));
  rect(width / 2, 448, 210, 40, 8);
  fill(230);
  textSize(15);
  text("Change Username", width / 2, 448);

  fill(255, 150, 150);
  textSize(16);
  text(statusMsg, width / 2, 518);
}

void drawLobbyScreen() {
  fill(255, 220, 80);
  textSize(34);
  text("CODEPARTY LOBBY", width / 2, 76);

  fill(255);
  textSize(19);
  text("Party / Server ID: " + activePartyId + "   |   Port: " + defaultPort, width / 2, 122);

  fill(175, 210, 255);
  textSize(15);
  text("Contestants (" + players.size() + "):", width / 2, 172);

  int idx = 0;
  for (NetPlayer p : players.values()) {
    fill(p.col);
    textSize(20);
    String selfTag = p.id.equals(myId) ? " (You)" : "";
    text(p.name + "  [" + p.code + "]" + selfTag, width / 2, 212 + idx * 34);
    idx++;
  }

  fill(190, 200, 230);
  textSize(14);
  text("Move: A/D or Left/Right  •  Jump/Double-Jump: W/Up/Space  •  Place Block: E", width / 2, 460);

  if (isHost) {
    fill(100, 255, 140);
    textSize(22);
    text("Host (" + activePartyId + ") — Press [SPACE] to Start Contest 1/" + maxContestsPerPhase, width / 2, 515);
  } else {
    fill(200, 220, 255);
    textSize(20);
    text("Connected to Party " + activePartyId + " — Waiting for host...", width / 2, 515);
  }
}

void drawPhase2Banner() {
  fill(255, 65, 85);
  textSize(44);
  text("PHASE 2: FINAL PHASE", width / 2, 120);

  fill(255, 220, 80);
  textSize(22);
  text(maxContestsPerPhase + " WAY HARDER CONTESTS  •  NO MORE PRIZE WHEELS!", width / 2, 185);

  fill(255, 160, 160);
  textSize(18);
  text("Hazards & mistakes remove AT LEAST 2% of your points!", width / 2, 240);

  fill(170, 225, 255);
  textSize(16);
  text("Includes: Build Dream Island, Make Pig Fall in Love with Elephant,", width / 2, 305);
  text("Hyper Laser Gauntlet & Blaze Bunker Inferno!", width / 2, 335);

  if (isHost) {
    fill(100, 255, 150);
    textSize(22);
    text("Host — Press [SPACE] to spin CONTEST TIME for Phase 2!", width / 2, 480);
  } else {
    fill(210, 220, 255);
    textSize(18);
    text("Waiting for host to start Phase 2...", width / 2, 480);
  }
}

void drawScoreResults() {
  fill(255, 220, 80);
  textSize(36);
  text("PHASE " + phase + " — CONTEST " + contestsCompletedInPhase + "/" + maxContestsPerPhase + " RESULTS", width / 2, 82);

  fill(170, 210, 255);
  textSize(17);
  text("Contest: " + getContestName(contestType), width / 2, 124);

  String topId = getFirstPlacePlayerId();
  int idx = 0;
  for (NetPlayer p : players.values()) {
    fill(p.col);
    textSize(22);
    String crown = p.id.equals(topId) ? "  [1ST PLACE]" : "";
    String perk = p.perk.equals("NONE") ? "" : "  (" + p.perk + ")";
    text(p.name + " [" + p.code + "] — " + p.score + " pts" + crown + perk, width / 2, 190 + idx * 40);
    idx++;
  }

  if (phase == 1 && contestsCompletedInPhase >= maxContestsPerPhase) {
    fill(255, 90, 110);
    textSize(19);
    text(maxContestsPerPhase + " Contests Complete! Next: PHASE 2 (No more prizes!)", width / 2, 465);
    if (isHost) {
      fill(255, 220, 80);
      textSize(20);
      text("Host — Press [SPACE] to enter PHASE 2", width / 2, 520);
    }
  } else if (phase == 2 && contestsCompletedInPhase >= maxContestsPerPhase) {
    fill(100, 255, 160);
    textSize(19);
    text("All " + maxContestsPerPhase + " Phase 2 Contests Complete! Final Winner Ready!", width / 2, 465);
    if (isHost) {
      fill(255, 220, 80);
      textSize(20);
      text("Host — Press [SPACE] for FINAL CHAMPION RESULTS", width / 2, 520);
    }
  } else if (phase == 1) {
    fill(120, 255, 170);
    textSize(18);
    text("Next: 1st Place spins WHEEL OF GAIN OR LOSS!", width / 2, 465);
    if (isHost) {
      fill(255, 220, 80);
      textSize(20);
      text("Host — Press [SPACE] for Wheel of Gain or Loss", width / 2, 520);
    }
  } else {
    fill(255, 140, 140);
    textSize(18);
    text("Phase 2 — No Prize Wheel! Straight to CONTEST TIME!", width / 2, 465);
    if (isHost) {
      fill(255, 220, 80);
      textSize(20);
      text("Host — Press [SPACE] for CONTEST TIME", width / 2, 520);
    }
  }

  if (!isHost) {
    fill(200, 220, 255);
    textSize(17);
    text("Waiting for host...", width / 2, 555);
  }
}

void drawFinaleResults() {
  String champId = getFirstPlacePlayerId();
  String champName = "Nobody";
  int champScore = 0;
  if (champId.length() > 0 && players.containsKey(champId)) {
    NetPlayer w = players.get(champId);
    champName = w.name;
    champScore = w.score;
  }

  fill(255, 220, 70);
  textSize(42);
  text("PHASE 2 FINALE — WINNER!", width / 2, 82);

  fill(100, 255, 160);
  textSize(26);
  text("CHAMPION: " + champName + " (" + champScore + " pts)", width / 2, 134);

  int idx = 0;
  for (NetPlayer p : players.values()) {
    fill(p.col);
    textSize(22);
    String tag = p.id.equals(champId) ? "  [WINNER]" : "";
    text(p.name + " [" + p.code + "] — " + p.score + " pts" + tag, width / 2, 200 + idx * 40);
    idx++;
  }

  if (isHost) {
    fill(255, 220, 80);
    textSize(19);
    text("Host — Press [SPACE] to start a brand-new " + maxContestsPerPhase + "-contest match", width / 2, 525);
  }
}

String getFirstPlacePlayerId() {
  String bestId = "";
  int bestScore = -999999;
  for (NetPlayer p : players.values()) {
    if (p.score > bestScore) {
      bestScore = p.score;
      bestId = p.id;
    }
  }
  return bestId;
}

// ---------- WHEEL OF GAIN OR LOSS (PHASE 1 ONLY) ----------

void preparePrizeWheel() {
  prizeSpinning = false;
  prizeFinished = false;
  prizeVel = 0;
  prizeApplied = false;

  winnerId = getFirstPlacePlayerId();
  if (winnerId.length() > 0 && players.containsKey(winnerId)) {
    winnerName = players.get(winnerId).name;
  } else {
    winnerId = myId;
    winnerName = getActiveName();
  }
  screenState = 5;
}

void triggerPrizeSpin() {
  if (!prizeSpinning && !prizeFinished) {
    prizeSpinning = true;
    prizeVel = random(15.0, 32.0);
  }
}

int sliceAtTopPointer(float angle, int count) {
  float arcLen = TWO_PI / count;
  float rel = atan2(sin(-HALF_PI - angle), cos(-HALF_PI - angle));
  if (rel < 0) rel += TWO_PI;
  return int(rel / arcLen) % count;
}

void updateAndDrawPrizeWheel() {
  fill(255, 220, 80);
  textSize(34);
  text("WHEEL OF GAIN OR LOSS", width / 2, 60);

  fill(255);
  textSize(19);
  text("1st Place: " + winnerName + (winnerId.equals(myId) ? " (YOU!)" : ""), width / 2, 100);

  float cx = width / 2.0;
  float cy = 325.0;
  float rad = 160.0;
  int n = prizeSlices.length;
  float arcLen = TWO_PI / n;

  if (prizeSpinning) {
    prizeAngle = (prizeAngle + prizeVel) % TWO_PI;
    prizeVel *= 0.982;
    if (prizeVel < 0.08) {
      prizeVel = 0;
      prizeSpinning = false;
      prizeFinished = true;
      chosenPrizeIndex = sliceAtTopPointer(prizeAngle, n);
      if (!prizeApplied) {
        applyPrizeToWinner(prizeSlices[chosenPrizeIndex]);
        prizeApplied = true;
      }
    }
  }

  for (int i = 0; i < n; i++) {
    float a1 = prizeAngle + i * arcLen;
    float a2 = a1 + arcLen;
    stroke(20);
    strokeWeight(2);
    fill(prizeColors[i % prizeColors.length]);
    arc(cx, cy, rad * 2, rad * 2, a1, a2, PIE);

    pushMatrix();
    translate(cx, cy);
    rotate(a1 + arcLen * 0.5);
    fill(18, 20, 32);
    textSize(13);
    text(prizeSlices[i], rad * 0.56, 0);
    popMatrix();
  }

  fill(255);
  ellipse(cx, cy, 32, 32);

  noStroke();
  fill(255, 60, 80);
  triangle(cx - 14, cy - rad - 18, cx + 14, cy - rad - 18, cx, cy - rad + 8);

  boolean canSpin = myId.equals(winnerId) || isHost;
  rectMode(CENTER);
  if (!prizeSpinning && !prizeFinished) {
    boolean hover = overBox(cx, 532, 230, 44);
    stroke(canSpin ? color(80, 255, 140) : color(100));
    strokeWeight(2);
    fill(hover && canSpin ? color(40, 80, 55) : color(30, 36, 56));
    rect(cx, 532, 230, 44, 8);
    fill(canSpin ? color(255) : color(140));
    textSize(17);
    text(canSpin ? "SPIN WHEEL! [S]" : winnerName + " spinning...", cx, 532);
  } else if (prizeSpinning) {
    fill(255, 220, 80);
    textSize(20);
    text("GAIN OR LOSS...", cx, 532);
  } else {
    String prize = prizeSlices[chosenPrizeIndex];
    fill(100, 255, 150);
    textSize(21);
    text("Result: " + prize + "!", cx, 520);

    if (isHost) {
      fill(255);
      textSize(16);
      text("Press [SPACE] for CONTEST TIME!", cx, 554);
    } else {
      fill(200, 220, 255);
      textSize(16);
      text("Waiting for host to open Contest Time...", cx, 554);
    }
  }
}

void applyPrizeToWinner(String prize) {
  NetPlayer w = players.get(winnerId);
  if (w == null) return;
  if (prize.equals("+5 PTS")) {
    w.score += 5;
  } else if (prize.equals("-3 PTS")) {
    w.score = max(0, w.score - 3);
  } else if (prize.equals("SPEED BOOST")) {
    w.perk = "SPEED";
  } else if (prize.equals("SUPER JUMP")) {
    w.perk = "JUMP";
  }
}

// ---------- CONTEST TIME WHEEL ----------

void prepareContestWheel() {
  wheelSpinning = false;
  wheelFinished = false;
  wheelSpinVel = 0;
  contestWheelApplied = false;

  ArrayList<NetPlayer> list = new ArrayList<NetPlayer>(players.values());
  if (list.size() > 0) {
    NetPlayer sp = list.get(int(random(list.size())));
    spinnerId = sp.id;
    spinnerName = sp.name;
  } else {
    spinnerId = myId;
    spinnerName = getActiveName();
  }
  screenState = 6;
}

void triggerContestSpin() {
  if (!wheelSpinning && !wheelFinished) {
    wheelSpinning = true;
    wheelSpinVel = random(16.0, 36.0);
  }
}

String[] getActiveWheelSlices() {
  return (phase == 2) ? p2WheelSlices : p1WheelSlices;
}

void updateAndDrawContestWheel() {
  fill(255, 220, 80);
  textSize(34);
  text(phase == 2 ? "CONTEST TIME (PHASE 2 HARD)" : "CONTEST TIME", width / 2, 60);

  fill(255);
  textSize(19);
  text("Spinner: " + spinnerName + (spinnerId.equals(myId) ? " (YOU!)" : ""), width / 2, 100);

  String[] slices = getActiveWheelSlices();
  float cx = width / 2.0;
  float cy = 325.0;
  float rad = 160.0;
  int n = slices.length;
  float arcLen = TWO_PI / n;

  if (wheelSpinning) {
    wheelAngle = (wheelAngle + wheelSpinVel) % TWO_PI;
    wheelSpinVel *= 0.982;
    if (wheelSpinVel < 0.08) {
      wheelSpinVel = 0;
      wheelSpinning = false;
      wheelFinished = true;
      chosenContestIndex = sliceAtTopPointer(wheelAngle, n);

      if (!contestWheelApplied) {
        String picked = slices[chosenContestIndex];
        if (picked.equals("COIN CLIMB")) contestType = 0;
        else if (picked.equals("SPIKE HOPPER")) contestType = 1;
        else if (picked.equals("LEDGE DASH")) contestType = 2;
        else if (picked.equals("BUILD A BUNKER")) contestType = 3;
        else if (picked.equals("BOTTLE SPIN")) contestType = 4;
        else if (picked.equals("BOUNCE TOWER")) contestType = 5;
        else if (picked.equals("LASER DODGE")) contestType = 6;
        else if (picked.equals("BUILD DREAM ISLAND")) contestType = 7;
        else if (picked.equals("MAKE PIG FALL IN LOVE WITH ELEPHANT")) contestType = 8;
        else if (picked.equals("HYPER LASER GAUNTLET")) contestType = 9;
        else if (picked.equals("BLAZE BUNKER INFERNO")) contestType = 10;
        contestWheelApplied = true;
      }
    }
  }

  for (int i = 0; i < n; i++) {
    float a1 = wheelAngle + i * arcLen;
    float a2 = a1 + arcLen;
    stroke(20);
    strokeWeight(2);
    fill(wheelColors[i % wheelColors.length]);
    arc(cx, cy, rad * 2, rad * 2, a1, a2, PIE);

    pushMatrix();
    translate(cx, cy);
    rotate(a1 + arcLen * 0.5);
    fill(18, 20, 32);
    textSize(slices[i].length() > 22 ? 9 : 11);
    text(slices[i], rad * 0.56, 0);
    popMatrix();
  }

  fill(255);
  ellipse(cx, cy, 32, 32);

  noStroke();
  fill(255, 60, 80);
  triangle(cx - 14, cy - rad - 18, cx + 14, cy - rad - 18, cx, cy - rad + 8);

  boolean canSpin = myId.equals(spinnerId) || isHost;
  rectMode(CENTER);
  if (!wheelSpinning && !wheelFinished) {
    boolean hover = overBox(cx, 532, 230, 44);
    stroke(canSpin ? color(80, 255, 140) : color(100));
    strokeWeight(2);
    fill(hover && canSpin ? color(40, 80, 55) : color(30, 36, 56));
    rect(cx, 532, 230, 44, 8);
    fill(canSpin ? color(255) : color(140));
    textSize(17);
    text(canSpin ? "SPIN CONTEST! [S]" : spinnerName + " spinning...", cx, 532);
  } else if (wheelSpinning) {
    fill(255, 220, 80);
    textSize(20);
    text("CONTEST TIME...", cx, 532);
  } else {
    String landed = slices[chosenContestIndex];
    fill(100, 255, 150);
    textSize(19);
    text("Next Contest: " + landed + "!", cx, 520);

    if (isHost) {
      fill(255);
      textSize(16);
      text("Press [SPACE] to start!", cx, 554);
    } else {
      fill(200, 220, 255);
      textSize(16);
      text("Waiting for host to start...", cx, 554);
    }
  }
}

String getContestName(int t) {
  if (t == 0) return "COIN CLIMB";
  if (t == 1) return "SPIKE HOPPER";
  if (t == 2) return "LEDGE DASH";
  if (t == 3) return "BUILD A BUNKER";
  if (t == 4) return "BOTTLE SPIN";
  if (t == 5) return "BOUNCE TOWER";
  if (t == 6) return "LASER DODGE";
  if (t == 7) return "BUILD DREAM ISLAND";
  if (t == 8) return "MAKE PIG FALL IN LOVE WITH ELEPHANT";
  if (t == 9) return "HYPER LASER GAUNTLET";
  return "BLAZE BUNKER INFERNO";
}

// ---------- CONTEST LAYOUTS (PHASE 1 + PHASE 2 HARD) ----------

void setupContestLayout(int type) {
  platforms.clear();
  springs.clear();
  coins.clear();
  spikes.clear();
  bunkerBlocks.clear();
  blasts.clear();
  lasers.clear();
  islandSlots.clear();

  if (type == 0) {
    platforms.add(new Platform(0, height - 42, width, 42));
    platforms.add(new Platform(70, 505, 220, 16));
    platforms.add(new Platform(560, 440, 220, 16));
    platforms.add(new Platform(140, 370, 230, 16));
    platforms.add(new Platform(490, 295, 230, 16));
    platforms.add(new Platform(180, 220, 240, 16));
    platforms.add(new Platform(440, 145, 240, 16));
    for (int i = 0; i < 10; i++) spawnCoinOnLedge();
  } else if (type == 1) {
    platforms.add(new Platform(0, height - 42, width, 42));
    platforms.add(new Platform(80, 485, 700, 16));
    platforms.add(new Platform(80, 375, 700, 16));
    platforms.add(new Platform(80, 265, 700, 16));
    for (int i = 0; i < 6; i++) {
      spikes.add(new SpikeHazard(random(140, width - 140), height - 42, random(-1.5, 1.5)));
      spikes.add(new SpikeHazard(random(160, width - 160), 485, 0));
      spikes.add(new SpikeHazard(random(160, width - 160), 375, 0));
    }
  } else if (type == 2) {
    platforms.add(new Platform(0, height - 42, 180, 42));
    platforms.add(new Platform(220, 490, 130, 16));
    platforms.add(new Platform(395, 430, 120, 16));
    platforms.add(new Platform(560, 360, 120, 16));
    platforms.add(new Platform(715, 290, 135, 16));
    platforms.add(new Platform(260, 240, 160, 16));
    platforms.add(new Platform(470, 190, 170, 16));
  } else if (type == 3) {
    platforms.add(new Platform(0, height - 42, width, 42));
    platforms.add(new Platform(110, 450, 180, 16));
    platforms.add(new Platform(570, 450, 180, 16));
    platforms.add(new Platform(330, 340, 200, 16));
  } else if (type == 4) {
    platforms.add(new Platform(0, height - 42, width, 42));
    platforms.add(new Platform(270, 420, 320, 18));
    platforms.add(new Platform(70, 320, 160, 16));
    platforms.add(new Platform(630, 320, 160, 16));
    bottleAngle = random(TWO_PI);
  } else if (type == 5) {
    platforms.add(new Platform(0, height - 42, width, 42));
    platforms.add(new Platform(160, 490, 190, 16));
    platforms.add(new Platform(510, 410, 190, 16));
    platforms.add(new Platform(180, 320, 190, 16));
    platforms.add(new Platform(490, 230, 190, 16));
    platforms.add(new Platform(320, 145, 220, 16));
    springs.add(new SpringPad(255, 482));
    springs.add(new SpringPad(605, 402));
    springs.add(new SpringPad(275, 312));
    springs.add(new SpringPad(585, 222));
    moveTowerGem();
  } else if (type == 6) {
    platforms.add(new Platform(0, height - 42, width, 42));
    platforms.add(new Platform(90, 480, 680, 16));
    platforms.add(new Platform(90, 365, 680, 16));
    platforms.add(new Platform(90, 250, 680, 16));
    lasers.add(new LaserBeam(height - 62, 5.2));
    lasers.add(new LaserBeam(462, -6.0));
    lasers.add(new LaserBeam(347, 6.8));
  } else if (type == 7) {
    platforms.add(new Platform(0, height - 42, width, 42));
    platforms.add(new Platform(120, 470, 170, 16));
    platforms.add(new Platform(570, 470, 170, 16));
    platforms.add(new Platform(250, 240, 360, 16));
    for (int s = 0; s < 5; s++) {
      islandSlots.add(new IslandSlot(290 + s * 68, 214));
    }
  } else if (type == 8) {
    platforms.add(new Platform(0, height - 42, width, 42));
    platforms.add(new Platform(110, 460, 220, 16));
    platforms.add(new Platform(530, 460, 220, 16));
    platforms.add(new Platform(280, 320, 300, 16));
    pigX = 180;
    pigY = height - 62;
    pigVx = 2.6;
    pigVy = 0;
    elephantX = 680;
    elephantY = height - 72;
    elephantVx = -1.8;
    elephantVy = 0;
    loveCooldown = 0;
    spikes.add(new SpikeHazard(360, height - 42, 3.2));
    spikes.add(new SpikeHazard(520, height - 42, -3.2));
  } else if (type == 9) {
    platforms.add(new Platform(0, height - 42, width, 42));
    platforms.add(new Platform(80, 490, 700, 14));
    platforms.add(new Platform(80, 380, 700, 14));
    platforms.add(new Platform(80, 270, 700, 14));
    platforms.add(new Platform(80, 165, 700, 14));
    lasers.add(new LaserBeam(height - 60, 8.5));
    lasers.add(new LaserBeam(472, -9.2));
    lasers.add(new LaserBeam(362, 10.0));
    lasers.add(new LaserBeam(252, -10.5));
  } else if (type == 10) {
    platforms.add(new Platform(0, height - 42, width, 42));
    platforms.add(new Platform(100, 460, 160, 16));
    platforms.add(new Platform(600, 460, 160, 16));
    platforms.add(new Platform(340, 340, 180, 16));
  }
}

void moveTowerGem() {
  float[][] spots = { {430, 112}, {255, 285}, {605, 195}, {275, 455}, {605, 375} };
  float[] pick = spots[int(random(spots.length))];
  gemX = pick[0];
  gemY = pick[1];
}

void spawnCoinOnLedge() {
  if (platforms.size() <= 1) return;
  Platform pl = platforms.get(1 + int(random(platforms.size() - 1)));
  coins.add(new Coin(random(pl.x + 20, pl.x + pl.w - 20), pl.y - 20));
}

void startContestRound() {
  roundTimer = (phase == 2) ? 24.0 : 22.0;
  lastMillis = millis();
  setupContestLayout(contestType);

  int i = 0;
  for (NetPlayer p : players.values()) {
    p.x = (contestType == 2) ? 90 : (160 + (i * 150) % (width - 300));
    p.y = height - 80;
    p.vx = 0;
    p.vy = 0;
    p.jumpsLeft = 2;
    p.surviveFrames = 0;
    p.bottleCooldown = 0;
    i++;
  }
  screenState = 3;
}

void updateAndDrawContest() {
  int now = millis();
  float dt = (now - lastMillis) / 1000.0;
  lastMillis = now;

  if (isHost) {
    roundTimer -= dt;
    if (contestType == 3 && frameCount % 32 == 0) {
      blasts.add(new BlastOrb(random(90, width - 90), -15, random(3.5, 5.5)));
    }
    if (contestType == 10 && frameCount % 16 == 0) {
      blasts.add(new BlastOrb(random(70, width - 70), -15, random(6.2, 8.8)));
    }
    if (contestType == 7 && frameCount % 22 == 0) {
      blasts.add(new BlastOrb(random(80, width - 80), -15, random(5.5, 7.8)));
    }
    if (contestType == 4) {
      bottleAngle = (bottleAngle + bottleSpinSpeed) % TWO_PI;
      if (frameCount % 160 == 0) {
        bottleSpinSpeed = random(-0.07, 0.07);
        if (abs(bottleSpinSpeed) < 0.025) bottleSpinSpeed = 0.04;
      }
    }
  }

  for (int i = 0; i < platforms.size(); i++) {
    Platform pl = platforms.get(i);
    noStroke();
    if (contestType == 2 && i == 4) {
      fill(80, 255, 150);
    } else if (phase == 2) {
      fill(90, 55, 115);
    } else {
      fill(55, 75, 120);
    }
    rectMode(CORNER);
    rect(pl.x, pl.y, pl.w, pl.h, 5);
  }

  if (contestType == 2) {
    fill(80, 255, 150);
    textSize(14);
    text("DASH GOAL (+5)", 782, 268);
  }

  if (contestType == 7) {
    for (IslandSlot slot : islandSlots) {
      slot.display();
    }
  }

  if (contestType == 8) {
    updateAndDrawPigAndElephant();
  }

  for (SpringPad sp : springs) {
    sp.display();
  }

  for (BunkerBlock bb : bunkerBlocks) {
    bb.display();
  }

  if (contestType == 5) {
    noStroke();
    fill(60, 245, 220);
    ellipse(gemX, gemY, 24, 24);
    fill(255);
    textSize(12);
    text("+4", gemX, gemY - 20);
  }

  float bx = width / 2.0;
  float by = 385.0;
  if (contestType == 4) {
    pushMatrix();
    translate(bx, by);
    rotate(bottleAngle);
    noStroke();
    fill(110, 230, 255);
    rectMode(CENTER);
    rect(0, 0, 68, 22, 6);
    fill(255, 220, 80);
    rect(40, 0, 14, 14, 3);
    fill(255, 80, 110);
    triangle(47, -9, 47, 9, 62, 0);
    popMatrix();
  }

  NetPlayer me = players.get(myId);
  if (me != null) {
    float speed = me.perk.equals("SPEED") ? 6.4 : 4.7;
    me.vx = 0;
    if (keyPressed) {
      if (key == 'a' || key == 'A' || keyCode == LEFT) me.vx = -speed;
      if (key == 'd' || key == 'D' || keyCode == RIGHT) me.vx = speed;
    }

    float prevY = me.y;
    me.x += me.vx;
    me.x = constrain(me.x, 18, width - 18);

    me.vy += 0.58;
    me.y += me.vy;

    if (me.vy >= 0) {
      for (Platform pl : platforms) {
        boolean withinX = (me.x + 12 > pl.x) && (me.x - 12 < pl.x + pl.w);
        boolean crossedTop = (prevY + 16 <= pl.y + 6) && (me.y + 16 >= pl.y);
        if (withinX && crossedTop) {
          me.y = pl.y - 16;
          me.vy = 0;
          me.jumpsLeft = 2;
        }
      }
      for (BunkerBlock bb : bunkerBlocks) {
        boolean withinX = (me.x + 12 > bb.x - 16) && (me.x - 12 < bb.x + 16);
        boolean crossedTop = (prevY + 16 <= bb.y - 10) && (me.y + 16 >= bb.y - 14);
        if (withinX && crossedTop) {
          me.y = bb.y - 30;
          me.vy = 0;
          me.jumpsLeft = 2;
        }
      }
    }

    for (SpringPad sp : springs) {
      if (dist(me.x, me.y + 16, sp.x, sp.y) < 22) {
        me.vy = -15.5;
        me.jumpsLeft = 1;
      }
    }

    if (contestType == 0) {
      for (int i = coins.size() - 1; i >= 0; i--) {
        Coin c = coins.get(i);
        if (dist(me.x, me.y, c.x, c.y) < 26) {
          me.score += 2;
          coins.remove(i);
          spawnCoinOnLedge();
        }
      }
    }

    if (contestType == 1) {
      me.surviveFrames++;
      if (me.surviveFrames % 90 == 0) me.score += 1;
      for (SpikeHazard sp : spikes) {
        if (dist(me.x, me.y, sp.x, sp.y - 6) < 20) {
          me.score = (phase == 2) ? applyTwoPercentPenalty(me.score) : max(0, me.score - 1);
          me.y = height - 80;
          me.vy = 0;
          break;
        }
      }
    }

    if (contestType == 2) {
      if (me.y > height - 20) {
        me.x = 90;
        me.y = height - 80;
        me.vy = 0;
      }
      if (me.x >= 720 && me.y <= 300) {
        me.score += 5;
        me.x = 90;
        me.y = height - 80;
        me.vy = 0;
      }
    }

    if (me.bottleCooldown > 0) me.bottleCooldown--;
    if (contestType == 4 && me.bottleCooldown == 0 && dist(me.x, me.y, bx, by) < 65) {
      float aimAngle = atan2(me.y - by, me.x - bx);
      float diff = abs(atan2(sin(bottleAngle - aimAngle), cos(bottleAngle - aimAngle)));
      if (diff < 0.75) {
        me.score += 4;
        me.bottleCooldown = 45;
      }
    }

    if (contestType == 5 && dist(me.x, me.y, gemX, gemY) < 28) {
      me.score += 4;
      moveTowerGem();
    }

    if (contestType == 6) {
      me.surviveFrames++;
      if (me.surviveFrames % 120 == 0) me.score += 2;
    }

    if (contestType == 8) {
      if (dist(me.x, me.y, pigX, pigY) < 42) {
        float dir = (elephantX > pigX) ? 1 : -1;
        pigVx = dir * 3.8;
      }
      if (dist(me.x, me.y, elephantX, elephantY) < 52) {
        float dir = (pigX > elephantX) ? 1 : -1;
        elephantVx = dir * 3.2;
      }
      for (SpikeHazard sp : spikes) {
        if (dist(me.x, me.y, sp.x, sp.y - 6) < 20) {
          me.score = applyTwoPercentPenalty(me.score);
          me.y = height - 80;
          me.vy = 0;
          break;
        }
      }
    }
  }

  for (Coin c : coins) c.display();

  for (SpikeHazard sp : spikes) {
    sp.update();
    sp.display();
  }

  for (LaserBeam lb : lasers) {
    lb.update();
    lb.display();
    if (me != null && abs(me.x - lb.x) < 24 && abs(me.y - lb.y) < 16) {
      me.score = (phase == 2) ? applyTwoPercentPenalty(me.score) : max(0, me.score - 2);
      me.y = height - 80;
      me.vy = 0;
    }
  }

  for (int i = blasts.size() - 1; i >= 0; i--) {
    BlastOrb b = blasts.get(i);
    b.update();
    b.display();

    boolean blocked = false;
    for (int j = bunkerBlocks.size() - 1; j >= 0; j--) {
      BunkerBlock bb = bunkerBlocks.get(j);
      if (dist(b.x, b.y, bb.x, bb.y) < 24) {
        if (bb.ownerId.equals(myId) && me != null) {
          me.score += 2;
        }
        bunkerBlocks.remove(j);
        blasts.remove(i);
        blocked = true;
        break;
      }
    }
    if (blocked) continue;

    if (me != null && dist(me.x, me.y, b.x, b.y) < 22) {
      me.score = (phase == 2) ? applyTwoPercentPenalty(me.score) : max(0, me.score - 2);
      blasts.remove(i);
      continue;
    }

    if (b.y > height + 30) {
      blasts.remove(i);
    }
  }

  for (NetPlayer p : players.values()) {
    noStroke();
    fill(p.col);
    rectMode(CENTER);
    rect(p.x, p.y, 28, 32, 6);

    fill(255);
    textSize(13);
    String tag = p.perk.equals("NONE") ? "" : " [" + p.perk + "]";
    text(p.name + " (" + p.score + ")" + tag, p.x, p.y - 26);
  }

  fill(phase == 2 ? color(255, 85, 105) : color(255, 220, 80));
  textSize(18);
  text("P" + phase + " [" + contestsCompletedInPhase + "/" + maxContestsPerPhase + "] " +
       getContestName(contestType) + "   |   " + nf(max(0, roundTimer), 1, 1) + "s", width / 2, 28);

  fill(185, 210, 245);
  textSize(13);
  if (contestType == 0) text("Climb ledges & grab coins (+2 pts)", width / 2, 50);
  else if (contestType == 1) text("Hop over spikes (+1 pt / 1.5s, penalty on hit)", width / 2, 50);
  else if (contestType == 2) text("Dash across gaps to the green goal (+5 pts)", width / 2, 50);
  else if (contestType == 3) text("Press [E] to place bunker blocks (+3 pts, blocks blasts for +2)", width / 2, 50);
  else if (contestType == 4) text("Touch the bottle when its tip aims at you (+4 pts)", width / 2, 50);
  else if (contestType == 5) text("Bounce up the springs to grab the gem (+4 pts)", width / 2, 50);
  else if (contestType == 6) text("Jump over sweeping lasers (+2 pts / 2s, penalty on hit)", width / 2, 50);
  else if (contestType == 7) text("Press [E] on sky slots to BUILD DREAM ISLAND (+6 pts, bolts -2% pts!)", width / 2, 50);
  else if (contestType == 8) text("Touch Pig & Elephant to guide them together (+8 pts, spikes -2% pts!)", width / 2, 50);
  else if (contestType == 9) text("Survive fast hyper lasers! (-2% pts on hit)", width / 2, 50);
  else text("Survive rapid blaze orbs or build cover! (-2% pts on hit)", width / 2, 50);

  if (isHost && roundTimer <= 0) {
    contestsCompletedInPhase++;
    screenState = 4;
  }
}

void updateAndDrawPigAndElephant() {
  if (loveCooldown > 0) loveCooldown--;

  pigX += pigVx;
  if (pigX < 70 || pigX > width - 70) pigVx *= -1;
  pigVy += 0.5;
  pigY += pigVy;
  if (pigY > height - 58) {
    pigY = height - 58;
    pigVy = 0;
  }

  elephantX += elephantVx;
  if (elephantX < 90 || elephantX > width - 90) elephantVx *= -1;
  elephantVy += 0.5;
  elephantY += elephantVy;
  if (elephantY > height - 66) {
    elephantY = height - 66;
    elephantVy = 0;
  }

  noStroke();
  fill(255, 145, 195);
  ellipse(pigX, pigY, 34, 28);
  fill(255, 95, 155);
  ellipse(pigX + 12, pigY, 10, 8);
  fill(20);
  ellipse(pigX + 6, pigY - 4, 4, 4);

  fill(155, 165, 190);
  ellipse(elephantX, elephantY, 52, 44);
  rectMode(CENTER);
  rect(elephantX - 24, elephantY + 4, 16, 10, 4);
  fill(255);
  ellipse(elephantX - 10, elephantY - 6, 12, 10);

  if (loveCooldown == 0 && dist(pigX, pigY, elephantX, elephantY) < 52) {
    loveCooldown = 90;
    fill(255, 70, 140);
    textSize(24);
    text("<3 LOVE! +8 PTS <3", (pigX + elephantX) * 0.5, min(pigY, elephantY) - 36);
    NetPlayer me = players.get(myId);
    if (me != null) me.score += 8;
    pigX = 140;
    elephantX = width - 140;
  }
}

// ---------- NETWORKING ----------

void startHosting() {
  stopNetwork();
  saveProfile();
  phase = 1;
  contestsCompletedInPhase = 0;
  isHost = true;
  isClient = false;
  activePartyId = myFriendCode;
  hostServer = new Server(this, defaultPort);
  myId = "HOST_" + myFriendCode;
  players.clear();
  players.put(myId, new NetPlayer(myId, getActiveName(), myFriendCode, width / 2.0, height - 80, color(80, 255, 140), 0));
  screenState = 2;
  statusMsg = "";
}

void joinParty() {
  saveProfile();
  String raw = joinInput.trim();
  String hostCode = raw;
  String ip = "127.0.0.1";
  int port = defaultPort;

  if (raw.contains("@")) {
    String[] atParts = split(raw, '@');
    hostCode = atParts[0].trim().toUpperCase();
    String addr = atParts[1].trim();
    if (addr.contains(":")) {
      String[] hp = split(addr, ':');
      ip = hp[0].trim();
      port = int(hp[1].trim());
    } else if (addr.length() > 0) {
      ip = addr;
    }
  } else {
    hostCode = raw.toUpperCase();
  }

  if (hostCode.length() == 0) hostCode = "HOST";

  stopNetwork();
  netClient = new Client(this, ip, port);
  if (netClient.active()) {
    isHost = false;
    isClient = true;
    activePartyId = hostCode;
    myId = "CLI_" + myFriendCode + "_" + int(random(100, 999));
    players.clear();
    players.put(myId, new NetPlayer(myId, getActiveName(), myFriendCode, width / 2.0, height - 80, color(80, 200, 255), 0));
    sendStatePacket();
    screenState = 2;
    statusMsg = "";
  } else {
    statusMsg = "Could not connect to Party " + hostCode + " at " + ip + ":" + port;
  }
}

void stopNetwork() {
  if (hostServer != null) {
    hostServer.stop();
    hostServer = null;
  }
  if (netClient != null) {
    netClient.stop();
    netClient = null;
  }
  isHost = false;
  isClient = false;
}

void pollNetwork() {
  if (isHost && hostServer != null) {
    Client c = hostServer.available();
    while (c != null) {
      String msg = c.readStringUntil('\n');
      if (msg != null) {
        handleIncomingMessage(trim(msg));
        hostServer.write(trim(msg) + "\n");
      }
      c = hostServer.available();
    }
    sendStatePacket();
  } else if (isClient && netClient != null) {
    while (netClient.available() > 0) {
      String msg = netClient.readStringUntil('\n');
      if (msg != null) {
        handleIncomingMessage(trim(msg));
      }
    }
    sendStatePacket();
  }
}

void sendStatePacket() {
  NetPlayer me = players.get(myId);
  if (me == null) return;
  String packet = "STATE|" + activePartyId + "|" + me.id + "|" + me.name.replace("|", "") + "|" +
                  me.code + "|" + nf(me.x, 1, 1) + "|" + nf(me.y, 1, 1) + "|" + me.score + "|" +
                  me.perk + "|" + screenState + "|" + nf(roundTimer, 1, 2) + "|" + contestType + "|" +
                  phase + "|" + contestsCompletedInPhase + "|" +
                  nf(bottleAngle, 1, 3) + "|" + nf(prizeAngle, 1, 3) + "|" + nf(prizeVel, 1, 3) + "|" +
                  (prizeSpinning ? 1 : 0) + "|" + (prizeFinished ? 1 : 0) + "|" + chosenPrizeIndex + "|" +
                  winnerId + "|" + winnerName.replace("|", "") + "|" +
                  nf(wheelAngle, 1, 3) + "|" + nf(wheelSpinVel, 1, 3) + "|" +
                  (wheelSpinning ? 1 : 0) + "|" + (wheelFinished ? 1 : 0) + "|" + chosenContestIndex + "|" +
                  spinnerId + "|" + spinnerName.replace("|", "");
  if (isHost && hostServer != null) {
    hostServer.write(packet + "\n");
  } else if (isClient && netClient != null && netClient.active()) {
    netClient.write(packet + "\n");
  }
}

void handleIncomingMessage(String msg) {
  if (msg.startsWith("STATE|")) {
    String[] p = split(msg, '|');
    if (p.length >= 29) {
      String partyId = p[1];
      String pid = p[2];
      String pname = p[3];
      String pcode = p[4];
      float px = float(p[5]);
      float py = float(p[6]);
      int pscore = int(p[7]);
      String pperk = p[8];
      int pScreen = int(p[9]);
      float pTimer = float(p[10]);
      int pContest = int(p[11]);
      int pPhase = int(p[12]);
      int pDoneCount = int(p[13]);
      float bAng = float(p[14]);
      float prAng = float(p[15]);
      float prVel = float(p[16]);
      boolean prSpin = int(p[17]) == 1;
      boolean prDone = int(p[18]) == 1;
      int prIdx = int(p[19]);
      String wId = p[20];
      String wName = p[21];
      float wAng = float(p[22]);
      float wVel = float(p[23]);
      boolean wSpin = int(p[24]) == 1;
      boolean wDone = int(p[25]) == 1;
      int wIdx = int(p[26]);
      String spId = p[27];
      String spName = p[28];

      if (pid.startsWith("HOST_")) activePartyId = partyId;

      NetPlayer existing = players.get(pid);
      if (existing == null) {
        color c = color(random(100, 255), random(120, 255), random(120, 255));
        existing = new NetPlayer(pid, pname, pcode, px, py, c, pscore);
        existing.perk = pperk;
        players.put(pid, existing);
      } else {
        existing.name = pname;
        existing.code = pcode;
        existing.x = px;
        existing.y = py;
        existing.score = pscore;
        existing.perk = pperk;
      }

      if (!isHost && pid.startsWith("HOST_")) {
        screenState = pScreen;
        roundTimer = pTimer;
        contestType = pContest;
        phase = pPhase;
        contestsCompletedInPhase = pDoneCount;
        bottleAngle = bAng;
        winnerId = wId;
        winnerName = wName;
        chosenPrizeIndex = prIdx;
        prizeAngle = prAng;
        prizeVel = prVel;
        prizeSpinning = prSpin;
        prizeFinished = prDone;
        spinnerId = spId;
        spinnerName = spName;
        chosenContestIndex = wIdx;
        wheelAngle = wAng;
        wheelSpinVel = wVel;
        wheelSpinning = wSpin;
        wheelFinished = wDone;
      }
    }
  }
}

// ---------- INPUT ----------

boolean overBox(float cx, float cy, float w, float h) {
  return mouseX > cx - w / 2 && mouseX < cx + w / 2 && mouseY > cy - h / 2 && mouseY < cy + h / 2;
}

void mousePressed() {
  if (screenState == 0) {
    typingName = overBox(width / 2, 215, 340, 48);
  } else if (screenState == 1) {
    if (overBox(width / 2 - 195, 298, 295, 125)) {
      startHosting();
    } else if (overBox(width / 2 + 195, 263, 295, 44)) {
      typingJoin = true;
    } else if (overBox(width / 2 + 195, 329, 295, 56)) {
      joinParty();
    } else if (overBox(width / 2, 448, 210, 40)) {
      screenState = 0;
      typingName = true;
    } else {
      typingJoin = false;
    }
  } else if (screenState == 5) {
    if ((myId.equals(winnerId) || isHost) && overBox(width / 2, 532, 230, 44)) {
      triggerPrizeSpin();
    }
  } else if (screenState == 6) {
    if ((myId.equals(spinnerId) || isHost) && overBox(width / 2, 532, 230, 44)) {
      triggerContestSpin();
    }
  }
}

void keyPressed() {
  if (screenState == 0) {
    if (keyCode == ENTER || keyCode == RETURN) {
      updateFriendCode();
      saveProfile();
      screenState = 1;
      statusMsg = "";
    } else if (keyCode == BACKSPACE && typingName && username.length() > 0) {
      username = username.substring(0, username.length() - 1);
      updateFriendCode();
    } else if (typingName && key >= 32 && key <= 126 && username.length() < 16) {
      username += key;
      updateFriendCode();
    }
  } else if (screenState == 1 && typingJoin) {
    if (keyCode == ENTER || keyCode == RETURN) {
      joinParty();
    } else if (keyCode == BACKSPACE && joinInput.length() > 0) {
      joinInput = joinInput.substring(0, joinInput.length() - 1);
    } else if (key >= 32 && key <= 126 && joinInput.length() < 40) {
      joinInput += key;
    }
  } else if (screenState == 2 && isHost && key == ' ') {
    startContestRound();
  } else if (screenState == 3) {
    NetPlayer me = players.get(myId);
    if (me != null) {
      if (key == 'w' || key == 'W' || keyCode == UP || key == ' ') {
        if (me.jumpsLeft > 0) {
          me.vy = me.perk.equals("JUMP") ? -14.2 : -11.5;
          me.jumpsLeft--;
        }
      }
      if ((contestType == 3 || contestType == 10) && (key == 'e' || key == 'E')) {
        bunkerBlocks.add(new BunkerBlock(me.x, me.y + 12, myId));
        me.score += 3;
      }
      if (contestType == 7 && (key == 'e' || key == 'E')) {
        for (IslandSlot slot : islandSlots) {
          if (!slot.built && dist(me.x, me.y, slot.x, slot.y) < 46) {
            slot.built = true;
            me.score += 6;
            break;
          }
        }
      }
    }
  } else if (screenState == 4 && isHost && key == ' ') {
    if (phase == 1 && contestsCompletedInPhase >= maxContestsPerPhase) {
      phase = 2;
      contestsCompletedInPhase = 0;
      screenState = 7;
    } else if (phase == 2 && contestsCompletedInPhase >= maxContestsPerPhase) {
      screenState = 8;
    } else if (phase == 1) {
      preparePrizeWheel();
    } else {
      prepareContestWheel();
    }
  } else if (screenState == 5) {
    if ((myId.equals(winnerId) || isHost) && (key == 's' || key == 'S')) {
      triggerPrizeSpin();
    }
    if (isHost && prizeFinished && key == ' ') {
      prepareContestWheel();
    }
  } else if (screenState == 6) {
    if ((myId.equals(spinnerId) || isHost) && (key == 's' || key == 'S')) {
      triggerContestSpin();
    }
    if (isHost && wheelFinished && key == ' ') {
      startContestRound();
    }
  } else if (screenState == 7 && isHost && key == ' ') {
    prepareContestWheel();
  } else if (screenState == 8 && isHost && key == ' ') {
    phase = 1;
    contestsCompletedInPhase = 0;
    for (NetPlayer p : players.values()) {
      p.score = 0;
      p.perk = "NONE";
    }
    screenState = 2;
  }
}

// ---------- HELPER CLASSES ----------

class NetPlayer {
  String id, name, code;
  float x, y, vx, vy;
  color col;
  int score;
  int jumpsLeft = 2;
  int surviveFrames = 0;
  int bottleCooldown = 0;
  String perk = "NONE";

  NetPlayer(String id, String name, String code, float x, float y, color col, int score) {
    this.id = id;
    this.name = name;
    this.code = code;
    this.x = x;
    this.y = y;
    this.col = col;
    this.score = score;
  }
}

class Platform {
  float x, y, w, h;
  Platform(float x, float y, float w, float h) {
    this.x = x; this.y = y; this.w = w; this.h = h;
  }
}

class SpringPad {
  float x, y;
  SpringPad(float x, float y) { this.x = x; this.y = y; }
  void display() {
    noStroke();
    fill(80, 255, 130);
    rectMode(CENTER);
    rect(x, y, 36, 8, 3);
  }
}

class Coin {
  float x, y;
  Coin(float x, float y) { this.x = x; this.y = y; }
  void display() {
    noStroke();
    fill(255, 225, 50);
    ellipse(x, y, 16, 16);
  }
}

class SpikeHazard {
  float x, y, vx;
  SpikeHazard(float x, float y, float vx) {
    this.x = x;
    this.y = y;
    this.vx = vx;
  }
  void update() {
    x += vx;
    if (x < 95 || x > width - 95) vx *= -1;
  }
  void display() {
    noStroke();
    fill(255, 70, 85);
    triangle(x - 11, y, x + 11, y, x, y - 18);
  }
}

class BunkerBlock {
  float x, y;
  String ownerId;
  BunkerBlock(float x, float y, String ownerId) {
    this.x = x;
    this.y = y;
    this.ownerId = ownerId;
  }
  void display() {
    noStroke();
    fill(140, 175, 110);
    rectMode(CENTER);
    rect(x, y, 32, 22, 4);
  }
}

class BlastOrb {
  float x, y, vy;
  BlastOrb(float x, float y, float vy) {
    this.x = x;
    this.y = y;
    this.vy = vy;
  }
  void update() { y += vy; }
  void display() {
    noStroke();
    fill(255, 110, 50);
    ellipse(x, y, 20, 20);
  }
}

class LaserBeam {
  float x, y, vx;
  LaserBeam(float y, float vx) {
    this.x = (vx > 0) ? 100 : width - 100;
    this.y = y;
    this.vx = vx;
  }
  void update() {
    x += vx;
    if (x < 100 || x > width - 100) vx *= -1;
  }
  void display() {
    noStroke();
    fill(255, 50, 130);
    rectMode(CENTER);
    rect(x, y, 42, 10, 4);
  }
}

class IslandSlot {
  float x, y;
  boolean built = false;
  IslandSlot(float x, float y) {
    this.x = x;
    this.y = y;
  }
  void display() {
    rectMode(CENTER);
    if (built) {
      noStroke();
      fill(90, 235, 130);
      rect(x, y, 44, 20, 4);
    } else {
      stroke(140, 220, 255);
      strokeWeight(1.5);
      noFill();
      rect(x, y, 44, 20, 4);
    }
  }
}
