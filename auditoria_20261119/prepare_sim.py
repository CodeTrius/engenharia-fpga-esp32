from pathlib import Path
p=Path(__file__).resolve().parent.parent
s=(p/'sistema_multifuncional.v').read_text(encoding='utf-8-sig')
# Somente a copia de simulacao: antecipar declaracoes que o Questa rejeita
# quando usadas antes de serem declaradas. Nenhuma expressao e modificada.
for declaration in ["    reg function_enabled=1'b1;",'    wire show_counter_sevenseg;']:
    assert s.count(declaration)==1
    s=s.replace(declaration+'\n','')
    s=s.replace('    wire clk=MAX10_CLK1_50;',declaration+'\n    wire clk=MAX10_CLK1_50;')
(p/'auditoria_20261119/sistema_para_simulacao.v').write_text(s,encoding='utf-8')
print('Copia para simulacao criada: apenas ordem de duas declaracoes ajustada; original preservado.')
