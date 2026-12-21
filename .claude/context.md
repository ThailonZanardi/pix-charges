# Cobranças Pix — contexto do projeto

## 1. Visão geral

Painel full-stack para pequenos negócios (autônomos, lojinhas): cadastrar clientes, criar cobranças e gerar o código Pix "copia e cola" e o QR Code, legíveis pelo app de qualquer banco. O painel mostra cobranças pendentes, pagas e vencidas e o total recebido no mês.

Objetivo do projeto: **portfólio**. Roda localmente com Docker e fica só no GitHub (sem deploy).

Diferencial técnico: a geração do BR Code (o texto do Pix) é implementada **do zero**, seguindo a especificação do Banco Central, sem biblioteca pronta.

O que o projeto deve demonstrar: Ruby e Rails, React + TypeScript, a integração entre os dois, testes automatizados, CI no GitHub Actions e Docker.

## 2. Fases

### Fase 1 (atual): gerador do BR Code em Ruby puro
- Sem Rails, sem banco e sem tela. Entrada: chave Pix, nome, cidade, valor (opcional) e identificador (opcional). Saída: o texto "copia e cola".
- Cobertura por testes desde o primeiro método.
- README explicando o formato e GitHub Actions rodando rubocop e testes a cada push.
- Estimativa: 25 a 30 horas (cerca de 3 semanas a 2 h por dia). O CRC16 é a parte mais nova (operações com bits).

### Fases seguintes (planejadas, a detalhar)
1. Rails API + React + Docker Compose (estrutura).
2. Login (sessão em cookie, como no projeto Log Invest).
3. Clientes: listar, criar, editar e apagar.
4. Cobranças: criar, gerar o BR Code (usando o gerador da fase 1) e exibir o QR Code.
5. Status das cobranças e painel do mês.
6. README final com prints.

## 3. Regras do domínio Pix

> **Status:** regras do formato confirmadas na issue #1 (dezembro de 2026). Os itens ainda marcados "pendente" precisam de decisão ou confirmação antes de serem implementados.

### Fontes oficiais
- **Manual de Padrões para Iniciação do Pix**, versão **2.9.0**: <https://www.bcb.gov.br/content/estabilidadefinanceira/pix/Regulamento_Pix/II_ManualdePadroesparaIniciacaodoPix.pdf>
- **Manual do BR Code**, versão **2.0.1**: <https://www.bcb.gov.br/content/estabilidadefinanceira/spb_docs/ManualBRCode.pdf>
- Os PDFs não vão para o repositório; só os links.
- Regra de conflito: o Manual do BR Code é genérico (vários arranjos de pagamento); quando ele e o Manual de Padrões do Pix divergirem, **vale o do Pix**.

### Pix estático × dinâmico (confirmado)
- O projeto gera **Pix estático**: o código é montado localmente e o dinheiro cai direto na conta do recebedor.
- Pix estático **não avisa o sistema** quando é pago. Detectar pagamento exige Pix dinâmico, via instituição de pagamento (API, conta empresarial, certificado e webhook público), o que está fora do escopo de um projeto local.
- Consequência: **"paga" é marcada manualmente** pelo usuário. **"Vencida" é calculada** a partir da data de vencimento, não gravada (guardar fatos, calcular derivados).
- Opcional (diferencial): endpoint de **webhook simulado**, com assinatura HMAC, imitando o aviso de uma instituição.
- Essa limitação deve estar explicada no README.

### Formato do BR Code (confirmado)
- Padrão EMV (QR Code de pagamento). O texto é uma sequência de campos no formato **ID (2 dígitos) + tamanho (2 dígitos, com zero à esquerda) + valor**. Ex.: `5904JOAO` = campo 59, tamanho 4, valor `JOAO`.
- **Campos aninhados:** o valor de alguns campos é, ele mesmo, uma sequência de subcampos no mesmo formato. O tamanho do campo externo é o tamanho do texto inteiro dos subcampos. Ex.: no campo 26, `0014br.gov.bcb.pix` (18) + `0136<chave de 36>` (40) = `2658`.

