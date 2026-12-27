// GPS配線チェック用（v2 / M10版）：GPS → ESP32 のデータが届いているかを調べる
// 受信ピン（IO16/IO17）と通信速度を総当たりし、'$'で始まるNMEAが見える組み合わせを探す。
// ESP32からは何も送らない（受信だけ）ので、TXとRXを逆につないでいても安全に調べられる。
//
// 【重要】パソコンにつなぐ前に、スマホからプラグを抜いてください（給電がぶつかるため）
//
// 見かた : 「RX=IO16」の行に <== OK が出れば正常
//          「RX=IO17」の行に出たら、TXとRXが逆につながっている
//          どこにも出なければ、VCC / GND / TX の線を確認
const int  rxPins[] = {16, 17};    // 調べる受信ピン
const long bauds[]  = {115200, 9600, 38400, 57600, 230400, 19200, 460800};

void setup() {
  Serial.begin(115200);
  delay(1000);
  Serial.println("=== GPS check (M10) start ===");
}

void loop() {
  int found = 0;
  for (int pin : rxPins) {
    for (long b : bauds) {
      Serial2.end();
      Serial2.setRxBufferSize(2048);
      Serial2.begin(b, SERIAL_8N1, pin, -1);        // -1 = 送信ピンは使わない
      delay(100);
      while (Serial2.available()) Serial2.read();   // 古いデータを捨てる
      int bytes = 0, lines = 0;
      char p1 = 0;
      String sample = "";
      unsigned long t = millis();
      while (millis() - t < 1500) {
        while (Serial2.available()) {
          char c = Serial2.read();
          bytes++;
          if (p1 == '$' && c == 'G') lines++;       // "$G..." の数を数える
          p1 = c;
          if (sample.length() < 60 && c >= 32 && c < 127) sample += c;
        }
        delay(1);
      }
      if (lines) found++;
      Serial.printf("RX=IO%d  %6ld bps : %5d bytes, NMEA x %3d %s | %s\n",
                    pin, b, bytes, lines, lines ? "<== OK" : "      ", sample.c_str());
    }
  }
  Serial.println(found ? "=== found (repeat in 5s) ===" : "=== NOT found: check VCC / GND / TX (repeat in 5s) ===");
  delay(5000);
}
