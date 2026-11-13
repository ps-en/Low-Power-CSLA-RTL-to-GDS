# ==============================================================================
#  FZF CSA  RTL->GDSII  Physical Design  (Encounter 13.1 / Innovus)  -- 90nm GPDK
# ==============================================================================

# ------------------------------------------------------------------------------
# 0. USER SETTINGS
# ------------------------------------------------------------------------------
set TOOL_VERSION 0

set design        "csa_top"
set verilog_file  "fzf_netlist.v"
set sdc_file      "fzf_out.sdc"

set lib_base_path "/home/buet/Downloads/digital/90nm/dig"
set lef_file      [list "${lib_base_path}/lef/gsclib090_translated.lef" \
                        "${lib_base_path}/lef/gsclib090_macro.lef"]
set gds_dir       "${lib_base_path}/gds"
set stream_map    "streamOut.map"
set qrc_tech      "${lib_base_path}/qx/gpdk090_9l.tch"
set qrc_layermap  ""

# Timing libs (CHECK these file names against your lib/ folder)
set lib_fast      "${lib_base_path}/lib/fast.lib"
set lib_slow      "${lib_base_path}/lib/slow.lib"

# Cap table is optional when a QRC tech file is given. The old 180nm captable
# must NOT be reused. Put a 90nm captable path here only if you have one.
set captbl_file   ""

set pgv_lib_dir   ""
set use_gen_view  1

set setup_view    "worst"
set hold_view     "best"

# ---- Floorplan: tight core for a small combinational block ----
set core_util     0.70      ;# 80% utilisation
set core_margin   4.0       ;# core-to-die gap (just enough for the 2 power rings)
set site_name     "gsclib090site"   ;# 90nm gsclib090 site

set do_dfm_cells  1                ;# endcap + welltap enabled
set do_stripes    0         ;# rings + std-cell rails are enough at this size
set run_ir        0
set vdd_volt      1.2                ;# supply

if {$TOOL_VERSION == 0} {
    set tool_name "Encounter"; set out_dir "output_fzf_90nm"
} else {
    set tool_name "Innovus";   set out_dir "output_innovus_fzf_90nm"
}

set rpt   "${out_dir}/reports"
set trpt  "${out_dir}/timingReports"
foreach d [list $out_dir $rpt $trpt "${out_dir}/db"] { file mkdir $d }

# ------------------------------------------------------------------------------
# helper procs
# ------------------------------------------------------------------------------
proc safe {cmd {tag ""}} {
    if {[catch {uplevel 1 $cmd} err]} {
        puts "WARN \[safe\] $tag : [string range $cmd 0 60] ... -> $err"
        return 0
    }
    return 1
}
proc set_si {val} {
    if {[catch {setDelayCalMode -SIAware $val}]} { catch {setDelayCalMode -siAware $val} }
}
proc layer_dir {lname} {
    set d ""
    catch {set d [dbGet [dbGet -p head.layers.name $lname].direction]}
    set d [string tolower [lindex $d 0]]
    if {[string match "h*" $d] || $d == "0"} { return h }
    if {[string match "v*" $d] || $d == "1"} { return v }
    return ""
}
proc banner {txt} {
    puts "\n=================================================================="
    puts "  $txt"
    puts "==================================================================\n"
}

banner "FZF CSA PHYSICAL DESIGN FLOW (90nm) |  tool: $tool_name  |  design: $design"

# ------------------------------------------------------------------------------
# 1. INITIALISATION
# ------------------------------------------------------------------------------
if {$use_gen_view} {
    set mmmc_file "${out_dir}/fzf_mmmc.view"

    set cap_opt ""
    if {$captbl_file != "" && [file exists $captbl_file]} { set cap_opt " -cap_table {$captbl_file}" }
    set qx_opt ""
    if {$qrc_tech != "" && [file exists $qrc_tech]} { set qx_opt " -qx_tech_file {$qrc_tech}" }
    if {$cap_opt == "" && $qx_opt == ""} { puts "WARN: no captable or QRC tech file found - RC corners will be incomplete" }

    set fv [open $mmmc_file w]
    puts $fv "create_library_set -name min_time -timing {$lib_fast}"
    puts $fv "create_library_set -name max_time -timing {$lib_slow}"
    puts $fv "create_rc_corner -name rc_min${cap_opt}${qx_opt}"
    puts $fv "create_rc_corner -name rc_max${cap_opt}${qx_opt}"
    puts $fv "create_constraint_mode -name const -sdc_files {$sdc_file}"
    puts $fv "create_delay_corner -name min_delay -library_set {min_time} -rc_corner {rc_min}"
    puts $fv "create_delay_corner -name max_delay -library_set {max_time} -rc_corner {rc_max}"
    puts $fv "create_analysis_view -name worst -constraint_mode {const} -delay_corner {max_delay}"
    puts $fv "create_analysis_view -name best -constraint_mode {const} -delay_corner {min_delay}"
    puts $fv "set_analysis_view -setup {worst} -hold {best}"
    close $fv
}

