// Basisrails, Verankerung, Sitztraeger, Cantilever-Stuetze, Scharnierboecke, Lehnenrahmen
RHS40="Rechteckrohr 40x40x3 S235JR";
br_x0=-70; br_x1=45; br_bolt=[-57,33];        // relativ zum Drehpunkt
z_railc = z_deck+rail_h/2;
stop_r=24; stop_a0=-28.4;                     // Anschlagzapfen im Holm (unter Waagrechter)

module fr_rails() for (s=[0,1]) mirror([0,s,0]) {
  cut(RHS40,"Basisrail",rail_x1-rail_x0,40,40);
  difference() {
    translate([rail_x0,y_rail,z_railc]) rect_tube(rail_x1-rail_x0,rail_w,rail_h,rail_t);
    for (a=anchor) drill_y(a[0]-14*a[1],y_rail,z_railc,9);
    if (is_slim) for (x=slim_anchor_x) { drill_z(x,y_rail,z_deck,9,20); drill_z(x,y_rail,z_deck+rail_h,15,20); }
    for (b=br_bolt) drill_y(x_piv+b,y_rail,z_railc,9);
    drill_y(x_piv,y_rail,z_piv,16.5);
    for (x=seat_carr_x) drill_z(x,y_rail,z_deck+rail_h,rivnut_d(8),30);
    if (has_post) for (d=[-1,1]) drill_z(x_post+d*42,y_rail,z_railc,9);
  }
}
module fr_anchors() for (s=[0,1]) mirror([0,s,0]) for (a=anchor) {
  cut("Winkel 40x40x4 S235JR","Rail-Anker",60,40,40);
  difference() {
    translate([a[0]-30,y_rail_o,z_deck]) angle_x(60,40,4);
    drill_y(a[0]-14*a[1],y_rail_o,z_railc,9,20);
    drill_z(a[0]+14*a[1],y_rail_o+22,z_deck,9,20);
  }
}
module fr_carriers() for (x=seat_carr_x) {
  cut("Flachstahl 40x10 S235JR","Sitztraeger",l_cross,w_carrier,t_carrier);
  difference() {
    translate([x-w_carrier/2,-l_cross/2,z_deck+rail_h]) cube([w_carrier,l_cross,t_carrier]);
    for (s=[-1,1]) { translate([x,s*y_rail,z_pad]) csk_cut(8);
      translate([x,s*seat_hole_dy/2,z_pad-20]) linear_extrude(40, convexity=8) slot2d(min(pad_slot_len,14),d_pad_thread+1); }
  }
}
module fr_posts() if (has_post) mir_y() {
  cut(RHS40,"Cantilever-Stuetze",z_deck-h_base,40,40);
  difference() {
    translate([x_post,y_rail,h_base]) rotate([0,-90,0]) rect_tube(z_deck-h_base,40,40,3);
    drill_x(x_post,y_rail,z_deck-22,9); drill_y(x_post,y_rail,z_handle_post,11);
  }
  for (d=[0,1]) { cut("Winkel 40x40x4 S235JR","Stuetzenwinkel",36,40,40);
    translate([x_post,y_rail,z_deck]) mirror([d,0,0]) difference() {
      translate([20,-18,0]) rotate([0,0,90]) mirror([0,1,0]) mirror([0,0,1]) angle_x(36,40,4);
      drill_x(20,0,-22,9,20); drill_z(42,0,0,9,20); } }
}
module bracket_slot2d() { // Bogenlangloch = harter Anschlag bei angle_max + stop_overtravel
  n=16; a0=stop_a0-2; a1=stop_a0+angle_max+stop_overtravel;
  for (i=[0:n-1]) hull() for (j=[i,i+1]) { a=a0+(a1-a0)*j/n; translate([-stop_r*cos(a), stop_r*sin(a)]) circle(d=6.6,$fn=16); }
}
module fr_brackets() mir_y() {
  cut("Flachstahl 45x10 S235JR","Scharnierbock",br_x1-br_x0,br_h,br_t,"Bogenlangloch = Endanschlag 57 Grad, vorn oben 8x32 ausklinken");
  translate([x_piv,y_rail_i-br_t,0]) difference() {
    translate([0,br_t,0]) rotate([90,0,0]) linear_extrude(br_t, convexity=8) difference() {
      polygon([[br_x0,z_deck],[br_x1,z_deck],[br_x1,z_piv+12],[13,z_piv+12],[13,z_deck+br_h],[br_x0,z_deck+br_h]]); // vorn ausgeklinkt: Schwenkraum Polsterkante
      translate([0,z_piv]) { circle(d=16.5); bracket_slot2d(); } }
    for (b=br_bolt) translate([b,0,z_railc]) rotate([90,0,0]) csk_cut(8);
  }
}
module fr_buffers() mir_y() for (x=back_cross_x) {
  bom("Zukauf","Gummipuffer selbstklebend d25",str(t_buffer," mm"),1,"0-Grad-Anschlag");
  translate([x,y_rail,z_deck+rail_h]) cylinder(d=25,h=t_buffer); }
