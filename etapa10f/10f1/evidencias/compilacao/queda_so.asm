loadIM t61 155
jump main
main:
loadIM t0 22
out t0
_so_exit_main:
syscall 4
# fim de função
halt
