#!/usr/bin/env bash
# Перегенерация visual/**/*.gtkw (канонический формат GTKWave 3.3.x).
# Сессии раскладываются по папкам DUT: visual/<dut>/<name>.gtkw.
# Пути [dumpfile] относительные к самому .gtkw.
#
# Использование: ./scripts/gen_visual.sh [gkeys_top|gkeys_fsm|gkeys_dbuff|gkeys_assembly|dport_ram_256x36|dport_ram_1024x8|dport_ram_512x16]
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FILTER="${1:-}"

want() {
    [ -z "$FILTER" ] || [ "$1" = "$FILTER" ]
}

vis_dump() {
    echo "../../build/${1}_tb.vcd"
}

vis_dir() {
    case "$1" in
        gkeys_top*)       echo "visual/gkeys_top" ;;
        gkeys_fsm*)       echo "visual/gkeys_fsm" ;;
        gkeys_dbuff*)     echo "visual/gkeys_dbuff" ;;
        gkeys_assembly*)  echo "visual/gkeys_assembly" ;;
        dport_ram_256x36) echo "visual/dport_ram_256x36" ;;
        dport_ram_1024x8) echo "visual/dport_ram_1024x8" ;;
        dport_ram_512x16) echo "visual/dport_ram_512x16" ;;
        *)                echo "ERROR: неизвестный DUT для сессии $1" >&2; exit 1 ;;
    esac
}

gen() {
    local name="$1"
    local title="$2"
    local sub out
    sub="$(vis_dir "$name")"
    out="$ROOT/$sub/$name.gtkw"
    want "$name" || { cat >/dev/null; return 0; }
    mkdir -p "$(dirname "$out")"
    {
        echo '[*]'
        echo "[*] vhlibvgkeys - $title"
        echo '[*]'
        echo "[dumpfile] \"$(vis_dump "$name")\""
        echo '[timestart] 0'
        echo '[size] 1600 900'
        echo '[pos] -1 -1'
        echo '[sst_expanded] 1'
        echo '[sst_vpaned_height] 320'
        cat
    } > "$out"
    echo "written: ${out#"$ROOT/"}"
}

# ---------------------------------------------------------------------------
# gkeys_fsm
# ---------------------------------------------------------------------------
gen gkeys_fsm "gkeys_fsm: FSM разбора потока GKeys" <<'EOF'
@28
gkeys_fsm_tb.clk
gkeys_fsm_tb.rst
[color] 7
gkeys_fsm_tb.clr
[color] 3
gkeys_fsm_tb.skip_bits_en
@22
[color] 4
gkeys_fsm_tb.skip_bits_cnt[2:0]
[color] 2
gkeys_fsm_tb.keyscnt[7:0]
@22
[color] 3
gkeys_fsm_tb.databyte[7:0]
gkeys_fsm_tb.bitpos
@28
[color] 2
gkeys_fsm_tb.busy
gkeys_fsm_tb.done
[color] 5
gkeys_fsm_tb.error
gkeys_fsm_tb.err_code[1:0]
[color] 4
gkeys_fsm_tb.asm_en
@22
gkeys_fsm_tb.asm_intype[2:0]
gkeys_fsm_tb.asm_inbyte[7:0]
gkeys_fsm_tb.asm_done
gkeys_fsm_tb.asm_wr
[color] 3
gkeys_fsm_tb.dut.state[4:0]
EOF

