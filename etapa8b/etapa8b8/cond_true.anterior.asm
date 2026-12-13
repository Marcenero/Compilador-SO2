loadIM t61 155
jump main
main:
loadIM t0 2
loadIM t1 3
blt t0 t1 L0
jump L1
L0:
loadIM t62 12
jumpR t63
L1:
loadIM t62 33
jumpR t63
# fim de função
halt
