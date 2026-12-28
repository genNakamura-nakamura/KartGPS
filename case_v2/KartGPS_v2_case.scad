// ============================================================
// KartGPS v2 : Pixel 6a 一体型ケース（スマホ給電・OpenSCAD パラメトリック）
//
// 2パーツ：body（スマホのスリーブ＋上端キャップ） / cover（背面の電子部品カバー）
// 使うときは USB口が上。印刷するときは逆に、キャップの天面を下（ベッド側）にして立てる。
//
// 【試作版】★の付いた数字は仮の値です。実物を測って書き換えてから出力してください。
// 出力：part を "body" / "cover" にして F6 → STL書き出し
// 確認：part = "assembly"（中身入り完成図） / "exploded"（分解図）
//
// このファイルの座標（＝bodyの印刷向き。画面側から見て、USB口が下）
//   x：スマホの左→右   y：画面側→背面側   z：キャップ天面(0)→スマホの上端
// ============================================================
part = "assembly";

// ---- スマホ（Pixel 6a 公称 152.2 × 71.8 × 8.9）----
PH_L = 152.2;
PH_W = 71.8;
PH_T = 8.9;
PH_R = 10.0;     // ★スマホの角の丸みの半径
CLR_W = 0.4;     // 左右それぞれのすき間（きつい→増やす / ゆるい→減らす）
CLR_T = 0.5;     // 厚み方向のすき間（合計）

// ---- カメラバー（距離はすべて「スマホの上端」から測る）----
CAM_A = 12.0;    // ★上端 → バーの始まり
CAM_B = 36.0;    // ★上端 → バーの終わり
CAM_H = 2.0;     // ★背面からの出っ張り
CAM_M = 2.0;     // バーの終わりに足す余裕

// ---- 電源・音量ボタン（画面側から見て右の側面。スマホの上端から測る）----
BTN_A = 43.0;    // ★上端 → 最初のボタンの始まり
BTN_B = 88.0;    // ★上端 → 最後のボタンの終わり
BTN_SIDE = 1;    // 1=右 / -1=左

// ---- USB-Cの口 ----
USB_DY = 0.0;    // ★厚み方向の中央からのずれ（背面寄りが+）
USB_DX = 0.0;    // 幅方向の中央からのずれ（画面から見て右が+）

// ---- USB-Cオスのプラグ基板 ★すべて仮 ----
PLUG_W   = 10.0; // 基板の幅
PLUG_L   = 10.0; // 基板の長さ（金属部分を除く）
PLUG_T   = 1.6;  // 基板の厚み（部品を含まない）
PLUG_OUT = 8.5;  // 基板の端から金属プラグの先までの長さ
PLUG_IN  = 6.5;  // そのうちスマホに挿さる長さ
SHELL_W  = 8.4;  // 金属プラグの幅
SHELL_T  = 2.6;  // 金属プラグの厚み

// ---- ESP32 D1 mini ★ ----
BRD_L = 39.0;
BRD_W = 31.0;
BRD_H = 8.0;     // 基板＋部品の合計の厚み（ピンヘッダなしで直接はんだ付けする）
BRD_USB_W = 12.0;// 書き込みケーブル用の窓（幅）
BRD_USB_H = 8.0; // 同（厚み方向）
BRD_USB_DZ = 0.0;// 窓の位置の微調整

// ---- BE-220 ★（公称 22 × 20 × 6）----
GPS_L = 22.0;
GPS_W = 20.0;
GPS_H = 6.0;
GPS_C = 0.4;     // まわりのすき間

// ---- 肉厚など ----
WALL  = 1.6;     // 側面
FRONT = 1.6;     // 画面側のふち
PART  = 1.4;     // スマホと電子部品の間の仕切り
ROOF  = 1.2;     // 天面（GPSアンテナの上）
COV   = 2.0;     // カバーの厚み
CAP   = 16.8;    // キャップ内側の高さ（全長は スマホ＋約18mm になる）
LIPW  = 2.5;     // 画面のふちにかかる幅
CHIN  = 3.0;     // 画面の下側（USB側）のかかり
HOOK  = 2.0;     // 抜け止めの爪の出っ張り（固い→減らす / 抜ける→増やす）
R_OUT = 3.0;     // 角の丸み
CH    = 1.0;     // 天面の角の斜め削り
COL   = 5.5;     // ねじ柱の太さ
SCR_D = 1.6;     // M2タッピングねじの下穴
SCR_L = 7.0;     // 下穴の深さ
FIT   = 0.1;     // カバーと本体のすき間

