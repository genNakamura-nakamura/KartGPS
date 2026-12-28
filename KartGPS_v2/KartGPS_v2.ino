// ============================================================
// KartGPS v2 : ESP32 D1 mini + u-blox M10 GPS で作る 10Hz Bluetooth GPS
//              （スマホの USB-C から給電。データは Bluetooth で RaceChrono へ）
//
// 構成 : ESP32 D1 mini（ESP-WROOM-32、無印ESP32）+ Beitian BE-220（u-blox M10）
// 配線 : GPS TX  → ESP32 IO16
//        GPS RX  → ESP32 IO17
//        GPS VCC → ESP32 5V
//        GPS GND → ESP32 GND
//        USB-Cプラグ基板 VBUS → ESP32 5V ／ GND → ESP32 GND
//
// 【重要】パソコンから書き込むときは、必ず先にスマホからプラグを抜いてください。
//         パソコンとスマホの両方から5Vが入ると、給電がぶつかって故障の原因になります。
//
// 動作 : 起動時にGPSを設定し、NMEA（GGAとRMC）を Bluetooth Classic（SPP）で送る。
//        設定はGPSのRAMにだけ書くので、電源を切れば消える（毎回起動時に設定し直す）。
//        このスケッチは OTP（一度書くと戻せない領域）には一切書き込みません。
//
// 注意 : ESP32-C3 / S3 / C6 / H2 は Bluetooth Classic 非対応のため使えません
// ============================================================

// ===== 設定（ここだけ変えればOK） =====
const int  RATE_HZ   = 10;    // 更新レート：1〜20（20はOTP書き込み後の GNSS_MODE 1 が前提）
const int  GNSS_MODE = 1;     // 使う衛星の組み合わせ（下の表から選ぶ）
const bool USE_MSAS  = true;  // SBASを日本のMSAS（PRN129/137）専用で使う
// GNSS_MODE
// 1: GPS＋みちびき＋Galileo（まずはこれ）
// 2: GPS＋みちびき＋Galileo＋GLONASS＋BeiDou（高性能モード用。OTP書き込みが済んでから）
//    ※ OTP書き込み前に 2 を選んでも壊れませんが、10Hzが出ない可能性があります

// ピン番号（基板の印字「IO16」「IO17」を確認して、違えばここを変える）
const int GPS_RX = 16;        // ESP32が受信するピン（GPSのTXをつなぐ）
const int GPS_TX = 17;        // ESP32が送信するピン（GPSのRXをつなぐ）
// ======================================

#include "BluetoothSerial.h"

BluetoothSerial SerialBT;
const uint32_t GPS_BAUD = 115200;

// ---- M10のコンフィグキー（u-blox M10 SPG 5.10 Interface Description, UBX-21035062）----
const uint32_t KEY_UART1_BAUDRATE     = 0x40520001;  // U4
const uint32_t KEY_UART1INPROT_UBX    = 0x10730001;  // L
const uint32_t KEY_UART1OUTPROT_UBX   = 0x10740001;  // L
const uint32_t KEY_UART1OUTPROT_NMEA  = 0x10740002;  // L
const uint32_t KEY_RATE_MEAS          = 0x30210001;  // U2（ミリ秒）
const uint32_t KEY_RATE_NAV           = 0x30210002;  // U2
const uint32_t KEY_NAVSPG_DYNMODEL    = 0x20110021;  // E1（4 = Automotive）
const uint32_t KEY_NMEA_SVNUMBERING   = 0x20930007;  // E1（1 = 拡張）
const uint32_t KEY_NMEA_GGA_UART1     = 0x209100bb;  // U1
const uint32_t KEY_NMEA_RMC_UART1     = 0x209100ac;  // U1
const uint32_t KEY_NMEA_GLL_UART1     = 0x209100ca;  // U1
const uint32_t KEY_NMEA_GSA_UART1     = 0x209100c0;  // U1
const uint32_t KEY_NMEA_GSV_UART1     = 0x209100c5;  // U1
const uint32_t KEY_NMEA_VTG_UART1     = 0x209100b1;  // U1
const uint32_t KEY_SIGNAL_GPS_ENA     = 0x1031001f;  // L
const uint32_t KEY_SIGNAL_GPS_L1CA    = 0x10310001;  // L
const uint32_t KEY_SIGNAL_SBAS_ENA    = 0x10310020;  // L
const uint32_t KEY_SIGNAL_SBAS_L1CA   = 0x10310005;  // L
const uint32_t KEY_SIGNAL_GAL_ENA     = 0x10310021;  // L
const uint32_t KEY_SIGNAL_GAL_E1      = 0x10310007;  // L
const uint32_t KEY_SIGNAL_BDS_ENA     = 0x10310022;  // L
const uint32_t KEY_SIGNAL_BDS_B1I     = 0x1031000d;  // L
const uint32_t KEY_SIGNAL_BDS_B1C     = 0x1031000f;  // L
const uint32_t KEY_SIGNAL_QZSS_ENA    = 0x10310024;  // L
const uint32_t KEY_SIGNAL_QZSS_L1CA   = 0x10310012;  // L
const uint32_t KEY_SIGNAL_GLO_ENA     = 0x10310025;  // L
const uint32_t KEY_SIGNAL_GLO_L1      = 0x10310018;  // L
const uint32_t KEY_SBAS_USE_RANGING   = 0x10360003;  // L
const uint32_t KEY_SBAS_USE_DIFFCORR  = 0x10360004;  // L
const uint32_t KEY_SBAS_USE_INTEGRITY = 0x10360005;  // L
const uint32_t KEY_SBAS_PRNSCANMASK   = 0x50360006;  // X8（bit0 = PRN120）

