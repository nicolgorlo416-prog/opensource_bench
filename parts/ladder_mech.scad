// Rastleiter und schwenkbare Druckstrebe
FL50="Flachstahl 50x6 S235JR";
lad_ang=30; lad_ang_t=4;
lad_bolt_dx=13;
y_lad_bolt = y_lad-lad_ang_t-14;               // M8 vertikal
z_lad_bolt = z_deck+17;

module notch2d(x) translate([x,z_catch]) { r=d_catch/2+.25;  // Rueckwand senkrecht, vorn Einlauframpe
  circle(r=r); polygon([[-r,0],[r,0],[r+4,z_lad_top-z_catch+1],[-r,z_lad_top-z_catch+1]]); }

module ladder2d() difference() {               // Kontur x/z -> DXF fuer Laserzuschnitt
  translate([lad_x0,z_lad_top-lad_h]) square([lad_x1-lad_x0,lad_h]);
  for (x=notch_x) notch2d(x);
  for (x=lad_seg_x) translate([x-lad_bolt_dx,z_lad_bolt]) circle(d=9);
}
// Bolzenleiter: Flachstaehle liegen auf dem Deckel, M10 von unten durch Deckel eingeschraubt.
// Rastbolzen liegt auf dem Flachstahl und stuetzt sich nach hinten gegen die Bolzen ab.
pin_x0 = rung_x[0]-18; pin_x1 = notch_x[4]+14;
module la_bars() mir_y() if (pin_ladder) {
  cut("Flachstahl 30x12 S235JR","Bolzenleiter",pin_x1-pin_x0,pin_w,pin_t,str("5x Gewinde M10 durchgehend, x ab hinten: ",[for (x=rung_x) round((x-pin_x0)*10)/10]));
  translate([0,0,z_deck]) linear_extrude(pin_t, convexity=8) difference() {
    translate([pin_x0,y_pin-20]) square([pin_x1-pin_x0,pin_w]);
    for (x=rung_x) translate([x,y_pin]) circle(d=d_rung+.2); }
} else {
  cut("Flachstahl 50x6 S235JR","Kerbleiter",lad_x1-lad_x0,lad_h,lad_t,"Laser: out/ladder.dxf, Senkungen M8 nacharbeiten");
  difference() {
    translate([0,y_lad+lad_t,0]) rotate([90,0,0]) linear_extrude(lad_t, convexity=8) ladder2d();
    for (x=lad_seg_x) translate([x-lad_bolt_dx,y_lad+lad_t,z_lad_bolt]) rotate([-90,0,0]) csk_cut(8);
  }
}
module la_angles() if (!pin_ladder) mir_y() for (x=lad_seg_x) {
  cut("Winkel 30x30x4 S235JR","Leiterwinkel",44,30,30);
  difference() { translate([x-22,y_lad,z_deck]) mirror([0,1,0]) angle_x(44,lad_ang,lad_ang_t);
    drill_y(x-lad_bolt_dx,y_lad,z_lad_bolt,9,20); drill_z(x+lad_bolt_dx,y_lad_bolt,z_deck,9,20); }
}
module la_fast() mir_y() if (pin_ladder)
  for (x=rung_x) translate([x,y_pin,z_top0]) mirror([0,0,1]) { din9021(10); translate([0,0,2.5]) din912(10,50); }
else for (x=lad_seg_x) {
  translate([x-lad_bolt_dx,y_lad+lad_t,z_lad_bolt]) rotate([-90,0,0]) { din7991(8,20);
    translate([0,0,-lad_t-lad_ang_t-1.6]) din125(8); translate([0,0,-lad_t-lad_ang_t-9.6]) din985(8); }
  translate([x+lad_bolt_dx,y_lad_bolt,z_top0]) mirror([0,0,1]) through(8,40,t_top+4,[true,false]);
}
// ---- Strebe in 0-Grad-Lage; von Raste L nach Holmlager S ---------------------------------
module strut_pose(a) translate([catch_x(a),0,z_catch]) rotate([0,-strut_beta(a),0]) children();
module arm2d() difference() {                  // hinteres Ende gefast: Schwenkraum ueber dem Deckel
  c=8.8; h=arm_w/2;
  polygon([[-15,-h+c],[-15+c,-h],[l_strut+12,-h],[l_strut+12,h],[-15+c,h],[-15,h-c]]);
  translate([l_strut,0]) circle(d=12.4);  circle(d=d_catch+.3);
}
module sr_arms() strut_pose(0) mir_y() {
  cut("Flachstahl 30x8 S235JR","Strebenarm",l_strut+27,arm_w,arm_t,"hinteres Ende 2x 8.8x45 fasen");
  translate([0,y_arm+arm_t,0]) rotate([90,0,0]) linear_extrude(arm_t, convexity=8) arm2d();
}
module sr_pin() strut_pose(0) {
  cut("Rundstahl d12 h9 42CrMo4+QT","Rastbolzen",104,12,12,"2 Nuten DIN 471");
  rotate([90,0,0]) cylinder(d=d_catch,h=104,center=true);
  mir_y() translate([0,y_arm+arm_t+.2,0]) rotate([-90,0,0]) din471(d_catch);
}
