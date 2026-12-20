# Subfase 09A: consolidação da validação científica

Base 0.6.0.9054 (08E); candidato 0.6.0.9055. A fase 09A foi proposta no relatório 08E, não recuperada integralmente do planejamento inicial.

O executor Python agrega os cinco estudos prospectivos, com perfis `--scientific-all smoke` (5 x 39) e `--scientific-all calibration` (1000 x 999). Os estudos individuais mantêm os parâmetros anteriores. Os tempos de parede dos subprocessos e SHA-256 de cada arquivo da cópia fonte são registrados. O auditor independente verifica inventários completos, chaves únicas, denominadores, concordância entre desfechos e intervalos/p-valores, contagens e limites dos resumos, e tabela conjunta 08D. São 384 resumos marginais (36+81+75+96+96). A auditoria não reexecuta os modelos.

Triagem exploratória por célula: cobertura nominal 0,95 ± 0,03 e tamanho nominal 0,05 ± 0,02; M mínimo de 1000; máximo de 1% de desfechos não resolvidos; envelope Wilson pontual de 95% com os extremos de classificação dos não resolvidos. Estes limites são propostas de trabalho, não normas universais. O poder, controles negativos e sensibilidade distribucional são descritivos. Não há ajuste simultâneo ou aprovação científica automática. Revisão humana dos resultados, avisos, referências e limitações continua obrigatória. O perfil smoke verifica fluxo, não calibração.

R indisponível neste ambiente. Não existem resultados de calibração nativa, benchmarks de execução R ou aprovação de release nesta versão. Os tempos registrados no futuro dependerão de hardware e ambiente, e não serão comparáveis sem controle experimental. O código R de produção permanece inalterado.
