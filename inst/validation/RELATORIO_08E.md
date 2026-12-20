# Subfase 08E: calibração prospectiva de geometrias

Base: 0.6.0.9053 (08D). Candidato: 0.6.0.9054.

32 células de configuração cruzam dois índices, quatro geometrias, duas alocações e duas distribuições. São 96 resumos de rejeição. As réplicas e planos são pareados; os dados de cada tentativa são preservados. PCoA usa referência espectral positiva, PERMANOVA e dbRDA usam traços assinados, PERMDISP usa distâncias ao centroide e permutação de resíduos. A referência não substitui a validação nativa. A constante de Cailliez é obtida por problema quadrático de autovalores no subespaço centrado. A raiz quadrada não é presumida euclidiana. A alternativa é distribucional, não um efeito isolado de localização.

15 verificações algébricas independentes em Python passaram. R e Rscript indisponíveis; testes, execução das simulações, compilação de vinhetas e R CMD check pendentes. Nenhuma função de produção ou exportação foi alterada. Resultados empíricos não foram produzidos. O planejamento original posterior à fase 07 não foi recuperado integralmente: esta subfase segue a proposta da 08D. Próxima proposta: 09A, consolidação dos critérios de validação científica e análise dos resultados locais, sem presumir aprovação.
