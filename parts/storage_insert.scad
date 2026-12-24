// Stauraum: Gummimatte, Trennstege/Lippe, Schubladen, Platzhalter-Equipment
open_l = x_bay1 - x_bay0;
n_comp = floor((open_l + t_div)/(plate_d + 12 + t_div));       // Scheibenfaecher Seite s=0
comp_w = (open_l - (n_comp-1)*t_div)/n_comp;
comp_r = plate_d + 15;                                          // Scheibenfach Seite s=1
function divider_x(s) = s==0 ? [for (i=[1:n_comp-1]) x_bay0 + i*comp_w + (i-.5)*t_div]
                             : [x_bay0 + comp_r + t_div/2];
layers = max(0, floor((bay_depth - lip_t - 3)/plate_t));         // Scheiben je Fach
bay_comps = concat([[1, x_bay0+comp_r/2]], [for (i=[0:n_comp-1]) [0, x_bay0+comp_w/2+i*(comp_w+t_div)]]);
bars_x0 = x_bay0 + comp_r + t_div + 10;
bars_fit = bars_x0 + bar_l < x_bay1 && bar_nut_d + lip_t <= bay_depth;

// slim_flush: ein Scheibenstapel quer im Mittelkanal, KH-Stangen im langen Fenster
slim_div_x = [windows[0][0]-t_div/2-.5, windows[0][1]+t_div/2+.5];
slim_cap = floor((2*y_web_i-4)/plate_t);
slim_plates_ok = win_z + windows[0][2] + 15 <= h_side && plate_d + t_mat <= h_side - 12;
slim_bars_x = windows[1][0] + 20;

// Seitliche Schubladen
z_drw = z_floor + 6;
function z_slide(s) = z_drw + 60 + s*45;
drw_x0 = x_bay0 + slide_w + .3; drw_x1 = x_bay1 - slide_w - .3;
drw_yi = y_web_o + 3; drw_yo = corpus_w/2 - t_ply;
drw_layers = max(0, floor((drw_yo - drw_yi - t_drw - 2)/plate_t));
drw_n = floor((drw_x1-drw_x0-2*t_drw)/(plate_d+6));
// Stirnauszug (nach hinten)
z_end = z_floor + (is_slim ? 23 : 21); z_end_slide = z_end + 50;
end_w = 2*(y_web_i - slide_w - .3); end_l = end_slide_l;
end_layers = floor((end_w-2*t_drw)/plate_t); end_n = floor((end_l-2*t_drw)/(plate_d+4));

fits = is_slim && storage_variant=="open_bays_dividers" ? slim_plates_ok : storage_variant=="open_bays_dividers" ? plates_upright : drw_plates_ok;
plate_cap = !fits ? 0 : is_slim && storage_variant=="open_bays_dividers" ? slim_cap : storage_variant=="open_bays_dividers" ? layers*len(bay_comps)
          : storage_variant=="dual_side_drawers" ? 2*drw_layers*drw_n : end_layers*end_n;
bars_ok = is_slim ? storage_variant=="open_bays_dividers" && slim_bars_x+bar_l+20 < windows[1][1] && 2*bar_nut_d+10 < 2*y_web_i : storage_variant=="dual_side_drawers" ? false : bars_fit;

module st_mats() {
  mats = is_slim ? [0] : storage_variant=="dual_side_drawers" ? [0] : storage_variant=="end_drawer" ? [1] : [0,1];
  if (has(0,mats)) { cut("EPDM/Gummimatte 4", "Matte Mittelkanal", corpus_x1-corpus_x0-2*t_ply-2*mat_end, 2*y_web_i-2, t_mat);
    for (s=[0]) if (storage_variant=="dual_side_drawers")
      plate(x_bay0+1, x_bay1-1, -y_web_i+1, y_web_i-1, z_floor, t_mat);
    else plate(corpus_x0+t_ply+mat_end, corpus_x1-t_ply-mat_end, -y_web_i+1, y_web_i-1, z_floor, t_mat); }
  if (has(1,mats)) for (s=[0,1]) mirror([0,s,0]) {
    cut("EPDM/Gummimatte 4", "Matte Seitenfach", corpus_x1-corpus_x0-2*t_ply-2*mat_end, bay_depth-lip_t-1, t_mat, "Ecken an Stielen ausklinken");
    translate([0,0,z_floor]) linear_extrude(t_mat, convexity=8) difference() {
      translate([corpus_x0+t_ply+mat_end, y_web_o+.5]) square([corpus_x1-corpus_x0-2*t_ply-2*mat_end, bay_depth-lip_t-1]);
      for (x=[corpus_x0, x_bay1-20]) translate([x, corpus_w/2-t_ply-20]) square([120, 60]);
    }
  }
}
module st_lips() if (!is_slim && storage_variant!="dual_side_drawers") mir_y() {
  bom("Zukauf","Gummilippe/EPDM-Vierkant 25x8",str(open_l-2," mm"),1,"geklebt, Schutz gegen Wegrollen");
  plate(x_bay0+1, x_bay1-1, corpus_w/2-lip_t, corpus_w/2, z_floor, lip_h); }

module st_dividers() if (is_slim) for (x=slim_div_x) {
  w = 2*(y_web_i+web_groove-.5);
  cut("Birke Multiplex 12","Trennsteg quer",w,h_div,t_div,"in 5-mm-Nuten der Stege, vor dem Deckel einsetzen");
  plate(x-t_div/2, x+t_div/2, -w/2, w/2, z_mat, h_div);
} else if (storage_variant=="open_bays_dividers") for (s=[0,1]) mirror([0,s,0])
  for (x=divider_x(s)) {
    cut("Birke Multiplex 12","Trennsteg",h_div,bay_depth+web_groove-1,t_div,"ueber Lippe ausgeklinkt, entnehmbar");
    difference() {
      plate(x-t_div/2, x+t_div/2, y_web_o-web_groove+.5, corpus_w/2-.5, z_mat, h_div);
      plate(x-t_div, x+t_div, corpus_w/2-lip_t-.5, corpus_w/2+1, z_mat-1, lip_h-t_mat+2);
    }
  }
