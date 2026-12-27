# KartGPS

ESP32 と安価な u-blox M8 GPS モジュール（Beitian BN-220）で作る、**10Hz の Bluetooth GPS** です。
Android の [RaceChrono](https://racechrono.com/) に外部GPSとして接続し、カートのラップ計測・走行データの記録に使います。

はんだ付け不要、部品代は数千円程度です。

## 特徴

- 起動するたびに GPS を自動設定（u-center などのPCソフト不要）
  - 通信速度 115200bps
  - 更新レート 1〜10Hz（初期値 10Hz）
  - Dynamic Model: Automotive
  - NMEA 出力は GGA / RMC のみ（Bluetooth の帯域を節約）
  - 使用する衛星の組み合わせを選択可能（初期値：GPS＋みちびき＋GLONASS＋Galileo）
  - NMEA の衛星番号を拡張にして、みちびき・BeiDou も GGA の衛星数に数える
  - SBAS を日本の MSAS 専用に設定（任意）
- 設定が失敗したら最大3回やり直し、実測の更新レートをシリアルモニタに表示
- Bluetooth Classic（SPP）で送信するので、RaceChrono からは普通の外部GPSとして見える

## 必要なもの

| 部品 | 備考 |
|---|---|
| ESP32-DevKitC（ESP32-WROOM-32E / 32UE） | **無印ESP32が必須**。C3 / S3 / C6 / H2 は Bluetooth Classic 非対応なので不可。32UE は別途 2.4GHz の IPEX アンテナが必要 |
| Beitian BN-220（u-blox M8030） | BN-180 / BN-280 / BN-880 など u-blox M8 系なら同様に動作するはず |
| SH1.0 4ピン ⇔ デュポン（メス）ケーブル | GPS に付属していればそれでOK |
| データ通信対応の microUSB ケーブル | 充電専用ケーブルでは書き込めない daisoで購入 |
| モバイルバッテリー | 走行中の電源 daisoで購入 |
| Android スマホ ＋ RaceChrono | iOSでの利用は試してません |

## 配線

| BN-220 | ESP32-DevKitC |
|---|---|
| TX | IO16 |
| RX | IO17 |
| VCC | 5V |
| GND | GND |

- BN-220 のコネクタは端から **GND / TX / RX / VCC** の順。線の色ではなく、基板の印字で確認してください。
- TX と RX は「たすき掛け」（GPS の TX → ESP32 の受信ピン IO16）。
- **WROVER 版のボードは IO16 / IO17 が内部で使われているため使えません。** `GPS_RX` / `GPS_TX` を 25 / 26 などに変更してください。

## 書き込み

1. [Arduino IDE](https://www.arduino.cc/en/software) をインストール
2. 「ファイル → 基本設定 → 追加のボードマネージャのURL」に以下を追加
   `https://espressif.github.io/arduino-esp32/package_esp32_index.json`
3. ボードマネージャで **esp32 by Espressif Systems** をインストール
4. ボードに **ESP32 Dev Module** を選択し、`KartGPS/KartGPS.ino` を書き込む
   - ポートが出ない場合：ケーブル（充電専用でないか）と CP210x ドライバを確認
   - 「Connecting...」で止まる場合：基板の BOOT ボタンを押し続ける

シリアルモニタ（115200bps）に次のように出れば成功です。

```
Setting: 10 Hz, GNSS_MODE 6, MSAS ON
GPS config try 1...
GPS config OK (115200bps)
RMC rate: 10 Hz
KartGPS started
$GNRMC,...
$GNGGA,...
```

## 設定

`KartGPS.ino` の先頭で変更できます。

```cpp
const int  RATE_HZ   = 10;    // 更新レート：1〜10
const int  GNSS_MODE = 6;     // 使う衛星の組み合わせ
const bool USE_MSAS  = true;  // SBASをMSAS専用にする
```

| GNSS_MODE | 衛星 |
|---|---|
| 1 | GPS＋みちびき（一番軽い） |
| 2 | GPS＋みちびき＋GLONASS（BN-220 工場出荷時と同じ） |
| 3 | GPS＋みちびき＋Galileo |
| 4 | GPS＋みちびき＋BeiDou |
| 5 | GPS＋みちびき＋Galileo＋BeiDou |
| 6 | GPS＋みちびき＋GLONASS＋Galileo（おすすめ。実測で使用衛星数が一番多い） |

u-blox M8 は GLONASS と BeiDou を同時に使えません。衛星の種類を増やすと更新レートが落ちる場合があるので、シリアルモニタの `RMC rate` で確認してください。

## RaceChrono との接続

1. Android の Bluetooth 設定で「**KartGPS**」とペアリング
2. RaceChrono の設定から外部デバイス（GPS / Bluetooth）として KartGPS を追加
3. ライブ画面で GPS 受信機の更新レートが 10Hz 前後になっていれば完了

## 診断用スケッチ（`tools/`）

うまく動かないときの切り分けに使います。

| スケッチ | 内容 |
|---|---|
| `tools/GPSCheck` | 受信ピン（IO16/IO17）と通信速度を総当たりし、GPS → ESP32 のデータが届いているか表示 |
| `tools/SendCheck` | GPS にバージョンを問い合わせ、ESP32 → GPS の送信が届いているか確認（チップのバージョンも表示） |

## 3Dプリントケース（`case/`）

![KartGPS case](case/KartGPS_case.png)

ダイソー「スティック型モバイルバッテリー4000mAh」＋ESP32-DevKitC＋BN-220 を収める薄型ケースです。

| ファイル | 内容 |
|---|---|
| `case/KartGPS_case_base.stl` | 本体 |
| `case/KartGPS_case_lid.stl` | フタ |
| `case/KartGPS_case.scad` | OpenSCAD のパラメトリック版（寸法を書き換えて再出力できる） |

- 外形 126.8 × 64.7 × 30.9 mm、2パーツ、サポート不要（本体は口を上、フタは外側の面を下にして印刷）
- 爪 4か所（外すときは壁の小窓から爪を押す）、充電窓、ESP32押さえの突起、底面に固定スリット4か所
- USBケーブルは両端L字（例：オーディオファン 両端子L字 USB-A – microB L字型DD 約15cm）を想定。端子側に20mmのケーブル置き場
- ESP32押さえの突起の先には1〜2mm厚のクッション両面テープを貼る
- 素材は PETG か ASA 推奨（PLA は夏の車上で変形しやすい）
- 実物と寸法が合わない場合は `.scad` の先頭のパラメータ（`BAY`、`CW_DY`/`CW_DZ`、`CLR`、`HOOK_P` など）を変更

## v2（スマホ給電・Pixel 6a 一体型）

> **試作中です。** スケッチはコンパイルと模擬GPSでの動作まで確認済みで、実機ではまだ試していません。ケースの寸法にも仮の値が残っています。

電池をなくし、スマホの USB-C から給電する小型版です。データは v1 と同じ Bluetooth（SPP、名前は "KartGPS"）で送ります。
RaceChrono の Android 版は USB シリアル入力に対応していないため、USB は給電だけに使います。

> ⚠️ **パソコンにつなぐ前に、必ずスマホからプラグを抜いてください。**
> パソコンとスマホの両方から 5V が入ると給電がぶつかり、故障の原因になります。

### 部品表

| 部品 | 選び方 |
|---|---|
| ESP32 D1 mini（ESP-WROOM-32、約39×31mm） | **無印 ESP32 が必須**（C3 / S3 / C6 と、名前の似た ESP8266 版 D1 mini は不可）。ピンヘッダがはんだ付けされていないもの |
| Beitian BE-220（u-blox M10、22×20×6mm） | BN-220（M8）とは別物。商品説明に M10 / M10050 とあるもの |
| USB-C **オス**の OTG プラグ基板 | CC に **5.1kΩ** が付いたもの。56kΩ のものは不可（スマホが給電してくれない） |
| 細いビニール線（AWG28〜30） | 4色くらいあると間違えにくい |
| M2×8 タッピングねじ 4本 | カバー固定用 |
| 両面テープ（厚さ約1mm）、エポキシ接着剤 | D1 mini とプラグ基板の固定用 |
| はんだごて、はんだ | v2 は**はんだ付けが必要** |
| データ通信対応の USB ケーブル | 書き込み用。D1 mini の端子（microUSB か USB-C）に合わせる |

### 配線

```
 スマホ USB-C              ESP32 D1 mini               BE-220（GPS）
┌────────────┐          ┌───────────────┐          ┌───────────┐
│ プラグ基板 │          │               │          │           │
│       VBUS ├──────────┤ 5V (VCC)  5V  ├──────────┤ VCC       │
│       GND  ├──────────┤ GND       GND ├──────────┤ GND       │
│   D+ / D-  │ つながない│           IO16├──────────┤ TX        │
└────────────┘          │           IO17├──────────┤ RX        │
                        └───────────────┘          └───────────┘
```

- 5V と GND は、それぞれ同じ穴から2本に分けてかまいません。
- 線の色ではなく、**両方の基板の印字**を見てつないでください。
- 基板に IO16 / IO17 の印字がない場合は、スケッチ先頭の `GPS_RX` / `GPS_TX` を変更します。
- はじめて通電する前に、テスターで 5V と GND がショートしていないことを確認してください。

### 書き込み手順

1. **スマホからプラグを抜く**
2. D1 mini をパソコンに USB ケーブルでつなぐ
3. Arduino IDE のボードで **ESP32 Dev Module** を選ぶ（準備は v1 の「書き込み」と同じ）
4. `tools/GPSCheck_M10` を書き込む → シリアルモニタ（115200bps）の `RX=IO16` の行に `<== OK` が出れば受信OK
5. `tools/SendCheck_M10` を書き込む → `OK: response from GPS` とファームウェア名が出れば送信もOK
6. `KartGPS_v2/KartGPS_v2.ino` を書き込む
7. パソコンからケーブルを抜き、そのあとでスマホに挿す

成功すると次のように表示されます（1〜2行目のバージョンは個体によって違います）。

```
GPS firmware : ROM SPG 5.10 (...)
               PROTVER=34.10
  NMEA       : OK
  GNSS       : OK
  MSAS       : OK
  Rate       : OK
  Automotive : OK
GPS config OK (115200bps)
RMC rate: 10.0 Hz
KartGPS started
```

### 設定

`KartGPS_v2.ino` の先頭で変更できます。

| GNSS_MODE | 衛星 | 最大レート（通常） | 最大レート（OTP書き込み後） |
|---|---|---|---|
| 1（まずはこれ） | GPS＋みちびき＋Galileo | 10Hz | 20Hz |
| 2（OTP書き込み後用） | GPS＋みちびき＋Galileo＋GLONASS＋BeiDou（B1C） | 4Hz | 10Hz |

最大レートは、同じ M10 チップを使う u-blox MAX-M10S のデータシート（UBX-20035208 R08）の値です。

### OTP（高性能モード）の注意

u-blox M10 は、OTP という領域に設定を書き込むと最大更新レートが上がります。

- **OTP は一度書くと、二度と元に戻せません。** 失敗すると GPS モジュールが使えなくなるおそれもあります。
- `KartGPS_v2.ino` と診断用スケッチは、OTP には一切書き込みません。
- `GNSS_MODE 1` の 10Hz で足りるなら、書き込む必要はありません。
- 書き込む前に、ファームウェアが **ROM SPG 5.10** であることと、未書き込みであることを必ず確認してください。
- 出典：u-blox Information note UBX-23006557、SAM-M10Q / MAX-M10S Integration Manual の「High performance navigation update rate configuration」

### RaceChrono の設定

1. ケースにスマホを入れて USB-C を挿す（ロガーの電源が入る）
2. Android の Bluetooth 設定で「**KartGPS**」とペアリング（v1 を登録済みなら、別の機器として新しく登録する）
3. RaceChrono の設定から外部デバイス（GPS / Bluetooth）として KartGPS を追加
4. ライブ画面で更新レートが 10Hz 前後になっていれば完了

走行中はスマホの電池でロガーも動き、USB-C がふさがるので同時に充電できません。走る前に充電しておいてください。

### ケース（`case_v2/`）

![KartGPS v2 case](case_v2/KartGPS_v2_case.png)

| ファイル | 内容 |
|---|---|
| `case_v2/KartGPS_v2_case.scad` | OpenSCAD のパラメトリック版（★の数字は実測して書き換える） |
| `case_v2/KartGPS_v2_body.stl` | 本体（仮寸法） |
| `case_v2/KartGPS_v2_cover.stl` | 背面カバー（仮寸法） |

- スマホは USB 口を上にして、下から差し込みます。外形は 75.8 × 24.4 × 169.7 mm です。
- サポート不要。本体はキャップの天面を下にして立てて（ブリム推奨、造形高さ 170mm 以上のプリンタが必要）、カバーは平らな面を下にして印刷します。
- 素材は PETG か ASA を推奨します。
- **★の寸法を実測するまで、STL は印刷しないでください。**

## 取り付けのヒント

- GPS のアンテナ面（ベージュの四角い面）は **空に向ける**。下に金属板があると受信が安定する
- GPS は ESP32・モバイルバッテリー・スマホから **できるだけ離す**（ノイズで衛星が減る）
- デュポン接続部はビニールテープ等で抜け止め、USB ケーブルの根元も固定（振動対策）
- 高いビルに囲まれた場所では衛星が数個しかつかめず、軌跡が大きくずれます。性能確認は開けた場所で
- スマホはシャシーに直付けしない（振動でカメラ等が壊れることがある）

## 注意

- ESP32 は電波を出すため、日本で使う場合は **技適マーク付きのモジュール** を使ってください。
- GPS の位置誤差は 1〜3m 程度です。ラップタイムや周回比較には十分ですが、走行ラインの細かい差は参考程度に見てください。
- 自己責任でご利用ください。

## License

[MIT](LICENSE)
