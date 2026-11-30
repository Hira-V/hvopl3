# Changelog

## 0.13.0 (2026-11-29)

- Parts out on their own: `drv::render_parts` (and `hvopl3_drv_render_parts`) renders the MIDI channels of
  a mask to outputs of their own, the rest to the main one; the outputs add up exactly to `render`'s
  (docs/DRIVER.md section 11). On the chip, `render_split` (and `hvopl3_render_split`): each channel to
  an output of its own choosing, the outputs adding up exactly to `render`'s.
- The chip's and the driver's samples are unchanged when they are not used. The driver is 0.6.0.

## 0.12.1 (2026-11-08)

- Documentation only: the README's section on `render_opl3`, prose wrapped at 100 columns, and
  this changelog. The code is unchanged from 0.12.0.

## 0.12.0 (2026-11-08)

- `render_opl3` (`tools/`, `make -C tools`): a Standard MIDI File through the MIDI driver to a WAV.
  It shares its host (`tools/render/`) and copies of Hira-V's UMP interface and MIDI file reader
  with [hvyxg](https://github.com/Hira-V/hvyxg)'s `render_yxg`.
- The chip's and the driver's samples are unchanged from 0.11.0.

## 0.11.0 (2026-11-06)

- HVO1 retired: HVO2 is the one trace format, and `play` reads it without a flag (`PLAY_HVO2` is
  gone). Old HVO1 files convert with `tools/hvo1to2.py`, to the same samples.
- The chip's samples are unchanged from 0.10.0.

## 0.10.0 (2026-11-06)

- The MIDI driver (`drv/`), the HVO2 trace format (up to 32 chips), `advance()` and `inaudible()`.

## 0.9.0 (2026-11-06)

- The first public release.
