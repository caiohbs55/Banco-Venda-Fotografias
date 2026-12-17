-- 03_DQL.sql - Testes das regras de negócio (rodar na ordem, após o 02_DML.sql)

-- Teste 1: Preço do álbum (RN05) -> 200.00
SELECT id_album, titulo, preco_completo FROM Album WHERE id_album = 1;

-- Teste 2: Totais com cupom -> 100.00 | 30.00 | 70.00
INSERT INTO Pedido (id_cliente, id_cupom, status_pagamento) VALUES (1, 1, 'PENDENTE');
INSERT INTO Item_Pedido (id_pedido, id_foto, tipo_item, preco_aplicado) VALUES (1, 1, 'FOTO', 50.00);
INSERT INTO Item_Pedido (id_pedido, id_foto, tipo_item, preco_aplicado) VALUES (1, 2, 'FOTO', 50.00);
SELECT id_pedido, valor_subtotal, valor_desconto, valor_total FROM Pedido WHERE id_pedido = 1;

-- Teste 3: Conversão para álbum e abatimento (RN05/RN08) -> FOTO 3 e ALBUM 1 (50.00)
INSERT INTO Pedido (id_cliente, id_cupom, status_pagamento) VALUES (1, NULL, 'PENDENTE');
INSERT INTO Item_Pedido (id_pedido, id_foto, tipo_item, preco_aplicado) VALUES (2, 3, 'FOTO', 50.00);
INSERT INTO Item_Pedido (id_pedido, id_foto, tipo_item, preco_aplicado) VALUES (2, 4, 'FOTO', 50.00);
SELECT tipo_item, id_album, id_foto, preco_aplicado FROM Item_Pedido WHERE id_pedido = 2;

-- Teste 4: Compra duplicada (RN07) -> ERRO ESPERADO
INSERT INTO Pedido (id_cliente, id_cupom, status_pagamento) VALUES (1, NULL, 'PENDENTE');
INSERT INTO Item_Pedido (id_pedido, id_foto, tipo_item, preco_aplicado) VALUES (3, 1, 'FOTO', 50.00);

-- Teste 5: Cupom em álbum (RN06) -> ERRO ESPERADO
INSERT INTO Pedido (id_cliente, id_cupom, status_pagamento) VALUES (1, 1, 'PENDENTE');
INSERT INTO Item_Pedido (id_pedido, id_album, tipo_item, preco_aplicado) VALUES (4, 1, 'ALBUM', 200.00);

-- Teste 6: Álbum restrito (RN04) -> ERRO para Maria, OK para Ana
INSERT INTO Album (id_fotografo, titulo, visibilidade, email_cliente_autorizado)
VALUES (1, 'Ensaio Estúdio', 'RESTRITO', 'ana@email.com');
INSERT INTO Foto (id_album, url_arquivo, preco_individual)
VALUES (2, 'foto6.jpg', 80.00), (2, 'foto7.jpg', 80.00);
INSERT INTO Cliente (nome, email, senha, telefone)
VALUES ('Ana Souza', 'ana@email.com', '123', '777777777');

INSERT INTO Pedido (id_cliente, id_cupom, status_pagamento) VALUES (1, NULL, 'PENDENTE');
INSERT INTO Item_Pedido (id_pedido, id_foto, tipo_item, preco_aplicado) VALUES (5, 6, 'FOTO', 80.00); -- Maria (erro)

INSERT INTO Pedido (id_cliente, id_cupom, status_pagamento) VALUES (2, NULL, 'PENDENTE');
INSERT INTO Item_Pedido (id_pedido, id_foto, tipo_item, preco_aplicado) VALUES (6, 6, 'FOTO', 80.00); -- Ana (ok)

SELECT id_cliente, id_album FROM vw_albuns_visiveis ORDER BY id_cliente, id_album;
SELECT tipo_item, id_foto, preco_aplicado FROM Item_Pedido WHERE id_pedido = 6;

-- Teste 7: Limite de usos do cupom -> ERRO no 2º pedido
INSERT INTO Cupom (id_fotografo, codigo, tipo_desconto, valor_desconto, limite_usos)
VALUES (1, 'UNICO', 'VALOR', 10.00, 1);
INSERT INTO Pedido (id_cliente, id_cupom, status_pagamento) VALUES (1, 2, 'PENDENTE');
INSERT INTO Pedido (id_cliente, id_cupom, status_pagamento) VALUES (2, 2, 'PENDENTE');
SELECT codigo, limite_usos, usos_atuais FROM Cupom ORDER BY id_cupom;

-- Teste 8: Recompra após cancelamento (RN07)
UPDATE Pedido SET status_pagamento = 'CANCELADO' WHERE id_pedido = 1;
INSERT INTO Item_Pedido (id_pedido, id_foto, tipo_item, preco_aplicado) VALUES (3, 1, 'FOTO', 50.00);
SELECT tipo_item, id_foto, preco_aplicado FROM Item_Pedido WHERE id_pedido = 3;

-- Teste 9: Valor mínimo do cupom -> 1ª: 40.00 (sem desc.) | 2ª: 60.00 (com desc.)
INSERT INTO Album (id_fotografo, titulo, visibilidade) VALUES (1, 'Ensaio Pôr do Sol', 'PUBLICO');
INSERT INTO Foto (id_album, url_arquivo, preco_individual)
VALUES (3, 'foto8.jpg', 40.00), (3, 'foto9.jpg', 40.00),
       (3, 'foto10.jpg', 40.00), (3, 'foto11.jpg', 40.00),
       (3, 'foto12.jpg', 40.00);
INSERT INTO Cupom (id_fotografo, codigo, tipo_desconto, valor_desconto, valor_minimo)
VALUES (1, 'MIN60', 'VALOR', 20.00, 60.00);
INSERT INTO Pedido (id_cliente, id_cupom, status_pagamento) VALUES (1, 3, 'PENDENTE');

INSERT INTO Item_Pedido (id_pedido, id_foto, tipo_item, preco_aplicado)
VALUES (currval('pedido_id_pedido_seq'), 8, 'FOTO', 40.00);
SELECT valor_subtotal, valor_desconto, valor_total
FROM Pedido WHERE id_pedido = currval('pedido_id_pedido_seq');

INSERT INTO Item_Pedido (id_pedido, id_foto, tipo_item, preco_aplicado)
VALUES (currval('pedido_id_pedido_seq'), 9, 'FOTO', 40.00);
SELECT valor_subtotal, valor_desconto, valor_total
FROM Pedido WHERE id_pedido = currval('pedido_id_pedido_seq');

-- Teste 10: Total mínimo 0.00 e recusa de cupom negativo (ERRO ESPERADO)
INSERT INTO Cupom (id_fotografo, codigo, tipo_desconto, valor_desconto)
VALUES (1, 'GRANDE', 'VALOR', 500.00);
INSERT INTO Pedido (id_cliente, id_cupom, status_pagamento) VALUES (1, 4, 'PENDENTE');
INSERT INTO Item_Pedido (id_pedido, id_foto, tipo_item, preco_aplicado)
VALUES (currval('pedido_id_pedido_seq'), 10, 'FOTO', 40.00);
SELECT valor_subtotal, valor_desconto, valor_total
FROM Pedido WHERE id_pedido = currval('pedido_id_pedido_seq');

INSERT INTO Cupom (id_fotografo, codigo, tipo_desconto, valor_desconto)
VALUES (1, 'NEGATIVO', 'VALOR', -5.00);