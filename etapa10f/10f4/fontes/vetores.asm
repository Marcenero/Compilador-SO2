# Prefixo da RAM de instruções do kernel.
_vetor_boot:
jump _kernel_boot
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
_vetor_retomada:
jump _kernel_retomada
nop
nop
nop
nop
nop
nop
nop
_vetor_irq:
loadIM t3 77
_vetor_eret:
eret

_kernel_boot:
loadIM t61 255
loadIM t60 0
jump main

_kernel_retomada:
loadIM t61 255
loadIM t60 0
jal retomar
jump main
