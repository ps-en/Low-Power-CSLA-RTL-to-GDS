# Low-Power 16-Bit Carry Select Adder (CSLA) — RTL to GDSII (90nm CMOS)

RTL-to-GDSII implementation and analysis of a **Low-Power 16-Bit Carry Select Adder (`csa_top`)** using an optimized carry-select/FZF post-processing architecture (eliminating redundant dual ripple-carry adders), synthesized with **Cadence Encounter RTL Compiler v12.10** and placed & routed in **90nm CMOS** using **Cadence Encounter 13.10**.

---

## Architecture & Implementation Highlights

- **RTL (`rtl_to_gds/fzf_csa.v`)**:
  - 4-bit `rca_4bit` stages paired with single-rail sum/carry post-selection logic (`Sum[4..15]`, `Cout`) to cut switching power and gate area compared to conventional dual-RCA CSLA.
- **Signoff Results (Observed from Reports)**:

| Metric | Result | Source |
| :--- | :--- | :--- |
| **Virtual Clock** | 200 MHz (`5.0 ns` period) | `rtl_to_gds/constraints_top.sdc` |
| **Technology** | 90nm CMOS (`slow.lib`) | `rtl_to_gds/run.tcl` |
| **Synthesis Area** | 31 cells, `452 um^2` | `rtl_to_gds/sm_fzf/fzf_area.rpt` |
| **Synthesis Power** | `159.69 uW` (`2.61 uW` leakage + `157.08 uW` dynamic) | `rtl_to_gds/sm_fzf/fzf_power.rpt` |
| **Post-Route Placed Instances** | 67 instances, `73.70%` placement density | `rtl_to_gds/output_fzf_90nm/reports/02_checkPlace.rpt` |
| **Post-Route Setup Timing** | **WNS = +0.039 ns**, TNS = `0.000 ns`, **0 violating paths** (17 paths) | `rtl_to_gds/output_fzf_90nm/timingReports/fzf_postRoute_setup.summary` |
| **Post-Route Hold Timing** | **WNS = +0.318 ns**, TNS = `0.000 ns`, **0 violating paths** (17 paths) | `rtl_to_gds/output_fzf_90nm/timingReports/fzf_postRoute_hold_hold.summary` |
| **Post-Route Power** | `0.06134 mW` (`61.34 uW` total) | `rtl_to_gds/output_fzf_90nm/reports/60_power.rpt` |
| **DRC Check** | **No DRC violations found** | `rtl_to_gds/output_fzf_90nm/reports/10_verify_drc.rpt` |

---

## Physical Layouts & Verification

### 90nm Encounter Routed Layout (`csa_top`)
![Encounter 90nm Routed Layout](docs/images/image6.png)

### Rendered GDSII View (`csa_top_fzf.gds`)
![CSLA GDSII Layout](docs/images/csa_top_gds_layout.png)

### Virtuoso Custom Full Adder Layout, DRC & LVS
![Virtuoso Full Adder Layout](docs/images/image15.png)

| DRC Clean (`No DRC errors found`) | LVS Clean (`Schematic and Layout Match`) |
| :---: | :---: |
| ![DRC Clean](docs/images/image16.png) | ![LVS Clean](docs/images/image19.png) |

---

## Repository Structure

```text
├── rtl_to_gds/
│   ├── fzf_csa.v                   # 16-bit low-power CSLA RTL
│   ├── tb_fzf_csa.v                # Verification testbench
│   ├── constraints_top.sdc         # 200 MHz SDC constraints
│   ├── run.tcl / run_i.tcl         # Synthesis & Encounter P&R scripts
│   ├── fzf_netlist.v               # Mapped gate-level netlist
│   ├── sm_fzf/                     # Synthesis area, power, timing, gate reports
│   └── output_fzf_90nm/            # Final GDSII (csa_top_fzf.gds), DEF, SPEF, SDF, DRC & timing reports
└── docs/
    ├── Prem_Shah_Low_Power_CSLA_Project_Report_Final.docx
    └── images/
```
