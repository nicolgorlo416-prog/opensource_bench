// =====================================================================
// config.scad - EINZIGE Quelle aller Parameter (Einheiten: mm, kg, Grad)
// Koordinaten: x = Laenge (0 = Kopfende hinten), y = Breite (0 = Mitte), z = Hoehe
// [UNVERIFIED] = am realen Zukaufteil nachmessen, bevor gefertigt wird
// =====================================================================

// --- Architektur-Varianten --------------------------------------------
leg_drive_variant  = "slim_flush";           // slim_flush | offset_cantilever | narrow_outrigger | full_box
mobility_variant   = "tip_and_roll";         // tip_and_roll | workbench_casters | under_casters_50
storage_variant    = "open_bays_dividers";   // open_bays_dividers | dual_side_drawers | end_drawer
ladder_variant     = "laser_notched_flatbar";// laser_notched_flatbar | bolted_pin_ladder
backrest_angle_deg = 0;                      // einer der Werte aus back_angles

// --- Darstellung / Export ---------------------------------------------
section_view   = false;  // Laengsschnitt durch y = section_y
section_y      = 20;
explode        = 0;      // 0 = montiert, 1 = Explosion
show_pads      = true;
show_equipment = true;   // Platzhalter Scheiben / KH-Stangen
export_part    = "";     // "" = alles, sonst Name einer Komponente (siehe COMP-Echos)
export_posed   = false;  // true: Einzelexport in Lage backrest_angle_deg statt 0 Grad
$fn = 24;

// --- Lastfall ----------------------------------------------------------
m_user = 85;  m_barbell = 80;  k_dyn = 1.3;  SF_yield = 2.0;  g = 9.81;

// --- Huellmasse ----------------------------------------------------------
H_total  = 450;           // max. Hoehe flach, Oberkante Polster
W_max    = 900;           // harte Grenze inkl. Anbauteile
W_target = 660;           // Tuerdurchgang

// --- Polster (Zukauf) -------------------------------------------------------
pad_w         = 300;
h_pad         = 60;       // [UNVERIFIED] Gesamtdicke inkl. Traegerplatte
t_pad_board   = 15;       // [UNVERIFIED] Dicke der Holztraegerplatte
L_back        = 780;      // [UNVERIFIED]
L_seat        = 340;      // [UNVERIFIED]
back_hole_x0  = 130;      // [UNVERIFIED] erste Lochreihe ab Kopfende
back_hole_dx  = 540;      // [UNVERIFIED] Lochabstand laengs
back_hole_dy  = 40;       // [UNVERIFIED] Lochabstand quer (zulaessig <= 40, siehe README)
seat_hole_dx  = 197;      // [UNVERIFIED]
seat_hole_dy  = 120;      // [UNVERIFIED] (zulaessig <= 150)
pad_slot_len  = 16;       // Langloch-Verschiebeweg laengs (0 = Rundloch)
d_pad_thread  = 8;        // [UNVERIFIED] Einschlagmutter im Polster

// --- Kurzhantel-Equipment (Platzhalter) -------------------------------------
plate_d    = 230;         // [UNVERIFIED] Scheiben-Aussendurchmesser
plate_bore = 31;          // [UNVERIFIED] Scheibenbohrung
plate_t    = 25;          // [UNVERIFIED] Scheibendicke
plate_m    = 5;           // [UNVERIFIED] Masse je Scheibe
plate_n    = 8;           // 8 x 5 kg = 40 kg
bar_l      = 400;         // [UNVERIFIED] KH-Stange Laenge
bar_d      = 30;          // [UNVERIFIED] KH-Stange Durchmesser
bar_nut_d  = 55;          // [UNVERIFIED] Sternmutter
bar_m      = 2.5;         // [UNVERIFIED]
bar_n      = 2;

// --- Materialstaerken / Stack-Up ----------------------------------------------
h_mech_flat = 50;
t_top = 21;  t_bot = 21;  t_ply = 21;  t_mat = 4;
h_base = (mobility_variant == "under_casters_50") ? 72 : 20;
h_storage_int = H_total - (h_pad + h_mech_flat + t_top + t_mat + t_bot + h_base);

rho_ply = 690; rho_steel = 7850; rho_rubber = 1300; rho_pad = 260; // kg/m3 (Polster [UNVERIFIED])
fy_S235 = 235; fy_pin = 650; fy_88 = 640; fm_ply = 40; kmod_ply = 0.9; // N/mm2; fy_pin: 42CrMo4+QT

