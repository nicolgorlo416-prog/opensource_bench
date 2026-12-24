// Platzhalter fuer zugekaufte Polster (Traegerplatte + Schaum), Lochbild parametrisch
module pad_body(l) hull() { // laengs x ab 0, UK z=0
  translate([0,-pad_w/2+6,0]) cube([l,pad_w-12,1]);
  translate([0,-pad_w/2,8]) cube([l,pad_w,h_pad-20]);
  translate([0,-pad_w/2+10,h_pad-1]) cube([l,pad_w-20,1]);
}
module pad(l, holes) difference() { pad_body(l);
  for (h=holes) translate([h[0],h[1],-1]) cylinder(d=d_pad_thread+.5,h=t_pad_board+8); }
module pad_back() { bom("Zukauf","Rueckenpolster Grip Vinyl",str(L_back,"x",pad_w,"x",h_pad),1,"[UNVERIFIED] Masse/Lochbild");
  translate([0,0,z_pad]) pad(L_back,[for (x=[back_cross_x[0],back_cross_x[2]], s=[-1,1]) [x,s*back_hole_dy/2]]); }
module pad_seat() { bom("Zukauf","Sitzpolster Grip Vinyl",str(L_seat,"x",pad_w,"x",h_pad),1,"[UNVERIFIED] Masse/Lochbild");
  translate([x_seat,0,z_pad]) pad(L_seat,[for (x=seat_carr_x, s=[-1,1]) [x-x_seat,s*seat_hole_dy/2]]); }
