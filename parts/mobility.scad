// Fuesse, Kipprollen, Heberollen, Lenkrollen, Traversen, Griff
tip_bolts = [for (x=[38,64], z=[62,100]) [x, z_floor+z]]; // [x ab corpus_x0, z], ausserhalb Radkreis
wb_bolt_z  = [z_floor+28, z_floor+(is_slim?58:83)];
z_grip = z_floor+200-(h_base-20);

module mob_feet() {
  if (mobility_variant != "under_casters_50") {
    for (i=[0,1], s=[-1,1]) { bom("Zukauf","Gummifuss d40x20, M8-Gewindebolzen, non-marking","PU/TPE hell",1,"parkettfreundlich");
      translate([foot_x[i],s*foot_y[i],0]) cylinder(d=foot_d,h=h_base); }
    if (has_post) mir_y() { bom("Zukauf","Gummifuss d40x20, M8-Gewindebolzen, non-marking","PU/TPE hell",1,"Stuetze");
      translate([x_post,y_rail,0]) cylinder(d=foot_d,h=h_base); }
  }
}
module mob_traverses() if (is_narrow) for (i=[0:trav_n-1]) {
  x = x_trav[i]; l = trav_w;
  cut("Rechteckrohr 40x40x3 S235JR",i==0?"Traverse hinten":"Traverse vorn",l,40,40,"Enden mit Stopfen M10");
  difference() {
    translate([x,-l/2,h_base+20]) rotate([0,0,90]) rect_tube(l,40,40,3);
    for (y=[-trav_bolt_y,trav_bolt_y]) drill_x(x,y,h_base+32,9);
    for (s=[-1,1]) if (mobility_variant=="under_casters_50") drill_z(x,s*caster_y[i],h_base+20,11);
      else drill_z(x,s*foot_y[i],h_base,rivnut_d(8),30);
    if (mobility_variant=="tip_and_roll" && x==x_trav[0]) for (s=[-1,1]) drill_z(x,s*(trav_w/2-22),h_base+20,9);
  }
}
module mob_rollers() if (mobility_variant=="tip_and_roll") mir_y() {
  bom("Zukauf","Bockrolle seitlich, Rad d75x24 PU/TPE non-marking","Tragkraft >= 100 kg",1,"5 mm Bodenluft einstellen [UNVERIFIED]");
  z=wheel_gap+wheel_d/2; zp=h_base+2; xb = is_narrow ? x_trav[0]+20 : corpus_x0+78;
  translate([0,y_mount,0]) {
    difference() { union() {
        plate(x_axle-15,xb,.05,3,zp,(is_narrow ? h_base+80 : z_floor+114)-zp);
        translate([x_axle,3,z]) rotate([-90,0,0]) cylinder(d=20,h=1.5); }
      if (is_narrow) { drill_y(x_trav[0],0,h_base+20,11); drill_y(x_trav[0],0,h_base+62,9); }
      else for (b=tip_bolts) drill_y(corpus_x0+b[0],0,b[1],9);
    }
    translate([x_axle,4.6,z]) rotate([-90,0,0]) cylinder(d=wheel_d,h=wheel_w,$fn=64);
    translate([x_axle,4.6+wheel_w,z]) rotate([-90,0,0]) cylinder(d=18,h=7);
  }
  if (is_narrow) { cut("Winkel 40x40x4 S235JR","Rollenwinkel Traverse",40,40,4);
    difference() { translate([x_trav[0]-20,trav_w/2,h_base+40]) mirror([0,1,0]) angle_x(40,40,4);
      drill_y(x_trav[0],trav_w/2,h_base+62,9); drill_z(x_trav[0],trav_w/2-22,h_base+40,9); } }
}
module mob_lift_casters() if (mobility_variant=="workbench_casters") mir_y() for (x=[corpus_x0+49,corpus_x1-50]) {
  bom("Zukauf","Heberolle Werkbank (Fusshebel), Rad d50 PU non-marking","Tragkraft >= 100 kg",1,"[UNVERIFIED] Lochbild 28x55");
  zc = wb_wheel_d/2 + (casters_engaged ? 0 : 5);
  translate([x,corpus_w/2,0]) {
    difference() { plate(-35,35,.05,4,z_floor+5,94); for (dx=[-14,14], z=wb_bolt_z) drill_y(dx,0,z,9); }
    plate(-5,5,3.9,14,z_floor+38,22);
    plate(-5,5,12,18,40,z_floor+20);
    plate(-18,18,12,60,z_floor+44,6);
    translate([0,17,zc]) rotate([-90,0,0]) cylinder(d=wb_wheel_d,h=24);
    translate([0,17,zc]) rotate([-90,0,0]) cylinder(d=14,h=30);
  }
}
module mob_casters() if (mobility_variant=="under_casters_50") for (i=[0,1], s=[-1,1]) translate([caster_x[i],s*caster_y[i],0]) {
  bom("Zukauf","Lenkrolle d50 PU non-marking, Rueckenloch M10, Totalfeststeller","Tragkraft >= 100 kg",1,"Bauhoehe 72 mm [UNVERIFIED]");
  difference() { translate([0,0,60]) cylinder(d=40,h=h_base-60.05); translate([0,0,56]) cylinder(d=11,h=30); }
  mir_y() plate(-10,34,13,16,18,42.5);
  translate([22,0,25]) rotate([90,0,0]) cylinder(d=caster_d,h=22,center=true);
  translate([22,0,25]) rotate([90,0,0]) cylinder(d=10,h=30,center=true);
}
module mob_handle() if (has_post) {
  cut("Rundrohr 25x2 S235JR","Griffrohr zwischen Stuetzen",2*y_rail_i-.2,25,2,"Moosgummi-Ueberzug");
  translate([x_post,0,z_handle_post]) round_tube_y(2*y_rail_i-.2,25,2);
} else {
  bom("Zukauf","Buegelgriff 180 mm Lochabstand, M8","h=40",1,"Kippgriff vorn");
  difference() { union() {
    mir_y() translate([corpus_x1+.05,90,z_grip]) rotate([0,90,0]) cylinder(d=18,h=30);
    translate([corpus_x1+30,0,z_grip]) rotate([90,0,0]) cylinder(d=20,h=198,center=true); }
    mir_y() translate([corpus_x1-1,90,z_grip]) rotate([0,90,0]) cylinder(d=8.4,h=22); }
}
module mob_fast() {
  if (mobility_variant!="under_casters_50" && len(floor_i) > 0) for (i=floor_i, s=[-1,1])
    translate([foot_x[i],s*foot_y[i],h_base]) mirror([0,0,1]) rampa(8);
  if (has_post) {
    bom("Normteil","Gewindestange DIN 976 - 8.8","M10x275");
    translate([x_post,0,z_handle_post]) rotate([90,0,0]) cylinder(d=10,h=275,center=true);
    mir_y() translate([x_post,y_rail_o,z_handle_post]) rotate([-90,0,0]) { din9021(10); translate([0,0,2.5]) bom("Normteil","Hutmutter DIN 1587","M10"); translate([0,0,2.5]) ring(10.2,18,8); }
    for (i=[0,1]) bom("Zukauf","Rohrstopfen 40x40x3 mit Gewinde M8","PA/Stahl");
  } else mir_y() translate([corpus_x1-t_ply,90,z_grip]) rotate([0,-90,0]) { din9021(8); translate([0,0,2]) din912(8,40); }
  if (is_narrow) for (e=[0:trav_n-1], y=[-trav_bolt_y,trav_bolt_y]) translate([e==0?x_trav[0]-20:x_trav[1]+20,y,h_base+32])
    rotate([0,e==0?-90:90,0]) through(8,75,40+t_ply);
  if (is_narrow && mobility_variant!="under_casters_50") for (i=[0:trav_n-1],s=[-1,1]) translate([foot_x[i],s*foot_y[i],h_base]) mirror([0,0,1]) rivnut(8);
  if (is_narrow) for (i=[0:2*trav_n-1]) bom("Zukauf","Rohrstopfen 40x40x3 mit Gewinde M10","Stahl");
  if (mobility_variant=="tip_and_roll") mir_y() if (is_narrow) {
      translate([x_trav[0],trav_w/2+3,h_base+20]) rotate([-90,0,0]) { din125(10); translate([0,0,2]) din912(10,30); }
      translate([x_trav[0],trav_w/2+3,h_base+62]) rotate([-90,0,0]) { din912(8,20); translate([0,0,-7-1.6]) din125(8); translate([0,0,-16.6]) din985(8); }
      translate([x_trav[0],trav_w/2-22,h_base+44]) through(8,60,44);
    } else for (b=tip_bolts) translate([corpus_x0+b[0],corpus_w/2+3,b[1]]) rotate([-90,0,0]) through(8,40,3+t_ply,[false,true]);
  if (mobility_variant=="workbench_casters") mir_y() for (x=[corpus_x0+49,corpus_x1-50], dx=[-14,14], z=wb_bolt_z)
    translate([x+dx,corpus_w/2+4,z]) rotate([-90,0,0])
      if (is_slim) { din125(8); translate([0,0,w1t(8)]) through(8,40,4+t_ply+w1t(8),[false,true]); } // 2. Scheibe: Schraubenende frei vom Auszug
      else through(8,40,4+t_ply,[false,true]);
  if (mobility_variant=="under_casters_50") for (i=[0,1], s=[-1,1])
    if (is_narrow && i < trav_n) translate([caster_x[i],s*caster_y[i],h_base+40]) { din125(10); translate([0,0,2]) din912(10,55); }
    else translate([caster_x[i],s*caster_y[i],z_floor]) din7991(10,35);
}
