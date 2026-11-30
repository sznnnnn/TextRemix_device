// Weather Poetry — Notebook-connected local Processing display.
// Visual prototype: demo remix material, NOT a completed corpus analysis.
// Weather follows new measurements. Keys 1–4 preview other weather patterns.
// SPACE remixes, A toggles motion, S exports and sends, UP/DOWN simulate temperature.
// ThinkInk receives one complete 384x180 frame when S is pressed.
PGraphics paper;
PFont body, small, mono, ui;
PFont[] poemFonts;
String[] fontNames = {"Georgia", "Baskerville-Italic", "Futura-Medium", "AmericanTypewriter", "Bohemian Typewriter", "Oceanside Typewriter", "USIS 1949"};
String[] fontFiles = {"", "", "", "", "fonts/bohemian_typewriter/Bohemian Typewriter.ttf", "fonts/oceanside_typewriter/Oceanside Typewriter.ttf", "fonts/usis_1949/USIS 1949.ttf"};
String[] fontLabels = {"01  GEORGIA / BOOK", "02  BASKERVILLE ITALIC / LYRICAL", "03  FUTURA / GEOMETRIC", "04  AMERICAN TYPEWRITER / REMIX", "05  BOHEMIAN TYPEWRITER", "06  OCEANSIDE TYPEWRITER", "07  USIS 1949"};
int fontChoice = 4;
final int POEM_SHEET = 3;
int visualVersion=POEM_SHEET, mood=1;
String[] versionNames={"DOT WEATHER", "COLOUR & MOOD", "WORD WEATHER", "POEM SHEET"};
String[] moodNames={"QUIET", "GENTLE", "BRIGHT"};
boolean comparisonBatch=false;
float stoppedPhase=0;
// Mood is a creative state, independent of weather classification.
String[][] moodOpen={
  {"A little shadow waits", "The garden holds its breath", "A quiet doorway waits"},
  {"The little garden opens", "A little ripple wanders", "The pool remembers Alice"},
  {"A rabbit crosses the light", "A curious morning waits", "The little garden opens"}
};
String[][] moodEnd={
 {"and every word grows still.", "the dream is waiting still.", "where quiet things begin."},
 {"a little dream unfolds.", "and wonder stays awhile.", "a dream beside the water."},
 {"and wonder opens wide.", "the day grows curious.", "the question runs ahead."}
};
boolean fontBatch = false;
int weather = 1, edition = 0;
int automaticPattern = 1, candidatePattern = -1, manualPattern = -1;
float roomBaselineC = 20, temperature = 21.5, humidity = 65;
boolean motion = true;
boolean batch = false;
int[] ink = {#FFFFFF, #000000, #CC2222, #E6B800};
String[] weatherNames = {"CLEAR", "CLOUD", "RAIN", "SNOW"};
// Hand-selected Alice-associated demo words. Replace with your group's verified bank.
String[] texture = {"Alice", "curious", "little", "down", "pool", "Rabbit", "wonder"};
// Sample lines for visual testing, recombined below; not quotations from Carroll.
String[][] opening = {
  {"The little garden opens", "A rabbit crosses the light", "A curious morning waits"},
  {"The garden holds its breath", "A little shadow waits", "The rabbit rests below"},
  {"The pool remembers Alice", "A little ripple wanders", "The garden drinks the sky"},
  {"The little garden sleeps", "A rabbit leaves no answer", "A quiet doorway waits"}
};
String[] middle = {"a question at the door", "a dream beside the pool", "a curious turn of words"};
String[][] ending = {
 {"and wonder opens wide.", "the day grows curious.", "a little dream unfolds."},
 {"where quiet things begin.", "the dream is waiting still.", "and wonder stays awhile."},
 {"and words fall into water.", "the question drifts away.", "a dream becomes a pool."},
 {"and every word grows still.", "a dream beneath the white.", "where little footsteps fade."}
};
String[] poem = {"", "", ""};
final int MIN_POEM_LINES = 2, MAX_POEM_LINES = 5;
boolean liveHasBaseline = false;
float liveTypingRate = Float.NaN;
float typedCharacters=0;
int lastTypingTick=0;
boolean fullPoemForExport=false, typingTest=false;
int temperatureGroup(float c) { return c < roomBaselineC + 1 ? 0 : (c < roomBaselineC + 2 ? 1 : 2); }
int patternForTemperature(float temperatureC, float snowThresholdC, int temperatureBand) {
  if (temperatureC <= snowThresholdC) return 3;  // SNOW
  if (temperatureBand == 0) return 1;  // CLOUD
  if (temperatureBand == 1) return 2;  // RAIN
  return 0;  // CLEAR
}
void updateAutomaticPattern(int suggested, boolean immediate) {
  if (immediate || suggested == candidatePattern) automaticPattern = suggested;
  candidatePattern = suggested;
  weather = manualPattern >= 0 ? manualPattern : automaticPattern;
}
float charactersPerSecond(float c) {
  if (aht20Active && Float.isFinite(liveTypingRate)) return liveTypingRate;
  return 6 + 14 * constrain(c - roomBaselineC - 1, 0, 1);
}
int poemCharacterCount() { return join(poem,"\n").length(); }
void restartTyping() { typedCharacters=0;lastTypingTick=millis(); }
void advanceTyping(float seconds) {
  typedCharacters=min(poemCharacterCount(),typedCharacters+max(0,seconds)*charactersPerSecond(temperature));
}
String typedLine(int row) {
  if(fullPoemForExport) return poem[row];
  int offset=0;for(int i=0;i<row;i++) offset+=poem[i].length()+1;
  return poem[row].substring(0,constrain(int(typedCharacters)-offset,0,poem[row].length()));
}
// Explicit demo verb list; extend this with verbs exported from your Notebook.
String[] blinkingVerbs={"wait","waits","hold","holds","open","opens","wander","wanders","remember","remembers","cross","crosses","grow","grows","unfold","unfolds","stay","stays","run","runs","begin","begins","drink","drinks","fall","falls","sleep","sleeps","rest","rests","shine","shines","rise","rises","sing","sings","flutter","flutters","gather","gathers","dance","dances","is","are","was","were","becomes","waiting","resting","shining","rising","singing","fluttering"};
boolean isBlinkingVerb(String word) {
  String clean=word.toLowerCase().replaceAll("[^a-z]","");
  for(String verb:blinkingVerbs) if(verb.equals(clean)) return true;
  return false;
}
int verbAccent(int foreground) {
  // Preserve the screen's four-ink palette: white -> yellow, black <-> red.
  return foreground==ink[0]?ink[3]:(foreground==ink[2]?ink[1]:ink[2]);
}
boolean verbInkVisible() { return fullPoemForExport || (millis()/650)%2==0; }
int cursorRow() {
  if(fullPoemForExport || typedCharacters>=poemCharacterCount()) return -1;
  int count=int(typedCharacters),offset=0;
  for(int i=0;i<poem.length;i++) {
    if(count<=offset+poem[i].length()) return i;
    offset+=poem[i].length()+1;
  }
  return -1;
}
void drawTypingCursor(float x,float baseline,int foreground) {
  paper.fill(foreground);paper.textAlign(LEFT,BASELINE);paper.text("|",x+1,baseline);
}
void drawBlinkingLine(String full,String visible,float left,float baseline,int foreground) {
  boolean[] accented=new boolean[visible.length()];
  if(!verbInkVisible()) {
    java.util.regex.Matcher tokens=java.util.regex.Pattern.compile("[A-Za-z]+(?:'[A-Za-z]+)?").matcher(full);
    while(tokens.find()) {
      // Finish typing a verb before alternating its colour.
      if(tokens.end()<=visible.length() && isBlinkingVerb(tokens.group())) {
        for(int i=tokens.start();i<tokens.end();i++) accented[i]=true;
      }
    }
  }
  paper.fill(foreground);paper.textAlign(LEFT,BASELINE);
  // Every glyph stays visible. Only complete verbs change to a second ink colour.
  for(int i=0;i<visible.length();i++) {
    paper.fill(accented[i]?verbAccent(foreground):foreground);
    paper.text(visible.substring(i,i+1),left+paper.textWidth(full.substring(0,i)),baseline);
  }
}
float poemLineSpacing(float preferred, float baselineSpan) {
  return min(preferred, baselineSpan / max(1, poem.length - 1));
}
void drawTypedLines(int foreground,float fontSize,float center,float leading,float baselineSpan) {
  float step = poemLineSpacing(leading, baselineSpan);
  float baseline = center - step * (poem.length - 1) / 2;
  fontSize = min(fontSize, step * .83);
  paper.textFont(body);paper.textSize(fontSize);
  float longest=0;for(String line:poem) longest=max(longest,paper.textWidth(line));
  if(longest>328) paper.textSize(fontSize*328/longest);
  paper.fill(foreground);paper.textAlign(LEFT,BASELINE);
  for(int i=0;i<poem.length;i++) {
    // Use FULL line width as the anchor: existing letters never slide as new ones arrive.
    float left=(384-paper.textWidth(poem[i]))/2;
    drawBlinkingLine(poem[i],typedLine(i),left,baseline+i*step,foreground);
    if(cursorRow()==i) drawTypingCursor(left+paper.textWidth(typedLine(i)),baseline+i*step,foreground);
  }
}

void settings() { size(1152, 640); pixelDensity(1); noSmooth(); }
void setup() {
  surface.setTitle("Weather Poetry | 0 auto pattern · 1–4 manual · SPACE poem · F font · S new + send · ENTER send current");
  paper = createGraphics(384, 180, JAVA2D);
  paper.noSmooth();
  poemFonts = new PFont[fontNames.length];
  java.util.List<String> installedFonts = java.util.Arrays.asList(PFont.list());
  String[] fallbacks = {"Serif", "Serif", "SansSerif", "Monospaced", "Monospaced", "Monospaced", "Monospaced"};
  for (int i = 0; i < fontNames.length; i++) {
    String fontFile = fontFiles[i];
    boolean hasFile = !fontFile.isEmpty() && new java.io.File(dataPath(fontFile)).isFile();
    String face = hasFile ? fontFile : (installedFonts.contains(fontNames[i]) ? fontNames[i] : fallbacks[i]);
    poemFonts[i] = createFont(face, 19, false);
  }
  body = poemFonts[fontChoice];
  ui = createFont("SansSerif", 14);
  small = createFont("Monospaced", 8, false);
  mono = createFont("Monospaced", 9, false);
  frameRate(15);
  noiseSeed(48);
  batch = args != null && args.length > 0 && args[0].equals("--snapshots");
  fontBatch = args != null && args.length > 0 && args[0].equals("--fonts");
  comparisonBatch=args!=null && args.length>0 && args[0].equals("--comparisons");
  typingTest=args!=null && args.length>0 && args[0].equals("--typewriter-test");
  fullPoemForExport=batch||fontBatch||comparisonBatch;
  if (fullPoemForExport) visualVersion = 0;
  mood=temperatureGroup(temperature);
  initializeBridge();
  updateAutomaticPattern(patternForTemperature(temperature, roomBaselineC - 1, mood), true);
  remix();
}
void draw() {
  if(typingTest) { testTypewriter();exit();return; }
  if(bridgeTest) { testBridge();exit();return; }
  refreshAht20();
  pollBridge();
  sendQueuedFrame();
  int now=millis();advanceTyping((now-lastTypingTick)/1000.0);lastTypingTick=now;
  background(234, 232, 225);
  float phase = motion ? millis() / 1000.0 : stoppedPhase;
  renderPaper(phase);
  image(paper, 0, 0, 1152, 540);
  fill(25); textFont(ui); textAlign(LEFT, TOP);
  textSize(12);
  text("V layout: " + versionNames[visualVersion] + "     TEMP GROUP: " + moodNames[mood] + "     0 auto pattern     1-4 manual     SPACE poem     F font     S new + send     ENTER send current",24,561);
  String reference = !aht20Active || liveHasBaseline ? "   |   T0 " + nf(roomBaselineC, 0, 1) + " C" : "";
  String sensorMode = aht20Active ? (automaticAht20 ? "AHT20 AUTO" : "AHT20 SAMPLE") : "SIMULATED WEATHER";
  String patternMode = manualPattern >= 0 ? "manual" : "auto";
  text(sensorMode + "  /  " + nf(temperature, 0, 2) + " C" + reference + "   |   " + nf(humidity, 0, 1) + "% RH   |   " + weatherNames[weather] + " (" + patternMode + ")   |   " + nf(charactersPerSecond(temperature), 0, 1) + " chars/sec", 24, 591);
  textSize(12);text((aht20Active ? aht20Status : bridgeStatus) + einkStatus,24,619);
  if(comparisonBatch) { exportComparisons(); exit(); }
  if (fontBatch) { exportFontComparison(); exit(); }
  if (batch) {
    exportWeatherComparison();
    exit();
  }
}
void renderPaper(float phase) {
  if(visualVersion==POEM_SHEET) { renderPoemSheet(); return; }
  if(visualVersion==1) { renderColour(phase); return; }
  if(visualVersion==2) { renderWords(phase); return; }
  renderDots(phase);
}
void renderDots(float phase) {
  paper.beginDraw();
  randomSeed(48); // Stable layout: no random flicker between frames.
  drawDotWeatherFrame(phase);
  drawTypedLines(ink[1],19,108,26,73);
  paper.endDraw();
  quantize();
}
void drawDotWeatherFrame(float phase) {
  paper.background(ink[0]);
  paper.textFont(small); paper.textAlign(LEFT, TOP); paper.fill(ink[1]);
  paper.text("WEATHER / TEXT REMIX", 14, 9);
  paper.textAlign(RIGHT, TOP);
  paper.text(weatherNames[weather] + " / " + nf(temperature,0,1) + "C / " + int(humidity) + "%", 370, 9);
  drawWeather(phase);
  // Leave a clear reading zone for up to five lines.
  paper.noStroke(); paper.fill(ink[0]); paper.rect(24, 54, 336, 98);
  paper.fill(ink[1]);
  paper.textAlign(RIGHT, BASELINE); paper.text("REMIX " + nf(edition+1, 2), 370, 170);
}
void renderPoemSheet() {
  paper.beginDraw();
  drawDotWeatherFrame(0);

  boolean compact = poem.length > 3;
  float size = compact ? 14 : 17;
  float step = compact ? 20 : 25;
  float pause = compact ? 0 : 5;
  float firstBaseline = 106 - (step * (poem.length - 1) + pause) / 2;
  float sideMargin = 42;
  float maxPoemWidth = paper.width - sideMargin * 2;
  paper.textFont(body);
  paper.textSize(size);
  float longest = 0;
  for (String line : poem) longest = max(longest, paper.textWidth(line));
  if (longest > maxPoemWidth) paper.textSize(size * maxPoemWidth / longest);

  float secondIndent = poem.length > 2 && paper.textWidth(poem[1]) <= maxPoemWidth - 20 ? 20 : 0;
  float blockWidth = 0;
  for (int row = 0; row < poem.length; row++) {
    float indent = row == 1 ? secondIndent : 0;
    blockWidth = max(blockWidth, indent + paper.textWidth(poem[row]));
  }
  // Anchor the whole poem before typing so revealed lines stay in place.
  float left = (paper.width - blockWidth) / 2;
  paper.textAlign(LEFT, BASELINE);
  for (int row = 0; row < poem.length; row++) {
    String full = poem[row], visible = typedLine(row);
    float x = left + (row == 1 ? secondIndent : 0);
    float baseline = firstBaseline + row * step;
    if (row == poem.length - 1) baseline += pause;
    paper.fill(ink[1]);
    paper.text(visible, x, baseline);
    if (cursorRow() == row) drawTypingCursor(x + paper.textWidth(visible), baseline, ink[1]);
    if (borrowedAction != null && borrowedAction.row == row && visible.length() == full.length()) {
      float start = paper.textWidth(full.substring(0, borrowedAction.start));
      float end = paper.textWidth(full.substring(0, borrowedAction.end));
      paper.fill(ink[2]);
      paper.rect(x + start, baseline + 2, end - start, 2);
    }
  }
  if (!sourceFooter.isEmpty()) {
    float footerLeft = 26;
    paper.textFont(mono);
    paper.textSize(10);
    float citationWidth = paper.textWidth(sourceFooter);
    // Leave room for the remix counter at the right edge.
    float available = paper.width - 66 - footerLeft;
    if (citationWidth > available) paper.textSize(10 * available / citationWidth);
    paper.fill(ink[1]);
    paper.text(sourceFooter, footerLeft, 170);
  }
  paper.endDraw();
  quantize();
}
void quantize() {
  paper.loadPixels();
  for(int i=0; i<paper.pixels.length; i++) {
    int c=paper.pixels[i], best=0; float distance=1e10;
    if (abs(red(c)-green(c))<8 && abs(green(c)-blue(c))<8) {
      paper.pixels[i]=red(c)<160 ? ink[1] : ink[0]; continue;
    }
    for(int j=0;j<ink.length;j++) {
      float d=sq(red(c)-red(ink[j]))+sq(green(c)-green(ink[j]))+sq(blue(c)-blue(ink[j]));
      if(d<distance){distance=d;best=j;}
    }
    paper.pixels[i]=ink[best];
  }
  paper.updatePixels();
}
void drawWeather(float t) {
  // Procedural halftone, drawn directly at display resolution. No gradients.
  paper.noStroke();
  for (int y=24;y<160;y+=4) for(int x=8;x<378;x+=4) {
    // Quiet reading area; tapered sides keep the dots around the poem.
    if (x>23 && x<361 && y>59 && y<144) continue;
    float field=0, xx=x, yy=y;
    int pigment=ink[1];
    if(weather==0) {
      // Sunlight: concentric air currents, close to the reference's dot waves.
      float dx=x-290, dy=(y-42)*1.3;
      float r=sqrt(dx*dx+dy*dy);
      field=.5+.5*sin(r*.095 + sin(x*.03)*.8 - t*.12);
      pigment=r<38 ? ink[2] : ink[3];
      if(r<16) field=1;
    } else if(weather==1) {
      // Cloud: broad undulating banks, humidity controls their weight.
      float ridge=40+sin(x*.025)*10+sin(x*.06+1)*4;
      float d=abs(y-ridge);
      field=constrain(1-d/(12+humidity*.18),0,1);
      field*=.72+.28*sin(x*.04+t*.1);
      if(y>144) field=.3+.2*sin(x*.035);
      pigment=(x+y)%28==0 ? ink[3] : ink[1];
    } else if(weather==2) {
      // Rain: dot clusters slant gently; avoid drawing generic weather icons.
      float lane=(x+y*.55)%24;
      float pulse=(y-t*2+x*.17)%24; if(pulse<0) pulse+=24;
      field=lane<5 ? (pulse<15 ? .85 : .25) : .08;
      pigment=(x/4)%13==0 ? ink[2] : ink[1];
    } else {
      // Snow: open, staggered flakes. A very slow drift, without flickering.
      float h=noise(x*.12,y*.12);
      field=h>.58 ? .78 : (h>.49 ? .25 : 0);
      xx=x+sin(t*.18+y*.08)*.7;
      yy=y+sin(t*.12+x*.05)*.5;
      pigment=(x+y)%36==0 ? ink[3] : ink[1];
    }
    if(field>.12) {
      paper.fill(pigment);
      int diameter=field>.8 ? 3 : (field>.4 ? 2 : 1);
      paper.rect(round(xx),round(yy),diameter,diameter);
      if(weather==3 && field>.7 && (x+y)%20==0) {
        paper.rect(round(xx)-1,round(yy)+1,5,1);
        paper.rect(round(xx)+1,round(yy)-1,1,5);
      }
    }
  }
}

void remix() {
  if(bridgeReady && !fullPoemForExport && !typingTest) { requestBridgePoem(); return; }
  if (aht20Active) {
    setRemixStatus("Run All in Notebook to load the source phrases, then press B.");
    return;
  }
  randomSeed(2026+edition*79+mood*19);
  setPoem(moodOpen[mood][int(random(3))], middle[int(random(3))], moodEnd[mood][int(random(3))]);
}
// Update the simulated readings and the temperature-selected pattern.
void setEnvironment(float tempC,float relativeHumidity) {
  temperature=constrain(tempC,-30,50); humidity=constrain(relativeHumidity,0,100);
  int nextMood=temperatureGroup(temperature);
  updateAutomaticPattern(patternForTemperature(temperature, roomBaselineC - 1, nextMood), true);
  if(nextMood!=mood) {mood=nextMood;edition=0;remix();}
  // Within the current group, keep the poem and typing progress; only speed changes.
}
// Incoming poem: use group's Python output without changing visual code.
void setPoem(String... lines) {
  poem = lines;
  borrowedAction = null;
  sourceFooter = "";
  restartTyping();
}
String exportFrame() {
  String name="exports/v"+(visualVersion+1)+"-"+moodNames[mood].toLowerCase()+"-"+weatherNames[weather].toLowerCase()+"-"+nf(edition+1,2)+"-"+fontNames[fontChoice];
  boolean previousFull=fullPoemForExport;fullPoemForExport=true;
  renderPaper(motion?millis()/1000.0:stoppedPhase);
  String imagePath = sketchPath(name+".png");
  boolean saved = paper.save(imagePath);
  fullPoemForExport=previousFull;
  if (!saved) {
    println("Could not save " + imagePath);
    return "";
  }
  JSONObject info=new JSONObject(); info.setString("weather",weatherNames[weather]);
  info.setString("font",fontNames[fontChoice]);
  info.setString("version",versionNames[visualVersion]); info.setString("mood",moodNames[mood]);
  info.setInt("emotionScore",mood==0?20:(mood==1?50:80));
  info.setFloat("typingCharsPerSecond",charactersPerSecond(temperature));
  info.setBoolean("simulated", !aht20Active); info.setFloat("temperatureC",temperature);
  if (!aht20Active || liveHasBaseline) info.setFloat("baselineC", roomBaselineC);
  info.setFloat("humidityRH",humidity); info.setInt("width",384); info.setInt("height",180);
  JSONArray lines=new JSONArray(); for(String line:poem) lines.append(line);
  info.setJSONArray("poem",lines); saveJSONObject(info,name+".json");
  println("Saved " + imagePath);
  return imagePath;
}
void keyPressed() {
  if (aht20Active && (key == CODED || key == 'g' || key == 'G')) return;
  if (key == '0' || (key >= '1' && key <= '4')) {
    manualPattern = key == '0' ? -1 : key - '1';
    weather = manualPattern >= 0 ? manualPattern : automaticPattern;
  }
  if(key==' ') { edition++; remix(); }
  if(key=='a'||key=='A') { if(motion) stoppedPhase=millis()/1000.0; motion=!motion; }
  if(key=='v'||key=='V') visualVersion=(visualVersion+1)%versionNames.length;
  if(key=='r'||key=='R') restartTyping();
  if(key=='b'||key=='B') {reloadBridge(true);if(bridgeReady && !aht20Active) requestBridgePoem();}
  if(key=='g'||key=='G') {bridgeMethod=bridgeMethod.equals("rules")?"llm_bank":"rules";if(bridgeReady) requestBridgePoem();}
  if (key=='s' || key=='S') {
    if (bridgeReady) {
      edition++;
      requestBridgePoem(true);
    } else {
      setRemixStatus("Run All in Notebook to link the source bank, then press S.");
    }
  }
  if (key == ENTER || key == RETURN) {
    if (bridgeReady) framePending = true;
    else setRemixStatus("Run All in Notebook to link the source bank, then press Enter.");
  }
  if(key=='f'||key=='F') { fontChoice=(fontChoice+1)%poemFonts.length; body=poemFonts[fontChoice]; }
  if(keyCode==UP) setEnvironment(temperature+1,humidity);
  if(keyCode==DOWN) setEnvironment(temperature-1,humidity);
  if(keyCode==LEFT) setEnvironment(temperature,humidity-5);
  if(keyCode==RIGHT) setEnvironment(temperature,humidity+5);
}

// Same text, weather and size in all four panels: compare typography directly.
void exportFontComparison() {
  PGraphics sheet=createGraphics(1560,820,JAVA2D);
  sheet.beginDraw(); sheet.background(234,232,225); sheet.noSmooth();
  weather=2; edition=0; remix();
  int[] compared={3,4,5,6};
  for(int panel=0;panel<compared.length;panel++) {
    int i=compared[panel];
    fontChoice=i; body=poemFonts[i]; renderPaper(0);
    paper.save(sketchPath("fonts/"+fontNames[i]+".png"));
    int x=12+(panel%2)*780, y=12+(panel/2)*410;
    sheet.fill(25); sheet.textFont(ui); sheet.textAlign(LEFT,TOP);
    sheet.text(fontLabels[i],x,y);
    sheet.image(paper,x,y+30,768,360);
    println("FONT "+fontNames[i]+" -> "+body.getName());
    if(i>=4) requireTyping(body.getName().toLowerCase().contains(fontNames[i].toLowerCase().replace(" ","")) || !body.getName().equals("Dialog"),"Custom font failed to load");
  }
  sheet.endDraw(); sheet.save(sketchPath("fonts/comparison.png"));
}

void exportWeatherComparison() {
  PGraphics sheet=createGraphics(1560,820,JAVA2D);
  sheet.beginDraw(); sheet.background(234,232,225); sheet.noSmooth();
  for(int i=0;i<4;i++) {
    weather=i; edition=0; remix(); renderPaper(0); exportFrame();
    int x=12+(i%2)*780,y=12+(i/2)*410;
    sheet.fill(25);sheet.textFont(ui);sheet.textAlign(LEFT,TOP);
    sheet.text(weatherNames[i]+" / HALFTONE WEATHER",x,y);
    sheet.image(paper,x,y+30,768,360);
  }
  sheet.endDraw();sheet.save(sketchPath("exports/weather-comparison.png"));
}

// Shared compact caption; sample readings are visibly separated from the poetry.
void caption(int foreground) {
  paper.fill(foreground);paper.textFont(small);paper.textSize(9);paper.textAlign(LEFT,TOP);
  paper.text("TEXT / "+moodNames[mood],12,9);
  paper.textAlign(RIGHT,TOP);paper.text(weatherNames[weather]+" / SAMPLE",372,9);
  paper.textAlign(LEFT,BASELINE);paper.text("A WEATHER REMIX",12,171);
  paper.textAlign(RIGHT,BASELINE);paper.text("ED. "+nf(edition+1,2),372,171);
}
void centralPoem(int foreground, boolean poster) {
  drawTypedLines(foreground,poster?20:19,108,27,70);
}
void renderColour(float t) {
  paper.beginDraw();paper.noStroke();
  int bg=mood==0?ink[1]:(mood==1?ink[3]:ink[2]);
  int fg=mood==0?ink[0]:ink[1];
  paper.background(bg);
  // Mood is expressed through area and contrast, using only the physical palette.
  paper.fill(mood==0?ink[3]:(mood==1?ink[2]:ink[3]));
  if(mood==0) paper.rect(12,30,2,121);
  else if(mood==1) {paper.fill(ink[0]);paper.rect(12,32,360,116);}
  else {paper.rect(0,29,384,31);paper.rect(0,145,384,13);}
  posterWeather(t,mood==0?ink[0]:ink[1]);
  if(mood==1) {paper.fill(ink[0]);paper.rect(19,53,346,97);}
  if(mood==2) {paper.fill(ink[3]);paper.rect(13,53,358,97);}
  caption(mood==0?ink[0]:ink[1]);
  centralPoem(fg,true);
  paper.endDraw();quantize();
}
void posterWeather(float t,int pigment) {
  paper.noStroke();paper.fill(pigment);
  float drift=sin(t*.2)*1;
  if(weather==0) {
    paper.ellipse(302,43,31,31);
    for(int i=0;i<8;i++) {
      float a=i*TWO_PI/8;paper.rect(round(302+cos(a)*24),round(43+sin(a)*17),3,3);
    }
  } else if(weather==1) {
    for(int x=35;x<350;x+=26) {paper.rect(x+drift,40,36,13);paper.rect(x+6+drift,33,24,10);}
  } else if(weather==2) {
    for(int x=30;x<370;x+=28) for(int j=0;j<3;j++) paper.rect(x-j*3,31+j*6+(int(t*.7)%3),3,5);
  } else {
    for(int x=30;x<370;x+=32) {int y=39+int(sin(x)*4);paper.rect(x,y,11,3);paper.rect(x+4,y-4,3,11);}
  }
}
void renderWords(float t) {
  paper.beginDraw();paper.background(ink[0]);paper.noStroke();caption(ink[1]);
  // Every atmospheric fragment comes from the current remix, rather than new decoration.
  String[] visibleLines = new String[poem.length];
  for (int row = 0; row < poem.length; row++) visibleLines[row] = typedLine(row);
  String[] current=splitTokens(join(visibleLines, " ")," .,!?;:");
  paper.textFont(mono);paper.textAlign(CENTER,BASELINE);
  for(int i=0;i<16 && current.length>0;i++) {
    String word=current[i%current.length];
    float x=18+(i%8)*48, y=i<8?37:154;
    if(weather==0) {x=20+(i%8)*48; y+=(i%3)*3;}
    if(weather==1) {x=192+(x-192)*.78+sin(t*.15)*1.5; y+=(i%2)*6;}
    if(weather==2) {y+=(i%4)*4+sin(t*.3+i)*1.5;}
    if(weather==3) {x+=sin(t*.15+i);y+=(i%3)*4;}
    paper.fill(i%5==0?(mood==2?ink[2]:ink[3]):ink[1]);
    paper.text(word,x,y);
  }
  // Individual words respond subtly to the weather.
  float step = poemLineSpacing(27, 67);
  float firstBaseline = 104 - step * (poem.length - 1) / 2;
  for(int row=0;row<poem.length;row++) {
    String[] words=split(poem[row],' ');
    paper.textFont(body);float fs=min(18, step*.83);paper.textSize(fs);
    float gap=weather==0?7:(weather==1?3:5);
    float total=0;for(String word:words) total+=paper.textWidth(word);
    total+=gap*(words.length-1);
    if(total>330) {float scale=320/total;paper.textSize(fs*scale);gap*=scale;}
    total=0;for(String word:words) total+=paper.textWidth(word);
    total+=gap*(words.length-1);
    float x=(384-total)/2;
    boolean cursorDrawn=false;
    int prior=0;
    for(int j=0;j<words.length;j++) {
      float offset=0;
      if(weather==0) offset=sin(t*.2+j*.8)*.4;
      if(weather==1) offset=sin(t*.15+row)*.5;
      if(weather==2) offset=min(5,j*1.5)+sin(t*.3+j)*.6;
      if(weather==3) offset=sin(j*1.7+row)*2+sin(t*.12+j)*.4;
      paper.textAlign(LEFT,BASELINE);paper.fill(j==words.length-1?(mood==2?ink[2]:ink[1]):ink[1]);
      int shown=visibleLines[row].length();
      int visible=constrain(shown-prior,0,words[j].length());
      int baseInk=j==words.length-1?(mood==2?ink[2]:ink[1]):ink[1];
      if(isBlinkingVerb(words[j]) && visible==words[j].length() && !verbInkVisible())
        paper.fill(verbAccent(baseInk));
      else paper.fill(baseInk);
      float baseline = firstBaseline + row * step + offset;
      paper.text(words[j].substring(0,visible),x,baseline);
      if(!cursorDrawn && cursorRow()==row && shown>=prior && shown<=prior+words[j].length()) {
        drawTypingCursor(x+paper.textWidth(words[j].substring(0,visible)),baseline,ink[1]);
        cursorDrawn=true;
      }
      x+=paper.textWidth(words[j])+gap;
      prior+=words[j].length()+1;
    }
  }
  paper.endDraw();quantize();
}
void exportComparisons() {
  // All 12 combinations, same poem and mood: layout comparisons are not confounded.
  mood=1;edition=0;remix();
  PGraphics all=createGraphics(1188,868,JAVA2D);
  all.beginDraw();all.background(234,232,225);all.textFont(ui);all.textAlign(LEFT,TOP);
  for(int w=0;w<4;w++) for(int v=0;v<3;v++) {
    weather=w;visualVersion=v;renderPaper(0);exportFrame();
    int x=8+v*396,y=8+w*217;
    all.fill(25);all.text(versionNames[v]+" / "+weatherNames[w],x,y);
    all.image(paper,x,y+25,384,180);
  }
  all.endDraw();all.save(sketchPath("exports/all-versions.png"));
  PGraphics colours=createGraphics(792,1254,JAVA2D);
  colours.beginDraw();colours.background(234,232,225);colours.textFont(ui);colours.textAlign(LEFT,TOP);
  // Identical words isolate the effect of emotional colour, weather remains rain.
  weather=2;visualVersion=1;
  for(int m=0;m<3;m++) {
    mood=m;renderPaper(0);exportFrame();int y=12+m*418;
    colours.fill(25);colours.text(moodNames[m]+" / SAME POEM, DIFFERENT COLOUR",12,y);
    colours.image(paper,12,y+30,768,360);
  }
  colours.endDraw();colours.save(sketchPath("exports/mood-colours.png"));
  // A larger three-version comparison for the chat.
  mood=1;weather=2;remix();
  PGraphics trio=createGraphics(792,1254,JAVA2D);
  trio.beginDraw();trio.background(234,232,225);trio.textFont(ui);trio.textAlign(LEFT,TOP);
  for(int v=0;v<3;v++) {
    visualVersion=v;renderPaper(0);int y=12+v*418;
    trio.fill(25);trio.text(versionNames[v]+" / RAIN / GENTLE",12,y);
    trio.image(paper,12,y+30,768,360);
  }
  trio.endDraw();trio.save(sketchPath("exports/three-versions.png"));
}

void requireTyping(boolean condition,String message) {
  if(!condition) throw new RuntimeException(message);
}
void testTypewriter() {
  requireTyping(charactersPerSecond(roomBaselineC)<charactersPerSecond(roomBaselineC+1.5) && charactersPerSecond(roomBaselineC+1.5)<charactersPerSecond(roomBaselineC+2),"Speed must increase in the gentle band");
  requireTyping(temperatureGroup(roomBaselineC)==0 && temperatureGroup(roomBaselineC+1)==1 && temperatureGroup(roomBaselineC+2)==2,"Relative temperature boundaries");
  setEnvironment(roomBaselineC,65);setPoem("The quiet garden","waits for rain","beside the door.");
  advanceTyping(1);float before=typedCharacters;String existing=join(poem,"\n");
  setEnvironment(roomBaselineC+.5,65);
  requireTyping(typedCharacters==before && join(poem,"\n").equals(existing),"Within-band changes must preserve progress");
  advanceTyping(.5);requireTyping(typedCharacters>before,"Typing should continue");
  typedCharacters=poem[0].length()+1+3;
  requireTyping(typedLine(0).equals(poem[0]) && typedLine(1).equals("wai") && typedLine(2).length()==0,"Line-by-line reveal");
  for(int v=0;v<versionNames.length;v++) {
    visualVersion=v;renderPaper(0);paper.save(sketchPath("exports/typewriter-v"+(v+1)+"-partial.png"));
    fullPoemForExport=true;renderPaper(0);paper.save(sketchPath("exports/typewriter-v"+(v+1)+"-full.png"));fullPoemForExport=false;
  }
  setEnvironment(roomBaselineC+2,65);requireTyping(mood==2 && typedCharacters==0,"Crossing a band restarts with its poem group");
  println("PASS: increasing speed, temperature groups, preserved progress, sequential reveal, all three styles.");
}

// Local bridge from Notebook exports to the Processing preview and the ThinkInk.
boolean bridgeReady=false,bridgeTest=false;
String bridgeManifestPath="",bridgeOutput="",bridgePython="",bridgeMethod="rules";
volatile String einkStatus="";
volatile boolean einkSending=false;
boolean framePending=false, remixForScreen=false;
String bridgeStatus="Notebook not linked: run its export section, then press B.";
long bridgeStamp=-1;
int nextBridgePoll=0;
java.util.concurrent.CompletableFuture<JSONObject> pendingBridgeRemix;
java.util.concurrent.ExecutorService poetryWorker=java.util.concurrent.Executors.newSingleThreadExecutor();
java.util.concurrent.ExecutorService einkWorker=java.util.concurrent.Executors.newSingleThreadExecutor();
void initializeBridge() {
  bridgeTest=args!=null && args.length>0 && args[0].equals("--bridge-test");
  try {
    JSONObject config=loadJSONObject("bridge-config.json");
    String manifestSetting = config.getString("manifest_path", "").trim();
    if (!manifestSetting.isEmpty()) {
      java.io.File manifest = new java.io.File(manifestSetting);
      if (!manifest.isAbsolute()) manifest = new java.io.File(sketchPath(), manifestSetting);
      bridgeManifestPath = manifest.toPath().normalize().toAbsolutePath().toString();
    }
    reloadBridge(true);
  } catch(Exception e) {bridgeStatus="Bridge config unavailable. Press B after exporting from Notebook.";}
}
void reloadBridge(boolean initial) {
  if(bridgeManifestPath.length()==0) return;
  java.io.File manifest=new java.io.File(bridgeManifestPath);
  if(!manifest.isFile()) {bridgeReady=false;bridgeStatus="Run Notebook All Cells to publish the local bridge.";return;}
  if(!initial && manifest.lastModified()==bridgeStamp) return;
  try {
    JSONObject data=loadJSONObject(manifest.getAbsolutePath());
    bridgeOutput=data.getString("output_folder");bridgePython=data.getString("python_executable");
    if(initial) bridgeMethod=data.getString("default_method","rules");
    if(!new java.io.File(bridgeOutput,"offline_remix.py").isFile()) throw new RuntimeException("Runtime missing");
    JSONArray verbs=loadJSONArray(new java.io.File(bridgeOutput,"verb_forms.json").getAbsolutePath());
    blinkingVerbs=new String[verbs.size()+5];
    for(int i=0;i<verbs.size();i++) blinkingVerbs[i]=verbs.getString(i);
    String[] helpers={"is","are","was","were","can"};
    for(int i=0;i<helpers.length;i++) blinkingVerbs[verbs.size()+i]=helpers[i];
    float nextBaseline = data.getFloat("preview_baseline_c", roomBaselineC);
    if (!aht20Active && Float.isFinite(nextBaseline)) {
      temperature += nextBaseline - roomBaselineC;
      roomBaselineC = nextBaseline;
      mood = temperatureGroup(temperature);
    }
    bridgeStamp=manifest.lastModified();bridgeReady=true;
    bridgeStatus="Linked source "+data.getString("source_key")+" | "+bridgeMethod+" | local / offline";
    if(!initial && !bridgeTest && !aht20Active) requestBridgePoem();
  } catch(Exception e) {bridgeReady=false;bridgeStatus="Cannot load Notebook exports: "+e.getMessage();}
}
void pollBridge() {
  if(millis()>nextBridgePoll) {nextBridgePoll=millis()+1000;reloadBridge(false);}
  if (pendingBridgeRemix == null || !pendingBridgeRemix.isDone()) return;
  java.util.concurrent.CompletableFuture<JSONObject> completed = pendingBridgeRemix;
  pendingBridgeRemix = null;
  boolean shouldSend = remixForScreen;
  remixForScreen = false;
  try {
    JSONObject result = completed.join();
    if (shouldSend && java.util.Arrays.equals(poem, readPoemLines(result))) {
      setRemixStatus("Press S again to choose a different poem.");
    } else if (applyBridgeResult(result) && shouldSend) {
      framePending = true;
    }
  } catch (java.util.concurrent.CompletionException e) {
    setRemixStatus("Local remix failed: " + e.getCause().getMessage());
  } catch (RuntimeException e) {
    setRemixStatus("Could not read the local Python response.");
  }
}
void sendQueuedFrame() {
  if (!framePending || einkSending || remixForScreen || !bridgeReady || fullPoemForExport) return;
  framePending = false;
  sendEpaperFrame(exportFrame());
}
JSONObject runLocalPoem(String directory,String python,String method,int score) throws Exception {
  return runLocalPoem(directory, python, method, score, new String[0]);
}
JSONObject runLocalPoem(String directory, String python, String method, int score, String[] previous) throws Exception {
  String script = new java.io.File(directory, "offline_remix.py").getAbsolutePath();
  java.util.List<String> command = new java.util.ArrayList<>(java.util.Arrays.asList(python, script, "--score", str(score), "--method", method));
  for (String line : previous) command.add("--avoid-line=" + line);
  ProcessBuilder builder = new ProcessBuilder(command).redirectErrorStream(true);
  builder.environment().put("PYTHONIOENCODING", "utf-8");
  Process process = builder.start();
  if(!process.waitFor(8,java.util.concurrent.TimeUnit.SECONDS)) {process.destroyForcibly();throw new RuntimeException("Python generation timed out");}
  String output=new String(process.getInputStream().readAllBytes(),java.nio.charset.StandardCharsets.UTF_8);
  if(process.exitValue()!=0) throw new RuntimeException("Python runtime failed");
  return parseJSONObject(output);
}
void setRemixStatus(String message) {
  if (aht20Active) aht20Status = message;
  else bridgeStatus = message;
}
void cancelPendingRemix() {
  if (pendingBridgeRemix == null) return;
  pendingBridgeRemix.cancel(false);
  pendingBridgeRemix = null;
  remixForScreen = false;
}
void requestBridgePoem() {
  requestBridgePoem(false);
}
void requestBridgePoem(boolean sendAfterRemix) {
  boolean shouldSend = sendAfterRemix || remixForScreen;
  cancelPendingRemix();
  remixForScreen = shouldSend;
  final String directory = bridgeOutput, python = bridgePython;
  final String method = aht20Active ? "rules" : bridgeMethod;
  final int score = mood == 0 ? 20 : (mood == 1 ? 50 : 80);
  final String[] previous = poem.clone();
  setRemixStatus("Remixing from the Notebook bank | " + method + " / " + moodNames[mood]);
  pendingBridgeRemix = java.util.concurrent.CompletableFuture.supplyAsync(() -> {
    try {
      return runLocalPoem(directory, python, method, score, previous);
    } catch (Exception e) {
      throw new java.util.concurrent.CompletionException(e);
    }
  }, poetryWorker);
}
String[] readPoemLines(JSONObject result) {
  JSONArray source = result.hasKey("lines") ? result.getJSONArray("lines") : null;
  if (source == null || source.size() < MIN_POEM_LINES || source.size() > MAX_POEM_LINES) return null;
  String[] lines = new String[source.size()];
  for (int i = 0; i < lines.length; i++) {
    lines[i] = source.getString(i);
    if (lines[i].trim().isEmpty()) return null;
  }
  return lines;
}
class BorrowedAction {
  final int row, start, end, sourceLine;
  BorrowedAction(int row, int start, int end, int sourceLine) {
    this.row = row;
    this.start = start;
    this.end = end;
    this.sourceLine = sourceLine;
  }
}
BorrowedAction borrowedAction;
String sourceFooter = "";

BorrowedAction readBorrowedAction(JSONObject result, String[] lines) {
  if (!result.hasKey("materials")) return null;
  try {
    JSONArray materials = result.getJSONArray("materials");
    if (materials == null || materials.size() != lines.length) return null;
    for (int row = 0; row < lines.length; row++) {
      JSONObject item = materials.getJSONObject(row);
      if (!"action_transfer".equals(item.getString("origin", ""))) continue;
      JSONArray pieces = item.getJSONArray("pieces");
      if (pieces == null || pieces.size() < 2) continue;
      String subject = pieces.getString(0) + " ";
      String line = lines[row];
      if (line.length() <= subject.length() || !line.regionMatches(true, 0, subject, 0, subject.length())) continue;
      JSONArray sources = item.hasKey("sources") ? item.getJSONArray("sources") : null;
      int sourceLine = sources != null && sources.size() >= 2 ? sources.getJSONObject(1).getInt("line", -1) : -1;
      int end = line.length();
      if (",.?!".indexOf(line.charAt(end - 1)) >= 0) end--;
      if (end > subject.length()) return new BorrowedAction(row, subject.length(), end, sourceLine);
    }
  } catch (RuntimeException e) {
    println("Could not read optional action evidence | " + e.getMessage());
  }
  return null;
}

int firstSourceLine(JSONObject result) {
  if (borrowedAction != null && borrowedAction.sourceLine > 0) return borrowedAction.sourceLine;
  if (!result.hasKey("materials")) return -1;
  try {
    JSONArray materials = result.getJSONArray("materials");
    if (materials == null) return -1;
    for (int row = 0; row < materials.size(); row++) {
      JSONObject item = materials.getJSONObject(row);
      if (item == null || !item.hasKey("sources")) continue;
      JSONArray references = item.getJSONArray("sources");
      if (references == null) continue;
      for (int index = 0; index < references.size(); index++) {
        int line = references.getJSONObject(index).getInt("line", -1);
        if (line > 0) return line;
      }
    }
  } catch (RuntimeException e) {
    println("Could not read optional source lines | " + e.getMessage());
  }
  return -1;
}

void loadPoemEvidence(JSONObject result, String[] lines) {
  borrowedAction = readBorrowedAction(result, lines);
  int line = firstSourceLine(result);
  if (line > 0) {
    String source = "592f9547a632".equals(result.getString("sourceKey", ""))
      ? "Stories the Iroquois Tell Their Children" : "Source excerpt";
    sourceFooter = source + " / Line " + line;
  }
}

boolean applyBridgeResult(JSONObject result) {
  String[] lines = readPoemLines(result);
  if (lines == null) {
    setRemixStatus(result.getString("message", "No local poem available. Prepare this bank in Notebook."));
    return false;
  }
  setPoem(lines);
  loadPoemEvidence(result, lines);
  if (aht20Active) {
    aht20Status = "Notebook source remix | AHT20 / " + result.getString("mood") + " / " + lines.length + " lines";
    if (!einkSending) einkStatus = " | S chooses a new poem and sends it";
  } else {
    bridgeStatus = "Notebook connected | " + bridgeMethod + " / " + result.getString("mood") + " | local / offline";
  }
  return true;
}
void testBridge() {
  try {
    requireTyping(bridgeReady,"Notebook bridge must load");
    for(int score:new int[]{20,50,80}) {
      JSONObject result=runLocalPoem(bridgeOutput,bridgePython,"rules",score);
      requireTyping(readPoemLines(result)!=null,"Two to five lines from Python");
      applyBridgeResult(result);
      for(int v=0;v<versionNames.length;v++) {visualVersion=v;fullPoemForExport=true;renderPaper(0);paper.save(sketchPath("exports/bridge-"+score+"-v"+(v+1)+".png"));}
    }
    JSONObject llm=runLocalPoem(bridgeOutput,bridgePython,"llm_bank",50);
    requireTyping(readPoemLines(llm)!=null || !llm.getString("message","").isEmpty(),"LLM bank or explicit missing-bank status");
    println("PASS: Notebook -> Python runtime -> Processing, three moods, three styles, exported verb forms.");
  } catch(Exception e) {throw new RuntimeException(e);}
}
boolean aht20Active = false;
boolean automaticAht20 = false;
String[] lastNotebookPoem = {};
String aht20Status = "";
long lastAht20Sample = -1;
int nextAht20Check = 0;

void refreshAht20() {
  int now = millis();
  if (now < nextAht20Check) return;
  nextAht20Check = now + 500;

  java.io.File file = new java.io.File(dataPath("live_poem.json"));
  long stamp = file.lastModified();
  if (stamp == 0 || stamp == lastAht20Sample) return;
  lastAht20Sample = stamp;

  try {
    JSONObject sample = loadJSONObject(file.getAbsolutePath());
    if (sample == null || !"AHT20".equals(sample.getString("sensor", ""))) return;
    String[] next = readPoemLines(sample);
    if (next == null) return;
    float sampleTemperature = sample.getFloat("temperatureC");
    float sampleHumidity = sample.getFloat("humidityRH");
    if (!Float.isFinite(sampleTemperature) || !Float.isFinite(sampleHumidity)) return;

    boolean firstSample = !aht20Active;
    int previousMood = mood;
    int previousPattern = weather;
    aht20Active = true;
    temperature = sampleTemperature;
    humidity = sampleHumidity;
    float baseline = sample.getFloat("baselineC", Float.NaN);
    liveHasBaseline = Float.isFinite(baseline);
    if (liveHasBaseline) roomBaselineC = baseline;
    // Legacy samples use the freezing point. New samples use the room reference for the installation.
    float snowThresholdC = liveHasBaseline ? roomBaselineC - 1 : 0;
    float rate = sample.getFloat("typingCharsPerSecond", Float.NaN);
    liveTypingRate = rate > 0 && Float.isFinite(rate) ? rate : Float.NaN;
    int sampleMood = java.util.Arrays.asList(moodNames).indexOf(sample.getString("mood", "").toUpperCase(java.util.Locale.ROOT));
    mood = sampleMood >= 0 ? sampleMood : temperatureGroup(temperature);
    boolean newNotebookPoem = !java.util.Arrays.equals(lastNotebookPoem, next);
    lastNotebookPoem = next;
    automaticAht20 = sample.getBoolean("automatic", false);
    int suggested = patternForTemperature(temperature, snowThresholdC, mood);
    updateAutomaticPattern(suggested, !automaticAht20 || firstSample || previousMood != mood);
    if (automaticAht20 && weather != previousPattern) framePending = true;
    // Sensor-only packets update the weather without replaying the last Notebook poem.
    if (automaticAht20 && !newNotebookPoem && previousMood == mood) return;
    boolean requestedScreen = remixForScreen;
    cancelPendingRemix();
    if (automaticAht20 && !firstSample) edition++;
    setPoem(next);
    loadPoemEvidence(sample, next);
    framePending |= automaticAht20 || requestedScreen;
    aht20Status = "Notebook sensor sample | AHT20 / " + moodNames[mood].toLowerCase(java.util.Locale.ROOT) + " / " + next.length + " lines";
    if (!einkSending) einkStatus = " | S chooses a new poem and sends it";
    println(aht20Status + " | " + temperature + " C / " + humidity + "% RH | " + weatherNames[weather] + " | " + String.join(" / ", next));
  } catch (RuntimeException e) {
    println("Could not read the Notebook sample | " + e.getMessage());
  }
}

void sendEpaperFrame(String imagePath) {
  if (imagePath.isEmpty()) {
    einkStatus = " | Image export failed";
    return;
  }
  try {
    JSONObject config = loadJSONObject("bridge-config.json");
    if (config == null || config.getString("serial_port", "").trim().isEmpty()) {
      einkStatus = " | Image saved. Set serial_port for ThinkInk.";
      return;
    }
  } catch (RuntimeException e) {
    einkStatus = " | Image saved. Check bridge-config.json.";
    println("ThinkInk config error | " + e.getMessage());
    return;
  }
  if (!bridgeReady) {
    einkStatus = " | Image saved. Run All in Notebook to link Python.";
    return;
  }

  final String python = bridgePython;
  final String script = dataPath("thinkink_bridge.py");
  einkSending = true;
  einkStatus = " | Sending to ThinkInk / waiting for refresh";
  einkWorker.submit(new Runnable() { public void run() {
    try {
      ProcessBuilder builder = new ProcessBuilder(python, script, "frame", imagePath)
        .redirectErrorStream(true);
      builder.environment().put("PYTHONIOENCODING", "utf-8");
      Process sender = builder.start();
      if (!sender.waitFor(80, java.util.concurrent.TimeUnit.SECONDS)) {
        sender.destroyForcibly();
        throw new java.io.IOException("ThinkInk sender timed out");
      }
      String reply = new String(sender.getInputStream().readAllBytes(), java.nio.charset.StandardCharsets.UTF_8).trim();
      if (sender.exitValue() != 0 || !reply.equals("EPD_OK")) {
        throw new java.io.IOException(reply.isEmpty() ? "No reply from ThinkInk" : reply);
      }
      einkStatus = " | ThinkInk OK";
      println("EPD_OK | " + imagePath);
    } catch (Exception e) {
      einkStatus = " | ThinkInk error. See Processing console.";
      println("ThinkInk error | " + e.getMessage());
    } finally {
      einkSending = false;
    }
  }});
}
