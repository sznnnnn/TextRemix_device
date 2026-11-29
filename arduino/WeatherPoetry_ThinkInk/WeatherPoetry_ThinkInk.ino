#include <Adafruit_AHTX0.h>
#include <Adafruit_ThinkInk.h>
#include <Wire.h>

#ifndef ARDUINO_ADAFRUIT_FEATHER_RP2040_THINKINK
#error Select Adafruit Feather RP2040 ThinkINK in Tools > Board.
#endif

constexpr uint16_t FrameWidth = 384;
constexpr uint16_t FrameHeight = 180;
constexpr size_t RowBytes = FrameWidth / 4;
constexpr uint32_t RowTimeoutMs = 4000;

Adafruit_AHTX0 sensor;
ThinkInk_352_Quadcolor_AJHE5 display(PIN_EPD_DC, PIN_EPD_RESET, PIN_EPD_CS,
                                     -1, PIN_EPD_BUSY, &SPI1);
const uint16_t palette[] = {EPD_WHITE, EPD_BLACK, EPD_RED, EPD_YELLOW};
uint8_t frame[FrameHeight][RowBytes];
bool sensorReady = false;
bool displayReady = false;

void sendSample() {
  if (!sensorReady) sensorReady = sensor.begin(&Wire);
  sensors_event_t humidity, temperature;
  if (!sensorReady || !sensor.getEvent(&humidity, &temperature)) {
    sensorReady = false;
    Serial.println(F("{\"sensor\":\"AHT20\",\"error\":\"AHT20_READ_FAILED\"}"));
    return;
  }

  Serial.print(F("{\"sensor\":\"AHT20\",\"temperatureC\":"));
  Serial.print(temperature.temperature, 2);
  Serial.print(F(",\"humidityRH\":"));
  Serial.print(humidity.relative_humidity, 2);
  Serial.println('}');
}

void startDisplay() {
  if (displayReady) return;
  display.begin(THINKINK_QUADCOLOR);
  display.setRotation(1);
  displayReady = true;
}

void showTestPattern() {
  Serial.println(F("EPD_TEST"));
  startDisplay();
  display.clearBuffer();
  display.setTextColor(EPD_BLACK);
  display.setTextSize(2);
  display.setCursor(16, 16);
  display.print(F("Weather Poetry / ThinkInk"));
  for (int band = 1; band < 4; band++) {
    display.fillRect(band * (FrameWidth / 4), 52, FrameWidth / 4,
                     FrameHeight - 52, palette[band]);
  }
  display.display(true);
  Serial.println(F("EPD_OK"));
}

bool readRow(uint8_t *row) {
  const uint32_t started = millis();
  size_t received = 0;
  while (received < RowBytes && millis() - started < RowTimeoutMs) {
    if (!Serial) return false;
    const int value = Serial.read();
    if (value < 0) {
      delay(1);
      continue;
    }
    row[received++] = static_cast<uint8_t>(value);
  }
  return received == RowBytes;
}

void receiveFrame() {
  // Request each row separately so the USB receive buffer stays bounded.
  for (uint16_t y = 0; y < FrameHeight; y++) {
    Serial.write('R');
    if (!readRow(frame[y])) {
      if (Serial) Serial.write('E');
      return;
    }
  }

  startDisplay();
  display.clearBuffer();
  for (uint16_t y = 0; y < FrameHeight; y++) {
    for (uint16_t x = 0; x < FrameWidth; x++) {
      const uint8_t packed = frame[y][x / 4];
      const uint8_t index = (packed >> (6 - 2 * (x % 4))) & 3;
      display.drawPixel(x, y, palette[index]);
    }
  }
  display.display(true);
  if (Serial) Serial.write('K');
}

void setup() {
  Serial.begin(115200);
}

void loop() {
  switch (Serial.read()) {
    case 'T': sendSample(); break;
    case 'D': showTestPattern(); break;
    case 'F': receiveFrame(); break;
    default: delay(1); break;
  }
}
