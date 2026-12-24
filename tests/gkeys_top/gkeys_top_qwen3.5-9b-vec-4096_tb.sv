`timescale 1ns/1ps

// Тестбенч gkeys_top на реальном потоке examples/vectors/qwen3.5-9b-vec-4096/GKeys.bin.
// Общее тело и проверки таблицы — gkeys_top_stream_common.svh.

`define TB_NAME "gkeys_top_qwen3.5-9b-vec-4096_tb"
`define TB_MODULE gkeys_top_qwen3_5_9b_vec_4096_tb
`define TB_VCD "build/gkeys_top_qwen3.5-9b-vec-4096_tb.vcd"

module gkeys_top_qwen3_5_9b_vec_4096_tb;
    localparam integer STREAM_ID = 3;
    localparam string BIN_PATH =
        "examples/vectors/qwen3.5-9b-vec-4096/GKeys.bin";

`include "tests/gkeys_top/gkeys_top_stream_common.svh"
endmodule

`undef TB_NAME
`undef TB_MODULE
`undef TB_VCD
