// Halbzeuge. Laengsachse = +x, Querschnitt zentriert in y/z, sofern nicht anders angegeben.
module mir_y() { children(); mirror([0,1,0]) children(); }

module rect_tube(l, w, h, t) // Rechteckrohr laengs x, y=w, z=h
  rotate([90,0,90]) linear_extrude(l, convexity=8) difference() {
    square([w,h], center=true); square([w-2*t,h-2*t], center=true); }

module round_tube_y(l, d, t) // Rundrohr laengs y, zentriert
  rotate([90,0,0]) linear_extrude(l, center=true, convexity=8) difference() { circle(d=d); circle(d=d-2*t); }

module flat(l, w, t) translate([0,-w/2,-t/2]) cube([l,w,t]); // Flachstahl liegend

module angle_x(l, a, t) // Winkel a x a x t laengs x; Innenecke bei y=z=0, Schenkel nach +y/+z
  rotate([90,0,90]) linear_extrude(l, convexity=8) polygon([[0,0],[a,0],[a,t],[t,t],[t,a],[0,a]]);

module plate(x0, x1, y0, y1, z0, t) translate([x0,y0,z0]) cube([x1-x0, y1-y0, t]);

// Bohrwerkzeuge (Achse z / y / x), l symmetrisch
module drill_z(x, y, z, d, l=100) translate([x,y,z]) cylinder(d=d, h=l, center=true);
module drill_y(x, y, z, d, l=100) translate([x,y,z]) rotate([90,0,0]) cylinder(d=d, h=l, center=true);
module drill_x(x, y, z, d, l=100) translate([x,y,z]) rotate([0,90,0]) cylinder(d=d, h=l, center=true);

module slot2d(l, d) hull() { translate([-l/2,0]) circle(d=d); translate([l/2,0]) circle(d=d); }

// Zuschnitt- und Stuecklisten-Ausgabe (von verify_and_export.py geparst)
module cut(mat, name, l, w, t, note="") echo(str("CUT|",mat,"|",name,"|",l,"|",w,"|",t,"|",note));
module bom(cat, name, spec, qty=1, note="") echo(str("BOM|",cat,"|",name,"|",spec,"|",qty,"|",note));
