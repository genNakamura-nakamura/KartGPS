// ============================================================
// KartGPS 薄型ケース v6（角丸・面取り・固定スリット付き / OpenSCAD パラメトリック）
// USBケーブル：オーディオファン 両端子L字 USB-A – microB L字型DD 約15cm を想定
// 中身：ダイソー スティック型モバイルバッテリー4000mAh
//       ESP32-DevKitC（WROOM-32E/32UE）+ BN-220
// 実物をノギスで測って、下の数字を書き換えてから出力してください。
// 出力：part = "base" / "lid" / "both" を切り替えて F6 → STL書き出し
// ============================================================

part = "both";            // "base"（本体） / "lid"（フタ） / "both"（並べて表示）

// ---- 肉厚 ----
WALL  = 1.6;   // 側面の壁
FLOOR = 1.2;   // 底
LID   = 1.2;   // フタ（GPSの上は0.8mmまで薄くしてある）
CLR   = 0.3;   // フタのはめ合いすき間（きつい→増やす / ゆるい→減らす）

// ---- バッテリー（公式寸法 H27.5 × W27.8 × D100）----
BAT_L = 100.0;
BAT_W = 27.8;
BAT_H = 27.5;
BAT_GAP = 1.0;  // 出し入れ用のすき間

// ---- ESP32-DevKitC ----
ESP_L = 54.4;
ESP_W = 27.9;
ESP_STANDOFF = 15.0; // 底面〜基板の裏。4ピン一体のデュポンを付けたままなら 20 くらいに

// ---- BN-220 ----
GPS_L = 22.0;
GPS_W = 20.0;
GPS_H = 6.0;

// ---- その他 ----
BAY   = 20.0;  // 端子側のケーブル置き場（L字プラグ実測約15mm＋余裕5mm）
DIV   = 1.2;   // 仕切り
LIP_D = 3.0;   // フタのふちの深さ
LIP_T = 1.2;   // フタのふちの厚み
ZONE  = 2.6;   // バッテリーと壁のすき間（フタのふちと爪が入る場所。リブで押さえる）

// ---- 爪 ----
TAB_W  = 8.0;  // 爪の幅
TAB_L  = 9.0;  // 爪の長さ（長いほど柔らかい）
HOOK_H = 2.0;  // 引っかかり部分の高さ
HOOK_P = 0.9;  // 引っかかりの出っ張り（固い→減らす / 外れやすい→増やす）

// ---- 充電窓（バッテリーのType-C端子の正面）----
CW_W  = 16.0;  // 窓の幅
CW_H  = 11.0;  // 窓の高さ
CW_DY = 0.0;   // 端子面の中心からのずれ（横）。実物の端子位置に合わせる
CW_DZ = 5.0;   // 端子面の中心からのずれ（上下）。+で上

// ---- ESP32の押さえ（フタ裏の突起）----
MOD_H     = 3.2;          // ESP32モジュール（金属カバー）の高さ
PRESS_X   = ESP_L - 10;   // 突起の位置（基板のUSB側の端から）。モジュールの真ん中あたり
PRESS_W   = 3.0;          // 突起の幅
PRESS_L   = 14.0;         // 突起の長さ（基板の幅方向）
PRESS_GAP = 1.0;          // 突起の先とモジュールのすき間。ここに1〜2mmのクッションテープを貼る

// ---- 仕上げ ----
R_OUT  = 3.0;   // 外側の角の丸み
CHAMF  = 0.8;   // フタのふちの斜め削り（はめやすくする）
ENTRY  = 0.6;   // 本体の口の斜め削り
SLOT_L = 12.0;  // 固定スリットの長さ（10mm幅のマジックテープまで）
SLOT_W = 3.0;   // 固定スリットの幅（4.8mmまでの結束バンド）

// ============================================================
lane_bat = ZONE + BAT_W + BAT_GAP;
lane_esp = ESP_W + 1.0;
H  = BAT_H + BAT_GAP;
IX = BAY + BAT_L + BAT_GAP + ZONE;
IY = lane_bat + DIV + lane_esp;
OX = IX + 2*WALL;
OY = IY + 2*WALL;
OZ = FLOOR + H;