// --- Toleranzen ------------------------------------------------------------------
clr_bolt = 1;             // Durchgangsloch = d + clr (M8 -> 9)
clr_run  = 3;             // Mindestluft bewegter Teile gegen Sitzpolster
groove_clr = 1;           // Nutbreite = Dicke + clr

// --- Kinematik -----------------------------------------------------------------------
back_angles = [0, 15, 30, 45, 55];
angle_max   = 55;
stop_overtravel = 2;      // Endanschlag bei angle_max + x Grad

// --- Abgeleitete Hoehen -----------------------------------------------------------------
z_floor   = h_base + t_bot;                    // OK Boden
z_mat     = z_floor + t_mat;
z_top0    = z_mat + h_storage_int;             // UK Deckel
z_deck    = z_top0 + t_top;                    // OK Deckel
z_pad     = z_deck + h_mech_flat;              // UK Polster
h_side    = z_top0 - z_floor;                  // Hoehe Seiten/Stege

// --- Oberbau quer: Leiter | Strebe | Holm | Scharnierbock | Basisrail ---------------------
rail_w = 40; rail_h = 40; rail_t = 3;          // 40x40x3 S235JR
spar_w = 30; spar_h = 40; spar_t = 3;          // 40x30x3 S235JR, hochkant
arm_w  = 30; arm_t  = 8;                       // Flachstahl 30x8
lad_h  = 50; lad_t  = 6;                       // Kerbleiter: Flachstahl 50x6 hochkant
pin_w  = 30; pin_t  = 12; y_pin = 28;          // Bolzenleiter: 2x Flachstahl 30x12 liegend, Bolzenreihe bei +-y_pin
br_t   = 10; br_h  = 45;                       // Scharnierbock Flachstahl 45x10
gap_hinge = 14;                                // Luft Holm - Basisrail
pin_ladder = (ladder_variant == "bolted_pin_ladder");
y_lad    = 32;                                 // Innenflaeche Kerbleiter
y_arm    = 40;                                 // Innenflaeche Strebenarm
y_spar   = 50;                                 // Innenflaeche Holm
y_rail_i = y_spar + spar_w + gap_hinge;        // Innenflaeche Basisrail
y_rail   = y_rail_i + rail_w/2;                // Achse Basisrail = Achse Mittelsteg
y_rail_o = y_rail_i + rail_w;
t_cross  = 5;  w_cross = 60;                   // Lehnen-Quertraeger 60x5
t_buffer = h_mech_flat - rail_h - t_cross;     // Gummipuffer = 0-Grad-Anschlag
t_carrier = h_mech_flat - rail_h; w_carrier = 40; // Sitztraeger 40x10
l_cross  = 2*y_rail_o;

// --- Drehpunkt und Strebe -----------------------------------------------------------------
z_piv  = z_pad - t_cross - spar_h/2;           // Holmachse
pad_setback = 3;                               // Polsterkante hinter Drehpunkt (Luft zur Rail bei angle_max)
x_piv  = L_back + pad_setback;
r_strut = 360;                                 // Drehpunkt -> Strebenlager am Holm
l_strut = 360;                                 // Strebenlager -> Rastbolzen
lad_sink = 9;                                  // Nuttiefe Leiter im Deckel
d_catch   = 12;                                // Rastbolzen an der Strebe
d_rung    = 10;                                // stehende Passbolzen (Bolzenleiter)
z_rung_top = z_deck + 26.5;                    // M10x50 von unten: 21+2.5 im Deckel, Rest steht vor
z_lad_top = pin_ladder ? z_rung_top : z_deck - lad_sink + lad_h;
z_catch   = pin_ladder ? z_deck + pin_t + d_catch/2 : z_lad_top - 13; // Achse Rastbolzen in Raste
function strut_top(a) = [x_piv - r_strut*cos(a), z_piv + r_strut*sin(a)];
function catch_x(a) = strut_top(a)[0] - sqrt(pow(l_strut,2) - pow(strut_top(a)[1]-z_catch, 2));
function strut_beta(a) = asin((strut_top(a)[1]-z_catch)/l_strut);
notch_x = [for (a = back_angles) catch_x(a)];
rung_x  = [for (x = notch_x) x - (d_catch + d_rung)/2]; // Bolzen stehen hinter dem Rastbolzen