$fn = 48;
// ============================================================
OX   = PH_W + 2*CLR_W + 2*WALL;
XC   = OX/2;
ZCAP = ROOF + CAP;                      // スマホのUSB側の端が当たる高さ
ZE   = ZCAP + PH_L;                     // スマホの上端
y_ph1 = FRONT + PH_T + CLR_T;           // スマホの部屋の奥
y_pt  = y_ph1 + PART;                   // 仕切りの背面 ＝ スリーブの厚み
EL    = max(BRD_H + 1.5, FRONT + GPS_W + 2*GPS_C - y_pt);
yb    = y_pt + EL;                      // 電子部品の部屋の奥 ＝ カバーの内面
OY    = yb + COV;
yu    = FRONT + (PH_T + CLR_T)/2 + USB_DY;   // USB口の中心
xu    = XC + USB_DX;
gx1   = OX - WALL - COL;                // GPSの部屋
gx0   = gx1 - GPS_L - 2*GPS_C;
gz1   = ROOF + GPS_H + 0.4;
bz0   = max(gz1 + 1.4, 9.0);            // D1 miniの位置
bz1   = bz0 + BRD_W;
bx1   = OX - WALL - 0.4;
bx0   = bx1 - BRD_L;
zs1   = ROOF + 3.6;                     // ねじの位置（天面側 / 反対側）
zb    = bz1 + 1.0;
zs2   = zb + COL + 2.5;
z1    = zs2 + 3.0;                      // ここから45度で薄くなる
z_not = ZE - CAM_B - CAM_M;             // これより先は背面と画面側のふちが無く、左右の腕だけ
p_edge = ZCAP - (PLUG_OUT - PLUG_IN);   // プラグ基板の先端の高さ
p_floor = p_edge - PLUG_L;
SCREWS = [[WALL+COL/2, zs1], [OX-WALL-COL/2, zs1], [WALL+COL/2, zs2], [OX-WALL-COL/2, zs2]];

module blk(x0,y0,z0,x1,y1,z1) { translate([x0,y0,z0]) cube([x1-x0,y1-y0,z1-z0]); }

module sec(depth, back_ch, o=0) {       // 断面（oだけ内側に縮める）
  hull() {
    for (x=[R_OUT, OX-R_OUT]) translate([x, R_OUT]) circle(R_OUT-o);
    translate([back_ch, depth-o-0.01]) square([OX-2*back_ch, 0.01]);
    translate([o, depth-back_ch-0.01]) square([OX-2*o, 0.01]);
  }
}
module env_part(depth, back_ch, h) {
  hull() {
    linear_extrude(0.01) sec(depth, back_ch, CH);
    translate([0,0,CH]) linear_extrude(h-CH) sec(depth, back_ch);
  }
}
// 45度の斜面より手前側（d だけ内側に平行移動できる）
module taper(d=0) {
  c = OY + z1 - d*sqrt(2);              // y + z = c
  rotate([90,0,90]) translate([0,0,-1]) linear_extrude(OX+2)
    polygon([[-1,-1],[c+1,-1],[-1,c+1]]);
}
module env() {                          // 完成時の外形
  env_part(y_pt, 2.0, ZE - 0.5);
  intersection() { env_part(OY, COV, z1 + OY); taper(); }
}
module body_side() {                    // 外形のうち body が受け持つ範囲
  blk(-1,-1,-1, OX+1, y_pt, ZE+9);
  intersection() { blk(-1,-1,-1, OX+1, yb, ZE); taper(COV); }
}

// 上が台形の開口（ブリッジを短くしてサポートをなくす）
module gable(x0,x1,z0,zt,y0,y1,flat=8) {
  s = max((x1-x0-flat)/2, 0);
  translate([0,y1,0]) rotate([90,0,0]) linear_extrude(y1-y0)
    polygon([[x0,z0],[x1,z0],[x1,zt],[x1-s,zt+s],[x0+s,zt+s],[x0,zt]]);
}

// ---- スマホの形（USB側の端が z=0。gで全体を太らせる）----
module phone_solid(g=0) {
  translate([XC, FRONT + CLR_T/2 - g, 0]) rotate([-90,0,0])
    linear_extrude(PH_T + 2*g) offset(g) 
      hull() for (x=[-1,1], z=[PH_R, PH_L-PH_R]) translate([x*(PH_W/2-PH_R), -z]) circle(PH_R, $fn=96);
}

