
INSERT INTO Fotografo (nome, email, senha, telefone)
VALUES ('João Foto', 'joao@email.com', '123', '999999999');

INSERT INTO Cliente (nome, email, senha, telefone)
VALUES ('Maria Silva', 'maria@email.com', '123', '888888888');

INSERT INTO Cupom (id_fotografo, codigo, tipo_desconto, valor_desconto)
VALUES (1, 'DESC30', 'VALOR', 30.00);

INSERT INTO Album (id_fotografo, titulo, visibilidade)
VALUES (1, 'Ensaio Praia', 'PUBLICO');

INSERT INTO Foto (id_album, url_arquivo, preco_individual)
VALUES (1, 'foto1.jpg', 50.00),
       (1, 'foto2.jpg', 50.00),
       (1, 'foto3.jpg', 50.00),
       (1, 'foto4.jpg', 50.00),
       (1, 'foto5.jpg', 50.00);
