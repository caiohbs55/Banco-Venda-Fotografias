# Sistema de Gerenciamento e Comercialização de Fotografias

Projeto de banco de dados relacional desenvolvido em **PostgreSQL** para a disciplina de Banco de Dados (Engenharia de Computação — UEPG). O sistema gerencia o fluxo completo entre **fotógrafos** (agendamentos, álbuns, fotografias e cupons) e **clientes** (visualização de álbuns, compras avulsas ou de álbuns completos), com as regras de negócio aplicadas diretamente no SGBD por meio de restrições (`CHECK`, `UNIQUE`, `NOT NULL`), *views* e *triggers* em PL/pgSQL.


## Estrutura do Repositório

```text
.
├── 01_DDL.sql                 # Criação das tabelas, restrições, views e triggers
├── 02_DML.sql                 # Carga de dados base para o ambiente
├── 03_DQL.sql                 # Bateria sequencial de 10 testes de validação
├── README.md                  # Visão geral e instruções de execução
└── docs/
    ├── mer_e_mapeamento.md    # MER, Esquema Relacional e Dicionário de Dados
    ├── regras_de_negocio.md   # Detalhamento das RNs, views e triggers
    └── testes.md              # Guia dos 10 testes e resultados esperados
```

## Como Executar

### Pré-requisitos
- **PostgreSQL** instalado (ou acesso via `psql`, pgAdmin ou DBeaver).

### Ordem de Execução
Execute os scripts na seguinte sequência:

1. **Estrutura (`01_DDL.sql`):** cria as 8 tabelas, 2 *views* e 7 *triggers*.
2. **Dados base (`02_DML.sql`):** insere o fotógrafo, a cliente inicial, o cupom `DESC30`, o álbum `Ensaio Praia` e 5 fotografias de R$ 50,00.
3. **Testes (`03_DQL.sql`):** valida todas as regras de negócio em 10 cenários encadeados.


> **Atenção:** Os testes 4, 5, 6, 7 e 10 do arquivo `03_DQL.sql` provocam erros propositalmente para comprovar os bloqueios das regras de negócio. Ao rodar via `psql`, execute **sem** a flag `ON_ERROR_STOP`. Em ferramentas gráficas (pgAdmin/DBeaver), execute um bloco de teste por vez.

## Documentação Detalhada

- [MER, Mapeamento Relacional e Dicionário de Dados](docs/mer_e_mapeamento.md)
- [Regras de Negócio (Restrições, Views e Triggers)](docs/regras_de_negocio.md)
- [Guia de Testes e Resultados Esperados](docs/testes.md)