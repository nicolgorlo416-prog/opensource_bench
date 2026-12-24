// Korpus: Boden, Deckel, Laengsstege (exakt unter den Basisrails), Stirnwaende, Eckstiele
module _corpus_cut(name,l,w,t=t_ply,note="") cut("Birke Multiplex 21", name, l, w, t, note);

module fast_holes_top_2d(d) { // Deckelschrauben M6 in Stege, Stirnwaende, Stiele
  for (x=web_screw_x, s=[-1,1]) translate([x,s*y_rail]) circle(d=d);
  for (x=[corpus_x0+t_ply/2, corpus_x1-t_ply/2], y=panel_screw_y) translate([x,y]) circle(d=d);
  for (x=stile_screw_x, s=[-1,1]) translate([x,s*(corpus_w/2-t_ply/2)]) circle(d=d);
}
module corpus_rect() translate([corpus_x0,-corpus_w/2]) square([corpus_x1-corpus_x0, corpus_w]);

module top_rect() translate([top_x0,-top_w/2]) square([corpus_x1-top_x0, top_w]);

module corpus_top() {
  _corpus_cut("Deckel", corpus_x1-top_x0, top_w, t_top, pin_ladder ? "Senkungen d19x9" : "2 Nuten 9 tief fuer Leiter, Senkungen d19x9");
  module thru() {
    for (a=anchor, s=[-1,1]) translate([a[0]+14*a[1], s*(y_rail_o+22)]) circle(d=9);
    if (is_slim) for (x=slim_anchor_x, s=[-1,1]) translate([x, s*y_rail]) circle(d=9);
    if (pin_ladder) for (x=rung_x, s=[-1,1]) translate([x, s*y_pin]) circle(d=11);
    else for (x=lad_seg_x, s=[-1,1]) translate([x+lad_bolt_dx, s*y_lad_bolt]) circle(d=9);
  }
  translate([0,0,z_top0]) linear_extrude(t_top-cb_h, convexity=8) difference() {
    top_rect(); fast_holes_top_2d(6.6); thru(); }
  translate([0,0,z_deck-cb_h]) linear_extrude(cb_h, convexity=8) difference() {
    top_rect(); fast_holes_top_2d(cb_d); thru();
    if (!pin_ladder) for (s=[0,1]) mirror([0,s]) translate([lad_x0-1, y_lad-groove_clr/2])
      square([lad_x1-lad_x0+2, lad_t+groove_clr]);
  }
}
module corpus_bottom() {
  _corpus_cut("Boden", corpus_x1-corpus_x0, corpus_w, t_bot);
  translate([0,0,h_base]) linear_extrude(t_bot, convexity=8) difference() {
    corpus_rect(); fast_holes_top_2d(6.6);
    if (mobility_variant != "under_casters_50")
      for (i=floor_i, s=[-1,1]) translate([foot_x[i],s*foot_y[i]]) circle(d=rampa_d(8));
    if (mobility_variant == "under_casters_50")
      for (i=floor_i, s=[-1,1]) translate([caster_x[i],s*caster_y[i]]) circle(d=20.8);
  }
}
// Muffenbohrungen in Stirnkanten oben/unten
module edge_rampa_holes(x, y) { drill_z(x,y,z_top0,rampa_d(6),40); drill_z(x,y,z_floor,rampa_d(6),40); }
web_joint_z = [z_floor+45, z_top0-55];

