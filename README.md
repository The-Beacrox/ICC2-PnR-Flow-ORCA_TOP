# ICC2 Place-and-Route Flow — ORCA_TOP (SAED32nm)

A complete RTL-to-GDS back-end flow written for **Synopsys IC Compiler II**, run on the
`ORCA_TOP` design (≈52k standard cells, 40 SRAM macros, 2 voltage areas, 7 clocks) in the
**SAED32nm 1P9M** educational PDK. The flow is split into nine labs, one per
implementation step, each one reading the library saved by the previous lab.

**Result:** timing closed at lab 8 — setup **0 / 0 / 0** (WNS / TNS / violating paths) on all
three setup scenarios and **0** hold violations, starting from WNS −0.22 ns after CTS.
Closure took `route_opt` plus five rounds of manual ECO and cost only +25 µm² (+0.006 %) of
cell area. The full write-up is in [docs/timing_closure_report_vi.md](docs/timing_closure_report_vi.md) (Vietnamese).

## Design

| Item | Value |
|---|---|
| Technology / tool | SAED32nm 1P9M, Synopsys ICC2 O-2018.06-SP1 |
| Die | 1013.08 × 780.82 µm (L-shaped boundary, 467 rows) |
| Cells | 52,010 (5,427 sequential, 6,320 buffers/inverters) + 40 SRAM macros |
| Cell area | 440,051 µm² (macros ≈ 60 %), placement density ≈ 66 % |
| Voltage areas | `DEFAULT_VA` and `PD_RISC_CORE`, level shifters on the boundary (UPF) |
| Clocks | SYS_2x_CLK 2.30 ns, SYS_CLK 4.60 ns, SDRAM_CLK / SD_DDR_CLK 4.10 ns, PCI_CLK 7.50 ns, ate_clk 30 ns (test) |
| Scenarios | setup: `ss_Cmax_125c_func`, `ss_Cmax_m40c_func`, `ss_Cmax_125c_test` — hold: `ff_Cmin_125c_func` |

## Flow

```mermaid
flowchart LR
    L1[Lab 1<br/>Import design] --> L2[Lab 2<br/>Floorplan] --> L3[Lab 3<br/>Power plan] --> L4[Lab 4<br/>Placement]
    L4 --> L5[Lab 5<br/>CTS] --> L6[Lab 6<br/>Post-CTS opt] --> L7[Lab 7<br/>Route] --> L8[Lab 8<br/>Route opt + ECO] --> L9[Lab 9<br/>Filler, ICV DRC, metal fill]
```

| Lab | Script | What it does |
|---|---|---|
| 1 | [lab1_import_design/run.tcl](lab1_import_design/run.tcl) | `create_lib` with tech file and NDM reference libs, read netlist, load/commit UPF, scan DEF, layer directions |
| 2 | [lab2_floorplan/run.tcl](lab2_floorplan/run.tcl) | Die/core from DEF, coordinates or utilisation; pin constraints and `place_pins`; voltage area; hard/soft/partial placement blockages around die, voltage area and macros; boundary routing blockage; dump floorplan |
| 3 | [lab3_powerplan/run.tcl](lab3_powerplan/run.tcl) | Build the PG mesh ([scripts/pns.tcl](lab3_powerplan/scripts/pns.tcl)), PG terminals, `check_pg_connectivity / missing_vias / drc`, write floorplan for ICC2 and DC-Graphical |
| 4 | [lab4_placement/run.tcl](lab4_placement/run.tcl) | MCMM setup ([scripts/mcmm_ORCA_TOP.tcl](lab4_placement/scripts/mcmm_ORCA_TOP.tcl)), tie cells, `place_opt` stage by stage (initial_place → initial_drc → final_opto) with congestion and QoR reports |
| 5 | [lab5_cts/run.tcl](lab5_cts/run.tcl) | Clock balance points, dont-touch, skew targets, CTS cell list, clock NDRs ([scripts/ndr.tcl](lab5_cts/scripts/ndr.tcl)), `clock_opt -to route_clock`, fix of the SDRAM clock-gating enable path |
| 6 | [lab6_post_cts/run.tcl](lab6_post_cts/run.tcl) | Propagated clocks, hold-fix cell list, `clock_opt -from final_opto`, buffers on weak SRAM outputs and one HVT hold buffer |
| 7 | [lab7_route/run.tcl](lab7_route/run.tcl) | Antenna rules, redundant vias ([scripts/redundant_via_rules.tcl](lab7_route/scripts/redundant_via_rules.tcl)), secondary PG routing of level shifters, `route_auto`, SI-aware timing |
| 8 | [lab8_routeOpt/run.tcl](lab8_routeOpt/run.tcl) | `route_opt`, `check_lvs`, `check_routes` — followed by the manual ECO rounds below |
| 9 | [lab9_filler_icv/run.tcl](lab9_filler_icv/run.tcl) | Filler insertion, IC Validator in-design DRC, metal fill |

