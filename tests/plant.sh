#!/bin/sh
# hvopl3 -- A new FM synth modeled on the Yamaha OPL3, with accelerated paths for Hira-V
# Copyright (C) 2026 Kevin H. Patterson
# SPDX-License-Identifier: BSD-3-Clause (see LICENSE.txt)
# Hira-V: https://hira-v.com
#
# plant.sh: proves t_ext can fail. Each planted error compiled directly (no make: macOS make's 1 s
# timestamps once gave a false green here) from a copy; every one must be caught.
#
cd "$(dirname "$0")/.."; T=$(mktemp -d); bad=0
try() { # name, sed expression
  sed "$2" src/hvopl3.cpp > $T/h.cpp
  if cmp -s $T/h.cpp src/hvopl3.cpp; then echo "NOT APPLIED: $1"; bad=1; return; fi
  cp src/hvopl3_tables.inc $T/
  c++ -std=gnu++20 -O1 -w -Isrc tests/t_ext.cpp $T/h.cpp -I$T -o $T/t || { echo "NO BUILD: $1"; bad=1; return; }
  if $T/t >$T/out 2>&1; then echo "MISSED: $1"; bad=1; else echo "caught: $1 ($(tail -1 $T/out); $(grep -m1 FAIL $T/out | cut -c1-70))"; fi
}
try "pan swapped" 's/const uint32_t pl = law ? PAN_L\[c.pan\[ch\]\] : 32768, pr = law ? PAN_R\[c.pan\[ch\]\] : 32768;/const uint32_t pl = law ? PAN_R[c.pan[ch]] : 32768, pr = law ? PAN_L[c.pan[ch]] : 32768;/'
try "4-op bits from the first channel" 's/const uint32_t oc = c.kind\[ch\] == K_4OP ? ch + 3 : ch;/const uint32_t oc = ch;/'
try "no clip" 's/const bool clip = !(c.flags \& NO_CLIP);/const bool clip = false;/'
try "gain one step off" 's/const uint32_t g = GAIN\[c.gain\[ch\] + 32\];/const uint32_t g = GAIN[c.gain[ch] + 33 > 64 ? 64 : c.gain[ch] + 33];/'
try "silent chip reports sound" 's/uint32_t res = 0, off = 0;/uint32_t res = 1, off = 0;/'
try "silent drums leak" 's/const int32_t hh = ah >= QUIET ? 0 : op_out/const int32_t hh = op_out/'
try "HQ drums not taken" 's/if (c.flags \& (HQ_PHASE | HQ_ENVELOPE)) k_rhythm_hq(c, at, row + done, row8 + done, seg);/if (0) k_rhythm_hq(c, at, row + done, row8 + done, seg);/'
try "HQ hi-hat out of the mix" 's/const float v7 = read(14, hihat_index(r)) \* gain_of(g\[0\]) + read(15, snare_index(r)) \* gain_of(g\[1\]);/const float v7 = read(15, snare_index(r)) * gain_of(g[1]);/'
try "HQ gain does not ramp" 's/for (uint32_t j = 0; j < 4; ++j) g\[j\].d += 1.0f;//'
try "HQ line redrawn at every segment" 's/if (next != c.hq_tick\[i\] || c.att\[i\] != c.hq_att\[i\]) {/if (true) {/'
# the mix (t_ext's t_mix holds it to its definition, computed there in 64 bits)
try "mix: the fast path past its bound" 's/return c.mix_bound == 1 || mix_bound(c, o.rev, o.cho, mask);/return true;/'
try "mix: the slow path without its high parts" 's/int32_t l = c.mix_hi\[0\]\[j\] + ((c.acc_l\[j\] + 2048) >> 12), r = c.mix_hi\[1\]\[j\] + ((c.acc_r\[j\] + 2048) >> 12);/int32_t l = (c.acc_l[j] + 2048) >> 12, r = (c.acc_r[j] + 2048) >> 12;/'
try "mix: the slow path's Q14 split" 's/return (hi >> 2) + ((((hi \& 3) << 12) + lo + 8192) >> 14);/return (hi >> 2) + ((lo + 8192) >> 14);/'
try "mix: buses rounded from Q12" 's/b\[2 \* j\] += (bl\[j\] + 8192) >> 14; b\[2 \* j + 1\] += (br\[j\] + 8192) >> 14;/b[2 * j] += (bl[j] + 2048) >> 12; b[2 * j + 1] += (br[j] + 2048) >> 12;/'
try "mix: dry not rounded" 's/int32_t l = (c.acc_l\[j\] + 2048) >> 12, r = (c.acc_r\[j\] + 2048) >> 12;/int32_t l = c.acc_l[j] >> 12, r = c.acc_r[j] >> 12;/'
try "mix: the cached bound never cleared" 's/#define HV_MIX_STALE(c) ((c).mix_bound = 0)/#define HV_MIX_STALE(c) ((void)0)/'
try "mix: combined send not rounded" 's/return (c \* q + 512) >> 10; }/return (c * q) >> 10; }/'
try "mix: a send not scaled" 's/if (o.rev \&\& c.rev_q\[ch\]) bus_sum(c, 0, bus, row, send_coef(cl, c.rev_q\[ch\]), send_coef(cr, c.rev_q\[ch\]), n);/if (o.rev \&\& c.rev_q[ch]) bus_sum(c, 0, bus, row, cl, cr, n);/'
# render_split (t_ext's t_split holds each output to its definition)
try "split: everything to the first output" 's/if (norder == 1 \&\& order\[0\] == 0) return render(c, outs\[0\], frames);/if (true) return render(c, outs[0], frames);/'
try "split: not telescoped (no pre-subtraction)" 's/split_emit(c, outs\[order\[live\[i + 1\]\]\], o0, off, bus, n, fast, -1)/(void)0/'
try "split: no clip correction" 's/else if (clip) split_clip(/else if (false) split_clip(/'
try "split: the clip's correction from the fast sums" 's/const int32_t l = (fast ? 0 : c.mix_hi\[0\]\[j\]) + /const int32_t l = /'
try "split: a bus without its own output dropped" 's/if (!b) b = k ? first.cho : first.rev;/if (!b) continue;/'
try "split: the slow path's high parts left out" 's/dry\[2 \* j\] += sign \* (c.mix_hi\[0\]\[j\] + ((c.acc_l\[j\] + 2048) >> 12));/dry[2 * j] += sign * ((c.acc_l[j] + 2048) >> 12);/'
try "split: the slow buses rounded as fast" 's/b\[2 \* j\] += sign \* slow_q14(hl\[j\], bl\[j\]);/b[2 * j] += sign * ((bl[j] + 8192) >> 14);/'
try "split: outputs in the channels' order" 's/while (x < norder \&\& order\[x\] < g) ++x;/while (x < norder \&\& order[x] != g) ++x;/'
try "split: outputs not cleared" 's/for (uint32_t g = 1; g < nout; ++g) if (!outs\[g\].add_dry) memset/for (uint32_t g = 1; g < nout; ++g) if (false) memset/'
try "split: the kept rhythm row lost" 's/mix_in(c, o0, grp\[7\] == g ? 7 : 8, c.mono\[1\], n, bus, fast);/(void)0;/'
try "split: the kept rhythm row as the other channel" 's/mix_in(c, o0, grp\[7\] == g ? 7 : 8, c.mono\[1\]/mix_in(c, o0, grp[7] == g ? 8 : 7, c.mono[1]/'
try "split: the kept rhythm row where other voices write" 's/int16_t \*r7 = first7 ? c.mono\[0\] : c.mono\[1\], \*r8 = first7 ? c.mono\[1\] : c.mono\[0\];/int16_t *r7 = c.mono[0], *r8 = c.mono[1];/'
try "split: the rhythm pair by channel 7's route alone" 's/if (rhy \&\& (grp\[7\] == g || grp\[8\] == g)) {/if (rhy \&\& grp[7] == g) {/'
# the version
try "version: the library's number not the header's" 's/uint32_t version() { return HVOPL3_VERSION_NUMBER; }/uint32_t version() { return HVOPL3_VERSION_NUMBER + 1; }/'
try "inaudible: 6 dB early" 's/if (uint32_t(c.env\[i\]) + c.base\[i\] < (QUIET >> 2)) return false;/if (uint32_t(c.env[i]) + c.base[i] < (QUIET >> 2) - 64) return false;/'
try "inaudible: a voice not in its release" 's/if (c.keyed\[i\] || c.state\[i\] != RELEASE || (c.key_dirty/if ((c.key_dirty/'
rm -rf $T; exit $bad
