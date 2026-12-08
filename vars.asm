; PixelAnt - variables

frame_flag      !byte 0
frame_count     !byte 0
joy             !byte 0
joy_new         !byte 0
key             !byte 0
text_col        !byte 0
sp_col          !byte 0
frame_w         !byte 0
frame_h         !byte 0
music_on        !byte 1
tune_tick       !byte 0
tune_pos        !byte 0
sfx_left        !byte 0
sfx_hi          !byte 0
sfx_slide       !byte 0
sfx_gate        !byte 0

; the game
level           !byte 0
level_cur       !byte 0
start_level     !byte 0
maxdone         !byte 0
level_name      !fill NAME_LEN + 1, 0
ncols           !byte 0
nslots          !byte 0
lv_flags        !byte 0
key_cell        !byte 0
tip             !byte 0
cursor          !byte 0
undo_left       !byte 0
undo_saved      !byte 0
q_head          !byte 0
q_tail          !byte 0
instant         !byte 0
fast            !byte 0
spade_cell      !byte 0
pw_len          !byte 0
pw_text         !fill 5, 0
gal_index       !byte 0
title_x         !byte 0
sol_pos         !byte 0

; the rules' state, saved for undo as one block
sim_state
slotc           !fill SLOTS, 0
slotn           !fill SLOTS, 0
colh            !fill MAX_COLS, 0
tbox            !fill MAX_COLS * MAX_HEIGHT, 0
blocks          !byte 0
spade_left      !byte 0
lock_col        !byte 0
sim_state_end

vslotc          !fill SLOTS, 0
vslotn          !fill SLOTS, 0
progress        !byte 0
st_slot         !byte 0
st_from         !byte 0
ff_col          !byte 0
ff_row          !byte 0
flood_save      !byte 0
flood_cur       !byte 0
flood_sp        !byte 0

; ants
a_state         !fill MAXV, 0
a_xl            !fill MAXV, 0
a_xh            !fill MAXV, 0
a_y             !fill MAXV, 0
a_txl           !fill MAXV, 0
a_txh           !fill MAXV, 0
a_ty            !fill MAXV, 0
a_q             !fill MAXV, 0
ant_speed       !byte 0
ant_rate        !byte 0
ant_x           !byte 0
disp_timer      !byte 0

; the multiplexer: virtual sprites, the sorted order, two display lists
v_y             !fill MAXV, 0
v_xl            !fill MAXV, 0
v_xh            !fill MAXV, 0
v_col           !fill MAXV, 0
v_ptr           !fill MAXV, 0
m_sort          !fill MAXV, 0
m_hwend         !fill 8, 0
m_count         !byte 0
m_left          !byte 0
m_next          !byte 0
mux_ready       !byte 0
mux_front       !byte 0
mux_back        !byte MAXV
d_count         !byte 0, 0
d_trig          !fill MAXV * 2, 0
d_y             !fill MAXV * 2, 0
d_xl            !fill MAXV * 2, 0
d_xh            !fill MAXV * 2, 0
d_col           !fill MAXV * 2, 0
d_ptr           !fill MAXV * 2, 0
d_hw            !fill MAXV * 2, 0
d_hw2           !fill MAXV * 2, 0