module arm_hooks() {                    // 腕の先の抜け止め（スマホの角の丸みに沿う）
  zp = ZE - PH_R + sqrt(pow(PH_R,2) - pow(PH_R-HOOK+CLR_W,2));
  difference() {
    for (s=[0,1]) translate([s*OX,0,0]) rotate([0,0,0]) {
      dir = s==0 ? 1 : -1;
      translate([0, y_pt-2, 0]) rotate([90,0,0]) linear_extrude(y_pt-4)
        polygon([[dir*(WALL-0.2), zp-9],[dir*(WALL+HOOK), zp-7],[dir*(WALL+HOOK), zp+0.8],
                 [dir*WALL, ZE-0.5],[dir*(WALL-0.2), ZE-0.5]]);
    }
    translate([0,0,ZCAP]) phone_solid(CLR_W);
  }
}

module body() {
  difference() {
    union() {
      difference() {
        intersection() { env(); body_side(); }
        // キャップの中（画面側）
        blk(WALL, FRONT, ROOF, OX-WALL, y_ph1, ZCAP+0.01);
        // スマホの部屋
        blk(WALL, FRONT, ZCAP, OX-WALL, y_ph1, ZE+1);
        // 電子部品の部屋
        blk(WALL, y_pt, ROOF, OX-WALL, OY+1, z1+OY);
        // 画面の窓
        blk(WALL+LIPW, -1, ZCAP+CHIN, OX-WALL-LIPW, FRONT+0.01, ZE+1);
        // カメラより先：背面とふちを無くして腕だけにする
        blk(WALL, -1, z_not, OX-WALL, y_pt+1, ZE+1);
        // ボタンの窓
        bx = BTN_SIDE > 0 ? OX-WALL : 0;
        blk(bx-1, FRONT+1.2, ZE-BTN_B-1.5, bx+WALL+1, y_ph1-0.8, ZE-BTN_A+1.0);
        // 仕切りの穴：GPSの部屋 / 配線の通り道
        gable(gx0, gx1, ROOF, gz1, y_ph1-0.01, y_pt+0.01);
        gable(WALL+COL+2, xu-PLUG_W/2-5, ROOF, ROOF+7, y_ph1-0.01, y_pt+0.01);
      }
      arm_hooks();
      // プラグ基板の台（天面から立ち上げ。スマホを受け止める役もする）
      blk(xu-PLUG_W/2-2.3, FRONT-0.1, ROOF-0.1, xu+PLUG_W/2+2.3, y_pt, ZCAP);
      // スマホを受け止める柱（左右の角）
      blk(WALL-0.1, FRONT-0.1, ROOF-0.1, WALL+COL, y_ph1+0.1, ZCAP);
      blk(gx1, FRONT-0.1, ROOF-0.1, OX-WALL+0.1, y_ph1+0.1, ZCAP);
      // GPSの囲い（左側。背面寄りは線の出口として開ける）
      blk(gx0-1.2, FRONT-0.1, ROOF-0.1, gx0, yb-6, ROOF+5);
      // ねじ柱
      for (x0=[WALL-0.1, gx1]) blk(x0, y_pt-0.1, ROOF-0.1, x0+COL+0.1, yb, zs1+3.2);
      intersection() {
        union() for (s=[0,1]) translate([s*OX,yb,0]) rotate([90,0,0]) linear_extrude(EL+0.1) {
          d = s==0 ? 1 : -1;            // 下側は45度の斜面にしてサポート不要
          polygon([[d*(WALL-0.1), zb],[d*(WALL+COL), zb+COL],[d*(WALL+COL), z1+OY],[d*(WALL-0.1), z1+OY]]);
        }
        body_side();
        env();
      }
    }
    // プラグ基板のポケット（背面側から入れる）
    c = 0.3;
    blk(xu-PLUG_W/2-c, yu-PLUG_T/2-c/2, p_floor, xu+PLUG_W/2+c, y_pt+1, p_edge+0.2);
    blk(xu-PLUG_W/2+1.5, yu-PLUG_T/2-1.5, p_floor-3, xu+PLUG_W/2-1.5, y_pt+1, p_floor+4);   // はんだと線の逃げ
    blk(xu-SHELL_W/2-c, yu-SHELL_T/2-c, p_floor+3, xu+SHELL_W/2+c, y_pt+0.01, ZCAP+0.01);   // 金属部分の逃げ
    for (z=[p_floor+3, p_floor+7]) blk(xu-PLUG_W/2-1.3, yu-0.5, z-0.6, xu+PLUG_W/2+1.3, yu+3, z+0.6); // 接着剤が食いつく溝
    // GPSの部屋（柱や台が食い込まないように最後に抜く）
    blk(gx0, FRONT, ROOF, gx1, yb+1, gz1);
    // D1 miniのUSBの窓
    blk(OX-WALL-1, yb-0.8-BRD_USB_H, (bz0+bz1)/2+BRD_USB_DZ-BRD_USB_W/2, OX+1, yb-0.8, (bz0+bz1)/2+BRD_USB_DZ+BRD_USB_W/2);
    // ねじの下穴
    for (s=SCREWS) translate([s[0], yb+0.01, s[1]]) rotate([90,0,0]) cylinder(d=SCR_D, h=SCR_L, $fn=20);
  }
}

