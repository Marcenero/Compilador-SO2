# Regressões históricas do compilador

Executadas no Windows com GCC do MinGW, Python 3.12 e ModelSim Intel FPGA Starter Edition 10.5b. A cópia independente aceita a variável abaixo para localizar as fontes históricas. Cada execução grava os resultados em diretório temporário e na saída indicada.

~~~powershell
$env:C_MINUS_FPGA_HISTORICO = 'C:/Users/ohnom/OneDrive/Desktop/Unifesp/Lab. CD/FPGA'
python -B etapa10f/10f3/testes/sondas_10f3.py A --saida validacao/historico/sondas_a
python -B etapa10f/10f3/testes/sondas_10f3.py B --saida validacao/historico/sondas_b
python -B etapa10f/10f3/testes/sondas_10f3.py C --saida validacao/historico/sondas_c
python -B etapa10f/10f3/testes/validar_10f3.py --saida validacao/historico/regressoes_10f3
python -B etapa10f/10f4/testes/validar_compilador_10f4.py --saida validacao/historico/compilador_10f4
python -B etapa10f/10f4/testes/validar_10f4.py --saida validacao/historico/regressoes_10f4
python -B etapa10f/10f4/testes/validar_shell_10f4.py --saida validacao/historico/shell_10f4
~~~

Os preparadores históricos usam etapa10e/validar_10e.py, etapa10e/hd_10e.mem, etapa10c/gerar_hd.py, os scripts herdados de etapa10d e etapa10a2 e as fontes RTL referenciadas pelos QSF. Todos estavam presentes no caminho indicado. As sete execuções incluíram todos os casos.

| Execução | Resultados |
|---|---|
| Sondas 10F.3 A, B, C | [34](sondas_a/resultados.json) · [10](sondas_b/resultados.json) · [29](sondas_c/resultados.json) |
| ModelSim 10F.3 | [79 casos](regressoes_10f3/evidencias/modelsim/resultados.json) |
| Compilador 10F.4 | [41 verificações](compilador_10f4/evidencias/compilador/resultados.json) |
| ModelSim 10F.4 | [79 casos](regressoes_10f4/evidencias/programas/resultados.json) |
| Shell 10F.4 | [7 casos](shell_10f4/evidencias/shell/resultados.json) |

