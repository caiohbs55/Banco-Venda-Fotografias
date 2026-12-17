# MER, Mapeamento Relacional e Dicionário de Dados

Este documento apresenta o Modelo Entidade-Relacionamento (MER), o mapeamento para o esquema relacional e o dicionário de dados alinhados à versão final dos scripts SQL (`01_DDL.sql`, `02_DML.sql` e `03_DQL.sql`).

## 1. Modelo Entidade-Relacionamento (MER)

Um fotógrafo possui muitos agendamentos, álbuns e cupons; um cliente possui muitos agendamentos e pedidos; um álbum reúne muitas fotografias; um cupom pode ser utilizado em muitos pedidos; e um pedido é composto por muitos itens, cada um referente a uma fotografia ou a um álbum (arco exclusivo).

![Modelo Entidade-Relacionamento](mer.png)

> *Nota: Para que a imagem seja exibida no GitHub, extraia a **Figura 1 – Modelo Entidade-Relacionamento** do arquivo `.docx` e salve-a como `mer.png` dentro da pasta `docs/`.*

---

## 2. Esquema Relacional (Mapeamento)

A partir do Modelo Entidade-Relacionamento e da implementação em `01_DDL.sql`, obteve-se o esquema relacional a seguir, no qual as chaves primárias estão em **negrito** e as chaves estrangeiras são indicadas por `(FK)`:

- **FOTOGRAFO:** **id_fotografo**, nome, email, senha, telefone
- **CLIENTE:** **id_cliente**, nome, email, senha, telefone, data_cadastro
- **AGENDAMENTO:** **id_agendamento**, id_cliente (FK), id_fotografo (FK), data_hora_agendado, status, observacoes
- **ALBUM:** **id_album**, id_fotografo (FK), titulo, descricao, preco_completo, data_criacao, visibilidade, email_cliente_autorizado
- **FOTO:** **id_foto**, id_album (FK), url_arquivo, preco_individual
- **CUPOM:** **id_cupom**, id_fotografo (FK), codigo, tipo_desconto, valor_desconto, valor_minimo, data_validade, limite_usos, usos_atuais
- **PEDIDO:** **id_pedido**, id_cupom (FK), id_cliente (FK), data_pedido, valor_subtotal, valor_desconto, valor_total, status_pagamento
- **ITEM_PEDIDO:** **id_item**, id_pedido (FK), id_foto (FK), id_album (FK), tipo_item, preco_aplicado

---

## 3. Dicionário de Dados (`01_DDL.sql`)

### `Fotografo`
| Coluna | Tipo | Chave / Restrição | Descrição |
| :--- | :--- | :--- | :--- |
| `id_fotografo` | `INT (SERIAL)` | `PK` | Identificador único do fotógrafo. |
| `nome` | `VARCHAR(100)` | `NOT NULL` | Nome do fotógrafo. |
| `email` | `VARCHAR(100)` | `UNIQUE, NOT NULL` | E-mail de acesso. |
| `senha` | `VARCHAR(255)` | `NOT NULL` | Senha de acesso. |
| `telefone` | `VARCHAR(20)` | `NULL` | Telefone de contato. |

### `Cliente`
| Coluna | Tipo | Chave / Restrição | Descrição |
| :--- | :--- | :--- | :--- |
| `id_cliente` | `INT (SERIAL)` | `PK` | Identificador único do cliente. |
| `nome` | `VARCHAR(100)` | `NOT NULL` | Nome do cliente. |
| `email` | `VARCHAR(100)` | `UNIQUE, NOT NULL` | E-mail de acesso. |
| `senha` | `VARCHAR(255)` | `NOT NULL` | Senha de acesso. |
| `telefone` | `VARCHAR(20)` | `NULL` | Telefone de contato. |
| `data_cadastro` | `TIMESTAMP` | `DEFAULT CURRENT_TIMESTAMP` | Data e hora do cadastro. |

### `Agendamento`
| Coluna | Tipo | Chave / Restrição | Descrição |
| :--- | :--- | :--- | :--- |
| `id_agendamento` | `INT (SERIAL)` | `PK` | Identificador único do agendamento. |
| `id_cliente` | `INT` | `FK, NOT NULL` | Cliente que agendou a sessão. |
| `id_fotografo` | `INT` | `FK, NOT NULL; UNIQUE com data_hora_agendado` | Fotógrafo responsável pela sessão. |
| `data_hora_agendado` | `TIMESTAMP` | `NOT NULL; UNIQUE com id_fotografo` | Data e hora da sessão. |
| `status` | `VARCHAR(20)` | `CHECK ('Pendente', 'Confirmado', 'Concluído', 'Cancelado')` | Situação do agendamento. |
| `observacoes` | `TEXT` | `NULL` | Observações sobre a sessão. |