// ---- u-bloxのコマンド(UBX)を送る ----
void sendUBX(uint8_t cls, uint8_t id, const uint8_t *payload, uint16_t len) {
  uint8_t ckA = 0, ckB = 0;
  uint8_t head[4] = {cls, id, (uint8_t)(len & 0xFF), (uint8_t)(len >> 8)};
  Serial2.write(0xB5); Serial2.write(0x62);
  for (int i = 0; i < 4; i++)   { Serial2.write(head[i]);    ckA += head[i];    ckB += ckA; }
  for (int i = 0; i < len; i++) { Serial2.write(payload[i]); ckA += payload[i]; ckB += ckA; }
  Serial2.write(ckA); Serial2.write(ckB);
  Serial2.flush();
}

// ---- GPSからのUBXの返事を1つ受け取る（NMEAは読み飛ばす。チェックサムも確認）----
uint8_t  rxCls, rxId, rxBuf[512];
uint16_t rxLen;
bool readUBX(unsigned long timeoutMs) {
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
      case 8: if (c == b) return true; state = 0; break;
    }
  }
  return false;
}

// 指定した種類の返事が来るまで待つ
bool waitUBX(uint8_t cls, uint8_t id, unsigned long timeoutMs) {
  unsigned long t = millis();
  while (millis() - t < timeoutMs) {
    if (readUBX(timeoutMs - (millis() - t)) && rxCls == cls && rxId == id) return true;
  }
  return false;
}

// ---- UBX-CFG-VALSET（キーと値の組をまとめて送る）----
uint8_t cfgBuf[256];
int     cfgLen;
void cfgStart() {
  cfgBuf[0] = 0x00;                 // version
  cfgBuf[1] = 0x01;                 // 書き込み先：RAMだけ（電源を切れば消える）
  cfgBuf[2] = cfgBuf[3] = 0x00;     // reserved
  cfgLen = 4;
}
void cfgAdd(uint32_t key, uint64_t val) {
  int size = 1;                     // 値の大きさはキーの上位(bit28〜30)で決まっている
  switch ((key >> 28) & 7) { case 3: size = 2; break; case 4: size = 4; break; case 5: size = 8; break; }
  if (cfgLen + 4 + size > (int)sizeof(cfgBuf)) return;
  for (int i = 0; i < 4; i++)    cfgBuf[cfgLen++] = key >> (8 * i);
  for (int i = 0; i < size; i++) cfgBuf[cfgLen++] = val >> (8 * i);
}
// 送って、GPSの「OK(ACK)」を待つ。NAKは「その設定は受け付けない」という返事
bool cfgSend(const char *name) {
  while (Serial2.available()) Serial2.read();
  sendUBX(0x06, 0x8A, cfgBuf, cfgLen);
  unsigned long t = millis();
  while (millis() - t < 1500) {
    if (!readUBX(1500 - (millis() - t))) break;
    if (rxCls == 0x05 && rxLen >= 2 && rxBuf[0] == 0x06 && rxBuf[1] == 0x8A) {
      Serial.printf("  %-10s : %s\n", name, rxId == 0x01 ? "OK" : "NAK (rejected)");
      return rxId == 0x01;
    }
  }
  Serial.printf("  %-10s : no answer\n", name);
  return false;
}

