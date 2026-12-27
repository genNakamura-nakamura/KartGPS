// ESP32 → GPS（IO17 → GPSのRX）の送信が届いているか確認する（v2 / M10版）
//  1. バージョンを問い合わせる（UBX-MON-VER）… 返事が来れば送受信ともOK
//  2. 今の設定を読み出す（UBX-CFG-VALGET）
// 読み出すだけで、GPSの設定は何も変えない（OTPにも触らない）。
//
// 【重要】パソコンにつなぐ前に、スマホからプラグを抜いてください（給電がぶつかるため）
const int  GPS_RX = 16;   // ESP32が受信するピン（GPSのTXをつなぐ）
const int  GPS_TX = 17;   // ESP32が送信するピン（GPSのRXをつなぐ）
const long bauds[] = {115200, 9600, 38400, 57600, 230400, 19200, 460800};

struct Item { uint32_t key; const char *name; };
const Item items[] = {
  {0x40520001, "UART1 baudrate"},
  {0x30210001, "Measurement period [ms]"},
  {0x20110021, "Dynamic model (4=Automotive)"},
  {0x1031001f, "GPS"},     {0x10310024, "QZSS"},
  {0x10310021, "Galileo"}, {0x10310025, "GLONASS"},
  {0x10310022, "BeiDou"},  {0x10310020, "SBAS"},
};

uint8_t  rxCls, rxId, rxBuf[512];
uint16_t rxLen;

void sendUBX(uint8_t cls, uint8_t id, const uint8_t *payload, uint16_t len) {
  uint8_t a = 0, b = 0;
  uint8_t head[4] = {cls, id, (uint8_t)(len & 0xFF), (uint8_t)(len >> 8)};
  Serial2.write(0xB5); Serial2.write(0x62);
  for (int i = 0; i < 4; i++)   { Serial2.write(head[i]);    a += head[i];    b += a; }
  for (int i = 0; i < len; i++) { Serial2.write(payload[i]); a += payload[i]; b += a; }
  Serial2.write(a); Serial2.write(b);
  Serial2.flush();
}

// 指定した種類の返事を待つ（NMEAは読み飛ばす。チェックサムも確認）
bool waitUBX(uint8_t cls, uint8_t id, unsigned long timeoutMs) {
  int state = 0;
  uint16_t n = 0;
  uint8_t a = 0, b = 0;
  unsigned long t = millis();
  while (millis() - t < timeoutMs) {
    if (!Serial2.available()) { delay(1); continue; }
    uint8_t c = Serial2.read();
    if (state >= 2 && state <= 6) { a += c; b += a; }
    switch (state) {
      case 0: if (c == 0xB5) state = 1; break;
      case 1: state = (c == 0x62) ? 2 : (c == 0xB5 ? 1 : 0); a = b = 0; break;
      case 2: rxCls = c; state = 3; break;
      case 3: rxId = c;  state = 4; break;
      case 4: rxLen = c; state = 5; break;
      case 5: rxLen |= (uint16_t)c << 8; n = 0;
              state = (rxLen > sizeof(rxBuf)) ? 0 : (rxLen == 0 ? 7 : 6); break;
      case 6: rxBuf[n++] = c; if (n == rxLen) state = 7; break;
      case 7: state = (c == a) ? 8 : 0; break;
      case 8: if (c == b && rxCls == cls && rxId == id) return true; state = 0; break;
    }
  }
  return false;
}

// 設定を1つ読む（layer 0 = いま動いている設定）
bool readKey(uint32_t key, uint32_t &val) {
  uint8_t p[8] = {0, 0, 0, 0, (uint8_t)key, (uint8_t)(key >> 8), (uint8_t)(key >> 16), (uint8_t)(key >> 24)};
  sendUBX(0x06, 0x8B, p, sizeof(p));
  if (!waitUBX(0x06, 0x8B, 800) || rxLen < 9) return false;
  val = 0;
  for (int i = 8; i < rxLen && i < 12; i++) val |= (uint32_t)rxBuf[i] << (8 * (i - 8));
  return true;
}

void setup() {
  Serial.begin(115200);
  delay(1000);
  Serial.println("=== send check (M10) start ===");
}

void loop() {
  bool found = false;
  for (long b : bauds) {
    Serial2.end();
    Serial2.setRxBufferSize(2048);
    Serial2.begin(b, SERIAL_8N1, GPS_RX, GPS_TX);
    delay(100);
    while (Serial2.available()) Serial2.read();
    sendUBX(0x0A, 0x04, nullptr, 0);
    if (!waitUBX(0x0A, 0x04, 1000) || rxLen < 40) continue;
    found = true;
    Serial.printf("OK: response from GPS at %ld bps\n", b);
    Serial.printf("  firmware : %.30s\n", (const char *)rxBuf);
    Serial.printf("  hardware : %.10s\n", (const char *)rxBuf + 30);
    for (int p = 40; p + 30 <= rxLen; p += 30) Serial.printf("             %.30s\n", (const char *)rxBuf + p);
    for (const Item &it : items) {
      uint32_t v;
      if (readKey(it.key, v)) Serial.printf("  %-30s = %lu\n", it.name, (unsigned long)v);
      else                    Serial.printf("  %-30s : cannot read\n", it.name);
    }
    break;
  }
  if (!found) Serial.println("NG: no response (check ESP32 IO17 -> GPS RX. Run GPSCheck_M10 first)");
  delay(5000);
}
