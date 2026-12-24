`timescale 1ns/1ps

// Тестбенч gkeys_dbuff на реальном потоке
// examples/vectors/qwen3.5-0.8b-vec-1024/GKeys.bin.
// Общее тело и проверки — gkeys_dbuff_stream_common.svh.

`define TB_NAME "gkeys_dbuff_qwen3.5-0.8b-vec-1024_tb"
`define TB_MODULE gkeys_dbuff_qwen3_5_0_8b_vec_1024_tb
`define TB_VCD "build/gkeys_dbuff_qwen3.5-0.8b-vec-1024_tb.vcd"
`define BIN_PATH "examples/vectors/qwen3.5-0.8b-vec-1024/GKeys.bin"

module gkeys_dbuff_qwen3_5_0_8b_vec_1024_tb;
`include "tests/gkeys_dbuff/gkeys_dbuff_stream_common.svh"
endmodule

`undef TB_NAME
`undef TB_MODULE
`undef TB_VCD
`undef BIN_PATH