# ---------------------------------------------------------------------------
# gkeys_top
# ---------------------------------------------------------------------------
gen_top_stream() {
    local name="$1"
    local mod="$2"
    local title="$3"
    gen "$name" "$title" <<EOF
@28
${mod}.clk
${mod}.rst
[color] 7
${mod}.clr
[color] 3
${mod}.we_a
@22
${mod}.addr_a[8:0]
[color] 3
${mod}.wdata_a[15:0]
@28
[color] 3
${mod}.busy
${mod}.done
[color] 5
${mod}.error
${mod}.err_code[1:0]
${mod}.rd_en
@22
${mod}.rd_addr[7:0]
@28
[color] 3
${mod}.rd_data[35:0]
@22
[color] 4
${mod}.dut.keyscnt[7:0]
${mod}.dut.databyte[7:0]
${mod}.dut.buf_re
${mod}.dut.buf_addr[8:0]
${mod}.dut.buf_rdata[15:0]
${mod}.dut.asm_wr
@22
${mod}.dut.asm_out_addr[7:0]
${mod}.dut.asm_outL[1:0]
${mod}.dut.asm_out0[7:0]
${mod}.dut.asm_out1[7:0]
${mod}.dut.asm_out2[7:0]
${mod}.dut.asm_out3[7:0]
[color] 3
${mod}.dut.u_fsm.state[4:0]
${mod}.dut.skip_bits_en
${mod}.dut.skip_bits_cnt[2:0]
${mod}.dut.asm_en
${mod}.dut.asm_intype[2:0]
${mod}.dut.asm_inbyte[7:0]
${mod}.dut.asm_done
EOF
}

gen_top_stream "gkeys_top" "gkeys_top_tb" \
    "gkeys_top: поток GKeys -> таблица 256 x 36"
gen_top_stream "gkeys_top_qwen3.5-0.8b-vec-1024" \
    "gkeys_top_qwen3_5_0_8b_vec_1024_tb" \
    "gkeys_top: real stream qwen3.5-0.8b-vec-1024"
gen_top_stream "gkeys_top_qwen3.5-2b-vec-2048" \
    "gkeys_top_qwen3_5_2b_vec_2048_tb" \
    "gkeys_top: real stream qwen3.5-2b-vec-2048"
gen_top_stream "gkeys_top_qwen3.5-4b-vec-2560" \
    "gkeys_top_qwen3_5_4b_vec_2560_tb" \
    "gkeys_top: real stream qwen3.5-4b-vec-2560"
gen_top_stream "gkeys_top_qwen3.5-9b-vec-4096" \
    "gkeys_top_qwen3_5_9b_vec_4096_tb" \
    "gkeys_top: real stream qwen3.5-9b-vec-4096"

# ---------------------------------------------------------------------------
# gkeys_dbuff
# ---------------------------------------------------------------------------
gen gkeys_dbuff "gkeys_dbuff: буфер входных данных GKeys" <<'EOF'
@28
gkeys_dbuff_tb.clk
gkeys_dbuff_tb.rst
[color] 7
gkeys_dbuff_tb.clr
gkeys_dbuff_tb.skip_bits_en
[color] 3
gkeys_dbuff_tb.re_b
@22
gkeys_dbuff_tb.addr_b[8:0]
[color] 3
gkeys_dbuff_tb.rdata_b[15:0]
@28
[color] 4
gkeys_dbuff_tb.skip_bits_cnt[2:0]
[color] 2
gkeys_dbuff_tb.keyscnt[7:0]
@22
[color] 3
gkeys_dbuff_tb.databyte[7:0]
gkeys_dbuff_tb.dut.datacur[15:0]
gkeys_dbuff_tb.dut.datanxt[15:0]
@28
[color] 4
gkeys_dbuff_tb.dut.bitptr[3:0]
gkeys_dbuff_tb.dut.state[2:0]
gkeys_dbuff_tb.dut.ready_q
gkeys_dbuff_tb.dut.prefetch_req_q
gkeys_dbuff_tb.dut.prefetch_zero_q
@22
gkeys_dbuff_tb.dut.rd_next[9:0]
EOF

gen_dbuff_stream() {
    local name="$1"
    local mod="$2"
    local title="$3"
    gen "$name" "$title" <<EOF
@28
${mod}.clk
${mod}.rst
[color] 7
${mod}.clr
${mod}.skip_bits_en
[color] 3
${mod}.re_b
@22
${mod}.addr_b[8:0]
[color] 3
${mod}.rdata_b[15:0]
@28
[color] 4
${mod}.skip_bits_cnt[2:0]
[color] 2
${mod}.keyscnt[7:0]
@22
[color] 3
${mod}.databyte[7:0]
${mod}.dut.datacur[15:0]
${mod}.dut.datanxt[15:0]
@28
[color] 4
${mod}.dut.bitptr[3:0]
${mod}.dut.state[2:0]
${mod}.dut.ready_q
${mod}.dut.prefetch_req_q
@22
${mod}.dut.rd_next[9:0]
EOF
}

