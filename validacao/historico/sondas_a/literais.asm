# dados estaticos: ultimo=15 argumentos=0..15
loadIM t61 155
jump main
main:
# reserva entrada main palavras=0
loadIM t0 0
out t0
loadIM t0 1
out t0
loadIM t0 16383
out t0
loadIM t0 2
multi t0 t0 8192
out t0
loadIM t0 3
multi t0 t0 8192
ori t0 t0 8191
out t0
loadIM t0 8
multi t0 t0 8192
ori t0 t0 1
out t0
loadIM t0 1
multi t0 t0 8192
ori t0 t0 4015
multi t0 t0 8192
ori t0 t0 255
out t0
loadIM t0 31
multi t0 t0 8192
ori t0 t0 8191
multi t0 t0 8192
ori t0 t0 8191
out t0
loadIM t0 32
multi t0 t0 8192
multi t0 t0 8192
out t0
loadIM t0 63
multi t0 t0 8192
ori t0 t0 8191
multi t0 t0 8192
ori t0 t0 8191
out t0
_so_exit_main:
halt
# fim de função
