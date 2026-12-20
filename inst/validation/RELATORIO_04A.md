# EcoOrd 0.6.0.9024

## Subfase 04A

Nova interface EO_contributions para CA, DCA, PCoA, RDA, CCA e dbRDA. A definição absoluta é a parcela de inércia por entidade e eixo, relativa é a proporção da inércia do eixo, cos² é a proporção da distância quadrática da entidade na base real completa disponível. Os escores ortogonais ponderados são normalizados à unidade de inércia do motor. RDA e dbRDA usam massas uniformes, CCA e CA usam massas da tabela; PCoA usa pesos unitários. Os sítios restritos usam LC, não WA. A DCA usa quadrados ponderados de escores centrados e massas originais, sem atribuição de inércia. A base de cos² restrito não representa a distância original da resposta. Resultados indefinidos permanecem NA. Nenhuma seleção automática ou alteração de ajuste.

A nova interface é separada dos campos históricos, que conservam suas definições anteriores até a harmonização explícita. A matriz contribution-capabilities-04A.csv indica aplicabilidade e pendências. Projeções suplementares, variáveis ambientais, R² por espécie, bootstrap e integração com EO_table/EO_plot são etapas posteriores. NMDS e GLLVM não recebem inércia clássica.

## Evidências

Validador estrutural executado: 57 exportações, 22 classes de EO_table, 57 páginas Rd. Retorno 2 devido à ausência de R/Rscript. 42 arquivos testthat, 27 vinhetas Rmd. Sete novos blocos de teste, não executados. Código e testes anteriores, cookbook e referências preservados byte a byte. Script Python independente verifica a decomposição CA, somas, cos² e invariância de escala. A normalização implementada em R exige teste contra os motores, inclusive a correspondência de eixos e escores LC. Não constitui certificação do código R.

## Próxima subfase 04B

Projeções suplementares de espécies para PCoA, NMDS e dbRDA, com correlação, médias ponderadas, qualidade de ajuste e definição explícita de medidas descritivas. Revisar NCCA e CAP em contratos específicos.
