"""Writes the playbook into data/seed_catalog.json. Run: python tools/build_playbook.py

Offense: 20 each of Run, Short Pass, Long Pass and Play Action.
Defense: 20 each of Man, Zone, Blitz and Run Stop.
Route points are [yards right of where the man lines up, yards past the line].
WR1 lines up left, so his inside is +x. WR2 and the tight end line up right, inside is -x.
Ids already in saved gameplans must not change.
"""
import json, pathlib
PATH = pathlib.Path(__file__).parent.parent / "godot/GridironClassic/data/seed_catalog.json"
I, SI, WI, GL = "I Form Pro", "Strong I", "Weak I", "Goal Line Heavy"
ACE, DBL, BUN, PIS = "Singleback Ace", "Singleback Doubles", "Singleback Bunch", "Pistol"
GD, GS, GT, GB, GE = "Shotgun Doubles", "Shotgun Spread", "Shotgun Trips", "Shotgun Bunch", "Shotgun Empty"

# id, name, formation, scheme, aim (yards right of the ball), suggested
# Schemes: inside, fb (fullback carries), toss, stretch, counter, draw, keep (quarterback carries)
RUN = [
    ("play_hb_blast", "HB Blast", I, "inside", 1, 1), ("play_fb_dive", "FB Dive", I, "fb", -.5, 1),
    ("play_hb_dive_wk", "HB Dive Weak", ACE, "inside", -2.6, 0), ("play_hb_slam", "HB Slam", SI, "inside", 2.8, 0),
    ("play_hb_toss", "HB Toss", SI, "toss", 8, 1), ("play_hb_counter", "HB Counter", ACE, "counter", 3, 0),
    ("play_hb_pitch", "Strong Toss", I, "toss", -9, 0), ("play_qb_draw", "HB Inside Zone", GD, "inside", -1, 1),
    ("play_hb_iso", "HB Iso", WI, "inside", -1.2, 0), ("play_power_o", "Power O", I, "inside", 3.2, 1),
    ("play_hb_stretch", "HB Stretch", SI, "stretch", 8, 0), ("play_outside_zone", "Outside Zone", WI, "stretch", -8, 0),
    ("play_off_tackle", "HB Off Tackle", SI, "inside", 5, 0), ("play_hb_trap", "HB Trap", WI, "counter", 1, 0),
    ("play_hb_draw", "HB Draw", GS, "draw", 0, 0), ("play_qb_draw_keep", "QB Draw", GE, "keep", 0, 0),
    ("play_qb_sneak", "QB Sneak", GL, "keep", .8, 0), ("play_qb_power", "QB Power", PIS, "keep", 3.2, 0),
    ("play_duo", "Duo", PIS, "inside", .8, 0), ("play_hb_sweep", "HB Sweep", PIS, "stretch", 9, 0),
]
# id, name, formation, first read, routes, suggested
SHORT = [
    ("play_double_slants", "Double Slants", GS, "WR1", dict(WR1=[[0, 4], [11, 13]], WR2=[[0, 4], [-11, 13]], TE=[[0, 8], [6, 8]], FB=[[1, 3], [7, 8]], HB=[[5, 2], [9, 6]]), 1),
    ("play_stick", "TE Stick", GT, "TE", dict(TE=[[0, 7], [3, 7]], WR1=[[0, 4], [9, 11]], WR2=[[0, 16]], FB=[[5, 2], [11, 4]], HB=[[-5, 3]]), 0),
    ("play_spot", "Bunch Spot", GB, "WR2", dict(WR2=[[0, 4], [-6, 6]], TE=[[0, 9], [7, 17]], FB=[[5, 2], [11, 3]], WR1=[[0, 14]], HB=[[-6, 2], [-10, 5]]), 0),
    ("play_fl_drag", "FL Drag", ACE, "WR2", dict(WR2=[[0, 3], [-16, 5]], WR1=[[0, 15]], TE=[[0, 9], [7, 13]], HB=[[5, 3]]), 1),
    ("play_motion_shallow", "Motion Y Shallow", GS, "TE", dict(TE=[[-14, 4]], WR1=[[0, 12], [6, 18]], WR2=[[0, 8], [-6, 8]], FB=[[0, 6], [5, 7]], HB=[[6, 4]]), 0),
    ("play_smash", "Smash", I, "TE", dict(WR1=[[0, 6]], TE=[[0, 10], [8, 17]], WR2=[[0, 6]], HB=[[-5, 4]]), 0),
    ("play_curl_flats", "Curl Flats", ACE, "WR1", dict(WR1=[[0, 10], [2, 8]], WR2=[[0, 10], [-2, 8]], TE=[[8, 3]], HB=[[-7, 3]]), 0),
    ("play_quick_out", "Quick Outs", GT, "WR1", dict(WR1=[[0, 5], [-7, 5]], WR2=[[0, 5], [7, 5]], TE=[[0, 11]], FB=[[0, 6], [5, 6]], HB=[[4, 3]]), 1),
    ("play_slant_flat", "Slant Flat", DBL, "WR2", dict(WR2=[[0, 3], [-10, 11]], TE=[[7, 3]], WR1=[[0, 3], [10, 11]], FB=[[-4, 3]], HB=[[3, 4]]), 0),
    ("play_mesh", "Mesh", GD, "TE", dict(TE=[[-2, 4], [-16, 5]], FB=[[2, 5], [19, 6]], WR1=[[0, 11], [9, 20]], WR2=[[0, 9], [-2, 8]], HB=[[-6, 3], [-9, 14]]), 1),
    ("play_shallow_cross", "Shallow Cross", GD, "WR1", dict(WR1=[[2, 3], [24, 6]], TE=[[0, 11], [-9, 11]], WR2=[[0, 18]], FB=[[0, 9], [-5, 15]], HB=[[6, 3]]), 0),
    ("play_all_hitch", "All Hitch", GS, "WR2", dict(WR1=[[0, 7], [1, 6]], WR2=[[0, 7], [-1, 6]], TE=[[0, 7], [-1, 6]], FB=[[0, 7], [1, 6]], HB=[[4, 3]]), 0),
    ("play_snag", "Snag", GB, "FB", dict(FB=[[1, 5], [4, 6]], TE=[[0, 10], [8, 18]], WR2=[[6, 2], [9, 3]], WR1=[[0, 5], [12, 13]], HB=[[-6, 3]]), 0),
    ("play_levels", "Levels", GD, "FB", dict(WR1=[[0, 5], [18, 6]], FB=[[0, 12], [16, 13]], WR2=[[0, 18]], TE=[[0, 6], [5, 6]], HB=[[-6, 3]]), 0),
    ("play_drive", "Drive", DBL, "WR2", dict(WR2=[[-2, 3], [-22, 5]], TE=[[0, 10], [-12, 11]], WR1=[[0, 12], [-3, 11]], FB=[[0, 16]], HB=[[6, 3]]), 0),
    ("play_texas", "HB Texas", SI, "HB", dict(HB=[[5, 2], [-2, 10]], TE=[[0, 12], [5, 20]], WR1=[[0, 8], [6, 8]], WR2=[[0, 20]]), 0),
    ("play_bubble", "Bubble Screen", GT, "FB", dict(FB=[[3, -1.5], [8, -.5], [9, 8]], TE=[[2, 4], [2, 9]], WR2=[[-2, 4], [-2, 9]], WR1=[[0, 4], [8, 10]], HB=[[-4, 2]]), 0),
    ("play_spacing", "Spacing", GE, "TE", dict(TE=[[-4, 5]], FB=[[-1, 5]], HB=[[2, 5]], WR1=[[2, 5]], WR2=[[-1, 7]]), 0),
    ("play_whip", "Whip Unders", GD, "FB", dict(FB=[[4, 5], [-3, 6]], TE=[[-4, 5], [3, 6]], WR1=[[0, 13], [8, 13]], WR2=[[0, 18]], HB=[[5, 3]]), 0),
    ("play_drags", "Double Drags", BUN, "WR1", dict(WR1=[[2, 3], [22, 5]], WR2=[[-2, 5], [-22, 7]], TE=[[0, 13]], FB=[[2, 7], [8, 12]], HB=[[-6, 3]]), 0),
]
LONG = [
    ("play_hail_mary", "Hail Mary", GT, "WR1", dict(WR1=[[0, 32], [2, 50]], WR2=[[0, 32], [-2, 50]], TE=[[-2, 28], [-2, 48]], FB=[[0, 24], [-4, 44]], HB=[[4, 8]]), 0),
    ("play_seam_678", "Seam 678", GS, "TE", dict(WR1=[[0, 12], [6, 24]], WR2=[[0, 26]], TE=[[-1, 14], [2, 26]], FB=[[1, 8], [1, 20]], HB=[[5, 4]]), 1),
    ("play_te_corner", "TE Corner", ACE, "TE", dict(WR1=[[0, 12], [-6, 22]], WR2=[[0, 14], [-1, 13]], TE=[[0, 10], [9, 20]], HB=[[-4, 3]]), 0),
    ("play_hb_angle", "HB Angle", GT, "HB", dict(HB=[[-5, 3], [6, 12]], WR1=[[0, 20]], WR2=[[0, 14], [-8, 20]], TE=[[0, 8], [6, 8]], FB=[[0, 18]]), 1),
    ("play_double_hitch", "Double Hitch", BUN, "WR1", dict(WR1=[[0, 14], [3, 12]], WR2=[[0, 14], [3, 12]], TE=[[0, 18], [8, 24]], HB=[[-6, 5]]), 0),
    ("play_slot_in_drag", "Slot In Drag", BUN, "WR2", dict(WR1=[[0, 3], [15, 5]], WR2=[[0, 9], [-12, 10]], TE=[[0, 12], [6, 18]], HB=[[5, 5]]), 0),
    ("play_four_verts", "Four Verticals", GS, "TE", dict(WR1=[[0, 28], [0, 45]], WR2=[[0, 28], [0, 45]], TE=[[-2, 26], [-2, 44]], FB=[[2, 26], [2, 44]], HB=[[-4, 5]]), 1),
    ("play_deep_attack", "Deep Attack", I, "WR1", dict(WR1=[[0, 10], [10, 24]], WR2=[[0, 22]], TE=[[0, 6], [8, 6]], HB=[[-4, 3]]), 0),
    ("play_dagger", "Dagger", GD, "WR1", dict(WR1=[[0, 15], [15, 15]], FB=[[2, 14], [3, 34]], WR2=[[0, 16], [2, 14]], TE=[[-3, 5], [-14, 6]], HB=[[5, 3]]), 1),
    ("play_mills", "Mills", DBL, "WR1", dict(WR1=[[0, 13], [10, 30]], FB=[[0, 11], [14, 12]], WR2=[[0, 13], [-2, 12]], TE=[[6, 4]], HB=[[-5, 3]]), 0),
    ("play_post_wheel", "Post Wheel", GD, "FB", dict(WR1=[[0, 12], [9, 26]], FB=[[-6, 4], [-7, 30]], WR2=[[0, 14], [-9, 14]], TE=[[0, 7], [-3, 7]], HB=[[5, 3]]), 0),
    ("play_sail", "Sail", GT, "TE", dict(WR2=[[0, 30]], TE=[[0, 13], [9, 18]], FB=[[5, 3], [12, 4]], WR1=[[0, 10], [12, 20]], HB=[[-4, 3]]), 0),
    ("play_scissors", "Scissors", GB, "TE", dict(TE=[[0, 11], [10, 24]], WR2=[[0, 11], [-9, 26]], FB=[[5, 3]], WR1=[[0, 12], [10, 12]], HB=[[-5, 3]]), 0),
    ("play_double_post", "Double Post", GS, "FB", dict(FB=[[0, 10], [7, 24]], WR1=[[0, 14], [10, 32]], WR2=[[0, 12], [-2, 11]], TE=[[0, 6], [5, 6]], HB=[[5, 3]]), 0),
    ("play_comebacks", "Deep Comebacks", DBL, "WR2", dict(WR1=[[0, 17], [-4, 14]], WR2=[[0, 17], [4, 14]], TE=[[0, 24]], FB=[[2, 8], [10, 9]], HB=[[4, 3]]), 0),
    ("play_switch_verts", "Switch Verticals", BUN, "WR2", dict(WR2=[[-4, 8], [-5, 34]], TE=[[4, 8], [6, 34]], FB=[[0, 6], [-1, 6]], WR1=[[0, 30]], HB=[[-4, 3]]), 0),
    ("play_deep_dig", "Deep Dig", ACE, "WR2", dict(WR2=[[0, 15], [-18, 15]], WR1=[[0, 13], [9, 30]], TE=[[0, 5], [6, 6]], HB=[[-5, 3]]), 0),
    ("play_corner_strike", "Corner Strike", GB, "TE", dict(TE=[[0, 12], [10, 22]], WR2=[[0, 7], [-1, 6]], FB=[[-2, 12], [-4, 26]], WR1=[[0, 14], [8, 14]], HB=[[-5, 3]]), 0),
    ("play_sluggo", "Sluggo Seam", GS, "WR1", dict(WR1=[[0, 4], [4, 8], [4, 34]], WR2=[[0, 4], [-4, 8], [-4, 34]], TE=[[0, 9], [-1, 8]], FB=[[1, 24]], HB=[[4, 3]]), 0),
    ("play_smash_divide", "Smash Divide", GE, "HB", dict(HB=[[0, 10], [-6, 22]], WR1=[[0, 6], [1, 5]], FB=[[0, 10], [4, 22]], WR2=[[0, 6], [-1, 5]], TE=[[-3, 12], [-5, 28]]), 0),
]
PA = [
    ("play_pa_crossers", "PA Crossers", ACE, "WR1", dict(WR1=[[0, 8], [16, 20]], WR2=[[0, 16], [-1, 15]], TE=[[0, 6], [-14, 12]], HB=[[1, 3]]), 1),
    ("play_pa_te_drag", "PA TE Drag", I, "TE", dict(TE=[[0, 5], [-14, 10]], WR1=[[0, 22]], WR2=[[0, 10], [7, 15]], HB=[[5, 2]]), 0),
    ("play_pa_te_corner", "PA TE Corner", SI, "TE", dict(TE=[[0, 9], [10, 19]], WR1=[[0, 22]], WR2=[[-8, 12]], HB=[[2, 2]]), 0),
    ("play_pa_all_go", "PA All Go", I, "WR1", dict(WR1=[[0, 28], [0, 45]], WR2=[[0, 28], [0, 45]], TE=[[0, 24], [0, 42]], HB=[[-4, 2]]), 0),
    ("play_pa_boot", "PA Boot Over", SI, "WR2", dict(WR1=[[0, 6], [14, 12]], WR2=[[0, 12], [-14, 20]], TE=[[8, 4]], HB=[[-3, 2]]), 1),
    ("play_pa_post", "PA Deep Post", ACE, "WR1", dict(WR1=[[0, 12], [10, 26]], WR2=[[0, 8], [-8, 8]], TE=[[0, 18]], HB=[[4, 3]]), 0),
    ("play_pa_power_o", "PA Power O", I, "TE", dict(TE=[[0, 7], [7, 14]], WR1=[[0, 13], [9, 26]], WR2=[[0, 14], [3, 12]], FB=[[6, 2], [10, 4]]), 1),
    ("play_pa_waggle", "PA Waggle", WI, "FB", dict(FB=[[-5, 1], [-11, 4]], TE=[[-3, 8], [-16, 12]], WR1=[[0, 15], [-3, 13]], WR2=[[0, 13], [-12, 26]]), 0),
    ("play_pa_yankee", "PA Yankee", I, "WR2", dict(WR1=[[0, 14], [12, 34]], WR2=[[0, 12], [-24, 18]], HB=[[4, 2]]), 0),
    ("play_pa_flood", "PA Stretch Flood", ACE, "TE", dict(WR2=[[0, 28]], TE=[[0, 11], [8, 14]], FB=[[3, 3], [18, 5]], WR1=[[0, 10], [14, 18]], HB=[[7, 2]]), 0),
    ("play_pa_deep_cross", "PA Deep Cross", DBL, "WR2", dict(WR2=[[0, 9], [-22, 18]], WR1=[[0, 30]], TE=[[0, 7], [5, 7]], FB=[[0, 12], [1, 11]], HB=[[4, 2]]), 0),
    ("play_pa_leak", "PA TE Leak", ACE, "TE", dict(TE=[[-4, 1], [-14, 8], [-16, 26]], WR1=[[0, 12], [14, 22]], WR2=[[0, 12], [-10, 24]], HB=[[5, 2]]), 0),
    ("play_pa_fb_flat", "PA FB Flat", SI, "FB", dict(FB=[[5, 2], [12, 4]], TE=[[0, 10], [7, 18]], WR1=[[0, 10], [10, 11]], WR2=[[0, 24]]), 0),
    ("play_pa_slants", "PA Slants", PIS, "WR1", dict(WR1=[[0, 3], [11, 11]], WR2=[[0, 3], [-11, 11]], TE=[[0, 16]], HB=[[2, 2]]), 0),
    ("play_pa_seam", "PA Read Seam", GD, "TE", dict(TE=[[-2, 12], [-2, 32]], FB=[[2, 12], [2, 32]], WR1=[[0, 10], [2, 8]], WR2=[[0, 10], [-2, 8]], HB=[[4, 2]]), 0),
    ("play_pa_scissors", "PA Scissors", DBL, "TE", dict(TE=[[0, 11], [8, 24]], WR2=[[0, 11], [-10, 26]], WR1=[[0, 14], [10, 14]], FB=[[3, 5], [12, 6]], HB=[[-3, 2]]), 0),
    ("play_pa_comebacks", "PA Comebacks", I, "WR1", dict(WR1=[[0, 17], [-4, 14]], WR2=[[0, 17], [4, 14]], TE=[[-2, 9], [-12, 10]], HB=[[3, 2]]), 0),
    ("play_pa_post_dig", "PA Post Dig", PIS, "WR2", dict(WR2=[[0, 14], [-17, 14]], WR1=[[0, 13], [9, 32]], TE=[[6, 4]], HB=[[-3, 2]]), 0),
    ("play_pa_wheel", "PA HB Wheel", WI, "HB", dict(HB=[[-7, 1], [-11, 8], [-11, 30]], WR1=[[0, 10], [14, 14]], WR2=[[0, 13], [-9, 26]], TE=[[0, 6], [4, 6]]), 0),
    ("play_pa_boot_slide", "PA Boot Slide", BUN, "FB", dict(FB=[[3, 2], [10, 4]], TE=[[0, 11], [7, 16]], WR2=[[0, 24]], WR1=[[0, 8], [22, 12]], HB=[[-3, 2]]), 0),
]
F43, FU, FS, F46, F34, NK, DM, GLD = "4-3 Over", "4-3 Under", "4-3 Stack", "4-6 Bear", "3-4 Odd", "Nickel 2-4-5", "Dime 4-1-6", "Goal Line"
N42, N33, D32, B34 = "Nickel 4-2-5", "Nickel 3-3-5", "Dime 3-2-6", "3-4 Bear"
# id, name, formation, coverage, blitzers, user defender, suggested, extras
MAN = [
    ("def_nickel_man", "Cover 2 Man", NK, "man", "", "LB2", 1), ("def_dime_man", "Man 2 Deep", DM, "man", "", "S1", 0),
    ("def_43_c1_robber", "Cover 1 Robber", F43, "robber", "", "S2", 1), ("def_43_c1_hole", "Cover 1 Hole", F43, "one", "", "LB2", 0),
    ("def_43_2man", "2 Man Under", F43, "man", "", "LB2", 0), ("def_u_c1", "Cover 1 Press", FU, "one", "", "LB1", 0),
    ("def_u_robber", "Under Robber", FU, "robber", "", "S2", 0), ("def_u_2man", "Under 2 Man", FU, "man", "", "LB2", 0),
    ("def_s_c1", "Stack Cover 1", FS, "one", "", "LB2", 0), ("def_s_spy", "Mike QB Spy", FS, "man", "", "LB2", 0, {"spy": "LB2"}),
    ("def_34_c1", "34 Cover 1", B34, "one", "", "LB2", 0), ("def_34_2man", "34 2 Man", F34, "man", "", "LB1", 0),
    ("def_34_robber", "34 Robber", F34, "robber", "", "S2", 0), ("def_n_c1", "Nickel Cover 1", N42, "one", "", "S1", 0),
    ("def_n_robber", "Nickel Robber", N33, "robber", "", "S2", 0), ("def_n_spy", "Nickel QB Spy", NK, "one", "", "LB2", 0, {"spy": "LB2"}),
    ("def_d_c1", "Dime Cover 1", D32, "one", "", "S1", 0), ("def_d_robber", "Dime Robber", DM, "robber", "", "S2", 0),
    ("def_d_spy", "Dime QB Spy", D32, "man", "", "LB2", 0, {"spy": "LB2"}), ("def_46_c1", "Bear Cover 1", F46, "one", "", "S2", 0),
]
ZONE = [
    ("def_43_cover2", "Cover 2 Zone", F43, "two", "", "LB2", 1), ("def_43_cover3", "Cover 3 Sky", F43, "three", "", "S1", 1),
    ("def_34_tampa2", "Tampa 2", F34, "tampa", "", "LB2", 0), ("def_nickel_c4", "Cover 4 Drop", N42, "four", "", "S2", 1),
    ("def_dime_prev", "Prevent Deep", D32, "prevent", "", "S2", 0), ("def_43_tampa2", "43 Tampa 2", F43, "tampa", "", "LB2", 0),
    ("def_43_quarters", "Quarters", F43, "four", "", "S1", 0), ("def_43_c6", "Cover 6", F43, "six", "", "S2", 0),
    ("def_u_c3", "Under Cover 3", FU, "three", "", "LB2", 0), ("def_u_c2", "Under Cover 2", FU, "two", "", "LB1", 0),
    ("def_s_c2", "Stack Cover 2", FS, "two", "", "LB2", 0), ("def_s_c4", "Stack Cover 4", FS, "four", "", "S1", 0),
    ("def_34_c3", "34 Cover 3 Cloud", F34, "three", "", "LB2", 0), ("def_34_c2", "34 Cover 2", B34, "two", "", "LB1", 0),
    ("def_34_c6", "34 Cover 6", F34, "six", "", "S1", 0), ("def_n_c2", "Nickel Cover 2", NK, "two", "", "LB2", 0),
    ("def_n_c3", "Nickel Cover 3", N33, "three", "", "LB3", 0), ("def_n_c6", "Nickel Cover 6", N42, "six", "", "S1", 0),
    ("def_d_c2", "Dime Cover 2", DM, "two", "", "LB2", 0), ("def_d_c4", "Dime Quarters", D32, "four", "", "S2", 0),
]
BLITZ = [
    ("def_43_blitz", "Sam Mike Blitz", F43, "man", "LB2 LB3", "LB2", 1), ("def_34_pinch", "Pinch Buck 0", B34, "zero", "LB1 LB2 LB3", "LB1", 0),
    ("def_nickel_fire", "Nickel Fire Zone", NK, "three", "LB3", "LB3", 1, {"drop": ["DL1"]}), ("def_gl_blitz", "Goal Line Blitz", GLD, "zero", "LB1 LB2 LB3", "LB2", 0),
    ("def_43_will", "Will Fire", F43, "one", "LB1", "LB1", 0), ("def_43_mike", "Mike Blitz", F43, "one", "LB2", "LB2", 0),
    ("def_43_double_fire", "Double Fire", FU, "zero", "LB1 LB3", "LB1", 0), ("def_u_fire_zone", "Fire Zone 3", FU, "three", "LB1", "LB1", 0, {"drop": ["DL4"]}),
    ("def_s_cross", "LB Cross Fire", FS, "one", "LB1 LB2", "LB1", 0), ("def_s_free", "Free Fire", FS, "zero", "S1 LB2", "S1", 0),
    ("def_34_ola", "Sting Pinch", F34, "one", "LB1", "LB1", 0), ("def_34_zone", "34 Zone Blitz", F34, "three", "LB1 LB3", "LB1", 0, {"drop": ["DL4"]}),
    ("def_34_will_sam", "Will Sam 1", F34, "one", "LB1 LB3", "LB3", 0), ("def_n_dbl_mug", "Double A Gap", N42, "zero", "LB1 LB2", "LB2", 0),
    ("def_n_cat", "Corner Cat", N33, "robber", "CB2", "CB2", 0), ("def_n_ss", "Strong Safety Blitz", N42, "one", "S2", "S2", 0),
    ("def_d_overload", "Dime Overload", D32, "zero", "LB2 LB3", "LB3", 0), ("def_d_fire", "Dime Fire Zone", DM, "three", "LB2", "LB2", 0, {"drop": ["DL1"]}),
    ("def_46_bear", "46 Bear Blitz", F46, "zero", "LB1 LB2 S2", "LB2", 0), ("def_46_edge", "Bear Edge Heat", F46, "one", "S2", "S2", 0),
]
STOP = [
    ("def_gl_man", "Goal Line Stuff", GLD, "man", "", "LB2", 1), ("def_gl_plug", "Goal Line Plug", GLD, "one", "LB2", "LB2", 0),
    ("def_gl_edge", "Goal Line Edge", GLD, "one", "LB1 LB3", "LB1", 0), ("def_gl_zone", "Goal Line Zone", GLD, "two", "", "LB2", 0),
    ("def_46_plug", "Bear Run Fit", F46, "one", "", "LB2", 1), ("def_46_gaps", "Bear Gap Plug", F46, "one", "LB2", "LB2", 0),
    ("def_46_c3", "Bear Cover 3", F46, "three", "", "S2", 0), ("def_46_wall", "Bear Edge Wall", F46, "one", "LB1", "LB1", 0),
    ("def_43_run_fit", "43 Run Fit", F43, "one", "", "LB2", 0), ("def_43_gap", "Gap A Plug", F43, "one", "LB2", "LB2", 0),
    ("def_43_strong", "Run Commit Strong", F43, "one", "LB3", "LB3", 0), ("def_43_weak", "Run Commit Weak", F43, "one", "LB1", "LB1", 0),
    ("def_u_run", "Under Run Fit", FU, "one", "", "LB2", 0), ("def_u_c3_buzz", "Under C3 Buzz", FU, "three", "", "S2", 0),
    ("def_s_run", "Stack Run Fit", FS, "one", "", "LB1", 0), ("def_s_plug", "Stack Gap Plug", FS, "one", "LB2", "LB2", 0),
    ("def_34_run", "34 Two Gap", B34, "one", "", "LB2", 0), ("def_34_edge", "34 Edge Set", F34, "one", "LB1", "LB1", 0),
    ("def_34_c3_buzz", "34 C3 Buzz", F34, "three", "", "S2", 0), ("def_n_run", "Nickel Run Fit", N42, "one", "", "LB2", 0),
]