pad_gap  = ceil((z_pad + h_pad - z_piv)*sin(angle_max) + pad_setback*(1-cos(angle_max)) + clr_run); // Polsterspalt bei 0 Grad
x_seat   = L_back + pad_gap;
L_total  = x_seat + L_seat;                    // Laenge ueber Polster

// --- Korpus je Variante --------------------------------------------------------------------
is_cant   = leg_drive_variant == "offset_cantilever";
is_slim   = leg_drive_variant == "slim_flush";  // Stege = Aussenwaende, oben nichts breiter als das Polster
is_narrow = is_slim || leg_drive_variant == "narrow_outrigger"; // Stand ueber Traversen
cant_len  = 180;                               // freitragender Sitzbereich
corpus_w  = is_slim ? 2*y_rail + t_ply : is_cant ? 480 : is_narrow ? 380 : 500;
top_w     = is_slim ? pad_w : corpus_w;        // Deckelbreite
trav_w    = 580;                               // Traversenbreite hinten
trav_n    = is_slim ? 1 : 2;                   // slim: nur hinten, vorn stehen die Fuesse direkt unter der Box
trav_bolt_y = is_slim ? 60 : 160;
corpus_x0 = is_narrow ? x_piv - 685 : 0;       // Korpus wandert mit der Leiter, falls L_back abweicht
top_x0    = is_narrow ? corpus_x0 - 68 : corpus_x0;        // Deckel kragt hinten ueber die Traverse (Leiterauflage)
corpus_x1 = is_cant ? L_total - cant_len : is_narrow ? L_total - 40 : L_total;
stile_l   = 79;                                // Eckstiele zwischen Stirnwand und Fach
x_bay0    = corpus_x0 + t_ply + stile_l;
x_bay1    = corpus_x1 - t_ply - stile_l;
y_web_o   = y_rail + t_ply/2;
y_web_i   = y_rail - t_ply/2;
bay_depth = corpus_w/2 - y_web_o;
rear_open_y = y_web_i - 10.5;                  // halbe Oeffnung Rueckwand
cb_d = 19; cb_h = 9;                           // Senkung Deckelschrauben M6
rail_x0 = 10; rail_x1 = L_total - 13;

// Polster-Lochbild -> Quertraeger folgen dem Lochbild
back_cross_x = [back_hole_x0, back_hole_x0 + back_hole_dx/2, back_hole_x0 + back_hole_dx];
seat_carr_x  = [x_seat + 60, x_seat + 60 + seat_hole_dx];

// slim_flush: Stege tragen Fenster, dazwischen Pfosten mit Schrauben; alles folgt Scheibe, Polster und Drehpunkt
slim_x_mid = max(corpus_x0 + 90 + plate_d + 15 + 18, back_cross_x[1] + 38); // Rail-Anker im Mittelpfosten, frei vom Gummipuffer
win_z = 18;                                    // Fenster-Unterkante ueber Boden = Rollsicherung
windows = [[corpus_x0 + 90, corpus_x0 + 90 + plate_d + 15, plate_d + 10], [slim_x_mid + 47, corpus_x1 - 189, 170]]; // [x0, x1, Hoehe]

// Schraubpositionen Deckel/Boden
web_screw_x   = is_slim ? [corpus_x0+37, slim_x_mid+32, corpus_x1-169, corpus_x1-44] : [for (i=[0:3]) corpus_x0 + 81 + i*(corpus_x1 - corpus_x0 - 162)/3];
panel_screw_y = [-(corpus_w/2-45), 0, corpus_w/2-45];
stile_screw_x = is_slim ? [] : [corpus_x0+40, corpus_x0+80, corpus_x1-80, corpus_x1-40];
anchor = is_slim ? [] : concat([[corpus_x0+50, 1], [330, 1], [600, 1]],
                is_cant ? [] : [[980, 1]], [[corpus_x1-(is_cant?50:70), -1]]); // [x, Richtung]
slim_anchor_x = [corpus_x0+60, slim_x_mid, x_piv-183, x_piv+87, seat_carr_x[0]+116];   // M8 im Rail senkrecht in Rampa M8 der Stege
lad_seg_x = [for (i=[1:3]) (notch_x[i]+notch_x[i+1])/2];
lad_x0 = notch_x[0] - 25;  lad_x1 = notch_x[4] + 25;

// Vordere Stuetze (nur Cantilever; mit Lenkrollen traegt die Rail allein)
has_post = is_cant && mobility_variant != "under_casters_50";
x_post   = seat_carr_x[1];                     // genau unter vorderem Sitztraeger
z_handle_post = 250;