void openGPS(uint32_t baud) {
  Serial2.end();
  Serial2.setRxBufferSize(2048);
  Serial2.begin(baud, SERIAL_8N1, GPS_RX, GPS_TX);
  delay(100);
  while (Serial2.available()) Serial2.read();
}

// ---- バージョンを問い合わせる（UBX-MON-VER）。返事があれば通信OK ----
bool pollVersion() {
  sendUBX(0x0A, 0x04, nullptr, 0);
  return waitUBX(0x0A, 0x04, 700) && rxLen >= 40;
}
void printVersion() {
  Serial.printf("GPS firmware : %.30s\n", (const char *)rxBuf);         // 例：ROM SPG 5.10
  Serial.printf("GPS hardware : %.10s\n", (const char *)rxBuf + 30);
  for (int p = 40; p + 30 <= rxLen; p += 30)
    Serial.printf("               %.30s\n", (const char *)rxBuf + p);    // 例：PROTVER=34.10
}

// ---- 通信速度を探して 115200bps にそろえる ----
bool setBaud() {
  const uint32_t bauds[] = {115200, 9600, 38400, 57600, 230400, 19200, 460800};
  for (uint32_t b : bauds) {
    openGPS(b);
    cfgStart();                                  // 念のためUBXの入出力とNMEA出力を有効にする
    cfgAdd(KEY_UART1INPROT_UBX, 1);
    cfgAdd(KEY_UART1OUTPROT_UBX, 1);
    cfgAdd(KEY_UART1OUTPROT_NMEA, 1);
    sendUBX(0x06, 0x8A, cfgBuf, cfgLen);
    delay(50);
    if (!pollVersion()) continue;
    Serial.printf("GPS found at %lu bps\n", (unsigned long)b);
    if (b == GPS_BAUD) return true;
    cfgStart();
    cfgAdd(KEY_UART1_BAUDRATE, GPS_BAUD);
    sendUBX(0x06, 0x8A, cfgBuf, cfgLen);         // 速度が変わるのでACKは待たず、下で確かめる
    delay(300);
    openGPS(GPS_BAUD);
    return pollVersion() || pollVersion();
  }
  return false;
}