set init_gnd_net   VSS
set init_pwr_net   VDD
set init_lef_file  $lef_file
set init_verilog   $verilog_file
set init_top_cell  $design
set init_mmmc_file $mmmc_file

init_design

safe {setMultiCpuUsage -localCpu 4} cpu
safe {setDesignMode -process 90} process

globalNetConnect VDD -type pgpin -pin VDD -inst * -module {}
globalNetConnect VSS -type pgpin -pin VSS -inst * -module {}
globalNetConnect VDD -type tiehi -inst * -module {}
globalNetConnect VSS -type tielo -inst * -module {}

safe {set_analysis_view -setup [list $setup_view] -hold [list $hold_view]} analysis_view
safe {setAnalysisMode -analysisType onChipVariation -cppr both} ocv
safe {fit} fit

safe {checkDesign -all -noHtml -outfile ${rpt}/00_checkDesign_init.rpt} checkDesign
safe {check_timing -verbose > ${rpt}/00_check_timing_init.rpt} check_timing

# ------------------------------------------------------------------------------
# 2. FLOORPLAN
# ------------------------------------------------------------------------------
floorPlan -site $site_name -r 1.0 $core_util $core_margin $core_margin $core_margin $core_margin
safe {uiSetTool select}
safe {fit}
safe {setPlaceMode -placeIoPins true} io_pins
safe {setMaxRouteLayer 6} maxlayer
safe {checkFPlan -reportUtil -outfile ${rpt}/01_checkFPlan.rpt} checkFPlan

# ------------------------------------------------------------------------------
# 3. POWER PLAN  (slim rings for the small core)
# ------------------------------------------------------------------------------
set hL Metal5 ; set vL Metal6
set d5 [layer_dir Metal5]
if {$d5 == "v"} { set hL Metal6 ; set vL Metal5 }

setAddRingMode   -stacked_via_bottom_layer Metal1 -stacked_via_top_layer Metal6
safe {setAddStripeMode -stacked_via_bottom_layer Metal1 -stacked_via_top_layer Metal6} stripe_mode

addRing -nets {VDD VSS} -type core_rings -follow core \
    -layer [list top $hL bottom $hL left $vL right $vL] \
    -width 1.0 -spacing 0.5 -offset 0.5 -center 1 \
    -jog_distance 0.3 -threshold 0.3

if {$do_stripes} {
    addStripe -nets {VDD VSS} -layer $vL -direction vertical \
        -width 1.0 -spacing 0.5 -set_to_set_distance 20 \
        -start_from left -start_x 5 \
        -padcore_ring_top_layer_limit Metal6 -padcore_ring_bottom_layer_limit Metal4 \
        -block_ring_top_layer_limit Metal6 -block_ring_bottom_layer_limit Metal4 \
        -merge_stripes_value 0.3
}

sroute -connect { corePin floatingStripe } \
    -layerChangeRange { Metal1 Metal6 } \
    -blockPinTarget { nearestRingStripe nearestTarget } \
    -padPinPortConnect { allPort oneGeom } \
    -stripeSCpinTarget { blockring padring ring stripe ringpin blockpin } \
    -checkAlignedSecondaryPin 1 -blockPin useLef -allowJogging 1 \
    -crossoverViaBottomLayer Metal1 -allowLayerChange 1 \
    -targetViaTopLayer Metal6 -crossoverViaTopLayer Metal6 \
    -targetViaBottomLayer Metal1 -nets { VSS VDD }

safe {verifyConnectivity -type special -noAntenna -report ${rpt}/01_power_connectivity.rpt} pg_conn
safe {saveDesign ${out_dir}/db/fzf_01_floorplan.enc} save_fp

# ------------------------------------------------------------------------------
# 4. DFM CELLS & PLACEMENT
# ------------------------------------------------------------------------------
if {$do_dfm_cells} {
    safe {addEndCap -preCap FILL1 -postCap FILL1 -prefix ENDCAP} endcap
    safe {addWellTap -cell FILL1 -cellInterval 30 -prefix WELLTAP} welltap
}

