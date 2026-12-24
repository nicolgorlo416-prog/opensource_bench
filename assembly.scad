// Gesamtzusammenbau. export_part="<Name>" gibt eine Komponente in Montagelage (0 Grad) aus.
include <config.scad>
include <lib/profiles.scad>
include <lib/fasteners.scad>
include <parts/storage_insert.scad>
include <parts/corpus.scad>
include <parts/bench_frame.scad>
include <parts/ladder_mech.scad>
include <parts/mobility.scad>
include <parts/pads.scad>

a = (export_part=="" || export_posed) ? backrest_angle_deg : 0;

// COMP|Name|Baugruppe|Kinematik|Dichte kg/m3 (0 = Zukaufmasse/keine)|Explosionsvektor
module comp(name, grp, kin, rho, ex, col) {
  echo(str("COMP|",name,"|",grp,"|",kin,"|",rho,"|",ex));
  if (export_part=="" || export_part==name) color(col) translate(explode*ex) children();
}
module on_back() translate([x_piv,0,z_piv]) rotate([0,a,0]) translate([-x_piv,0,-z_piv]) children();
module on_strut() { // starre Bewegung von 0-Grad-Lage in Lage a
  translate([catch_x(a),0,z_catch]) rotate([0,strut_beta(0)-strut_beta(a),0]) translate([-catch_x(0),0,-z_catch]) children(); }

wood="BurlyWood"; steel="SlateGray"; bolt="Silver"; rub="DimGray"; padc=[.15,.15,.17];

module bench() {
  comp("corpus_bottom","corpus","static",rho_ply,[0,0,-150],wood) corpus_bottom();
  comp("corpus_webs","corpus","static",rho_ply,[0,0,0],"Tan") corpus_webs();
  comp("corpus_panels","corpus","static",rho_ply,[0,0,0],wood) corpus_panels();
  if (!is_slim) comp("corpus_stiles","corpus","static",rho_ply,[0,0,0],"Tan") corpus_stiles();
  if (storage_variant=="dual_side_drawers") comp("corpus_bulkheads","corpus","static",rho_ply,[0,0,0],"Tan") corpus_bulkheads();
  comp("corpus_top","corpus","static",rho_ply,[0,0,150],wood) corpus_top();
  comp("corpus_fast_top","corpus","static",rho_steel,[0,0,190],bolt) corpus_fast(0);
  comp("corpus_fast_bottom","corpus","static",rho_steel,[0,0,-190],bolt) corpus_fast(1);
  comp("corpus_fast_ends","corpus","static",rho_steel,[0,0,0],bolt) corpus_fast(2);
  if (!is_slim || storage_variant!="dual_side_drawers") comp("st_mats","storage_insert","static",rho_rubber,[0,0,-60],rub) st_mats();
  if (!is_slim && storage_variant!="dual_side_drawers") comp("st_lips","storage_insert","static",rho_rubber,[0,0,-60],"Black") st_lips();
  if (storage_variant=="open_bays_dividers") comp("st_dividers","storage_insert","static",rho_ply,[0,0,-30],"Peru") st_dividers();
  if (storage_variant!="open_bays_dividers") {
    comp("st_drawers","storage_insert","static",rho_ply,[0,0,0],"Peru") st_drawers();
    comp("st_slides","storage_insert","static",2500,[0,0,0],steel) st_slides(); }
  if (plate_cap>0) comp("eq_plates","equipment","static",0,[0,0,0],"DarkSlateGray") eq_plates();
  if (bars_ok) comp("eq_bars","equipment","static",0,[0,0,0],"Gainsboro") eq_bars();
  if (mobility_variant!="under_casters_50") comp("mob_feet","mobility","static",rho_rubber,[0,0,-230],"Black") mob_feet();
  if (is_narrow) comp("mob_traverses","mobility","static",rho_steel,[0,0,-190],steel) mob_traverses();
  if (mobility_variant=="tip_and_roll") comp("mob_rollers","mobility","static",2000,[0,0,-190],"OrangeRed") mob_rollers();
  if (mobility_variant=="workbench_casters") comp("mob_lift_casters","mobility","static",4500,[0,0,-190],"OrangeRed") mob_lift_casters();
  if (mobility_variant=="under_casters_50") comp("mob_casters","mobility","static",4500,[0,0,-230],"OrangeRed") mob_casters();
  comp("mob_handle","mobility","static",rho_steel,[0,0,0],"OrangeRed") mob_handle();
  comp("mob_fast","mobility","static",rho_steel,[0,0,0],bolt) mob_fast();
  comp("fr_rails","bench_frame","static",rho_steel,[0,0,300],"SteelBlue") fr_rails();
  if (!is_slim) comp("fr_anchors","bench_frame","static",rho_steel,[0,0,240],steel) fr_anchors();
  comp("fr_carriers","bench_frame","static",rho_steel,[0,0,370],steel) fr_carriers();
  if (has_post) comp("fr_posts","bench_frame","static",rho_steel,[0,0,60],"SteelBlue") fr_posts();
  comp("fr_brackets","bench_frame","static",rho_steel,[0,0,300],"Goldenrod") fr_brackets();
  comp("fr_buffers","bench_frame","static",rho_rubber,[0,0,340],"Black") fr_buffers();
  comp("fr_fast_anchor","bench_frame","static",rho_steel,[0,0,240],bolt) fr_fast_anchor();
  comp("fr_fast","bench_frame","static",rho_steel,[0,0,300],bolt) fr_fast();
  comp("la_bars","ladder_mech","static",rho_steel,[0,0,240],"Goldenrod") la_bars();
  if (!pin_ladder) comp("la_angles","ladder_mech","static",rho_steel,[0,0,210],steel) la_angles();
  comp("la_fast","ladder_mech","static",rho_steel,[0,0,225],bolt) la_fast();
  on_strut() { comp("sr_arms","ladder_mech","strut",rho_steel,[0,0,430],"Crimson") sr_arms();
    comp("sr_pin","ladder_mech","strut",rho_steel,[0,0,430],bolt) sr_pin(); }
  on_back() { comp("bk_spars","backrest","back",rho_steel,[0,0,520],"CadetBlue") bk_spars();
    comp("bk_cross","backrest","back",rho_steel,[0,0,590],steel) bk_cross();
    comp("bk_fast","backrest","back",rho_steel,[0,0,555],bolt) bk_fast();
    if (show_pads) comp("pad_back","pads","back",rho_pad,[0,0,680],padc) pad_back(); }
  if (show_pads) comp("pad_seat","pads","static",rho_pad,[0,0,680],padc) pad_seat();
}