#### Campos usados pelo projeto
| ID | Campo | Obrigatório | Valor / regra |
|---|---|---|---|
| 00 | Versão do formato | Sim | Fixo `01` |
| 01 | Método de iniciação | Não | `11` = reutilizável (estático); `12` = uso único. Omitido equivale a `11` (Manual do BR Code, seção 2.1, tabela 1, p. 9; Manual de Padrões, seção 2.6.1) |
| 26 | Conta Pix | Sim | Subcampos: `00` = `br.gov.bcb.pix` (fixo); `01` = chave Pix; `02` = descrição (opcional) |
| 52 | Categoria do recebedor | Sim | Fixo `0000` |
| 53 | Moeda | Sim | Fixo `986` (real) |
| 54 | Valor | Não | Com ponto e 2 casas no exemplo oficial (`123.45`) |
| 58 | País | Sim | Fixo `BR` |
| 59 | Nome do recebedor | Sim | 1 a 25 caracteres (Manual do BR Code, seção 2.1, tabela 1, p. 10) |
| 60 | Cidade do recebedor | Sim | 1 a 15 caracteres (mesma fonte) |
| 62 | Dados adicionais | Sim | Subcampo `05` = identificador (txid) |
| 63 | CRC | Sim | Sempre o último campo: `6304` + 4 caracteres |

- O padrão EMV tem outros campos (ex.: 02–25 arranjos de cartão, 27 outros arranjos, 61 CEP, 80–99 extensões) que aparecem no exemplo do Manual do BR Code, mas **não serão gerados** pelo projeto.

#### Identificador (txid, campo 62, subcampo 05)
- Pix estático: 1 a 25 caracteres, só `[a-zA-Z0-9]`, ou o valor literal `***` quando não há identificador (Manual de Padrões, seção 2.6.2, p. 12, nota 25).
- **Hífen é inválido no Pix**, apesar de o exemplo do Manual do BR Code usar `RP12345678-2019`. Interpretação: o Manual do BR Code segue a regra geral do EMV, válida para outros arranjos. Consequência: o gerador rejeita hífen e isso vira teste na tarefa de validações.

#### CRC16 (confirmado)
- Variante **CRC16-CCITT-FALSE**: polinômio `0x1021`, valor inicial `0xFFFF`.
- Calculado sobre o texto inteiro desde `000201` **incluindo** o `6304` do próprio campo do CRC, sem os 4 caracteres do resultado.
- Pendente de confirmação na tarefa do CRC: escrita como 4 caracteres hexadecimais maiúsculos, com zero à esquerda.

#### Exemplos (valores esperados dos testes)
- **Oficial (Manual do BR Code)**, com vários arranjos. Uma linha só; os hífens fazem parte da chave e do txid. CRC esperado: `AD38`.
  ```
  00020104141234567890123426580014BR.GOV.BCB.PIX0136123e4567-e12b-12d1-a456-42665544000027300012BR.COM.OUTRO011001234567895204000053039865406123.455802BR5917NOME DO RECEBEDOR6008BRASILIA61087007490062190515RP12345678-201980390012BR.COM.OUTRO01190123.ABCD.3456.WXYZ6304AD38
  ```
- **Montado à mão com os campos do projeto** (chave `123e4567-e12b-12d1-a456-426655440000`, nome `FULANO DE TAL`, cidade `BRASILIA`, valor `10.00`, txid `***`), sem o CRC, que será calculado na tarefa do CRC:
  ```
  00020126580014br.gov.bcb.pix0136123e4567-e12b-12d1-a456-426655440000520400005303986540510.005802BR5913FULANO DE TAL6008BRASILIA62070503***6304
  ```

#### Pendentes
- **Maiúsculas no identificador do campo 26:** o exemplo do Manual do BR Code usa `BR.GOV.BCB.PIX`; conferir o que o Manual de Padrões do Pix mostra e seguir esse.
- **Acentos e caracteres especiais em nome e cidade:** rejeitar ou converter (ex.: `São Paulo` → `SAO PAULO`). Decidir na tarefa de validações, com fonte.
- **Formato do valor (campo 54):** confirmar a regra escrita (casas decimais, valor máximo) na tarefa de validações.

### QR Code
- A imagem do QR Code usa biblioteca (ex.: `rqrcode`). Desenhar o QR do zero (com correção de erros Reed-Solomon) está fora do escopo. O diferencial é o **texto** do BR Code.

### Segurança e dados
- A chave Pix fica em variável de ambiente. O repositório é público: usar só chave e dados **fictícios** em testes, exemplos e seeds.
- Para testar num app de banco: ler o código e parar na tela de confirmação, ou pagar R$ 0,01 para si mesmo.

## 4. Decisões

