loadIM t61 191
jump main
main:
loadIM t0 21
out t0
loadIM t62 7
jump _so_exit_main
_so_exit_main:
syscall 4
# fim de função
halt