module params() { // Rohwerte fuer Python (P|name|wert)
  for (p=[["m_user",m_user],["m_barbell",m_barbell],["k_dyn",k_dyn],["SF_yield",SF_yield],["g",g],
    ["H_total",H_total],["W_max",W_max],["W_target",W_target],["L_total",L_total],["h_pad",h_pad],["h_mech_flat",h_mech_flat],
    ["t_top",t_top],["t_bot",t_bot],["t_mat",t_mat],["h_base",h_base],["h_storage_int",h_storage_int],["pad_gap",pad_gap],["pad_w",pad_w],
    ["x_piv",x_piv],["z_piv",z_piv],["r_strut",r_strut],["l_strut",l_strut],["z_catch",z_catch],["back_angles",back_angles],["angle_max",angle_max],
    ["notch_x",notch_x],["y_lad",y_lad],["y_pin",y_pin],["pin_t",pin_t],["rung_x",rung_x],["y_arm",y_arm],["y_spar",y_spar],["y_rail",y_rail],["y_web_i",y_web_i],["rail_x1",rail_x1],
    ["rail",[rail_w,rail_h,rail_t]],["spar",[spar_w,spar_h,spar_t]],["arm",[arm_w,arm_t]],["lad",[lad_h,lad_t]],["z_lad_top",z_lad_top],
    ["cross",[w_cross,t_cross]],["carrier",[w_carrier,t_carrier]],["lad_sink",lad_sink],["d_catch",d_catch],["d_rung",d_rung],["pin_ladder",pin_ladder],
    ["back_cross_x",back_cross_x],["corpus",[corpus_x0,corpus_x1,corpus_w]],["cant_len",cant_len],["has_post",has_post],["x_post",x_post],["seat_carr_x",seat_carr_x],["x_seat",x_seat],
    ["foot_x",mobility_variant=="under_casters_50"?caster_x:foot_x],["foot_y",mobility_variant=="under_casters_50"?caster_y:foot_y],["foot_d",foot_d],
    ["x_axle",x_axle],["wheel_d",wheel_d],["wheel_gap",wheel_gap],["is_narrow",is_narrow],
    ["handle",has_post?[x_post,z_handle_post]:[corpus_x1+30,z_grip]],
    ["fy_S235",fy_S235],["fy_pin",fy_pin],["fy_88",fy_88],["fm_ply",fm_ply],["kmod_ply",kmod_ply],["stop",[stop_r,stop_a0,stop_overtravel]],
    ["n_anchor",is_slim?len(slim_anchor_x):len(anchor)],["is_slim",is_slim],["windows",windows],["plate_d",plate_d],["plate_n",plate_n],["plate_m",plate_m],["plate_cap",plate_cap],["plates_fit",fits],["bar_n",bar_n],["bar_m",bar_m],["bars_ok",bars_ok]
    ]) echo(str("P|",p[0],"|",p[1]));
}
params();

if (export_part=="ladder_2d") ladder2d();
else if (section_view) difference() { bench(); translate([-200,-1000+section_y-0,-100]) cube([1800,1000,1500]); }
else bench();