bool configureGPS(bool showVersion) {
  // 1) 通信速度
  if (!setBaud()) { Serial.println("  no answer from GPS"); return false; }
  if (showVersion) printVersion();
  bool ok = true;

  // 2) NMEAは GGA と RMC だけ
  cfgStart();
  cfgAdd(KEY_NMEA_GGA_UART1, 1); cfgAdd(KEY_NMEA_RMC_UART1, 1);
  cfgAdd(KEY_NMEA_GLL_UART1, 0); cfgAdd(KEY_NMEA_GSA_UART1, 0);
  cfgAdd(KEY_NMEA_GSV_UART1, 0); cfgAdd(KEY_NMEA_VTG_UART1, 0);
  cfgAdd(KEY_NMEA_SVNUMBERING, 1);               // v1と同じ。みちびき等もGGAの衛星数に数える
  ok &= cfgSend("NMEA");

  // 3) 使う衛星
  const bool all = (GNSS_MODE == 2);
  cfgStart();
  cfgAdd(KEY_SIGNAL_GPS_ENA, 1);        cfgAdd(KEY_SIGNAL_GPS_L1CA, 1);
  cfgAdd(KEY_SIGNAL_QZSS_ENA, 1);       cfgAdd(KEY_SIGNAL_QZSS_L1CA, 1);
  cfgAdd(KEY_SIGNAL_GAL_ENA, 1);        cfgAdd(KEY_SIGNAL_GAL_E1, 1);
  cfgAdd(KEY_SIGNAL_GLO_ENA, all);      cfgAdd(KEY_SIGNAL_GLO_L1, all);
  cfgAdd(KEY_SIGNAL_BDS_ENA, all);
  cfgAdd(KEY_SIGNAL_BDS_B1C, all);               // GLONASSと同時に使えるのは B1C のほう
  cfgAdd(KEY_SIGNAL_BDS_B1I, 0);
  cfgAdd(KEY_SIGNAL_SBAS_ENA, USE_MSAS); cfgAdd(KEY_SIGNAL_SBAS_L1CA, USE_MSAS);
  ok &= cfgSend("GNSS");
  delay(1000);                                   // 衛星の変更でGPS内部が再始動するのを待つ

  // 4) SBASはMSAS（PRN129/137）だけを探す。失敗しても測位はできるので致命的にはしない
  if (USE_MSAS) {
    cfgStart();
    cfgAdd(KEY_SBAS_USE_RANGING, 1);
    cfgAdd(KEY_SBAS_USE_DIFFCORR, 1);
    cfgAdd(KEY_SBAS_USE_INTEGRITY, 0);
    cfgAdd(KEY_SBAS_PRNSCANMASK, (1ULL << (129 - 120)) | (1ULL << (137 - 120)));
    if (!cfgSend("MSAS")) Serial.println("  (MSAS setting skipped)");
  }

  // 5) 更新レート
  cfgStart();
  cfgAdd(KEY_RATE_MEAS, 1000 / RATE_HZ);
  cfgAdd(KEY_RATE_NAV, 1);
  ok &= cfgSend("Rate");

  // 6) Automotiveモード
  cfgStart();
  cfgAdd(KEY_NAVSPG_DYNMODEL, 4);
  ok &= cfgSend("Automotive");
  return ok;
}

// ---- 1秒あたりのRMCの数（=更新レート）を数える。0なら受信できていない ----
float rmcPerSec() {
  while (Serial2.available()) Serial2.read();
  int count = 0;
  char p2 = 0, p1 = 0;
  unsigned long t = millis();
  while (millis() - t < 3000) {
    while (Serial2.available()) {
      char c = Serial2.read();
      if (p2 == 'R' && p1 == 'M' && c == 'C') count++;
      p2 = p1; p1 = c;
    }
    delay(1);
  }
  return count / 3.0f;
}

void setup() {
  Serial.begin(115200);
  delay(500);
  Serial.printf("\nKartGPS v2 (M10)  Setting: %d Hz, GNSS_MODE %d, MSAS %s\n",
                RATE_HZ, GNSS_MODE, USE_MSAS ? "ON" : "OFF");
  bool ok = false;
  float hz = 0;
  for (int i = 1; i <= 3 && !ok; i++) {          // うまくいくまで最大3回やり直す
    Serial.printf("GPS config try %d...\n", i);
    ok = configureGPS(i == 1);
    delay(1200);                                 // 新しい更新レートに切り替わるのを待ってから測る
    hz = rmcPerSec();
    if (hz <= 0) ok = false;                     // 設定後に本当にNMEAが届いているか確認
  }
  Serial.println(ok ? "GPS config OK (115200bps)" : "GPS config FAILED");
  Serial.printf("RMC rate: %.1f Hz\n", hz);
  if (ok && hz < RATE_HZ * 0.9f)
    Serial.println("WARNING: slower than RATE_HZ. Use GNSS_MODE 1 or a lower RATE_HZ.");
  SerialBT.begin("KartGPS");                     // Androidにはこの名前で表示される（v1と同じ）
  Serial.println("KartGPS started");
}

void loop() {
  static uint8_t buf[256];
  int n = Serial2.available();
  if (n > 0) {
    if (n > (int)sizeof(buf)) n = sizeof(buf);
    int r = Serial2.readBytes(buf, n);
    if (SerialBT.hasClient()) SerialBT.write(buf, r);  // スマホへ
    Serial.write(buf, r);                              // PCのシリアルモニタへ（確認用）
  } else {
    delay(1);                                          // 待ち時間は休んで発熱と電池消費を減らす
  }
}
