// Normteile, vereinfacht (ohne Gewinde, Innensechskant). Schaft zeigt nach -z,
// Kopfauflage bei z=0. Jedes Teil meldet sich per BOM-Echo.
function hd(d)  = d==6?10:d==8?13:d==10?16:d==12?18:24;      // DIN 912 Kopf-d (k = d)
function nd(d)  = d==6?11.05:d==8?14.38:d==10?18.9:d==12?21.1:26.75; // DIN 985 Eckmass
function nh(d)  = d==6?6:d==8?8:d==10?10:d==12?12:16;        // DIN 985 Hoehe
function wd(d)  = d==6?18:d==8?24:d==10?30:d==12?37:50;      // DIN 9021
function wt(d)  = d==6?1.6:d==8?2:d==10?2.5:3;
function w1d(d) = d==6?12:d==8?16:d==10?20:d==12?24:30;      // DIN 125
function w1t(d) = d==6||d==8?1.6:d==10?2:d==12?2.5:3;
function cskd(d)= d==6?12:d==8?16:d==10?20:24;               // DIN 7991
function cskh(d)= d==6?3.3:d==8?4.4:d==10?5.5:6.5;

module din912(d, l) { bom("Normteil","Zylinderschraube DIN 912 - 8.8",str("M",d,"x",l));
  rotate_extrude(convexity=4) polygon([[0,-l],[d/2,-l],[d/2,0],[hd(d)/2,0],[hd(d)/2,d],[0,d]]); }
module din7991(d, l) { bom("Normteil","Senkschraube DIN 7991 - 8.8",str("M",d,"x",l)); // z=0: Kopfoberseite
  rotate_extrude(convexity=4) polygon([[0,-l],[d/2,-l],[d/2,-cskh(d)],[cskd(d)/2,0],[0,0]]); }
module csk_cut(d, l=60) { // Senkbohrung passend zu din7991, z=0 Oberflaeche
  rotate_extrude(convexity=4) polygon([[0,-l],[(d+1)/2,-l],[(d+1)/2,-cskh(d)],[cskd(d)/2+.4,0],[cskd(d)/2+.4,1],[0,1]]); }
module ring(d, D, h) rotate_extrude(convexity=4) translate([d/2,0]) square([(D-d)/2,h]);
module din9021(d) { bom("Normteil","Scheibe DIN 9021",str("M",d)); ring(d+.4, wd(d), wt(d)); }
module din125(d)  { bom("Normteil","Scheibe DIN 125 A",str("M",d)); ring(d+.4, w1d(d), w1t(d)); }
module din433(d)  { bom("Normteil","Scheibe DIN 433 (klein)",str("M",d)); ring(d+.4, 14.8, 1.6); }
module din985(d)  { bom("Normteil","Sicherungsmutter DIN 985 - 8",str("M",d));
  linear_extrude(nh(d), convexity=8) difference() { circle(d=nd(d), $fn=6); circle(d=d+.2); } }
module din471(d)  { bom("Normteil","Sicherungsring DIN 471",str("d",d)); ring(d, d+5, 1); }

// Durchgangsverschraubung: Kopf bei z=0, Klemmlaenge grip. big=[Kopf,Mutter] -> DIN 9021 statt DIN 125
module through(d, l, grip, big=[false,false]) {
  a = big[0] ? wt(d) : w1t(d);  b = big[1] ? wt(d) : w1t(d);
  assert(l >= grip + a + b + nh(d) - 1, str("Schraube zu kurz M",d,"x",l," Klemmlaenge ",grip));
  translate([0,0,a]) din912(d, l);
  if (big[0]) din9021(d); else din125(d);
  translate([0,0,-grip-b]) if (big[1]) din9021(d); else din125(d);
  translate([0,0,-grip-b-nh(d)]) din985(d);
}
module rampa(d) { L = d==6?15:18; bom("Normteil","Rampa-Muffe Typ B",str("M",d,"x",L));
  translate([0,0,-L]) ring(d+.2, d==6?12:16, L); }                   // z=0 Holzoberflaeche
function rampa_d(d) = d==6?12:16;
module rivnut(d) { bom("Normteil","Blindnietmutter Kleinflansch, Stahl",str("M",d)); // z=0 Rohraussenflaeche
  translate([0,0,-15]) ring(d+.2, d==6?9:11, 15); }
function rivnut_d(d) = d==6?9:11;
module bushing(d, D, l) { bom("Normteil","Bundlose Gleitbuchse Bronze/PTFE",str(d,"/",D,"x",l));
  translate([0,0,-l/2]) ring(d+.2, D-.2, l); }
