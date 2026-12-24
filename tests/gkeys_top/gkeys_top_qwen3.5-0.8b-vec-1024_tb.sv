`timescale 1ns/1ps

// Тестбенч gkeys_top на реальном потоке examples/vectors/qwen3.5-0.8b-vec-1024/GKeys.bin.
// Общее тело и проверки таблицы — gkeys_top_stream_common.svh.

`define TB_NAME "gkeys_top_qwen3.5-0.8b-vec-1024_tb"
`define TB_MODULE gkeys_top_qwen3_5_0_8b_vec_1024_tb
`define TB_VCD "build/gkeys_top_qwen3.5-0.8b-vec-1024_tb.vcd"

module gkeys_top_qwen3_5_0_8b_vec_1024_tb;
    localparam integer STREAM_ID = 0;
    localparam string BIN_PATH =
        "examples/vectors/qwen3.5-0.8b-vec-1024/GKeys.bin";

`include "tests/gkeys_top/gkeys_top_stream_common.svh"
endmodule

`undef TB_NAME
`undef TB_MODULE
`undef TB_VCD