set_si false
setPlaceMode -fp false -timingDriven true -congEffort high -reorderScan false
safe {setPlaceMode -congRepairEffort high} cong_repair
# must be above the 0.80 utilisation or placement cannot legalise
safe {setPlaceMode -maxDensity 0.95} maxdens
placeDesign -prePlaceOpt
checkPlace ${rpt}/02_checkPlace.rpt

timeDesign -preCTS -idealClock -pathReports -drvReports -slackReports \
    -numPaths 50 -prefix fzf_preCTS -outDir $trpt

setOptMode -fixCap true -fixTran true -fixFanoutLoad true
optDesign -preCTS

safe {saveDesign ${out_dir}/db/fzf_02_place.enc} save_place

# ------------------------------------------------------------------------------
# 5. CLOCK TREE SYNTHESIS (SKIPPED FOR COMBINATIONAL LOGIC)
# ------------------------------------------------------------------------------
banner "CTS (Bypassed for Combinational CSA)"

# ------------------------------------------------------------------------------
# 6. ROUTING + POST-ROUTE OPT
# ------------------------------------------------------------------------------
banner "ROUTING"
set_si true
setNanoRouteMode -quiet -routeWithSiDriven true -routeWithTimingDriven true \
    -routeTdrEffort 5 -drouteFixAntenna true \
    -routeBottomRoutingLayer 1 -routeTopRoutingLayer 6
safe {setNanoRouteMode -quiet -drouteUseMultiCutViaEffort medium} multicut
routeDesign

if {$qrc_tech != "" && [file exists $qrc_tech]} {
    if {![safe {setExtractRCMode -engine postRoute -effortLevel medium -coupled true -capFilterMode relAndCoup} rc_tqrc]} {
        safe {setExtractRCMode -engine postRoute -effortLevel low -coupled true -capFilterMode relAndCoup} rc_fallback
    }
} else {
    safe {setExtractRCMode -engine postRoute -effortLevel low -coupled true -capFilterMode relAndCoup} rc_low
}

timeDesign -postRoute -pathReports -drvReports -slackReports -numPaths 50 \
    -prefix fzf_postRoute_setup -outDir $trpt
timeDesign -postRoute -hold -pathReports -slackReports -numPaths 50 \
    -prefix fzf_postRoute_hold  -outDir $trpt

optDesign -postRoute
optDesign -postRoute -hold
safe {saveDesign -rc ${out_dir}/db/fzf_04_route.enc} save_route

# ------------------------------------------------------------------------------
# 7. FILLER + PHYSICAL VERIFICATION
# ------------------------------------------------------------------------------
banner "FILLER + VERIFY"
addFiller -cell {FILL64 FILL32 FILL16 FILL8 FILL4 FILL2 FILL1} -prefix FILLER
safe {applyGlobalNets} gnets_after_fill

verifyGeometry     -report ${rpt}/10_drc.rpt
verifyConnectivity -type all -noAntenna -report ${rpt}/10_connectivity.rpt
safe {verifyProcessAntenna -report ${rpt}/10_antenna.rpt} antenna
safe {verify_drc -report ${rpt}/10_verify_drc.rpt} verify_drc

# ------------------------------------------------------------------------------
# 8. RC EXTRACTION & DELIVERABLES
# ------------------------------------------------------------------------------
banner "RC EXTRACTION & EXPORT"
extractRC
safe {rcOut -spef ${out_dir}/${design}_max.spef -rc_corner rc_max} spef_max
safe {rcOut -spef ${out_dir}/${design}_min.spef -rc_corner rc_min} spef_min

safe {report_power -outfile ${rpt}/60_power.rpt} power
safe {report_area -detail -out_file ${rpt}/40_area.rpt} area

safe {saveNetlist ${out_dir}/${design}_pr.v} nl
safe {saveNetlist ${out_dir}/${design}_pr_pg.v -includePowerGround} nl_pg
safe {defOut -floorplan -netlist -routing ${out_dir}/${design}.def} def
if {![safe {write_sdf -view $setup_view -nonegchecks -precision 4 ${out_dir}/${design}_postroute.sdf} sdf1]} {
    safe {write_sdf -nonegchecks ${out_dir}/${design}_postroute.sdf} sdf2
}

# -units must match "DATABASE MICRONS" in the LEF (check gsclib090_translated.lef)
set so_cmd "streamOut ${out_dir}/${design}_fzf.gds -units 2000 -mode ALL"
if {[file exists $stream_map]} { append so_cmd " -mapFile $stream_map" }
safe $so_cmd gds
saveDesign -rc ${out_dir}/${design}_final.enc

banner "FZF FLOW COMPLETE"
