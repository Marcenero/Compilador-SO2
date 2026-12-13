loadIM t61 155
jump main
main:
loadIM t0 5
loadIM t1 3
blt t0 t1 L0
jump L1
L0:
loadIM t62 12
jump _so_exit_main
L1:
loadIM t62 33
jump _so_exit_main
_so_exit_main:
syscall 4
# fim de função
halt