Run a lab from its own folder, in order: `cd lab1_import_design && icc2_shell -f run.tcl`.

## Timing closure (lab 5 → lab 8)

| Stage | Setup WNS / TNS / #paths (ns) | Hold | Main change |
|---|---|---|---|
| Lab 5 – CTS | −0.22 / −1.23 / 28 | – | Clock tree built; ICG enable path of SDRAM upsized |
| Lab 8 – route_opt #1 | WNS −0.12 | 4 paths | — |
| Lab 8 – hold fix | −0.08 / −0.81 / 48 | 0 | Hand-fixed hold paths (SRAM register file → RISC_CORE `Oprnd_B`) |
| Lab 8 – route_opt #2 | −0.08 / −0.35 / 16 | −0.0004 / 2 | CCD on, crosstalk reduction |
| ECO 1 | −0.08 / −0.24 / 7 | 0 | Vt swap on 7 cells (same footprint, no re-route) |
| ECO 2 | −0.002 / −0.004 / 3 | 0 | Buffers at weak SRAM outputs, useful skew on 2 flops |
| ECO 3 | −0.0001 / 1 | 0 | Vt swap on 2 cells, one more SRAM output buffer |
| ECO 4 | −0.0017 / 1 | 0 | Useful skew at the SDRAM ICG (half-cycle clock-gating check) |
| ECO 5 | **0 / 0 / 0** | **0** | One HVT→RVT swap |

Rules followed in every ECO: check the margin on the other side first (hold before a setup fix
and the reverse), never touch locked cells, re-route only what changed, save a new block and
re-open it before measuring. A bulk LVT swap was tried and dropped because about 100 hold paths
had less than 10 ps of margin; upsizing two tiny cells on the ICG enable made the path slower
(larger input capacitance for a 1–2 fF load) and was reverted.

**Known open items** (taken from the report, not hidden): margins are thin (≈19 setup and 20
hold paths within +0.4 to +2 ps); 152 DRV nets and 63 route DRCs were left because the lab only
graded timing and fixing them risked flipping timing; the lab's power plan was faulty by the
instructor's note, so PG/LVS errors caused by it were out of scope; lab 9 filler insertion
reports CHF-075 at a die corner.

## What is in this repository and what is not

* `labN_*/run.tcl` — the lab scripts as written during the course, recovered from a document
  copy. Changes made when publishing: absolute `/home/...` paths replaced by `Data_In/...`;
  lab 2 chooses one of the three floorplan methods with `FP_METHOD` instead of running all three;
  lab 2 steps B7 (restore a saved macro placement) and B11 (50 % partial blockage at ports)
  filled in; missing `save_lib`/`close_lib` at the end of labs 3, 6, 7, 9; `reports/` created
  in lab 4; the `glob ls …` typo in lab 1 fixed.
* Helper scripts **rewritten from the lab notes** because the originals were not kept:
  `lab3_powerplan/scripts/pns.tcl`, `lab4_placement/scripts/mcmm_ORCA_TOP.tcl`,
  `lab4_placement/rm_setup/icc2_pnr_setup.tcl`, `lab5_cts/scripts/ndr.tcl`,
  `lab5_cts/scripts/cts_include_refs.tcl`, `lab7_route/scripts/redundant_via_rules.tcl`.
  Each one says so in its header. They follow the settings described in the report but have
  **not** been re-run on ICC2; check supply-net names, file names and via names against your kit.
* **Not included** (licensed lab-kit and PDK data): `Data_In/` (netlist, UPF, scan DEF,
  voltage-area script, tech file, NDM libraries), `../ref/` (TLU+, antenna rules, ICV runsets).
  The manual ECO commands of lab 8 were typed interactively and were not saved; the ECO table
  above comes from the report.

## Skills shown

Floorplanning with voltage areas and blockages · UPF / multi-voltage (level shifters, secondary
PG routing) · power-grid planning and checks · MCMM set-up · placement and congestion analysis ·
CTS with balance points, NDRs and clock-gating fixes · post-CTS and post-route optimisation (CCD,
useful skew, SI) · manual timing ECO (Vt swap, buffering, useful skew) · physical verification
(LVS, DRC with IC Validator, antenna, metal fill).

---
Author: **Nguyễn Trần Quang** — physical design coursework, 2026.
