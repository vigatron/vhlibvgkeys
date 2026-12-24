# GKeys — таблица глобальных ключей

Документ описывает модель хранения таблицы глобальных ключей в проекте.
Формат битстрима, типы ключей и их поля описаны в
[`gkeys_stream_format_v1.md`](../format/gkeys_stream_format_v1.md).

---

## 1. Таблица в памяти

Таблица — массив **256 × 36 бит**, по одному слову на ключ:

```text
entry[35:32] = klen = {2'b00, len-1[1:0]}   // для v1: старшие 2 бита = 0
entry[31:24] = b0      // первый байт ключа из потока
entry[23:16] = b1
entry[15:8]  = b2
entry[7:0]   = b3
```

* неиспользуемые байты при `len < 4` заполняются нулями;
* ключ с индексом `key_idx` хранится по адресу `{2'b00, key_idx[5:0]}`;
* аппаратно используется не более 64 ключей (адреса `0..63`), а сама
  таблица рассчитана на BRAM XC6SLX9 в конфигурации `512 × 36`
  (задействована половина глубины); в Yosys-статистике `gkeys_top`
  ([`gkeys_top.md`](../stat/xc6slx9/gkeys_top.md)) модель
  отображается на `RAMB8BWER` (вместе с входной RAM — 2 примитива
  `RAMB8BWER`);
* таблица хранится в `DPORT_RAM_256x36` внутри top-модуля `gkeys_top`:
  запись — от `gkeys_assembly`, чтение наружу — через порт B
  `rd_en/rd_addr/rd_data` (латентность 1 такт, удержание при `rd_en = 0`).

### Ограничения аппаратной реализации

Текущая реализация поддерживает подмножество формата v1; допустимые
значения `key_count` и `len` приведены в
[`gkeys_stream_format_v1.md`](../format/gkeys_stream_format_v1.md).

Коды ошибок: `0` — нет ошибки, `1` — `ERR_KEY_COUNT`, `2` — `ERR_KEY_LEN`.
После ошибки таблица невалидна; частично записанные ключи не откатываются.
Приём потока и чтение таблицы разделены: запись выполняется при построении,
штатное чтение — после завершения (`done`).

---

## 2. Аппаратная реализация `gkeys_top`

Top-модуль `gkeys_top` содержит входную RAM потока и цепочку декодирования:

* поток GKeys хранится в `DPORT_RAM_512x16`; слово 0 — заголовок
  `key_count_m1` (big-endian), слова 1..511 — битстрим; внешняя запись —
  через порт A (`we_a/addr_a/wdata_a`, подавляется при `rst`/`clr`);
* `gkeys_dbuff` читает поток через порт B RAM, извлекает `keyscnt` и
  8-битное окно `databyte[7:0]` (MSB-first), сдвигает окно по
  `skip_bits_en/skip_bits_cnt` (1..8 бит за такт);
* `gkeys_fsm` разбирает `TYP/CNT/RSO/VAL/FROM/STEP`, проверяет ограничения
  v1, формирует ошибки `ERR_KEY_COUNT`/`ERR_KEY_LEN` и выдаёт поля ключа
  в `gkeys_assembly` (`en/intype/inbyte/done`);
* `gkeys_assembly` собирает байты ключа, обнуляет неиспользуемые байты по
  длине, ведёт адрес `key_idx` (`0..63`) и выдаёт импульс `wr`;
* слово таблицы `{2'b00, outL, out0, out1, out2, out3}` пишется в
  `DPORT_RAM_256x36` (порт A);
* `gkeys_top` отдаёт таблицу через порт B `DPORT_RAM_256x36`:
  `rd_en = 1` по фронту в такте T → `rd_data` обновляется в такте T+1
  (латентность 1 такт); при `rd_en = 0` значение удерживается. Штатно
  читать после `done` по адресам `0..key_count-1`;
* статусы `busy/done/error/err_code` идут от `gkeys_fsm`: `clr` запускает
  новую таблицу, `rst` сбрасывает состояние (приоритетнее `clr`), `done` —
  импульс 1 такт после записи последнего ключа.

Интерфейс `gkeys_top`:

```verilog
module gkeys_top (
    input  wire        clk,
    input  wire        rst,
    input  wire        clr,
    input  wire        we_a,
    input  wire [8:0]  addr_a,
    input  wire [15:0] wdata_a,
    output wire        busy,
    output wire        done,
    output wire        error,
    output wire [1:0]  err_code,
    input  wire        rd_en,
    input  wire [7:0]  rd_addr,
    output wire [35:0] rd_data
);
```

---

## 3. Эталонные инструменты

```sh
python3 scripts/tools/gkeys_ref.py --check-vectors
python3 scripts/tools/gkeys_ref.py --decode examples/vectors/qwen3.5-0.8b-vec-1024/GKeys.bin --rtl --words
python3 scripts/tools/gen_gkeys.py --self-test
python3 scripts/tools/gen_gkeys.py --out-dir tmp/gkeys_synth
./scripts/gkeys/run_test_gkeys_top.sh sim
./scripts/gkeys/run_test_gkeys_top_qwen3_5_*.sh sim
```

* `gkeys_ref.py` — декодер/кодер GKeys, упаковка 36-битных слов таблицы,
  сверка реальных векторов с логами PUSHK;
* `gen_gkeys.py` — генератор синтетических потоков: все типы `00..11`,
  длины 1..4, `reso` 1..8, `key_count` 1/64, невыровненные поля, паддинг
  и биты начала следующей секции;
* `tests/gkeys_top/gkeys_top_tb.sv` — синтетическая проверка top-модуля:
  загрузка потока в `DPORT_RAM_512x16`, типы/длины/`reso`, ошибки,
  `clr`/`rst`, чтение таблицы `rd_en/rd_addr/rd_data`;
* `tests/gkeys_top/gkeys_top_qwen3.5-*_tb.sv` — отдельные end-to-end TB
  четырёх реальных `examples/vectors/*/GKeys.bin` (сверка всех слов таблицы
  с эталоном).