module cover() {                        // 取り付けた向き
  difference() {
    union() {
      difference() {
        intersection() { env(); blk(-1, y_pt+0.05, -1, OX+1, OY+1, z1+EL+COV-1); }
        minkowski() { body_side(); cube([0.001, 2*FIT, 0.001], center=true); }
      }
      // D1 miniの位置決めリブ（基板は厚手の両面テープでカバーに貼る）
      blk(bx0-1.4, yb-2.5, bz0, bx0-0.3, yb+0.3, bz1);
      blk(bx0+3, yb-2.5, bz0-1.3, gx1-3, yb+0.3, bz0-0.2);
      blk(bx0+3, yb-2.5, bz1+0.3, gx1-3, yb+0.3, bz1+1.4);
    }
    for (s=SCREWS) translate([s[0], 0, s[1]]) rotate([-90,0,0]) {
      cylinder(d=2.4, h=OY+1, $fn=24);
      translate([0,0,OY-1.0]) cylinder(d=4.4, h=2, $fn=32);     // ねじ頭の沈み
    }
  }
}
module cover_print() { translate([0,0,OY]) rotate([-90,0,0]) cover(); }  // 印刷向き：背面を下（X軸まわりの回転。ミラーではない）

// ---- 中身の模型（干渉チェックと完成図用）----
module m_phone() {
  difference() {
    translate([0,0,ZCAP]) phone_solid();
    blk(xu-4.6, yu-1.7, ZCAP-1, xu+4.6, yu+1.7, ZCAP+7.5);       // USB口
  }
  blk(XC-PH_W/2+0.5, FRONT+CLR_T/2+PH_T-0.1, ZE-CAM_B, XC+PH_W/2-0.5, FRONT+CLR_T/2+PH_T+CAM_H, ZE-CAM_A);
}
module m_gps()   { blk(gx0+GPS_C, FRONT+GPS_C, ROOF+0.1, gx1-GPS_C, FRONT+GPS_C+GPS_W, ROOF+0.1+GPS_H); }
module m_board() { blk(bx0, yb-1.0-BRD_H, bz0, bx1, yb-1.0, bz1); }
module m_plug()  {
  blk(xu-PLUG_W/2, yu-PLUG_T/2, p_floor+0.05, xu+PLUG_W/2, yu+PLUG_T/2, p_edge);
  blk(xu-SHELL_W/2, yu-SHELL_T/2, p_edge-3, xu+SHELL_W/2, yu+SHELL_T/2, p_edge+PLUG_OUT);
}
module parts() {
  color("#30343a") m_phone();
  color("#d8c9a0") m_gps();
  color("#1f5fa8") m_board();
  color("#c8ccd0") m_plug();
}
module use_pose() { translate([OX,0,ZE]) rotate([0,180,0]) children(); }  // 使うときの向き（USB口が上）

if (part == "body") body();
else if (part == "cover") cover_print();
else if (part == "cover_installed") cover();
else if (part == "m_phone") m_phone();
else if (part == "m_gps") m_gps();
else if (part == "m_board") m_board();
else if (part == "m_plug") m_plug();
else if (part == "exploded") use_pose() {
  color("#e8833a") body();
  color("#f3b27a") translate([0,45,0]) cover();
  color("#30343a") translate([0,0,60]) m_phone();
  color("#d8c9a0") translate([0,20,0]) m_gps();
  color("#1f5fa8") translate([0,25,0]) m_board();
  color("#c8ccd0") translate([0,20,0]) m_plug();
}
else use_pose() { color("#e8833a") body(); color("#f3b27a") cover(); parts(); }

echo(str("外形: ", OX, " x ", OY, " x ", ZE-0.5, " mm / スマホより ", ZCAP, " mm 長い"));
if (PLUG_OUT - PLUG_IN < 1.2) echo("注意: プラグの金属部分が短く、抜け止めの肩が薄い。接着剤で確実に固定すること");
if (p_floor - 3 < ROOF) echo("注意: プラグ基板が長くてキャップに入らない。CAP を増やすこと");