module fr_fast_anchor() mir_y() if (is_slim) for (x=slim_anchor_x) { // Kopf im Rohr, Zugang von oben d15
  translate([x,y_rail,z_deck+rail_t]) { din433(8); translate([0,0,1.6]) din912(8,40); }
  translate([x,y_rail,z_top0]) rampa(8);
} else for (a=anchor) {
    translate([a[0]-14*a[1],y_rail_o+4,z_railc]) rotate([-90,0,0]) through(8,55,44);
    translate([a[0]+14*a[1],y_rail_o+22,z_deck+4]) through(8,40,25,[false,true]);
}
module fr_fast() mir_y() {
  for (b=br_bolt) translate([x_piv+b,y_rail_i-br_t,z_railc]) rotate([90,0,0]) {
    din7991(8,65); translate([0,0,-50-1.6]) din125(8); translate([0,0,-59.6]) din985(8); }
  translate([x_piv,y_rail_o,z_piv]) rotate([-90,0,0]) through(16,110,rail_w+gap_hinge+spar_w);
  bom("Normteil","Anlaufscheibe PTFE/POM","16/30x2",2,"Holm - Scharnierbock");
  translate([x_piv,y_spar+spar_w+1,z_piv]) rotate([-90,0,0]) ring(16.4,30,2);
  for (x=seat_carr_x) { translate([x,y_rail,z_pad]) din7991(8,30); translate([x,y_rail,z_deck+rail_h]) rivnut(8);
    translate([x,seat_hole_dy/2,z_pad-t_carrier]) mirror([0,0,1]) { din9021(8); translate([0,0,2]) din912(8,25); } }
  if (has_post) {
    for (d=[-1,1]) translate([x_post+d*42,y_rail,z_deck+rail_h]) through(8,60,44);
    translate([x_post+24,y_rail,z_deck-22]) rotate([0,90,0]) through(8,65,48); }
}
// ---- bewegter Lehnenrahmen (0-Grad-Lage) ------------------------------------------------
spar_x0 = notch_x[0]+20; spar_x1 = x_piv+20;
module bk_spars() mir_y() {
  cut("Rechteckrohr 40x30x3 S235JR","Lehnenholm",spar_x1-spar_x0,40,30,"vordere Unterkante 10x45 fasen");
  difference() {
    translate([spar_x0,y_spar+spar_w/2,z_piv]) rect_tube(spar_x1-spar_x0,spar_w,spar_h,spar_t);
    drill_y(x_piv,y_spar,z_piv,18,80);
    drill_y(x_piv-r_strut,y_spar,z_piv,13,80);
    drill_y(x_piv-stop_r*cos(stop_a0),y_spar,z_piv+stop_r*sin(stop_a0),6.2,80);
    for (x=back_cross_x) drill_z(x,y_spar+spar_w/2,z_piv+spar_h/2,rivnut_d(6),20);
    translate([spar_x1,y_spar+spar_w/2,z_piv-spar_h/2]) rotate([0,45,0]) cube([14.14,spar_w+2,14.14],center=true);
  }
}
module bk_cross() for (i=[0:2]) { x=back_cross_x[i];
  cut("Flachstahl 60x5 S235JR","Lehnen-Quertraeger",l_cross,w_cross,t_cross,i==1?"ohne Polsterloecher":"");
  difference() {
    translate([x-w_cross/2,-l_cross/2,z_pad-t_cross]) cube([w_cross,l_cross,t_cross]);
    for (s=[-1,1]) { translate([x,s*(y_spar+spar_w/2),z_pad]) csk_cut(6);
      if (i!=1) translate([x,s*back_hole_dy/2,z_pad-20]) linear_extrude(40, convexity=8) slot2d(pad_slot_len,d_pad_thread+1); }
  }
}
module bk_fast() mir_y() {
  for (x=back_cross_x) { translate([x,y_spar+spar_w/2,z_pad]) din7991(6,20); translate([x,y_spar+spar_w/2,z_pad-t_cross]) rivnut(6); }
  for (i=[0,2]) translate([back_cross_x[i],back_hole_dy/2,z_pad-t_cross]) mirror([0,0,1]) { din9021(8); translate([0,0,2]) din912(8,20); }
  translate([x_piv,y_spar+spar_w/2,z_piv]) rotate([90,0,0]) bushing(16,18,spar_w);
  translate([x_piv-stop_r*cos(stop_a0),y_spar,z_piv+stop_r*sin(stop_a0)]) rotate([90,0,0]) din912(6,40);  // Anschlagzapfen
  // Strebenlager: Kopf im Spalt Holm/Rail, Mutter innen
  translate([x_piv-r_strut,y_spar+spar_w,z_piv]) rotate([-90,0,0]) din912(12, 55);
  translate([x_piv-r_strut,y_arm-w1t(12)-nh(12),z_piv]) rotate([-90,0,0]) { din985(12); translate([0,0,nh(12)]) din125(12); }
  bom("Normteil","Passscheibe DIN 988","12x18x2"); translate([x_piv-r_strut,y_arm+arm_t+.1,z_piv]) rotate([-90,0,0]) ring(12.5,18,1.8);
}
