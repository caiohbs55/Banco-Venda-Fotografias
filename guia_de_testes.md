# Guia de Testes (`03_DQL.sql`)

Os testes validam as restrições, *views* e *triggers* implementados em `01_DDL.sql` a partir da carga inicial de `02_DML.sql`.

> **Importante:** Os 10 testes são **sequenciais** e dependem do estado deixado pelos anteriores. Execute-os na ordem após rodar `01_DDL.sql` e `02_DML.sql` em um banco limpo.

## Massa de Dados Base (`02_DML.sql`)

- **Fotógrafo 1:** João Foto (`joao@email.com`)
- **Cliente 1:** Maria Silva (`maria@email.com`)
- **Cupom 1:** `DESC30` — desconto de valor fixo de `R$ 30,00` (sem limite de usos, `valor_minimo = 0`)
- **Álbum 1:** `Ensaio Praia` (`PUBLICO`) com 5 fotos (`foto1.jpg` a `foto5.jpg`) de `R$ 50,00` cada (soma `R$ 250,00` → preço automático do álbum = `R$ 200,00`)

---

## Cenários de Teste e Resultados Esperados

| # | Objetivo | Regra / Mecanismo | Resultado Esperado |
| :---: | :--- | :--- | :--- |
| **1** | Preço automático do álbum | RN05 (`trg_atualiza_preco_album`) | `id_album = 1`, `titulo = 'Ensaio Praia'`, `preco_completo = 200.00`. |
| **2** | Cálculo de totais com cupom | RN06 / `trg_calcular_totais` | Pedido 1 com 2 fotos de `50.00` e `DESC30`: `subtotal = 100.00`, `desconto = 30.00`, `total = 70.00`. |
| **3** | Conversão em álbum com abatimento | RN05 e RN08 (`trg_converter_compra_album`, `vw_valor_abatido_album`) | Pedido 2: foto 3 entra como `FOTO` (`50.00`); ao tentar inserir foto 4 (80% do álbum), converte para `ALBUM` (`id_album = 1`, `id_foto = NULL`, `preco_aplicado = 50.00`). |
| **4** | Bloqueio de compra duplicada | RN07 (`trg_compra_duplicada`) | **ERRO ESPERADO:** `RN07: Cliente não pode comprar a mesma fotografia duas vezes.` ao tentar comprar a foto 1 novamente no Pedido 3. |
| **5** | Bloqueio de cupom em álbum | RN06 (`trg_validar_cupom`) | **ERRO ESPERADO:** `RN06: Cupons não são válidos para álbuns.` ao inserir o Álbum 1 no Pedido 4 com `DESC30`. |
| **6** | Controle de acesso a álbum restrito | RN04 (`trg_acesso_album`, `vw_albuns_visiveis`) | Cria Álbum 2 (`RESTRITO` para `ana@email.com`). Maria recebe **ERRO ESPERADO** (`RN04: Álbum restrito...`); Ana compra a foto 6 (`80.00`) com sucesso. A *view* retorna `(1,1)`, `(2,1)` e `(2,2)`. |
| **7** | Limite de usos do cupom | Cupons (`trg_uso_cupom`) | Cria cupom `UNICO` (`limite_usos = 1`). 1º pedido é aceito; 2º pedido retorna **ERRO ESPERADO:** `CUPOM: Limite de usos atingido.` Consulta mostra `DESC30` com `usos_atuais = 2` e `UNICO` com `1/1`. |
| **8** | Recompra após cancelamento | RN07 (`trg_compra_duplicada`) | Atualiza Pedido 1 para `'CANCELADO'`. A compra da foto 1 no Pedido 3 passa a ser aceita (`FOTO`, `id_foto = 1`, `50.00`). |
| **9** | Valor mínimo do cupom | Cupons (`trg_calcular_totais`) | Cria cupom `MIN60` (`valor_desconto = 20.00`, `valor_minimo = 60.00`). Com 1 foto (`40.00`), desconto é `0.00` (total `40.00`); com 2 fotos (`80.00`), desconto passa a `20.00` (total `60.00`). |
| **10** | Desconto limitado e cupom negativo | Cupons (`trg_calcular_totais`, `chk_valor_cupom`) | Cupom `GRANDE` (`500.00`) em foto de `40.00` limita o desconto a `40.00` (total `0.00`). Tentativa de cadastrar cupom `NEGATIVO` (`-5.00`) retorna **ERRO ESPERADO** violando `chk_valor_cupom`. |

## Observações de Execução

- Os testes 9 e 10 utilizam `currval('pedido_id_pedido_seq')` para referenciar automaticamente o último pedido inserido na sessão, evitando desalinhamento de IDs caso algum erro esperado tenha ocorrido nos passos anteriores.
- A ordem alfabética dos gatilhos `BEFORE INSERT` em `Item_Pedido` garante a precedência correta: `trg_acesso_album` → `trg_compra_duplicada` → `trg_converter_compra_album` → `trg_validar_cupom`.