# gkeys_fsm — состояния FSM

## gkeys_fsm

`ST_IDLE` — после сброса; ожидание `clr`
`ST_WAIT_CNT` — ожидание `keyscnt != 0`, проверка `ERR_KEY_COUNT`
`ST_TYP` — чтение `TYP` (2 бита)
`ST_SNG_VAL` — `single`: чтение `VAL` (8 бит), выдача байта + `done`
`ST_MONO_CNT` — `mono`: чтение `CNT` (6 бит), проверка `len <= 4`, выдача `len-1`
`ST_MONO_VAL` — `mono`: чтение `VAL` (8 бит)
`ST_MONO_EMIT` — `mono`: выдача `len` одинаковых байтов в `gkeys_assembly`
`ST_MULTI_RSO` — `multi`: чтение `RSO` (3 бита)
`ST_MULTI_CNT` — `multi`: чтение `CNT` (6 бит), проверка `len <= 4`, выдача `len-1`
`ST_MULTI_VAL` — `multi`: чтение очередного `VAL` (`reso` бит) и выдача байта
`ST_UP_CNT` — `upstairs`: чтение `CNT` (6 бит), проверка `len <= 4`, выдача `len-1`
`ST_UP_FROM` — `upstairs`: чтение `FROM` (8 бит)
`ST_UP_STEP` — `upstairs`: чтение `STEP` (8 бит)
`ST_UP_EMIT` — `upstairs`: выдача `len` байтов `(from + n*step) & 0xFF`
`ST_DRAIN` — ожидание `asm_wr` после последнего ключа
`ST_DONE` — импульс `done` выдан, ожидание `clr`/`rst`
`ST_ERR` — ошибка, ожидание `clr`/`rst`