### `Album`
| Coluna | Tipo | Chave / Restrição | Descrição |
| :--- | :--- | :--- | :--- |
| `id_album` | `INT (SERIAL)` | `PK` | Identificador único do álbum. |
| `id_fotografo` | `INT` | `FK, NOT NULL` | Fotógrafo proprietário do álbum. |
| `titulo` | `VARCHAR(100)` | `NOT NULL` | Título do álbum. |
| `descricao` | `TEXT` | `NULL` | Descrição do álbum. |
| `preco_completo` | `DECIMAL(10,2)` | `DEFAULT 0` | Preço fechado do álbum completo (80% da soma das fotos). |
| `data_criacao` | `TIMESTAMP` | `DEFAULT CURRENT_TIMESTAMP` | Data e hora de criação. |
| `visibilidade` | `VARCHAR(10)` | `CHECK ('PUBLICO', 'RESTRITO')` | Define se o álbum é público ou restrito. |
| `email_cliente_autorizado` | `VARCHAR(100)` | `NULL; CHECK chk_visibilidade` | E-mail do cliente com acesso (obrigatório em álbum restrito; nulo em público). |

### `Foto`
| Coluna | Tipo | Chave / Restrição | Descrição |
| :--- | :--- | :--- | :--- |
| `id_foto` | `INT (SERIAL)` | `PK` | Identificador único da fotografia. |
| `id_album` | `INT` | `FK, NOT NULL` | Álbum ao qual a foto pertence. |
| `url_arquivo` | `VARCHAR(255)` | `NOT NULL` | Endereço do arquivo da imagem. |
| `preco_individual` | `DECIMAL(10,2)` | `NOT NULL` | Preço de venda da fotografia avulsa. |

### `Cupom`
| Coluna | Tipo | Chave / Restrição | Descrição |
| :--- | :--- | :--- | :--- |
| `id_cupom` | `INT (SERIAL)` | `PK` | Identificador único do cupom. |
| `id_fotografo` | `INT` | `FK, NOT NULL` | Fotógrafo que gerou o cupom. |
| `codigo` | `VARCHAR(50)` | `UNIQUE, NOT NULL` | Código do cupom. |
| `tipo_desconto` | `VARCHAR(20)` | `NOT NULL, CHECK ('VALOR', 'PORCENTAGEM')` | Tipo de desconto concedido. |
| `valor_desconto` | `DECIMAL(10,2)` | `NOT NULL; CHECK chk_valor_cupom (> 0; até 100 se porcentagem)` | Valor ou percentual do desconto. |
| `valor_minimo` | `DECIMAL(10,2)` | `NOT NULL, DEFAULT 0, CHECK (>= 0)` | Subtotal mínimo do pedido para aplicar o cupom. |
| `data_validade` | `TIMESTAMP` | `NULL` | Data de validade do cupom. |
| `limite_usos` | `INT` | `NULL` | Quantidade máxima de usos (sem limite quando nulo). |
| `usos_atuais` | `INT` | `DEFAULT 0` | Quantidade de usos já contabilizados pelo gatilho `trg_uso_cupom`. |

### `Pedido`
| Coluna | Tipo | Chave / Restrição | Descrição |
| :--- | :--- | :--- | :--- |
| `id_pedido` | `INT (SERIAL)` | `PK` | Identificador único do pedido. |
| `id_cupom` | `INT` | `FK` | Cupom aplicado ao pedido, se houver. |
| `id_cliente` | `INT` | `FK, NOT NULL` | Cliente que realizou o pedido. |
| `data_pedido` | `TIMESTAMP` | `DEFAULT CURRENT_TIMESTAMP` | Data e hora do pedido. |
| `valor_subtotal` | `DECIMAL(10,2)` | `DEFAULT 0` | Soma dos itens antes do desconto. |
| `valor_desconto` | `DECIMAL(10,2)` | `DEFAULT 0` | Desconto aplicado ao pedido. |
| `valor_total` | `DECIMAL(10,2)` | `DEFAULT 0` | Valor final a pagar. |
| `status_pagamento` | `VARCHAR(20)` | `NOT NULL, DEFAULT 'PENDENTE'; CHECK ('PENDENTE', 'PAGO', 'CANCELADO', 'RECUSADO')` | Situação do pagamento. |

### `Item_Pedido`
| Coluna | Tipo | Chave / Restrição | Descrição |
| :--- | :--- | :--- | :--- |
| `id_item` | `INT (SERIAL)` | `PK` | Identificador único do item. |
| `id_pedido` | `INT` | `FK, NOT NULL` | Pedido ao qual o item pertence. |
| `id_foto` | `INT` | `FK; CHECK chk_tipo_item_fk` | Fotografia comprada, quando o item for `FOTO`. |
| `id_album` | `INT` | `FK; CHECK chk_tipo_item_fk` | Álbum comprado, quando o item for `ALBUM`. |
| `tipo_item` | `VARCHAR(10)` | `CHECK ('FOTO', 'ALBUM')` | Indica se o item é fotografia ou álbum. |
| `preco_aplicado` | `DECIMAL(10,2)` | `NOT NULL` | Preço praticado no momento da compra (RN09). |