xb   = WALL + BAY;
yb0  = WALL;
yb1  = WALL + lane_bat;
ybat = WALL + ZONE;
ye0  = yb1 + DIV;
ye1  = ye0 + lane_esp;
ey   = (ye0 + ye1) / 2;
xe   = xb + BAT_L + BAT_GAP;
inner_top = FLOOR + H - LIP_D - 0.5;

// 爪の位置： [辺, 辺に沿った位置]
TABS = [["y0", 48], ["y0", 103], ["y1", 48], ["y1", 90]];

module blk(x0, y0, z0, x1, y1, z1) { translate([x0, y0, z0]) cube([x1-x0, y1-y0, z1-z0]); }
module rr(x0, y0, z0, x1, y1, z1, r) {   // 縦の角を丸めた箱
  hull() for (x = [x0+r, x1-r], y = [y0+r, y1-r]) translate([x, y, z0]) cylinder(h = z1-z0, r = r, $fn = 32);
}
R_IN = R_OUT - WALL;

module base() {
  wz0 = OZ - TAB_L - 0.3;
  wz1 = OZ - TAB_L + HOOK_H + 0.2;
  difference() {
    union() {
      difference() {
        rr(0, 0, 0, OX, OY, OZ, R_OUT);
        rr(WALL, WALL, FLOOR, OX-WALL, OY-WALL, OZ+1, R_IN);
      }
      blk(xb-1.2, yb1, FLOOR-0.2, OX-WALL+0.2, yb1+DIV, inner_top);                 // 仕切り
      blk(xb-1.2, yb0-0.2, FLOOR-0.2, xb, ybat+2.5, inner_top);                    // バッテリー止め
      blk(xb-1.2, yb1-2.5, FLOOR-0.2, xb, yb1+0.2, inner_top);
      for (x = [33, 76, 117]) blk(x-1.5, yb0-0.2, FLOOR-0.2, x+1.5, ybat, inner_top); // リブ（壁側）
      for (y = [ybat+6, ybat+BAT_W-6]) blk(xe, y-1.5, FLOOR-0.2, OX-WALL+0.2, y+1.5, inner_top); // リブ（奥）
      blk(xb, ye0-0.2, FLOOR-0.2, xb+2.0, ye1+0.2, FLOOR+ESP_STANDOFF);             // ESP32の台（USB側）
      blk(xb+ESP_L-2.0, ye0-0.2, FLOOR-0.2, xb+ESP_L, ye0+5.0, FLOOR+ESP_STANDOFF); // 奥側は角の柱だけ
      blk(xb+ESP_L-2.0, ye1-5.0, FLOOR-0.2, xb+ESP_L, ye1+0.2, FLOOR+ESP_STANDOFF); //（GPSの線を基板の下に通すため）
      for (y0 = [ye0, ye1-3.0]) blk(xb+ESP_L, y0-0.2, FLOOR-0.2, xb+ESP_L+1.2, y0+3.2, FLOOR+ESP_STANDOFF+3.0); // ずれ止め
    }
    hull() {                                                                        // 口の斜め削り
      rr(WALL, WALL, OZ-ENTRY, OX-WALL, OY-WALL, OZ-ENTRY+0.01, R_IN);
      rr(WALL-ENTRY, WALL-ENTRY, OZ, OX-WALL+ENTRY, OY-WALL+ENTRY, OZ+0.5, R_IN+ENTRY);
    }
    sx_bay = WALL + BAY/2;                                                          // 固定スリット
    sx_far = xb + ESP_L + 1.2 + 10.0;
    for (p = [[sx_bay, WALL+1.0], [sx_bay, OY-WALL-1.0-SLOT_W], [sx_far, ye0+1.0], [sx_far, OY-WALL-1.0-SLOT_W]])
      blk(p[0]-SLOT_L/2, p[1], -1, p[0]+SLOT_L/2, p[1]+SLOT_W, FLOOR+1);
    cwy = ybat + BAT_W/2 + CW_DY; cwz = FLOOR + BAT_H/2 + CW_DZ;
    blk(-1, cwy-CW_W/2, cwz-CW_H/2, WALL+1, cwy+CW_W/2, cwz+CW_H/2);               // 充電窓
    for (t = TABS) {                                                                // 爪の窓
      a0 = t[1] - TAB_W/2 - 0.5; a1 = t[1] + TAB_W/2 + 0.5;
      if (t[0] == "y0") blk(a0, -1, wz0, a1, WALL+0.01, wz1);
      if (t[0] == "y1") blk(a0, OY-WALL-0.01, wz0, a1, OY+1, wz1);
      if (t[0] == "x0") blk(-1, a0, wz0, WALL+0.01, a1, wz1);
      if (t[0] == "x1") blk(OX-WALL-0.01, a0, wz0, OX+1, a1, wz1);
    }
  }
}