// --- Mobilitaet ----------------------------------------------------------------------------------
foot_d = 40;
x_trav = [corpus_x0 - 20, corpus_x1 + 20];     // Traversenachsen
foot_x = is_slim ? [x_trav[0], corpus_x1 - 80] : is_narrow ? x_trav : [corpus_x0 + 110, corpus_x1 - 60];
foot_y = is_slim ? [trav_w/2 - 50, corpus_w/2 - 24.5] : is_narrow ? [trav_w/2 - 50, trav_w/2 - 50] : [corpus_w/2 - 35, corpus_w/2 - 35]; // hinten, vorn
wheel_d = 75; wheel_w = 24; wheel_gap = 5;     // Bockrolle PU/TPE, 5 mm Bodenluft
x_axle  = is_narrow ? x_trav[0] - 58 : corpus_x0 + 30;
y_mount = is_narrow ? trav_w/2 : corpus_w/2;
wb_wheel_d = 50; casters_engaged = false;      // Heberolle [UNVERIFIED]
caster_d = 50; caster_y = is_slim ? [trav_w/2 - 50, corpus_w/2 - 50] : is_narrow ? [trav_w/2 - 50, trav_w/2 - 50] : [corpus_w/2 - 50, corpus_w/2 - 50];
caster_x = is_slim ? [x_trav[0], corpus_x1 - 60] : is_narrow ? x_trav : [corpus_x0+60, corpus_x1-60];

// --- Stauraum ------------------------------------------------------------------------------------
t_div = 12; h_div = 200; web_groove = 5;
lip_h = 25; lip_t = 8;
// Fuesse/Rollen direkt im Boden (Index 0 = hinten, 1 = vorn), Rest an Traversen
floor_i = is_slim ? [1] : is_narrow ? [] : [0, 1];
mat_end = is_narrow ? 20 : 2;                  // Freiraum fuer Muttern der Traverse
slide_w = 12.7; slide_h = 27; slide_l = 182;   // Vollauszug-/Teilauszug-Mini [UNVERIFIED]
end_slide_l = 600; end_slide_h = 45;           // 45-mm-Schiene [UNVERIFIED]
t_drw = 12; h_drw = 180;
plates_upright = plate_d + 5 <= h_storage_int + t_mat - lip_h; // Einheben ueber Gummilippe
drw_plates_ok  = plate_d + 21 + t_drw + 5 <= h_side - 10;      // Scheibe steht in Schublade

// --- Assertions (harte Vorgaben) --------------------------------------------------------------------
function has(v, l) = len(search([v], l)) > 0 && search([v], l)[0] != [];
assert(!(is_slim && storage_variant == "dual_side_drawers"), "slim_flush hat keine Seitenfaecher: open_bays_dividers oder end_drawer");
assert(!is_slim || windows[1][0] + 100 < windows[1][1], "slim_flush: Korpus zu kurz fuer zwei Fenster");
assert(has(leg_drive_variant, ["slim_flush","offset_cantilever","narrow_outrigger","full_box"]), "leg_drive_variant");
assert(has(mobility_variant, ["tip_and_roll","workbench_casters","under_casters_50"]), "mobility_variant");
assert(has(storage_variant, ["open_bays_dividers","dual_side_drawers","end_drawer"]), "storage_variant");
assert(has(ladder_variant, ["laser_notched_flatbar","bolted_pin_ladder"]), "ladder_variant");
assert(has(backrest_angle_deg, back_angles), "backrest_angle_deg nicht in back_angles");
assert(abs(z_pad + h_pad - H_total) < 1e-6, "Stack-Up geht nicht auf");
assert(h_storage_int > 150, "Stauraum zu niedrig");
assert(t_buffer >= 3, "Kein Platz fuer 0-Grad-Puffer");
assert(back_hole_dy <= 40, "Lehnen-Lochbild kollidiert mit Leiter/Strebe - siehe README");
assert(seat_hole_dy <= 150, "Sitz-Lochbild kollidiert mit Basisrails - siehe README");
assert(z_lad_top < z_pad - t_cross, "Leiter ragt in Quertraeger");
assert(lad_x1 + 5 < x_piv - r_strut - 11, "Leiter kollidiert mit Strebenlager");
for (i=[0:3]) assert(notch_x[i+1]-notch_x[i] >= 22, "Rastabstand zu klein");