module corpus_webs() {
  l = corpus_x1-corpus_x0-2*t_ply;
  for (s=[0,1]) mirror([0,s,0]) {
    _corpus_cut(str(is_slim?"Seitenwand/Steg ":"Mittelsteg ", s==0?"links":"rechts"), l, h_side, t_ply, is_slim && storage_variant=="open_bays_dividers" ? str("Fenster [x0, x1, Hoehe] ab Stegende: ",[for (w=windows) [w[0]-corpus_x0-t_ply, w[1]-corpus_x0-t_ply, w[2]]]," UK ",win_z) : "");
    difference() {
      plate(corpus_x0+t_ply, corpus_x1-t_ply, y_web_i, y_web_o, z_floor, h_side);
      for (x=web_screw_x) edge_rampa_holes(x, y_rail);
      for (x=[corpus_x0+t_ply, corpus_x1-t_ply], z=web_joint_z) drill_x(x, y_rail, z, rampa_d(6), 40);
      if (is_slim) {
        for (x=slim_anchor_x) drill_z(x, y_rail, z_top0, rampa_d(8), 44);
        if (storage_variant == "open_bays_dividers") {
          for (w=windows) plate(w[0], w[1], y_web_i-1, y_web_o+1, z_floor+win_z, w[2]);
          for (x=slim_div_x) plate(x-(t_div+.5)/2, x+(t_div+.5)/2, y_web_i-1, y_web_i+web_groove, z_floor-1, h_div+t_mat+2); }
        if (mobility_variant=="workbench_casters")
          for (cx=[corpus_x0+49, corpus_x1-50], dx=[-14,14], z=wb_bolt_z) drill_y(cx+dx, y_web_o, z, 9);
      } else if (storage_variant == "open_bays_dividers") for (x=divider_x(s))
        plate(x-(t_div+.5)/2, x+(t_div+.5)/2, y_web_o-web_groove, y_web_o+1, z_floor-1, h_side+2);
      if (storage_variant == "dual_side_drawers") for (x=[x_bay0-1, x_bay1-slide_w-2])
        plate(x, x+slide_w+3, y_web_i-1, y_web_o+1, z_slide(s)-2, slide_h+4);
      if (storage_variant == "end_drawer") for (x=[0,1,2]) drill_y(corpus_x0+80+x*210, y_web_i, z_end_slide+end_slide_h/2, 3, 24);
    }
  }
}
module corpus_panels() for (e=[0,1]) {
  x = e==0 ? corpus_x0 : corpus_x1-t_ply;
  _corpus_cut(e==0?"Stirnwand hinten":"Stirnwand vorn", corpus_w, h_side, t_ply,
      e==0 && storage_variant!="dual_side_drawers" ? "mit Oeffnung Mittelkanal" : "");
  difference() {
    plate(x, x+t_ply, -corpus_w/2, corpus_w/2, z_floor, h_side);
    for (y=panel_screw_y) edge_rampa_holes(x+t_ply/2, y);
    for (s=[-1,1], z=web_joint_z) drill_x(x+t_ply/2, s*y_rail, z, 7);
    if (e==0 && storage_variant != "dual_side_drawers")
      plate(x-1, x+t_ply+1, -rear_open_y, rear_open_y, z_floor+(is_slim?21:17), h_side-(is_slim?38:34));
    if (is_narrow && e < trav_n) for (y=[-trav_bolt_y,trav_bolt_y]) drill_x(x, y, h_base+32, 9);
    if (e==1 && !has_post) for (y=[-90,90]) drill_x(x, y, z_floor+200-(h_base-20), 9);
  }
}
module corpus_stiles() for (s=[0,1], e=[0,1]) mirror([0,s,0]) {
  x = e==0 ? corpus_x0+t_ply : corpus_x1-t_ply-stile_l;
  _corpus_cut("Eckstiel", h_side, stile_l);
  difference() {
    plate(x, x+stile_l, corpus_w/2-t_ply, corpus_w/2, z_floor, h_side);
    for (i=[0,1]) edge_rampa_holes(stile_screw_x[2*e+i], corpus_w/2-t_ply/2);
    if (mobility_variant=="workbench_casters")
      for (dx=[-14,14], z=wb_bolt_z) drill_y((e==0?corpus_x0+49:corpus_x1-50)+dx, corpus_w/2, z, 9);
    if (mobility_variant=="tip_and_roll" && e==0 && !is_narrow)
      for (b=tip_bolts) drill_y(corpus_x0+b[0], corpus_w/2, b[1], 9);
  }
}
module corpus_bulkheads() if (storage_variant=="dual_side_drawers")
  for (x=[x_bay0-t_ply, x_bay1]) {
    _corpus_cut("Schott Mittelkanal", 2*y_web_i-1, h_side-15, t_ply, "Traeger Schubladenschienen");
    plate(x, x+t_ply, -y_web_i+.5, y_web_i-.5, z_floor, h_side-15);
    mir_y() { _corpus_cut("Schott Seitenfach", bay_depth-t_ply-1, h_side-15, t_ply, "Traeger Schubladenschienen");
      plate(x, x+t_ply, y_web_o+.5, corpus_w/2-t_ply-.5, z_floor, h_side-15); }
  }
// k: 0 = Deckel, 1 = Boden, 2 = Stirnwaende (getrennte Komponenten rendern parallel)
module corpus_fast(k) {
  pts = concat([for (x=web_screw_x, s=[-1,1]) [x, s*y_rail]],
               [for (x=[corpus_x0+t_ply/2, corpus_x1-t_ply/2], y=panel_screw_y) [x,y]],
               [for (x=stile_screw_x, s=[-1,1]) [x, s*(corpus_w/2-t_ply/2)]]);
  if (k==0) for (q=pts) {
    translate([q[0],q[1],z_deck-cb_h]) { din9021(6); translate([0,0,1.6]) din912(6,30); }
    translate([q[0],q[1],z_top0]) rampa(6); }
  if (k==1) for (q=pts) {
    translate([q[0],q[1],h_base]) mirror([0,0,1]) { din9021(6); translate([0,0,1.6]) din912(6,40); }
    translate([q[0],q[1],z_floor]) mirror([0,0,1]) rampa(6); }
  if (k==2) for (s=[-1,1], z=web_joint_z, e=[0,1]) translate([e==0?corpus_x0:corpus_x1, s*y_rail, z]) rotate([0,e==0?-90:90,0]) {
    din9021(6); translate([0,0,1.6]) din912(6,40); translate([0,0,-t_ply]) rampa(6); }
}