gen_dbuff_stream "gkeys_dbuff_qwen3.5-0.8b-vec-1024" \
    "gkeys_dbuff_qwen3_5_0_8b_vec_1024_tb" \
    "gkeys_dbuff: real stream qwen3.5-0.8b-vec-1024"
gen_dbuff_stream "gkeys_dbuff_qwen3.5-2b-vec-2048" \
    "gkeys_dbuff_qwen3_5_2b_vec_2048_tb" \
    "gkeys_dbuff: real stream qwen3.5-2b-vec-2048"
gen_dbuff_stream "gkeys_dbuff_qwen3.5-4b-vec-2560" \
    "gkeys_dbuff_qwen3_5_4b_vec_2560_tb" \
    "gkeys_dbuff: real stream qwen3.5-4b-vec-2560"
gen_dbuff_stream "gkeys_dbuff_qwen3.5-9b-vec-4096" \
    "gkeys_dbuff_qwen3_5_9b_vec_4096_tb" \
    "gkeys_dbuff: real stream qwen3.5-9b-vec-4096"

# ---------------------------------------------------------------------------
# gkeys_assembly
# ---------------------------------------------------------------------------
gen gkeys_assembly "gkeys_assembly: сборка GKeys для записи в таблицу" <<'EOF'
@28
gkeys_assembly_tb.clk
gkeys_assembly_tb.rst
[color] 7
gkeys_assembly_tb.clr
gkeys_assembly_tb.en
gkeys_assembly_tb.done
@22
[color] 4
gkeys_assembly_tb.intype[2:0]
[color] 3
gkeys_assembly_tb.inbyte[7:0]
@28
gkeys_assembly_tb.wr
[color] 5
gkeys_assembly_tb.out_addr[7:0]
@22
[color] 3
gkeys_assembly_tb.outL[1:0]
gkeys_assembly_tb.out0[7:0]
gkeys_assembly_tb.out1[7:0]
gkeys_assembly_tb.out2[7:0]
gkeys_assembly_tb.out3[7:0]
EOF

# ---------------------------------------------------------------------------
# RAM-модели
# ---------------------------------------------------------------------------
gen dport_ram_256x36 "dport_ram_256x36: dual-port RAM 256x36" <<'EOF'
@28
dport_ram_256x36_tb.clk
dport_ram_256x36_tb.we_a
dport_ram_256x36_tb.addr_a[7:0]
dport_ram_256x36_tb.wdata_a[35:0]
dport_ram_256x36_tb.re_b
dport_ram_256x36_tb.addr_b[7:0]
dport_ram_256x36_tb.rdata_b[35:0]
EOF

gen dport_ram_1024x8 "dport_ram_1024x8: dual-port RAM 1024x8" <<'EOF'
@28
dport_ram_1024x8_tb.clk
dport_ram_1024x8_tb.we_a
dport_ram_1024x8_tb.addr_a[9:0]
dport_ram_1024x8_tb.wdata_a[7:0]
dport_ram_1024x8_tb.re_b
dport_ram_1024x8_tb.addr_b[9:0]
dport_ram_1024x8_tb.rdata_b[7:0]
EOF

gen dport_ram_512x16 "dport_ram_512x16: dual-port RAM 512x16" <<'EOF'
@28
dport_ram_512x16_tb.clk
dport_ram_512x16_tb.we_a
dport_ram_512x16_tb.addr_a[8:0]
dport_ram_512x16_tb.wdata_a[15:0]
dport_ram_512x16_tb.re_b
dport_ram_512x16_tb.addr_b[8:0]
dport_ram_512x16_tb.rdata_b[15:0]
EOF
