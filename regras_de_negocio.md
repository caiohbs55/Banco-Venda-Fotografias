# Regras de Negócio (RNs)

Todas as regras de negócio do sistema são garantidas diretamente no PostgreSQL (`01_DDL.sql`), combinando restrições declarativas nas tabelas, *views* e *triggers* em PL/pgSQL.

## Resumo de Implementação

| Regra | Mecanismo no Banco | Comportamento |
| :--- | :--- | :--- |
| **RN01** | `UNIQUE uk_agendamento_fotografo` | Impede dois agendamentos do mesmo fotógrafo na mesma data e hora. |
| **RN02** | `CHECK` em `Agendamento.status` | Restringe o status a `'Pendente'`, `'Confirmado'`, `'Concluído'` ou `'Cancelado'`. |
| **RN03** | Ausência de FK em `Album` | `Album` não possui vínculo com `Agendamento`, operando de forma independente. |
| **RN04** | `CHECK chk_visibilidade`, `trg_acesso_album` e `vw_albuns_visiveis` | Exige e-mail autorizado em álbum restrito, bloqueia compras por clientes não autorizados e filtra álbuns visíveis por cliente. |
| **RN05** | `trg_atualiza_preco_album` e `trg_converter_compra_album` | Mantém `preco_completo` em 80% da soma das fotos e converte a compra em álbum ao atingir 80% das fotos. |
| **RN06** | `trg_validar_cupom` | Bloqueia a inserção de item do tipo `'ALBUM'` em pedidos que utilizam cupom. |
| **RN07** | `trg_compra_duplicada` | Impede a compra da mesma foto mais de uma vez pelo mesmo cliente (ignorando pedidos `'CANCELADO'` ou `'RECUSADO'`). |
| **RN08** | `vw_valor_abatido_album` | Calcula o valor já pago em fotos avulsas do álbum e o saldo restante para adquirir o álbum completo. |
| **RN09** | Coluna `Item_Pedido.preco_aplicado` | Registra o preço praticado no momento da compra para preservar o histórico financeiro e o cálculo de abatimento. |
| **Cupons** | `CHECK chk_valor_cupom`, `trg_uso_cupom` e `trg_calcular_totais` | Impede desconto inválido/negativo, valida validade e limite de usos (`FOR UPDATE`), exige `valor_minimo` e impede total negativo. |

---

## Detalhamento das Regras

### RN01 e RN02 — Agendamentos
- **Exclusividade (`uk_agendamento_fotografo`):** chave única composta por `(id_fotografo, data_hora_agendado)`.
- **Estados válidos:** `'Pendente'`, `'Confirmado'`, `'Concluído'` e `'Cancelado'`.

### RN03 — Independência do Álbum
- A tabela `Album` referencia apenas `Fotografo(id_fotografo)`, permitindo criar e comercializar álbuns sem vínculo obrigatório com um `Agendamento`.

### RN04 — Controle de Acesso (Público vs. Restrito)
- **Restrição `chk_visibilidade`:** garante que álbuns `'RESTRITO'` tenham `email_cliente_autorizado` preenchido e álbuns `'PUBLICO'` o mantenham `NULL`.
- **View `vw_albuns_visiveis`:** retorna para cada cliente apenas os álbuns públicos e os álbuns restritos cujo `email_cliente_autorizado` corresponde ao e-mail do cliente.
- **Trigger `trg_acesso_album` (`BEFORE INSERT ON Item_Pedido`):** bloqueia a compra de fotos ou álbuns restritos por clientes cujo e-mail seja diferente do autorizado (`IS DISTINCT FROM`). Por ordem alfabética no PostgreSQL, executa antes dos demais gatilhos `BEFORE INSERT` em `Item_Pedido`.

### RN05 e RN08 — Precificação, Conversão Automática e Abatimento
- **Preço do Álbum (`trg_atualiza_preco_album`):** acionado `AFTER INSERT OR UPDATE OR DELETE ON Foto`, recalcula `Album.preco_completo` como `80%` da soma de `preco_individual` das fotos do álbum.
- **Abatimento (`vw_valor_abatido_album`):** soma `Item_Pedido.preco_aplicado` apenas das fotos pertencentes ao respectivo álbum em pedidos cujo `status_pagamento NOT IN ('CANCELADO', 'RECUSADO')`, garantindo via `GREATEST(0, ...)` que o valor restante nunca seja negativo.
- **Conversão (`trg_converter_compra_album`):** antes de inserir uma foto, conta quantas fotos válidas daquele álbum o cliente já possui. Se `(v_fotos_compradas + 1) >= (v_total_fotos * 0.8)`, o item é convertido automaticamente para `tipo_item = 'ALBUM'`, `id_album = v_id_album`, `id_foto = NULL` e `preco_aplicado` igual ao `valor_final_a_pagar` da *view* de abatimento.

### RN06 — Restrição de Cupons em Álbuns
- **Trigger `trg_validar_cupom`:** se `NEW.tipo_item = 'ALBUM'` e o pedido possuir `id_cupom IS NOT NULL`, lança exceção bloqueando a operação.

### RN07 — Proibição de Compra Duplicada
- **Trigger `trg_compra_duplicada`:** antes de inserir uma `'FOTO'`, verifica se o cliente já comprou aquela foto em algum pedido com `status_pagamento NOT IN ('CANCELADO', 'RECUSADO')`. Caso positivo, bloqueia a inserção. Se o pedido anterior foi cancelado ou recusado, a recompra é permitida.

### RN09 — Histórico de Preços e Totais do Pedido
- `Item_Pedido.preco_aplicado` armazena o valor exato pago no momento da transação.
- **Trigger `trg_calcular_totais` (`AFTER INSERT OR UPDATE OR DELETE ON Item_Pedido`):** recalcula `valor_subtotal`, `valor_desconto` e `valor_total` na tabela `Pedido`. O desconto do cupom só é aplicado se `v_subtotal >= v_minimo` e é limitado ao subtotal (`IF v_desconto > v_subtotal THEN v_desconto := v_subtotal`), evitando totais negativos.

### Regras Adicionais de Cupons
- **`chk_valor_cupom`:** garante `valor_desconto > 0` e, para `tipo_desconto = 'PORCENTAGEM'`, `valor_desconto <= 100`.
- **`valor_minimo`:** exige `valor_minimo >= 0` (padrão `0`).
- **Trigger `trg_uso_cupom` (`BEFORE INSERT ON Pedido`):** usa `SELECT ... FOR UPDATE` na linha do cupom para evitar concorrência, valida `data_validade` e `limite_usos`, e incrementa `usos_atuais` automaticamente.