### Confirmadas
| Assunto | Decisão |
|---|---|
| Objetivo | Portfólio, só no GitHub, rodando localmente |
| Stack | Rails API + React + TypeScript (fases 2 em diante); Ruby puro na fase 1 |
| Tipo de Pix | Estático |
| Status "paga" | Manual |
| Status "vencida" | Calculado pela data |
| BR Code | Do zero, com testes |
| QR Code | Biblioteca |
| CI | GitHub Actions (`.github/workflows/ci.yml`, issue #3): rubocop e RSpec em todo `pull_request` e em `push` na `main`. Ruby via `ruby/setup-ruby` (lê o `.ruby-version`) com `bundler-cache: true`. A prova de "CI vermelho com teste quebrado" foi dispensada pelo proprietário |
| Fluxo de branches | Branch da tarefa → PR direto para a `main`, com CI no PR antes do merge. Sem branch `development` (avaliada e descartada: não há deploy, e o CI já roda antes do merge). Opcional ainda não feito: ruleset na `main` exigindo o check `test` |
| Ambiente | Docker |
| Ruby | 4.0.5, fixado em `.ruby-version` (o mise local não lê esse arquivo; ele serve ao CI e a quem clonar) |
| Testes | RSpec (issue #2): muito usado no mercado brasileiro e segue na fase 2 com `rspec-rails`. Configurações recomendadas do `spec_helper.rb` ligadas, incluindo ordem aleatória e `disable_monkey_patching!` |
| Estilo | rubocop + rubocop-rspec (carregado via `plugins:`), `NewCops: enable`, **aspas duplas** (mesmo padrão do Rails 8) |
| Arquivos Ruby | Todo `.rb` começa com `# frozen_string_literal: true`; módulo raiz `PixCharges` em `lib/` |
| Organização do código | Um módulo por arquivo; o caminho segue o nome da constante (`PixCharges::EmvField` → `lib/pix_charges/emv_field.rb`) e o teste espelha o caminho (`spec/pix_charges/emv_field_spec.rb`) |
| Fluxo dos testes | TDD: calcular o esperado à mão, escrever o teste, ver falhar, implementar. Descrições do `it` dizem o que o caso prova, em minúscula |

### Pendentes
| Assunto | O que falta definir |
|---|---|
| Banco | MariaDB (igual ao Log Invest) ou PostgreSQL. Decidir na fase 2 |
| Regras do BR Code | Formato confirmado; restam os pendentes da seção 3 |
| Webhook simulado | Fazer ou não |

## 5. Backlog da fase 1

O número é o da issue no GitHub e o prefixo da branch.

| # | Issue | Branch |
|---|---|---|
| 1 | Estudar o manual do BR Code e confirmar as regras | `1-brcode-spec` |
| 2 | Estrutura Ruby: Gemfile, rubocop e primeiro teste (decidir Minitest ou RSpec) | `2-ruby-setup` |
| 3 | GitHub Actions rodando rubocop e testes | `3-github-actions` |
| 4 | Montar um campo EMV (ID + tamanho + valor) | `4-emv-field` |
| 5 | Campos aninhados (26 conta Pix, 62 dados adicionais) | `5-nested-fields` |
| 6 | CRC16-CCITT-FALSE | `6-crc16` |
| 7 | Montagem do BR Code completo | `7-brcode-builder` |
| 8 | Validações de entrada com mensagens claras | `8-input-validations` |
| 9 | Conferência num app de banco real | `9-bank-app-check` |
| 10 | README da fase 1 | `10-readme` |

CI logo no início (#3) para que todo PR seguinte já seja conferido automaticamente.

**Concluídas:** #1, #2, #3, #4.

**Estado do código:** `PixCharges::EmvField.build(id, value)` monta um campo (`"53", "986"` → `"5303986"`). ID e valor entram como texto; o tamanho é calculado. Ainda sem validação de valor com mais de 99 caracteres (vai para a #8: um tamanho de 3 dígitos corromperia o código inteiro em silêncio).

**Comandos (sempre com `bundle exec`):**
- `bundle exec rspec`: roda os testes (`--seed N` repete uma ordem aleatória; `--only-failures` roda só os que falharam).
- `bundle exec rubocop`: confere o estilo (`-a` aplica só correções seguras; `-A` inclui as inseguras, revisar antes).

## 6. Instruções gerais para agentes

1. Ler este documento antes de propor alterações.
2. O código atual é a fonte de verdade da implementação.
3. Respeitar as decisões confirmadas e diferenciar o que está pendente.
4. Não inventar regras do Pix: confirmar na especificação oficial.
5. Não implementar funcionalidades: orientar o proprietário a implementar.
6. Priorizar soluções simples; não introduzir dependências sem justificativa.
7. Não confundir este projeto com o Log Invest nem com projetos profissionais do proprietário.

**Princípio fundamental:** o objetivo não é só entregar um projeto funcionando, mas construir um projeto de qualidade enquanto o proprietário ganha autonomia técnica.