o0x = WALL+CLR; o0y = WALL+CLR; o1x = OX-WALL-CLR; o1y = OY-WALL-CLR;

// 爪（フタの裏から下に伸びる板 + くさび形の引っかかり）。下向き = -z
module tab(side, c) {
  a0 = c - TAB_W/2; a1 = c + TAB_W/2; zt = -(TAB_L - HOOK_H);
  if (side == "y0") { blk(a0, o0y, -TAB_L, a1, o0y+LIP_T, 0.01);
    hull() { blk(a0, o0y-HOOK_P, zt-0.01, a1, o0y+0.3, zt); blk(a0, o0y, -TAB_L, a1, o0y+0.3, -TAB_L+0.01); } }
  if (side == "y1") { blk(a0, o1y-LIP_T, -TAB_L, a1, o1y, 0.01);
    hull() { blk(a0, o1y-0.3, zt-0.01, a1, o1y+HOOK_P, zt); blk(a0, o1y-0.3, -TAB_L, a1, o1y, -TAB_L+0.01); } }
  if (side == "x0") { blk(o0x, a0, -TAB_L, o0x+LIP_T, a1, 0.01);
    hull() { blk(o0x-HOOK_P, a0, zt-0.01, o0x+0.3, a1, zt); blk(o0x, a0, -TAB_L, o0x+0.3, a1, -TAB_L+0.01); } }
  if (side == "x1") { blk(o1x-LIP_T, a0, -TAB_L, o1x, a1, 0.01);
    hull() { blk(o1x-0.3, a0, zt-0.01, o1x+HOOK_P, a1, zt); blk(o1x-0.3, a0, -TAB_L, o1x, a1, -TAB_L+0.01); } }
}

pw_l = GPS_L + 0.8; pw_w = GPS_W + 0.8; pd = 5.0; ft = 1.2;
px1 = OX - WALL - CLR - LIP_T - 1.0;
px0 = px1 - pw_l;
py0 = ey - pw_w/2;

module lid_installed() {   // 取り付けた向き（z=0がフタの裏）
  difference() {
    union() {
      rr(0, 0, 0, OX, OY, LID, R_OUT);
      difference() {                                                                // ふち（先端を斜めに）
        hull() {
          rr(o0x, o0y, -LIP_D+CHAMF, o1x, o1y, 0.01, R_IN-CLR);
          rr(o0x+CHAMF, o0y+CHAMF, -LIP_D, o1x-CHAMF, o1y-CHAMF, -LIP_D+0.01, max(R_IN-CLR-CHAMF, 0.3));
        }
        blk(o0x+LIP_T, o0y+LIP_T, -LIP_D-1, o1x-LIP_T, o1y-LIP_T, 1);
      }
      for (t = TABS) tab(t[0], t[1]);                                               // 爪
      press_len = H - ESP_STANDOFF - 1.6 - MOD_H - PRESS_GAP;                       // ESP32の押さえ
      blk(xb+PRESS_X-PRESS_W/2, ey-PRESS_L/2, -press_len, xb+PRESS_X+PRESS_W/2, ey+PRESS_L/2, 0.01);
      difference() {                                                                // GPSポケット
        blk(px0-ft, py0-ft, -pd, px1+ft, py0+pw_w+ft, 0.01);
        blk(px0, py0, -pd-1, px1, py0+pw_w, 1);
        blk(px0-ft-1, ey-5, -pd-1, px0+0.01, ey+5, 1);
      }
    }
    blk(px0+2, py0+2, -1, px1-2, py0+pw_w-2, LID-0.8);                              // GPSの上を0.8mmに
  }
}

module lid() { translate([0, OY, LID]) rotate([180, 0, 0]) lid_installed(); }   // 印刷向き：外側の面が下（X軸まわりに180°回転。ミラーではない）

if (part == "base") base();
else if (part == "lid") lid();
else { base(); translate([0, OY + 10, 0]) lid(); }

echo(str("外形: ", OX, " x ", OY, " x ", OZ + LID, " mm"));
