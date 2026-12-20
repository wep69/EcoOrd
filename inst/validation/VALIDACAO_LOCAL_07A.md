# Validação local 07A

Execute o validador acumulado em Windows 11, com R e Rscript disponíveis.

```powershell
python inst/validation/run_local_validation.py --pkg . --output ../validacao07A_local --profile full
```

Após instalação, execute os testes `test-bootstrap.R`, `test-bootstrap-design.R` e `test-metric-bootstrap.R` por meio da suíte testthat. Confirme as contagens e os índices após falhas, restauração da semente, grupos de tamanhos desiguais e rejeição das estruturas não suportadas. Confira os ajustes de modelos restritos, convergência do NMDS e a vinheta v47. Avalie cobertura por simulação independente antes de uso inferencial final. Não substitua falhas por novas tentativas. Não declare aprovação científica apenas com o inventário estático.
