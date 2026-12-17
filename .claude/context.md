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

> **Status:** os itens marcados "a confirmar" vieram de conhecimento prévio e **devem ser confirmados no manual oficial do Banco Central** (Manual de Padrões para Iniciação do Pix / BR Code) antes de serem implementados. Registrar aqui o link e a versão do manual consultado.

### Pix estático × dinâmico (confirmado)
- O projeto gera **Pix estático**: o código é montado localmente e o dinheiro cai direto na conta do recebedor.
- Pix estático **não avisa o sistema** quando é pago. Detectar pagamento exige Pix dinâmico, via instituição de pagamento (API, conta empresarial, certificado e webhook público), o que está fora do escopo de um projeto local.
- Consequência: **"paga" é marcada manualmente** pelo usuário. **"Vencida" é calculada** a partir da data de vencimento, não gravada (guardar fatos, calcular derivados).
- Opcional (diferencial): endpoint de **webhook simulado**, com assinatura HMAC, imitando o aviso de uma instituição.
- Essa limitação deve estar explicada no README.

### Formato do BR Code (a confirmar)
- Padrão EMV (QR Code de pagamento). O texto é uma sequência de campos no formato **ID (2 dígitos) + tamanho (2 dígitos) + valor**. Ex.: `5904JOAO` = campo 59, tamanho 4, valor `JOAO`.
- Alguns campos contêm outros campos dentro (o campo da conta Pix e o de dados adicionais).
- Campos principais: 00 (versão do formato), 26 (conta Pix: identificador `br.gov.bcb.pix` + chave), 52 (categoria do comerciante), 53 (moeda, 986 = real), 54 (valor, opcional), 58 (país, `BR`), 59 (nome do recebedor), 60 (cidade), 62 (dados adicionais, com o identificador da transação) e 63 (CRC).
- Limites a confirmar: nome com até 25 caracteres, cidade com até 15, valor com 2 casas decimais e ponto, sem acentos.
- **CRC16 (a confirmar):** variante CCITT, polinômio `0x1021`, valor inicial `0xFFFF`, calculado sobre todo o texto **incluindo** o `6304` do próprio campo do CRC, e escrito como 4 caracteres hexadecimais maiúsculos.
- Os exemplos oficiais do manual são os **valores esperados dos testes**.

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
| CI | GitHub Actions |
| Ambiente | Docker |

### Pendentes
| Assunto | O que falta definir |
|---|---|
| Testes | Minitest (padrão do Rails, sem dependência extra) ou RSpec (muito usado no mercado). Decidir na primeira tarefa |
| Banco | MariaDB (igual ao Log Invest) ou PostgreSQL. Decidir na fase 2 |
| Regras do BR Code | Confirmar no manual oficial (seção 3) |
| Webhook simulado | Fazer ou não |

## 5. Backlog da fase 1 (proposta)

1. Estudar o manual do BR Code e confirmar a seção 3 (sem código).
2. Estrutura do projeto Ruby: `Gemfile`, rubocop e o primeiro teste rodando.
3. Função que monta um campo (ID + tamanho + valor), com testes.
4. Montagem do código completo, incluindo os campos aninhados.
5. CRC16, testado contra os exemplos oficiais.
6. Validações (tamanhos, valor, acentos) com mensagens claras.
7. Conferência no app de um banco real.
8. README e GitHub Actions.

## 6. Instruções gerais para agentes

1. Ler este documento antes de propor alterações.
2. O código atual é a fonte de verdade da implementação.
3. Respeitar as decisões confirmadas e diferenciar o que está pendente.
4. Não inventar regras do Pix: confirmar na especificação oficial.
5. Não implementar funcionalidades: orientar o proprietário a implementar.
6. Priorizar soluções simples; não introduzir dependências sem justificativa.
7. Não confundir este projeto com o Log Invest nem com projetos profissionais do proprietário.

**Princípio fundamental:** o objetivo não é só entregar um projeto funcionando, mas construir um projeto de qualidade enquanto o proprietário ganha autonomia técnica.