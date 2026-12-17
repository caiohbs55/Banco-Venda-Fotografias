CREATE TABLE Fotografo (
    id_fotografo SERIAL PRIMARY KEY,
    nome VARCHAR(100) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    senha VARCHAR(255) NOT NULL,
    telefone VARCHAR(20)
);

CREATE TABLE Cliente (
    id_cliente SERIAL PRIMARY KEY,
    nome VARCHAR(100) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    senha VARCHAR(255) NOT NULL,
    telefone VARCHAR(20),
    data_cadastro TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE Agendamento (
    id_agendamento SERIAL PRIMARY KEY,
    id_cliente INT NOT NULL REFERENCES Cliente(id_cliente),
    id_fotografo INT NOT NULL REFERENCES Fotografo(id_fotografo),
    data_hora_agendado TIMESTAMP NOT NULL,
    status VARCHAR(20) CHECK (status IN ('Pendente', 'Confirmado', 'Concluído', 'Cancelado')),
    observacoes TEXT,
    CONSTRAINT uk_agendamento_fotografo UNIQUE (id_fotografo, data_hora_agendado)
);


CREATE TABLE Album (
    id_album SERIAL PRIMARY KEY,
    id_fotografo INT NOT NULL REFERENCES Fotografo(id_fotografo),
    titulo VARCHAR(100) NOT NULL,
    descricao TEXT,
    preco_completo DECIMAL(10,2) DEFAULT 0,
    data_criacao TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    visibilidade VARCHAR(10) CHECK (visibilidade IN ('PUBLICO', 'RESTRITO')),
    email_cliente_autorizado VARCHAR(100),
    CONSTRAINT chk_visibilidade CHECK (
        (visibilidade = 'RESTRITO' AND email_cliente_autorizado IS NOT NULL) OR
        (visibilidade = 'PUBLICO' AND email_cliente_autorizado IS NULL)
    )
);

CREATE TABLE Foto (
    id_foto SERIAL PRIMARY KEY,
    id_album INT NOT NULL REFERENCES Album(id_album),
    url_arquivo VARCHAR(255) NOT NULL,
    preco_individual DECIMAL(10,2) NOT NULL
);

CREATE TABLE Cupom (
    id_cupom SERIAL PRIMARY KEY,
    id_fotografo INT NOT NULL REFERENCES Fotografo(id_fotografo),
    codigo VARCHAR(50) UNIQUE NOT NULL,
    tipo_desconto VARCHAR(20) NOT NULL
        CHECK (tipo_desconto IN ('VALOR', 'PORCENTAGEM')),
    valor_desconto DECIMAL(10,2) NOT NULL,
    valor_minimo DECIMAL(10,2) NOT NULL DEFAULT 0
        CHECK (valor_minimo >= 0),
    data_validade TIMESTAMP,
    limite_usos INT,
    usos_atuais INT DEFAULT 0,
    CONSTRAINT chk_valor_cupom CHECK (valor_desconto > 0
        AND (tipo_desconto <> 'PORCENTAGEM' OR valor_desconto <= 100))
);

CREATE TABLE Pedido (
    id_pedido SERIAL PRIMARY KEY,
    id_cupom INT REFERENCES Cupom(id_cupom),
    id_cliente INT NOT NULL REFERENCES Cliente(id_cliente),
    data_pedido TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    valor_subtotal DECIMAL(10,2) DEFAULT 0,
    valor_desconto DECIMAL(10,2) DEFAULT 0,
    valor_total DECIMAL(10,2) DEFAULT 0,
    status_pagamento VARCHAR(20) NOT NULL DEFAULT 'PENDENTE'
        CHECK (status_pagamento IN ('PENDENTE', 'PAGO', 'CANCELADO', 'RECUSADO'))
);


CREATE TABLE Item_Pedido (
    id_item SERIAL PRIMARY KEY,
    id_pedido INT NOT NULL REFERENCES Pedido(id_pedido),
    id_foto INT REFERENCES Foto(id_foto),
    id_album INT REFERENCES Album(id_album),
    tipo_item VARCHAR(10) CHECK (tipo_item IN ('FOTO', 'ALBUM')),
    preco_aplicado DECIMAL(10,2) NOT NULL,
    CONSTRAINT chk_tipo_item_fk CHECK (
        (tipo_item = 'FOTO' AND id_foto IS NOT NULL AND id_album IS NULL) OR
        (tipo_item = 'ALBUM' AND id_album IS NOT NULL AND id_foto IS NULL)
    )
);


CREATE VIEW vw_valor_abatido_album AS
SELECT
    c.id_cliente,
    a.id_album,
    a.preco_completo AS valor_original,
    COALESCE(SUM(ip.preco_aplicado), 0) AS valor_ja_pago,
    GREATEST(0, (a.preco_completo - COALESCE(SUM(ip.preco_aplicado), 0))) AS valor_final_a_pagar
FROM Cliente c
CROSS JOIN Album a
LEFT JOIN Pedido p ON p.id_cliente = c.id_cliente
    AND p.status_pagamento NOT IN ('CANCELADO', 'RECUSADO')
LEFT JOIN (Item_Pedido ip
    JOIN Foto f ON f.id_foto = ip.id_foto
        AND ip.tipo_item = 'FOTO')
    ON ip.id_pedido = p.id_pedido
    AND f.id_album = a.id_album
GROUP BY c.id_cliente, a.id_album, a.preco_completo;

-- RN04: álbuns que cada cliente pode visualizar
CREATE VIEW vw_albuns_visiveis AS
SELECT c.id_cliente, a.id_album, a.titulo, a.visibilidade
FROM Cliente c
CROSS JOIN Album a
WHERE a.visibilidade = 'PUBLICO'
   OR a.email_cliente_autorizado = c.email;

CREATE OR REPLACE FUNCTION calcular_totais_pedido() RETURNS TRIGGER AS $$
DECLARE
    v_id_pedido INT;
    v_subtotal DECIMAL(10,2);
    v_desconto DECIMAL(10,2) := 0;
    v_tipo_desconto VARCHAR(20);
    v_valor_cupom DECIMAL(10,2);
    v_minimo DECIMAL(10,2);
BEGIN
    IF TG_OP = 'DELETE' THEN
        v_id_pedido := OLD.id_pedido;
    ELSE
        v_id_pedido := NEW.id_pedido;
    END IF;

    SELECT COALESCE(SUM(preco_aplicado), 0) INTO v_subtotal
    FROM Item_Pedido WHERE id_pedido = v_id_pedido;

    SELECT c.tipo_desconto, c.valor_desconto, c.valor_minimo
    INTO v_tipo_desconto, v_valor_cupom, v_minimo
    FROM Pedido p LEFT JOIN Cupom c ON p.id_cupom = c.id_cupom
    WHERE p.id_pedido = v_id_pedido;

    IF v_valor_cupom IS NOT NULL AND v_subtotal >= v_minimo THEN
        IF v_tipo_desconto = 'VALOR' THEN
            v_desconto := v_valor_cupom;
        ELSIF v_tipo_desconto = 'PORCENTAGEM' THEN
            v_desconto := v_subtotal * (v_valor_cupom / 100);
        END IF;
    END IF;

    IF v_desconto > v_subtotal THEN
        v_desconto := v_subtotal;
    END IF;

    UPDATE Pedido
    SET valor_subtotal = v_subtotal,
        valor_desconto = v_desconto,
        valor_total = v_subtotal - v_desconto
    WHERE id_pedido = v_id_pedido;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_calcular_totais
AFTER INSERT OR UPDATE OR DELETE ON Item_Pedido
FOR EACH ROW EXECUTE FUNCTION calcular_totais_pedido();

-- RN06: cupom não vale para álbum completo
CREATE OR REPLACE FUNCTION validar_cupom_album() RETURNS TRIGGER AS $$
DECLARE
    v_id_cupom INT;
BEGIN
    IF NEW.tipo_item = 'ALBUM' THEN
        SELECT id_cupom INTO v_id_cupom FROM Pedido WHERE id_pedido = NEW.id_pedido;
        IF v_id_cupom IS NOT NULL THEN
            RAISE EXCEPTION 'RN06: Cupons não são válidos para álbuns.';
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_validar_cupom
BEFORE INSERT ON Item_Pedido
FOR EACH ROW EXECUTE FUNCTION validar_cupom_album();


CREATE OR REPLACE FUNCTION validar_compra_duplicada() RETURNS TRIGGER AS $$
DECLARE
    v_id_cliente INT;
    v_comprou BOOLEAN;
BEGIN
    IF NEW.tipo_item = 'FOTO' THEN
        SELECT id_cliente INTO v_id_cliente FROM Pedido WHERE id_pedido = NEW.id_pedido;

        SELECT EXISTS (
            SELECT 1
            FROM Item_Pedido ip
            JOIN Pedido p ON ip.id_pedido = p.id_pedido
            WHERE p.id_cliente = v_id_cliente
              AND p.status_pagamento NOT IN ('CANCELADO', 'RECUSADO')
              AND ip.id_foto = NEW.id_foto
        ) INTO v_comprou;

        IF v_comprou THEN
            RAISE EXCEPTION 'RN07: Cliente não pode comprar a mesma fotografia duas vezes.';
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_compra_duplicada
BEFORE INSERT ON Item_Pedido
FOR EACH ROW EXECUTE FUNCTION validar_compra_duplicada();

CREATE OR REPLACE FUNCTION atualizar_preco_album() RETURNS TRIGGER AS $$
DECLARE
    v_id_album INT;
    v_soma_fotos DECIMAL(10,2);
BEGIN
    IF TG_OP = 'DELETE' THEN
        v_id_album := OLD.id_album;
    ELSE
        v_id_album := NEW.id_album;
    END IF;

    SELECT COALESCE(SUM(preco_individual), 0) INTO v_soma_fotos
    FROM Foto WHERE id_album = v_id_album;

    UPDATE Album SET preco_completo = (v_soma_fotos * 0.8)
    WHERE id_album = v_id_album;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_atualiza_preco_album
AFTER INSERT OR UPDATE OR DELETE ON Foto
FOR EACH ROW EXECUTE FUNCTION atualizar_preco_album();

CREATE OR REPLACE FUNCTION converter_compra_album() RETURNS TRIGGER AS $$
DECLARE
    v_id_album INT;
    v_total_fotos INT;
    v_fotos_compradas INT;
    v_id_cliente INT;
    v_valor_restante DECIMAL(10,2);
BEGIN
    IF NEW.tipo_item = 'FOTO' THEN
        SELECT id_album INTO v_id_album FROM Foto WHERE id_foto = NEW.id_foto;
        SELECT COUNT(*) INTO v_total_fotos FROM Foto WHERE id_album = v_id_album;
        SELECT id_cliente INTO v_id_cliente FROM Pedido WHERE id_pedido = NEW.id_pedido;

        SELECT COUNT(ip.id_item) INTO v_fotos_compradas
        FROM Item_Pedido ip
        JOIN Pedido p ON ip.id_pedido = p.id_pedido
        JOIN Foto f ON ip.id_foto = f.id_foto
        WHERE p.id_cliente = v_id_cliente
          AND p.status_pagamento NOT IN ('CANCELADO', 'RECUSADO')
          AND f.id_album = v_id_album
          AND ip.tipo_item = 'FOTO';

        IF (v_total_fotos > 0) AND ((v_fotos_compradas + 1) >= (v_total_fotos * 0.8)) THEN
            SELECT valor_final_a_pagar INTO v_valor_restante
            FROM vw_valor_abatido_album
            WHERE id_cliente = v_id_cliente AND id_album = v_id_album;

            NEW.tipo_item := 'ALBUM';
            NEW.id_album := v_id_album;
            NEW.id_foto := NULL;
            NEW.preco_aplicado := COALESCE(v_valor_restante,
                (SELECT preco_completo FROM Album WHERE id_album = v_id_album));
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_converter_compra_album
BEFORE INSERT ON Item_Pedido
FOR EACH ROW EXECUTE FUNCTION converter_compra_album();

-- RN04: somente o cliente autorizado compra foto/álbum de álbum restrito
-- (por ordem alfabética, executa antes dos demais gatilhos BEFORE)
CREATE OR REPLACE FUNCTION validar_acesso_album() RETURNS TRIGGER AS $$
DECLARE
    v_id_album INT;
    v_visibilidade VARCHAR(10);
    v_email_autorizado VARCHAR(100);
    v_email_cliente VARCHAR(100);
BEGIN
    IF NEW.tipo_item = 'FOTO' THEN
        SELECT id_album INTO v_id_album FROM Foto WHERE id_foto = NEW.id_foto;
    ELSE
        v_id_album := NEW.id_album;
    END IF;

    SELECT visibilidade, email_cliente_autorizado
    INTO v_visibilidade, v_email_autorizado
    FROM Album WHERE id_album = v_id_album;

    IF v_visibilidade = 'RESTRITO' THEN
        SELECT c.email INTO v_email_cliente
        FROM Pedido p JOIN Cliente c ON c.id_cliente = p.id_cliente
        WHERE p.id_pedido = NEW.id_pedido;

        IF v_email_cliente IS DISTINCT FROM v_email_autorizado THEN
            RAISE EXCEPTION 'RN04: Álbum restrito. Apenas o cliente autorizado pode comprar.';
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_acesso_album
BEFORE INSERT ON Item_Pedido
FOR EACH ROW EXECUTE FUNCTION validar_acesso_album();

-- Cupom: validade e limite de usos (contabiliza usos_atuais na criação do pedido)
CREATE OR REPLACE FUNCTION validar_uso_cupom() RETURNS TRIGGER AS $$
DECLARE
    v_validade TIMESTAMP;
    v_limite INT;
    v_usos INT;
BEGIN
    IF NEW.id_cupom IS NOT NULL THEN
        SELECT data_validade, limite_usos, usos_atuais
        INTO v_validade, v_limite, v_usos
        FROM Cupom WHERE id_cupom = NEW.id_cupom FOR UPDATE;

        IF v_validade IS NOT NULL AND v_validade < CURRENT_TIMESTAMP THEN
            RAISE EXCEPTION 'CUPOM: Cupom expirado.';
        END IF;
        IF v_limite IS NOT NULL AND v_usos >= v_limite THEN
            RAISE EXCEPTION 'CUPOM: Limite de usos atingido.';
        END IF;

        UPDATE Cupom SET usos_atuais = usos_atuais + 1
        WHERE id_cupom = NEW.id_cupom;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_uso_cupom
BEFORE INSERT ON Pedido
FOR EACH ROW EXECUTE FUNCTION validar_uso_cupom();