def build(old):
    plays = []
    for pid, name, form, scheme, aim, star in RUN:
        routes = {"WR1": [[0, 10]], "WR2": [[0, 10]]}
        man = {"fb": "FB", "keep": "QB"}.get(scheme, "HB")
        routes[man] = [[aim, 1], [aim * 1.4, 14]]
        if scheme == "counter": routes[man] = [[-2, -3], [aim, 2], [aim * 1.4, 14]]
        plays.append(dict(id=pid, formation=form, name=name, category="Run", shortTag="RUN", isSuggested=bool(star),
                          primaryTarget=man, scheme=scheme, aim=aim, routes=routes))
    for cat, book in (("Short Pass", SHORT), ("Long Pass", LONG), ("Play Action", PA)):
        for pid, name, form, first, routes, star in book:
            plays.append(dict(id=pid, formation=form, name=name, category=cat, shortTag="PASS", isSuggested=bool(star),
                              primaryTarget=first, routes=routes))
    clock = {"play_spike", "play_kneel"}
    plays += [p for p in old if p["category"] == "Special Teams" and p["id"] not in clock]
    for pid, name in (("play_spike", "Spike Ball"), ("play_kneel", "QB Kneel")):
        plays.append(dict(id=pid, formation="Clock Control", name=name, category="Special Teams", shortTag="ST",
                          isSuggested=False, primaryTarget="QB", routes={}))
    for kind, book in (("Man", MAN), ("Zone", ZONE), ("Blitz", BLITZ), ("Run Stop", STOP)):
        for pid, name, form, shell, rush, me, star, *more in book:
            plays.append(dict(id=pid, formation=form, name=name, category="Defense", callType=kind,
                              shortTag="BLITZ" if kind == "Blitz" else "DEF", isSuggested=bool(star), primaryTarget=me,
                              defRole=me, shell=shell, rush=rush.split(), routes={}, **(more[0] if more else {})))
    return plays


def main():
    raw = PATH.read_bytes().decode("utf-8")
    data = json.loads(raw)
    old = data["plays"]
    data["plays"] = build(old)
    ids = [p["id"] for p in data["plays"]]
    assert len(set(ids)) == len(ids), "duplicate id"
    names = [p["name"] for p in data["plays"]]
    assert len(set(names)) == len(names), "duplicate name"
    assert not {p["id"] for p in old} - set(ids), "a play disappeared"
    for book in (RUN, SHORT, LONG, PA, MAN, ZONE, BLITZ, STOP): assert len(book) == 20, (book[0][0], len(book))
    # Swap only the plays array, so the rest of the catalog keeps its formatting.
    start = raw.index("[", raw.index('"plays"'))
    _, end = json.JSONDecoder().raw_decode(raw[start:])
    lines = ",\n".join("    " + json.dumps(p, ensure_ascii=False) for p in data["plays"])
    text = "[\n" + lines + "\n  ]"
    if "\r\n" in raw: text = text.replace("\n", "\r\n")
    PATH.write_bytes((raw[:start] + text + raw[start + end:]).encode("utf-8"))
    print(len(ids), "plays")


if __name__ == "__main__":
    main()
