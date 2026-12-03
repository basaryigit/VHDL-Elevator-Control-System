# VHDL Elevator Control System

A four-floor elevator controller written in VHDL. The design manages floor and cabin requests, elevator movement, door timing, overload detection, emergency stopping, and floor indicators through a finite-state machine.

## Features

- Four-floor operation (floors 0–3)
- Up and down hall-call inputs
- Cabin floor-selection inputs
- Upward and downward motor control
- Timed door opening, waiting, and closing states
- Door-closed sensor monitoring
- Overload protection during door closing
- Emergency-stop input
- One-hot current-floor and floor-indicator outputs

## Source File

- `asansor_kontrol_sistemi.vhd` — contains the `asansor_kontrolcu` entity and its behavioral architecture.

## Interface

### Inputs

| Signal | Width | Description |
| --- | ---: | --- |
| `clk` | 1 | System clock |
| `reset` | 1 | Active-high reset |
| `yukari_cagri` | 4 | Up-call buttons for floors 0–3 |
| `asagi_cagri` | 4 | Down-call buttons for floors 0–3 |
| `kat_butonlari` | 4 | Cabin floor-selection buttons |
| `kapi_sensoru` | 1 | Door sensor (`1`: closed, `0`: open) |
| `asiri_yuk_sensoru` | 1 | Overload sensor (`1`: overload detected) |
| `acil_durdur` | 1 | Emergency-stop input |

### Outputs

| Signal | Width | Description |
| --- | ---: | --- |
| `mevcut_kat` | 4 | One-hot current-floor output |
| `motor_yonu` | 2 | Motor direction (`00`: stop, `01`: up, `10`: down) |
| `kapi_durumu` | 1 | Door state (`0`: closed, `1`: open) |
| `kat_gostergesi` | 4 | One-hot floor indicator |

## State Machine

The controller uses the following states:

- `BEKLEME`
- `YUKARI_HAREKET`
- `ASAGI_HAREKET`
- `KAPI_ACILIYOR`
- `KAPI_ACIK`
- `KAPI_KAPANIYOR`
- `KAPI_KAPALI`

Pending requests are stored internally. The next requested floor is selected by scanning the combined request vector from floor 0 to floor 3.

## Timing Constants

The current implementation uses clock-cycle counters:

| Constant | Value | Purpose |
| --- | ---: | --- |
| `HAREKET_ZAMANI` | 250 | Travel time between floors |
| `KAPI_ACIK_ZAMAN` | 400 | Time the door remains open |
| `KAPI_ISLEM_ZAMANI` | 150 | Door opening/closing operation time |

Adjust these values according to the target clock frequency and hardware requirements.

## Using the Design in Vivado

1. Create or open a Vivado project.
2. Add `asansor_kontrol_sistemi.vhd` as a design source.
3. Select `asansor_kontrolcu` as the top-level entity.
4. Add the appropriate clock and I/O constraints for the target FPGA board.
5. Run synthesis, implementation, and bitstream generation.

For simulation, create a testbench that drives the clock, reset, call buttons, door sensor, overload sensor, and emergency-stop input.