module box(x0,x1,y0,y1,z0,h,t) difference() {
  plate(x0,x1,y0,y1,z0,h); plate(x0+t,x1-t,y0+t,y1-t,z0+t,h); }

module st_drawers() {
  if (storage_variant=="dual_side_drawers") for (s=[0,1]) mirror([0,s,0]) {
    cut("Birke Multiplex 12","Schubladenboden",drw_x1-drw_x0,drw_yo-drw_yi,t_drw);
    cut("Birke Multiplex 12","Schublade Laengsseite",drw_x1-drw_x0,h_drw-t_drw,t_drw);
    for (i=[0,1]) cut("Birke Multiplex 12","Schublade Stirnseite",drw_yo-drw_yi-t_drw,h_drw-t_drw,t_drw);
    cut("Birke Multiplex 21","Schubladenfront",open_l-6,h_side-8,t_ply);
    difference() { // vorne offen, Front schliesst ab
      plate(drw_x0,drw_x1,drw_yi,drw_yo,z_drw,h_drw);
      plate(drw_x0+t_drw,drw_x1-t_drw,drw_yi+t_drw,drw_yo+1,z_drw+t_drw,h_drw); }
    plate(x_bay0+3,x_bay1-3,corpus_w/2-t_ply+.01,corpus_w/2,z_floor+4,h_side-8);
  }
  if (storage_variant=="end_drawer") {
    cut("Birke Multiplex 12","Schubladenboden",end_l,end_w,t_drw);
    for (i=[0,1]) { cut("Birke Multiplex 12","Schublade Laengsseite",end_l,120-t_drw,t_drw);
      cut("Birke Multiplex 12","Schublade Stirnseite",end_w-2*t_drw,120-t_drw,t_drw); }
    cut("Birke Multiplex 21","Schubladenfront",2*y_web_i+10,h_side-40,t_ply,"Griffloch d35");
    box(corpus_x0,corpus_x0+end_l,-end_w/2,end_w/2,z_end,120,t_drw);
    difference() {
      plate(corpus_x0-t_ply,corpus_x0-.01,-y_web_i-5,y_web_i+5,z_end,h_side-40);
      drill_x(corpus_x0,0,z_end+180,35); 
      for (s=[-1,1], z=web_joint_z) drill_x(corpus_x0, s*y_rail, z, 20, 20); }
  }
}
module st_slides() {
  if (storage_variant=="dual_side_drawers") for (s=[0,1]) mirror([0,s,0]) {
    bom("Zukauf","Kugelauszug 27 mm, Teil-/Vollauszug, >= 20 kg/Paar",str(slide_l," mm Paar"),1,"[UNVERIFIED]");
    for (x=[x_bay0, x_bay1-slide_w]) plate(x+.05,x+slide_w-.05,drw_yo-1-slide_l,drw_yo-1,z_slide(s),slide_h);
  }
  if (storage_variant=="end_drawer") { bom("Zukauf","Kugelauszug 45 mm, >= 60 kg/Paar",str(end_slide_l," mm Paar"),1,"[UNVERIFIED]");
    mir_y() plate(corpus_x0+22,corpus_x0+end_slide_l-1,y_web_i-slide_w-.1,y_web_i-.1,z_end_slide,end_slide_h); }
}
module disc(x,y,z) translate([x,y,z]) rotate([-90,0,0]) linear_extrude(plate_t-.5, convexity=8) difference() { circle(d=plate_d,$fn=48); circle(d=plate_bore); }
module eq_plates() if (show_equipment && fits) for (i=[0:min(plate_n,plate_cap)-1]) if (is_slim && storage_variant=="open_bays_dividers")
  disc((windows[0][0]+windows[0][1])/2, -min(plate_n,plate_cap)*plate_t/2+i*plate_t, z_mat+plate_d/2+.2);
else {
  if (storage_variant=="open_bays_dividers") { c=bay_comps[floor(i/layers)];
    mirror([0,c[0],0]) disc(c[1], y_web_o+1+(i%layers)*plate_t, z_mat+plate_d/2+.2); }
  if (storage_variant=="dual_side_drawers") { k=floor(i/2);
    mirror([0,i%2,0]) disc(drw_x0+t_drw+3+plate_d/2+floor(k/drw_layers)*(plate_d+6), drw_yi+t_drw+1+(k%drw_layers)*plate_t, z_drw+t_drw+plate_d/2+.2); }
  if (storage_variant=="end_drawer")
    disc(corpus_x0+t_drw+2+plate_d/2+(i%end_n)*(plate_d+4), -end_w/2+t_drw+1+floor(i/end_n)*plate_t, z_end+t_drw+plate_d/2+.2);
}
module eq_bars() if (show_equipment && bars_ok) for (i=[0:bar_n-1])
  translate(is_slim ? [slim_bars_x, (i-(bar_n-1)/2)*(bar_nut_d+5), z_mat+bar_nut_d/2+.2]
                    : [bars_x0, -(y_web_o+2+bar_nut_d/2), z_mat+bar_nut_d/2+.2+i*(bar_nut_d+1)]) rotate([0,90,0]) {
    cylinder(d=bar_d,h=bar_l); for (z=[60,bar_l-85]) translate([0,0,z]) cylinder(d=bar_nut_d,h=25); }
