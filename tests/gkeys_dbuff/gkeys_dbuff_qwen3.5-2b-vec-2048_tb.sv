`timescale 1ns/1ps

// Тестбенч gkeys_dbuff на реальном потоке
// examples/vectors/qwen3.5-2b-vec-2048/GKeys.bin.
// Общее тело и проверки — gkeys_dbuff_stream_common.svh.

`define TB_NAME "gkeys_dbuff_qwen3.5-2b-vec-2048_tb"
`define TB_MODULE gkeys_dbuff_qwen3_5_2b_vec_2048_tb
`define TB_VCD "build/gkeys_dbuff_qwen3.5-2b-vec-2048_tb.vcd"
`define BIN_PATH "examples/vectors/qwen3.5-2b-vec-2048/GKeys.bin"

module gkeys_dbuff_qwen3_5_2b_vec_2048_tb;
`include "tests/gkeys_dbuff/gkeys_dbuff_stream_common.svh"
endmodule

`undef TB_NAME
`undef TB_MODULE
`undef TB_VCD
`undef BIN_PATH
