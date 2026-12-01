# Decisões de design — DentAgenda backend

Cada decisão tem status. **Fechada** pode virar schema/código. **Parcial** tem itens em
"Em aberto" que precisam fechar antes de virar código.

| #    | Decisão                                         | Status                       |
|------|-------------------------------------------------|------------------------------|
| D1   | Separação entre Cliente e Login                 | Fechada                      |
| D1.1 | Identificação e contato do Cliente              | Fechada (pendência Colzani)  |
| D2   | Funcionário autentica pela própria tabela       | Fechada quanto à autenticação|
| D3   | Autenticação em dois endpoints                  | Fechada                      |
| D4   | `pacienteDesde`                                 | Fechada                      |
| D5   | Registro de tentativas de login                 | Fechada                      |
| D6   | Banco de dados: PostgreSQL                      | Fechada                      |
| D7   | Linguagem: TypeScript no Node                   | Fechada                      |
| D8   | Repositório e ambiente de desenvolvimento       | Fechada                      |
| D9   | Sessão: JWT curto + refresh revogável           | Fechada                      |
| D10  | Papéis e administração                          | Fechada                      |
| D11  | Procedimento                                    | Parcial                      |
| D12  | Disponibilidade dos dentistas                   | Fechada                      |
| D13  | Consulta: criação e estados                     | Fechada                      |
| D14  | Cancelamento e remarcação                       | Fechada                      |
| D15  | Ativação de conta de paciente já cadastrado     | Parcial                      |
| D16  | SMS e e-mail simulados no MVP                   | Fechada                      |
| D17  | Framework HTTP e organização do código          | Fechada                      |
| D18  | Modelo de dados do domínio                      | Parcial                      |
| D19  | Tabelas e regras de autenticação                | Fechada                      |
| D20  | Convenções da API e rotas de autenticação       | Fechada                      |
| D21  | Rotas de cadastro                               | Fechada                      |
| D22  | Rotas de horários livres e consultas            | Fechada                      |
| D23  | Estrutura do código, erros, testes e ambiente   | Fechada                      |
| D24  | Códigos de erro genéricos e objetos de resposta | Fechada                      |
| D25  | Regras de implementação não fixadas antes       | Fechada                      |
| D26  | Postgres do Docker na porta 5433 do host        | Fechada                      |
| D27  | Login: a 3ª falha e o tempo de resposta         | Fechada                      |
| D28  | E-mail sempre em minúsculas                     | Fechada                      |
| D29  | Rotação do refresh mantém o prazo da sessão     | Fechada                      |
| D30  | Front integrado à API em fatias                 | Fechada (área do paciente na D35, testes de tela na D36) |
| D31  | Ajustes de segurança da auditoria               | Fechada                      |
| D32  | Defesas de borda: helmet, limite por IP, CORS   | Fechada (proxy e refresh na D40) |
| D33  | Agenda e consultas no front (F3)                | Fechada                      |
| D34  | Swagger gerado dos schemas Zod                  | Fechada                      |
| D35  | Área do paciente no front                       | Fechada (pendência Colzani)  |
| D36  | Testes de tela no front                         | Fechada                      |
| D37  | Telas de administração e disponibilidade        | Fechada                      |
| D38  | Pedidos simultâneos em login, refresh e códigos | Fechada                      |
| D39  | Qualidade: acessibilidade, botões, papéis, relógio | Fechada                    |
| D40  | Produção: proxy, limite por IP, índices e retenção | Fechada (prazo com a Colzani) |
| D41  | Roteiro de demonstração e paciente de exemplo     | Fechada                      |
| D42  | Logout local e versões sequenciais de observação | Aprovada em 2026-11-09       |
| D43  | Falhas de notificação após cancelamento e remarcação | Implementada (issue #1 parcial) |
| D44  | Códigos e alterações de canal de acesso          | Implementada                 |
| D45  | Reinício dos serviços contínuos da demonstração | Fechada (ensaio no destino pendente) |
| D46  | Apresentação exclusivamente local no Windows | Fechada (sem exposição externa) |
| D51  | Limites técnicos dos inteiros de procedimento    | Fechada                      |

## D1 — Separação entre Cliente e Login

> **Status: fechada.**

**O quê:**
Duas tabelas: `Cliente` (cliente.id, nome, cpf, telefone, e-mail, nascimento, convênio, criadoEm, pacienteDesde) e `Login` (id, clienteId FK único para Cliente.id, senha). Nem todo cliente tem linha em Login. A ligação entre as duas é o `clienteId`, não o e-mail.

**Por quê:**
"Senha obrigatória só se tiver login" é uma regra condicional que NOT NULL não expressa numa tabela única. Exemplo: paciente cadastrado por telefone pela secretária não tem login — senha ficaria null nele, e nada no banco distingue esse caso de um bug (login sem senha). Numa tabela onde toda linha É um login, senha volta a ser NOT NULL de verdade, garantido pelo banco.

**Alternativa descartada:**
Tabela única `Cliente` com `senha` nullable. Quebrava porque não havia como o schema garantir "todo login tem senha" — a regra ficava só no código da aplicação.

## D1.1 — Identificação e contato do Cliente

> **Status: fechada**, com uma pendência externa (Colzani).
> Substitui a versão anterior ("e-mail mora só em `Cliente`"), que usava o e-mail para login.

**O quê:**
- `cpf`: UNIQUE, NOT NULL. É o identificador de login do cliente.
- `email`: só contato. Nullable, sem UNIQUE.
- `telefone`: NOT NULL, sem UNIQUE. É o canal de recuperação de senha (ver D3).
- `criadoEm`: data em que a linha de `Cliente` foi criada.

**Por quê:**
CPF é um por pessoa; e-mail e telefone são compartilhados em família (a mãe coloca os dela no cadastro do filho), então não identificam ninguém. O telefone é sempre informado — pela secretária ou no autocadastro. O CPF começa NOT NULL porque relaxar depois é uma migration trivial; endurecer depois exigiria que toda linha já tivesse valor.

**Alternativas descartadas:**
- *Login por e-mail:* ambíguo quando mãe e filho compartilham e-mail e os dois têm login.
- *`cpf` nullable:* viraria a regra condicional "CPF obrigatório só para quem tem login", que a D1 recusou.
- *`telefone` UNIQUE:* impede cadastrar o filho com o telefone da mãe — mesmo motivo que tirou o UNIQUE do e-mail.

**Pendente (Colzani):**
- A clínica atende crianças. Verificar se as que ela atende têm CPF (certidões recentes já saem com CPF — confirmar a partir de quando).
- A clínica atende estrangeiros sem CPF? Se sim, revisar o NOT NULL.

## D2 — Funcionário autentica pela própria tabela

> **Status: fechada** quanto à autenticação. Demais campos de `Funcionario` e permissões por categoria ainda não definidos.

**O quê:**
Tabela `Funcionario` com `email` (corporativo) UNIQUE NOT NULL, `senha` NOT NULL e `categoria` ∈ {RECEPCIONISTA, DENTISTA}. Não existe tabela de login separada para funcionário.

**Por quê:**
A separação da D1 existe porque nem todo cliente tem login. Todo funcionário tem, então nenhuma linha teria senha nula e o NOT NULL garante a regra direto. Ter mais dados do funcionário na tabela não é motivo para separar a senha.

**Alternativa descartada:**
Tabela `LoginFuncionario` espelhando a D1 — uma tabela a mais sem nenhuma regra a mais para garantir.

**Em aberto:**
- O que cada categoria (e o cliente) pode fazer — matriz de permissões. Parcialmente
  decidida na D10; o restante depende de D13 e D14.

## D3 — Autenticação em dois endpoints

> **Status: fechada** (pendências resolvidas pela D16 e pela D19).

**O quê:**
- Login de cliente (CPF + senha) e login de funcionário (e-mail + senha) são endpoints separados. Identificador em formato inválido → erro, sem tentar autenticar.
- CPF/e-mail inexistente e senha errada recebem a **mesma** mensagem de erro.
- Recuperação de senha **entra no MVP**: cliente recebe código por SMS no telefone cadastrado; funcionário, por e-mail. Código de 6 dígitos, válido por 10 min, 3 tentativas.
- ~~Mais de 4 pedidos de código → erro e espera de 5 min.~~ Substituído pela D19: no máximo
  3 pedidos por hora e 5 por dia por identificador.

**Por quê:**
- *Endpoints separados:* cliente e funcionário precisam de regras de proteção diferentes. Todos os funcionários saem pelo mesmo IP público da clínica (NAT), então bloqueio por IP no login de funcionário travaria a recepção inteira. Endpoints separados deixam cada regra explícita, sem adivinhar o tipo de usuário pelo formato do identificador.
- *Mensagem única:* evita enumeração de contas — o atacante não descobre quais CPFs/e-mails existem.
- *Recuperação no MVP:* login sem recuperação não é login completo.

**Alternativa descartada:**
Um endpoint só, detectando o formato do identificador.

**Em aberto:**
1. ~~Limite de pedidos de código.~~ Fechado pela D19 (a regra antiga permitia ~1.150 SMS/dia por CPF).
2. ~~Endpoint de recuperação também pode vazar enumeração.~~ Fechado pela D19: resposta sempre igual.
3. ~~Onde o código de recuperação fica guardado. Cliente e funcionário recebem código — uma
   tabela com FK para quem?~~ Fechado pela D19: `CodigoVerificacao`, sem FK (decidido junto com
   o código de ativação da D15 e o refresh token da D9).
4. ~~Provedor de SMS e de e-mail.~~ Fechado para o MVP pela D16 (envio simulado).

## D4 — `pacienteDesde`

> **Status: fechada.**

**O quê:**
`pacienteDesde` em `Cliente` significa "início do vínculo com a clínica". Paciente novo: data do cadastro. Paciente antigo (histórico em papel, anterior ao sistema): informada pela secretária. A secretária pode corrigir o valor depois.

**Por quê:**
Quem se cadastra já é paciente, mesmo que falte à primeira consulta. O histórico anterior ao sistema não está em `Consulta`, e a secretária é a fonte confiável dessa data — o paciente pode não lembrar.

**Alternativa descartada:**
Derivar da primeira consulta. Quem se cadastrou e faltou também é paciente, e o histórico em papel nunca estaria em `Consulta`.

**Em aberto:**
1. ~~Para paciente novo o valor repete `criadoEm`. Justificar por que aqui é aceitável.~~
   Fechado: não é o mesmo fato. `criadoEm` é quando a linha nasceu e nunca muda; `pacienteDesde`
   é um dado de negócio editável. Os dois divergem exatamente no paciente antigo — por isso os dois existem.
2. ~~Nulabilidade.~~ Fechado: **NOT NULL**, começa com a data do cadastro (autocadastro ou
   recepção) e a recepção corrige depois. Nenhum NULL com significado escondido.

## D5 — Registro de tentativas de login

> **Status: fechada** (pendências resolvidas pela D19).

**O quê:**
Tabela de eventos com uma linha por tentativa de login (cliente e funcionário): identificador digitado (texto, **sem FK**), IP, data/hora e resultado (sucesso/falha). Acertos também são gravados.
- *Bloqueio da conta:* 3 falhas com o mesmo identificador depois do último acerto → conta bloqueada até redefinir a senha.
  Para **funcionário**, o bloqueio dura 15 min (D19).
  Para **cliente**, o bloqueio impede novos logins, inclusive com senha correta; falhas anônimas
  não revogam sessões já autenticadas nem impedem seu refresh válido. Essa proteção é parcial:
  um terceiro que conhece o CPF ainda pode bloquear novos logins até a redefinição da senha.
- ~~*Bloqueio por IP:* só no endpoint de cliente (ver D3).~~ Fora do MVP (D19).

**Por quê:**
O fato registrado é a tentativa, não a pessoa — por isso CPF inexistente também é gravado e bloqueia igual, sem permitir enumeração pelo comportamento do bloqueio. Acertos ficam gravados porque marcam o ponto a partir do qual se contam as falhas e preservam o histórico de ataque.

**Alternativas descartadas:**
- *Contador em `Login`/`Cliente`:* não registra CPF inexistente.
- *Gravar a senha digitada:* tentativas erradas costumam ser quase-senhas e vazariam em texto puro.
- *Apagar as linhas no acerto:* perde o histórico ("alguém tentou invadir a conta do Marcos ontem?").
- *Bloqueio permanente desbloqueado pela secretária:* qualquer um com o CPF de um paciente travaria a conta dele e a recepção.

**Em aberto:**
1. ~~Regra por IP.~~ Fechado pela D19: fora do MVP.
2. ~~Identificador em uma coluna ou duas?~~ Fechado pela D19: uma coluna + `tipo`.
3. ~~Como a redefinição de senha aparece no registro.~~ Fechado pela D19: linha com resultado `REDEFINICAO`.
4. ~~O bloqueio "até redefinir" vale também para funcionário?~~ Fechado pela D19: não, 15 min.

## D6 — Banco de dados: PostgreSQL

> **Status: fechada.**
> Substitui a intenção declarada de MySQL, que nunca chegou a ser justificada.

**O quê:**
PostgreSQL como banco do backend.

**Por quê:**
O conflito de horário (D12, D13) é a regra mais importante do agendamento, e o PostgreSQL
consegue garanti-la no próprio banco: uma *exclusion constraint* sobre
(dentista, intervalo `[inicio, fim)`) recusa duas consultas confirmadas sobrepostas do mesmo
dentista — inclusive quando dois pedidos chegam ao mesmo tempo (paciente pelo sistema e
recepção pelo telefone, no mesmo horário). É o mesmo princípio da D1: a regra fica garantida
pelo banco, não só pelo código.

**Alternativa descartada:**
MySQL. Não tem exclusion constraint; a regra de sobreposição ficaria só na aplicação
(transação + lock), e um bug no código vira consulta dupla.

**Custo aceito:**
O Prisma não declara exclusion constraint no `schema.prisma`. Ela entra numa migration SQL
escrita à mão (precisa da extensão `btree_gist`).

## D7 — Linguagem: TypeScript no Node

> **Status: fechada.**

**O quê:**
Backend em TypeScript, rodando em Node.js.

**Por quê:**
- O Prisma gera tipos a partir do schema: campo renomeado ou removido quebra na compilação,
  não em produção.
- Os schemas de validação de entrada viram o contrato da API, que o front pode reaproveitar.
- Dois devs mexendo no mesmo backend: o tipo é documentação que o compilador confere.

**Alternativa descartada:**
JavaScript (ESM), igual ao front. Sem passo de build, mas erro de campo ou de contrato só
aparece em execução.

**Custo aceito:**
Passo de build/execução (`tsc` / `tsx`).

## D8 — Repositório e ambiente de desenvolvimento

> **Status: fechada.**

**O quê:**
- Backend na pasta `backend/` deste repositório, com `package.json` próprio (front e back não
  compartilham dependências).
- ~~`backend/schema` (rascunho em texto) vira `backend/prisma/schema.prisma`.~~ Feito na Tarefa 2 do
  plano; o rascunho foi apagado.
- PostgreSQL de desenvolvimento roda em Docker Compose.
- Credenciais do banco ficam em variável de ambiente (`.env`), fora do git.

**Por quê:**
- *Mesmo repositório:* mudança de contrato da API e a mudança do front que a consome entram
  no mesmo commit.
- *Docker Compose:* os dois devs sobem a mesma versão do Postgres com um comando.

**Alternativas descartadas:**
- *Repositório separado:* o contrato teria que ser sincronizado à mão entre dois repositórios.
- *Postgres instalado na máquina:* cada dev configura à mão e as versões divergem.
- *Banco na nuvem (Neon/Supabase):* depende de internet para desenvolver.

**Pré-requisitos:**
- `.gitignore` cobre `.env` (incluído antes do primeiro commit do backend).
- Docker Desktop instalado nas duas máquinas.

## D9 — Sessão: JWT curto + refresh revogável

> **Status: fechada** (pendências resolvidas pela D19).

**O quê:**
O login devolve um *access token* JWT de vida curta (proposta: 15 min) e um *refresh token*
em cookie `httpOnly`. O refresh fica guardado no banco (só o hash) e pode ser revogado.

**Por quê:**
- A redefinição de senha (D3) precisa derrubar sessões já abertas. Falhas anônimas de login
  (D5) não têm autoridade para encerrá-las: o bloqueio limita novos logins, sem revogar sessões.
  Um JWT sozinho não pode ser revogado antes de expirar; a sessão guardada no banco é conferida
  em cada pedido autenticado (D31), permitindo revogar também o acesso imediatamente.
- Cookie `httpOnly`: o JavaScript da página não lê o refresh, então um XSS não rouba a sessão longa.

**Alternativas descartadas:**
- *Só JWT longo (ex.: 8 h):* senha redefinida não derruba sessão já aberta.
- *Sessão no servidor (cookie + tabela, sem JWT):* também é revogável e é mais simples.
  Foi preterida para manter a stack declarada (JWT) — motivo fraco; pode ser reaberta.

**Em aberto:**
1. ~~Validade do refresh e rotação.~~ Fechado pela D19.
2. ~~Tabela de refresh.~~ Fechado pela D19: `RefreshToken` com FK exclusiva.
3. ~~CSRF.~~ Fechado pela D19.

## D10 — Papéis e administração

> **Status: fechada.**

**O quê:**
- Papéis: **CLIENTE** (quem tem linha em `Login`), **RECEPCIONISTA**, **DENTISTA** e **admin**.
- `Funcionario.categoria` ∈ {RECEPCIONISTA, DENTISTA} (como na D2) + `isAdmin` boolean
  NOT NULL, padrão `false`.

Permissões já decididas:

| Papel          | Pode                                                                      |
|----------------|---------------------------------------------------------------------------|
| Admin          | Gerenciar funcionários, procedimentos (D11) e grades semanais (D12)       |
| Recepcionista  | Gerenciar pacientes, consultas de qualquer paciente e bloqueios (D12); marcar REALIZADA; ver pendentes (D13) |
| Dentista       | Ver **só a própria** agenda; criar e cancelar consultas da própria agenda; cadastrar os próprios bloqueios; marcar REALIZADA nas próprias consultas |
| Cliente        | Ver horários livres, criar e cancelar as próprias consultas               |

*Dentista só na própria agenda:* ele não vê a agenda dos colegas, então também não cria nem
cancela consulta nela.

**Por quê `isAdmin` separado da categoria:**
O dono da clínica atende como dentista e também administra. Com ADMIN como categoria ele
precisaria de duas contas — dois e-mails, já que a D2 exige e-mail UNIQUE — e as consultas
dele ficariam presas a uma conta diferente da que administra.

**Alternativas descartadas:**
- *ADMIN como categoria:* obriga o dono a ter duas contas (acima).
- *Recepção administra tudo:* qualquer recepcionista criaria contas e mudaria preços.
- *Dentista e recepção com as mesmas permissões:* nenhum controle.

**Em aberto:**
1. ~~Dentista vê a agenda dos outros? Cria/cancela consulta? Cadastra o próprio bloqueio?~~
   Fechado: não vê; cria/cancela e bloqueia só na própria agenda (tabela acima).
2. ~~Quem marca a consulta como REALIZADA.~~ Fechado: o dentista da consulta e a recepção — o
   dentista marca ao terminar, a recepção corrige se ele esquecer.
3. ~~Quem pode ver dados de saúde do paciente (dado sensível pela LGPD).~~ Fechado pela D18:
   funcionários e o próprio paciente leem e escrevem.
4. ~~O que impede a clínica de ficar sem nenhum admin?~~ Fechado: o sistema recusa tirar o
   `isAdmin` ou desativar o último admin ativo.

## D11 — Procedimento

> **Status: parcial.**

**O quê:**
- Tabela `Procedimento` com `nome`, `duracaoMinutos` e `precoCentavos` (inteiro).
- O preço é só exibição ("Valor estimado" na tela de agendamento). A consulta **não** copia o preço.
- No MVP, todo dentista faz todo procedimento.

**Por quê:**
- *Duração no procedimento:* sem ela não há como calcular os horários livres (D12) nem o fim
  da consulta (D13).
- *Preço em centavos inteiros:* o protótipo usa string (`'180,00'`), que não ordena nem soma;
  `float` tem erro de arredondamento.

**Alternativas descartadas:**
- *Duração fixa por slot:* procedimento longo viraria vários agendamentos.
- *Quem agenda escolhe a duração:* o paciente não sabe quanto tempo reservar.
- *Consulta guarda o preço do dia:* é decisão do Financeiro, que está fora do MVP.
- *Tabela `DentistaProcedimento`:* adiada — no MVP todos fazem tudo.
- *Sem preço:* a tela perderia o "Valor estimado".

**Em aberto:**
1. Lista real de procedimentos, durações e preços (Colzani).
2. ~~Procedimento que deixa de ser oferecido não pode ser apagado se já tem consultas. Desativar?~~
   Fechado pela D18: coluna `ativo`.
3. Se a clínica tiver especialistas, `DentistaProcedimento` volta para a mesa.

## D12 — Disponibilidade dos dentistas

> **Status: fechada.**

**O quê:**
- **Grade semanal** por dentista: faixas de (dia da semana, início, fim).
  Ex.: segunda 08:00–12:00 e 14:00–18:00. O almoço é o intervalo entre duas faixas.
- **Bloqueio:** período (início, fim) em que um dentista não atende — férias, curso, feriado.
- **Horário livre** = faixas da grade − bloqueios − consultas não canceladas (CONFIRMADA e REALIZADA; ver D18).
- Para o paciente, os horários de início oferecidos **andam no passo da duração do procedimento**, contados a
  partir do início de cada faixa. Limpeza de 60 min na faixa 08:00–12:00 → 08:00, 09:00,
  10:00, 11:00. A consulta precisa caber inteira dentro de uma faixa.
- **Sem limites** para o paciente no MVP: sem antecedência mínima, sem horizonte máximo,
  sem máximo de consultas futuras.

**Por quê:**
- *Grade por dentista:* os dentistas não atendem todos no mesmo horário. O protótipo tinha
  uma lista fixa com `11:30` e `12:00` desabilitados no código, sem noção de disponibilidade.
- *Passo = duração:* escolha do grupo. Consequência aceita: pode sobrar buraco. Se uma
  avaliação de 30 min ocupa 08:30–09:00, a limpeza de 60 min não é oferecida às 08:00 e
  os 30 min das 08:00 ficam vazios para ela.
- *Sem limites:* escopo do MVP. Risco aceito: um paciente pode reservar muitos horários.

**Alternativas descartadas:**
- *Horário único da clínica:* não cobre dentista que atende só alguns dias.
- *Recepção abre cada horário à mão:* trabalho manual demais.
- *Passo fixo de 30 ou 15 min:* preterido pelo grupo.

**Em aberto:**
1. ~~Feriado/clínica fechada: um bloqueio por dentista, ou bloqueio sem dentista?~~
   Fechado pela D18: um bloqueio por dentista, criados em lote.
2. ~~Fuso horário.~~ Fechado pela D18: UTC (`timestamptz`), grade lida em `America/Sao_Paulo`.
3. ~~A recepção também fica presa ao passo?~~ Fechado: **a clínica (recepção e dentista) encaixa
   em qualquer minuto livre** (múltiplo de 5 min — D22) dentro da grade; só o paciente fica preso ao passo. Resolve os
   buracos que o passo cria. O banco continua impedindo sobreposição (D18).
4. ~~Bloqueio criado em cima de consulta já confirmada.~~ Fechado pela D18: o bloqueio é recusado.
5. ~~Grade alterada quando já existem consultas futuras fora da nova grade.~~ Fechado: a mudança
   é aceita, nenhuma consulta é cancelada sozinha, e a resposta lista as consultas futuras que
   ficaram fora da nova grade para a recepção resolver. *Descartados:* recusar a mudança (trava
   o admin) e cancelar automaticamente (paciente perde a consulta sem ninguém decidir).

## D13 — Consulta: criação e estados

> **Status: fechada.**
> Substitui o esboço anterior (criado → aguardando confirmação do médico → aguardando
> confirmação do paciente → concluída).

**O quê:**
- Criada **pelo paciente no sistema** (escolhe um horário livre) ou **pela recepção**
  (paciente liga). Nos dois casos nasce **CONFIRMADA** — não há aprovação.
- Estados: `CONFIRMADA` → `REALIZADA` (marcada à mão) ou `CANCELADA`. Não existe `FALTOU` no MVP.
- Dois pedidos para o mesmo horário: o segundo recebe erro (garantido pelo banco, D6).
- Remarcar = cancelar + criar nova (D14).

**Por quê:**
- *Nasce confirmada:* o paciente só vê horários que já estão livres na grade; não sobra
  nada para a clínica aprovar.
- *Sem FALTOU:* escopo do MVP. Consequência aceita: não comparecimento não é registrado, e
  consulta passada que ninguém marcou continua CONFIRMADA.

**Alternativas descartadas:**
- *Nasce pendente e a clínica aprova:* o esboço anterior. Etapa sem decisão real a tomar.
- *Só a clínica cria:* o paciente teria que ligar sempre.
- *Passou do horário → REALIZADA automaticamente:* o histórico mentiria sobre as faltas.

**Campos implicados** (ainda não é schema):
paciente (`Cliente`), dentista (`Funcionario` DENTISTA), procedimento, `inicio`, `fim`, `status`.
`fim` é guardado, não derivado: se a duração do procedimento mudar, a consulta já marcada
mantém o horário que reservou — e a exclusion constraint (D6) precisa do intervalo na própria linha.

**Em aberto:**
1. ~~Quem marca REALIZADA.~~ Fechado na D10: dentista da consulta e recepção.
2. ~~"Observações clínicas" (campo do protótipo) entra? Quem lê?~~ Fechado pela D18.
3. ~~Registrar quem criou a consulta?~~ Fechado pela D18: não entra — nenhuma regra do MVP depende disso.
4. ~~Consulta CONFIRMADA com horário já passado.~~ Fechado: um endpoint lista as consultas
   CONFIRMADAS com `fim` no passado ("pendentes") para a recepção marcar. Nada muda sozinho.

## D14 — Cancelamento e remarcação

> **Status: fechada.**

**O quê:**
- Clínica e paciente podem cancelar uma consulta CONFIRMADA.
- Paciente com **24 h ou mais** de antecedência: cancela sem justificativa.
- Paciente com **menos de 24 h**: cancela, mas a **justificativa é obrigatória**. O front abre
  um popup; o backend recusa o pedido que chegar sem justificativa.
- Remarcar = cancelar a consulta original + criar uma nova, com a mesma regra de 24 h.

**Por quê:**
- *Justificativa em vez de proibição:* proibir o cancelamento não faz o paciente aparecer —
  só faz a clínica não ficar sabendo da falta.
- *Remarcar como cancelar + criar:* o histórico fica fiel (a original aparece cancelada) e a
  nova consulta passa pela mesma checagem de horário livre.

**Alternativas descartadas:**
- *Proibir cancelamento com menos de 24 h:* acima.
- *Editar data/hora na mesma consulta:* perde o registro do horário original.
- *Só a clínica remarca:* o paciente teria que ligar.

**Em aberto:**
1. ~~Campos de cancelamento (quando, quem cancelou, justificativa).~~ Fechado pela D18.
2. ~~A clínica também precisa justificar?~~ Fechado: não. Justificativa é obrigatória só para o
   paciente com menos de 24 h.
3. ~~Paciente pode cancelar depois do horário de início?~~ Fechado: não. Depois do início,
   cancelar não libera horário para ninguém e mascararia a falta. Só a clínica cancela.
4. ~~Cancelamento com menos de 24 h tem consequência?~~ Fechado: nenhuma no MVP além da
   justificativa — coerente com "sem limites" (D12) e "sem FALTOU" (D13).
5. ~~Paciente é avisado quando a clínica cancela?~~ Fechado: sim, por SMS pela interface da D16
   (simulado no MVP).

## D15 — Ativação de conta de paciente já cadastrado

> **Status: parcial.**

**O quê:**
Paciente cadastrado pela recepção (`Cliente` sem `Login`, D1) que tenta se autocadastrar com
o mesmo CPF recebe um código por SMS **no telefone que a clínica já tem**. Só depois de
informar o código ele cria a senha (linha em `Login`).

**Por quê:**
CPF não é segredo. Sem verificar o telefone, qualquer pessoa com o CPF de um paciente criaria
a senha e veria o histórico dele. O telefone cadastrado pela clínica é o dado que o atacante
não controla.

**Alternativas descartadas:**
- *Bloquear e mandar ligar para a clínica:* trabalho manual para a recepção, e a mensagem
  confirma que aquele CPF é paciente (enumeração).
- *Criar a senha direto:* qualquer um toma a conta.

**Em aberto:**
1. ~~Enumeração no autocadastro.~~ Fechado pela D19: sempre verifica telefone por SMS e responde igual.
2. ~~CPF que já tem `Login`.~~ Fechado pela D19: mesma resposta; o SMS orienta a recuperar a senha.
3. Paciente trocou de telefone e a clínica tem o antigo: só a recepção resolve?
   (Pergunta em `docs/pendencias-colzani.md`.)
4. ~~Código igual ao da D3? Mesma tabela?~~ Fechado pela D19: sim, `CodigoVerificacao`.
5. ~~Custo de SMS por autocadastro.~~ Fechado pela D19: entra no mesmo limite de 3/h e 5/dia.

## D16 — SMS e e-mail simulados no MVP

> **Status: fechada.**

**O quê:**
O envio de mensagens fica atrás de uma interface (enviar para um destino uma mensagem). No MVP,
a única implementação escreve a mensagem no log do servidor. Um provedor real entra depois
como outra implementação, sem mudar regra de negócio. Fecha a D3.4 para o MVP.

**Por quê:**
Provedor de SMS cobra por mensagem e exige conta; o projeto acadêmico não precisa disso para
demonstrar o fluxo. A interface isola a troca futura.

**Alternativa descartada:**
Provedor real já no MVP (Zenvia, Twilio etc.).

**Cuidado:**
A implementação de log escreve códigos de recuperação e ativação em texto puro. Ela não pode
rodar em produção — o servidor deve se recusar a subir com ela fora do ambiente de desenvolvimento.

## D17 — Framework HTTP e organização do código

> **Status: fechada.**

**O quê:**
- **Express** como framework HTTP, com **Zod** validando toda entrada (body, params, query).
- Código organizado **por domínio**: `auth`, `pacientes`, `funcionarios`, `procedimentos`,
  `disponibilidade`, `consultas`. Cada domínio tem as mesmas camadas:
  rota → controller → service → Prisma.
  - *Rota:* liga URL + método ao controller e aplica autenticação/papel (D10).
  - *Controller:* valida a entrada com Zod e traduz resultado/erro em resposta HTTP.
  - *Service:* regra de negócio (24 h do cancelamento, horários livres etc.). Não conhece HTTP.
- Testes com **Vitest + Supertest**, contra um Postgres real no Docker (D8) — a exclusion
  constraint (D6) só existe no Postgres, então banco simulado não testaria a regra principal.

**Por quê:**
- *Express:* era a stack declarada, é o framework Node mais documentado, e nenhum requisito
  da clínica (volume baixo de requisições) pede o desempenho do Fastify.
- *Zod:* o Express não valida nada sozinho. Os schemas Zod também servem de contrato da API
  para o front (D7).
- *Por domínio:* cada dev pega domínios diferentes sem mexer nos mesmos arquivos.
- *Service sem HTTP:* a regra de negócio é testada direto, sem subir servidor.

**Alternativas descartadas:**
- *Fastify:* validação embutida e mais rápido, mas troca a stack declarada sem necessidade.
- *NestJS:* injeção de dependência e decorators — curva de aprendizado alta para 2 devs num
  projeto acadêmico; o framework pesaria mais que o domínio.
- *Organização por camada* (`controllers/`, `services/` na raiz): uma mudança em consultas
  espalha arquivos por quatro pastas.

## D18 — Modelo de dados do domínio

> **Status: parcial.**
> Cruza o rascunho `backend/schema` com D1–D17. Tabelas de autenticação (refresh, códigos,
> tentativas) ficam para a próxima decisão. Implementada em `backend/prisma/schema.prisma`.

**Convenções de todas as tabelas:**
- Datas com hora em `timestamptz` (UTC). A grade semanal é lida no fuso `America/Sao_Paulo`.
- Senhas guardadas só como hash (`senhaHash`, 60 caracteres — bcrypt). Renomeado de `senha`
  para que o nome não sugira texto puro.
- Nada é apagado se outra tabela aponta para ele: `Funcionario` e `Procedimento` têm `ativo`.
  Apagar quebraria o histórico de consultas; sem `ativo`, ex-funcionário continuaria logando.

### Tabelas

**Cliente** (D1, D1.1, D4)

| Coluna         | Tipo / restrição           | Por que existe                                                      |
|----------------|----------------------------|---------------------------------------------------------------------|
| nome           | NOT NULL                   | Identifica o paciente para a clínica                                |
| cpf            | UNIQUE NOT NULL            | Login do cliente (D1.1)                                             |
| telefone       | NOT NULL                   | Contato e canal de recuperação/ativação (D3, D15)                   |
| email          | NULL                       | Só contato (D1.1)                                                   |
| nascimento     | DATE NULL                  | Idade orienta o atendimento (criança, dose de anestésico). NULL = não informado (cadastro por telefone) |
| convenio       | NULL                       | Recepção precisa saber se é plano ou particular. NULL = particular   |
| criadoEm       | NOT NULL                   | D1.1                                                                |
| pacienteDesde  | DATE NOT NULL              | Início do vínculo com a clínica (D4)                                |

**EnderecoCliente** — 1:1 com Cliente, opcional

| Coluna                                   | Tipo / restrição          |
|------------------------------------------|---------------------------|
| clienteId                                | PK e FK → Cliente         |
| cep                                      | CHAR(8) NOT NULL          |
| logradouro, numero, bairro, cidade       | NOT NULL                  |
| uf                                       | CHAR(2) NOT NULL          |
| complemento                              | NULL                      |

*Por que tabela separada:* "se o paciente informou endereço, CEP, rua, número, cidade e UF são
obrigatórios" é regra condicional — o mesmo caso da D1. Com colunas NULL em `Cliente`, o banco
aceitaria endereço só com a cidade. Na tabela própria, toda linha **é** um endereço e o NOT NULL
vale de verdade. *Por que campos separados:* escolha do grupo.

**AlertaCliente** — risco clínico que o dentista vê antes de atender ("Alergia à Penicilina")

| Coluna                  | Tipo / restrição                    | Por que existe                                  |
|-------------------------|-------------------------------------|-------------------------------------------------|
| clienteId               | FK NOT NULL                         | De quem é o alerta                              |
| texto                   | TEXT NOT NULL                       | O alerta                                        |
| autor                   | {PACIENTE, CLINICA} NOT NULL        | Quem registrou                                  |
| autorFuncionarioId      | FK → Funcionario NULL               | Qual funcionário registrou                      |
| criadoEm                | NOT NULL                            | Quando                                          |
| removidoEm              | NULL                                | Remoção sem apagar a linha                      |
| removidoPorFuncionarioId| FK → Funcionario NULL               | Só funcionário remove                           |

- `CHECK`: `autor = 'CLINICA'` ⇔ `autorFuncionarioId` preenchido.
- `CHECK`: `removidoEm` e `removidoPorFuncionarioId` preenchidos juntos ou vazios juntos.
- *Por que uma linha por alerta, e não texto único em `Cliente`:* a regra "paciente só acrescenta,
  só funcionário remove" vale **por alerta**. Num texto único o banco não distingue o trecho que a
  clínica escreveu do que o paciente escreveu. Alerta removido não some: o histórico mostra que
  existiu e quem removeu.

**Login** (D1): `clienteId` FK UNIQUE, `senhaHash` NOT NULL.

**Funcionario** (D2, D10)

| Coluna      | Tipo / restrição                     | Por que existe                                   |
|-------------|--------------------------------------|--------------------------------------------------|
| nome        | NOT NULL                             | Identificação                                    |
| cpf         | UNIQUE NOT NULL                      | Identificação legal do funcionário               |
| email       | UNIQUE NOT NULL                      | Login do funcionário (D2)                        |
| senhaHash   | NOT NULL                             | D2                                               |
| categoria   | {RECEPCIONISTA, DENTISTA} NOT NULL   | D2, D10                                          |
| isAdmin     | boolean NOT NULL, padrão `false`     | D10                                              |
| cro         | UNIQUE NULL + `CHECK`                | Registro profissional exigido do dentista        |
| dataInicio  | DATE NOT NULL                        | Registro do vínculo com a clínica (ver Em aberto)|
| ativo       | boolean NOT NULL, padrão `true`      | Convenções, acima                                |

`CHECK (categoria <> 'DENTISTA' OR cro IS NOT NULL)` — todo dentista tem CRO, garantido pelo banco.

**Procedimento** (D11): `nome` UNIQUE NOT NULL, `duracaoMinutos` NOT NULL `CHECK > 0`,
`precoCentavos` NOT NULL `CHECK >= 0`, `ativo`.

**GradeHorario** (D12): `dentistaId` FK, `diaSemana` 0–6, `inicio` TIME, `fim` TIME,
`CHECK (inicio < fim)`. Faixas sobrepostas do mesmo dentista no mesmo dia: recusadas no service.

**Bloqueio** (D12): `dentistaId` FK **NOT NULL**, `inicio`, `fim`, `CHECK (inicio < fim)`.
- Feriado = um bloqueio por dentista, criados em lote por um único pedido.
- Bloqueio em cima de consulta CONFIRMADA é **recusado**, com a lista das consultas em conflito;
  a recepção cancela antes. Fica no service, dentro de uma transação — exclusion constraint
  não compara duas tabelas.

**Consulta** (D13, D14)

| Coluna                     | Tipo / restrição                          | Por que existe                              |
|----------------------------|-------------------------------------------|---------------------------------------------|
| clienteId                  | FK NOT NULL                               | Paciente                                    |
| dentistaId                 | FK → Funcionario NOT NULL                 | Quem atende                                 |
| procedimentoId             | FK NOT NULL                               | Define a duração (D11)                      |
| inicio, fim                | timestamptz NOT NULL, `inicio < fim`      | D13 (`fim` guardado, não derivado)          |
| status                     | {CONFIRMADA, REALIZADA, CANCELADA}        | D13                                         |
| observacao                 | TEXT NULL                                 | Anotação clínica do atendimento             |
| criadoEm                   | NOT NULL                                  | Momento do agendamento                      |
| canceladoEm                | NULL                                      | Base da regra de 24 h (D14)                 |
| canceladoPor               | {PACIENTE, CLINICA} NULL                  | A regra de 24 h só vale para o paciente     |
| canceladoPorFuncionarioId  | FK → Funcionario NULL                     | Qual funcionário cancelou                   |
| justificativa              | TEXT NULL                                 | D14                                         |

Restrições garantidas pelo banco:
1. Um dentista não tem duas consultas não canceladas sobrepostas (exclusion constraint, D6).
2. Um paciente não tem duas consultas não canceladas sobrepostas (exclusion constraint).
3. `status = 'CANCELADA'` ⇔ `canceladoEm` e `canceladoPor` preenchidos.
4. `canceladoPor = 'CLINICA'` ⇔ `canceladoPorFuncionarioId` preenchido.
5. Paciente que cancela com menos de 24 h tem justificativa:
   `CHECK (canceladoPor <> 'PACIENTE' OR inicio - canceladoEm >= interval '24 hours' OR justificativa IS NOT NULL)`.

Garantido só no service: `dentistaId` aponta para funcionário com categoria DENTISTA e ativo
(FK não olha colunas da linha apontada).

**HistoricoObservacao** — log das edições de `Consulta.observacao`

| Coluna              | Tipo / restrição                 | Por que existe                         |
|---------------------|----------------------------------|----------------------------------------|
| consultaId          | FK NOT NULL                      | Qual consulta                          |
| texto               | TEXT NULL                        | Texto **depois** da edição (NULL = apagado) |
| autor               | {PACIENTE, CLINICA} NOT NULL     | Quem editou                            |
| autorFuncionarioId  | FK → Funcionario NULL            | Qual funcionário editou                |
| editadoEm           | NOT NULL                         | Quando                                 |

- `CHECK`: `autor = 'CLINICA'` ⇔ `autorFuncionarioId` preenchido.
- Toda escrita em `Consulta.observacao` grava uma linha aqui **na mesma transação**, no service.
- Guarda o texto completo de cada versão: se o paciente apagar a anotação do dentista, a versão
  anterior continua no histórico.
- *Risco aceito:* o valor atual existe duas vezes (`Consulta.observacao` e a última linha do
  histórico). Uma escrita que pule o service deixa os dois divergentes.

**Padrão de autor** (usado em `Consulta.canceladoPor`, `AlertaCliente`, `HistoricoObservacao`):
enum {PACIENTE, CLINICA} + FK para o funcionário quando é a clínica. Quando é o paciente, ele já
é conhecido pela própria linha (`clienteId`), então não precisa de FK para `Cliente`.

### Permissões sobre dado clínico (fecha a D10.3)

| Dado                   | Lê                                | Escreve                               | Remove           |
|------------------------|-----------------------------------|---------------------------------------|------------------|
| `Consulta.observacao`  | Funcionários e o próprio paciente | Funcionários e o próprio paciente     | —                |
| `AlertaCliente`        | Funcionários e o próprio paciente | Funcionários e o próprio paciente     | Só funcionários  |
| `HistoricoObservacao`  | Funcionários e o próprio paciente | Ninguém direto (gravado pelo service) | Ninguém          |

**Por quê:** escolha do grupo. O paciente informa alergias e condições que a clínica precisa saber.
O histórico compensa o risco de o paciente alterar a anotação do dentista: nada se perde e
fica registrado quem mudou. Alerta não pode ser removido pelo paciente porque um alerta apagado
por engano faz o dentista atender sem saber da alergia.

**Alternativas descartadas:**
- *Dado clínico fora do MVP:* o protótipo já mostra alertas e observações.
- *Observação só para dentistas:* o grupo quer o paciente vendo o próprio registro.
- *Endereço em texto único:* escolha do grupo por campos separados.
- *Nascimento, convênio, endereço, CPF/CRO/dataInicio do funcionário fora do MVP:* o grupo
  decidiu manter o cadastro completo do rascunho e do protótipo.
- *Bloqueio sem dentista (NULL = clínica inteira):* o NULL carregaria um significado escondido.
- *`criadoPor` na Consulta:* nenhuma regra do MVP depende de quem criou.
- *Duas colunas de observação (da clínica e do paciente):* o grupo preferiu uma coluna só com
  histórico de quem editou.
- *Alertas em texto único em `Cliente`:* não permite "paciente só acrescenta" (acima).

**Em aberto:**
1. `dataInicio` do funcionário: nenhuma regra do sistema lê a coluna. Confirmar que é exigência
   de cadastro, não campo "por via das dúvidas".

## D19 — Tabelas e regras de autenticação

> **Status: fechada.**
> Fecha as pendências de D3, D5, D9 e quase todas da D15.

### Tabelas

**TentativaLogin** (D5)

| Coluna        | Tipo / restrição                          | Por que existe                                   |
|---------------|-------------------------------------------|--------------------------------------------------|
| identificador | TEXT NOT NULL, **sem FK**                 | CPF ou e-mail digitado, exista ou não (D5)        |
| tipo          | {CLIENTE, FUNCIONARIO} NOT NULL           | Define a regra de bloqueio que se aplica          |
| ip            | NOT NULL                                  | Histórico de ataque (D5); não há regra por IP     |
| ocorridoEm    | timestamptz NOT NULL                      | Janela de contagem                                |
| resultado     | {SUCESSO, FALHA, REDEFINICAO} NOT NULL    | `REDEFINICAO` zera a contagem (fecha D5.3)        |

Contagem: falhas do par (identificador, tipo) depois da última linha `SUCESSO` ou `REDEFINICAO`.
- **Cliente:** 3 falhas → bloqueado até redefinir a senha (D5).
- **Funcionário:** 3 falhas → bloqueado por 15 min a partir da 3ª falha.

**CodigoVerificacao** (D3, D15)

| Coluna        | Tipo / restrição                               | Por que existe                                   |
|---------------|------------------------------------------------|--------------------------------------------------|
| identificador | TEXT NOT NULL, **sem FK**                      | No cadastro de CPF novo ainda não existe linha para apontar |
| tipo          | {CLIENTE, FUNCIONARIO} NOT NULL                | Mesmo motivo da `TentativaLogin`                  |
| finalidade    | {RECUPERACAO, ATIVACAO, CADASTRO} NOT NULL     | Código de recuperar senha não pode criar conta    |
| destino       | TEXT NULL                                      | Telefone/e-mail para onde foi enviado. No `CADASTRO`, a confirmação precisa vir com o **mesmo** telefone — senão alguém recebe o código no próprio celular e cadastra outro número. NULL = nada enviado (abaixo) |
| codigoHash    | NOT NULL                                       | HMAC com segredo do servidor: banco vazado não entrega códigos válidos |
| criadoEm      | timestamptz NOT NULL                           | Limite de pedidos                                 |
| expiraEm      | timestamptz NOT NULL                           | 10 min (D3)                                       |
| tentativas    | int NOT NULL, padrão 0, `CHECK <= 3`           | 3 tentativas por código (D3)                      |
| usadoEm       | timestamptz NULL                               | Código vale uma vez só                            |

- **Limite:** no máximo **3 pedidos por hora e 5 por dia** por (identificador, tipo). Acima disso → erro.
- **Identificador inexistente também grava linha** (sem envio, `destino` NULL). Se não gravasse,
  o limite só disparasse para quem existe e revelaria a conta — mesmo princípio da D5.
- Código novo invalida os códigos anteriores ainda não usados da mesma finalidade.

**RefreshToken** (D9)

| Coluna        | Tipo / restrição                 | Por que existe                                   |
|---------------|----------------------------------|--------------------------------------------------|
| loginId       | FK → Login NULL                  | Sessão de cliente                                |
| funcionarioId | FK → Funcionario NULL            | Sessão de funcionário                            |
| tokenHash     | UNIQUE NOT NULL                  | SHA-256 do token (aleatório, alta entropia)      |
| criadoEm      | timestamptz NOT NULL             | —                                                |
| expiraEm      | timestamptz NOT NULL             | Validade (abaixo)                                |
| revogadoEm    | timestamptz NULL                 | Revogação e rotação                              |

`CHECK (num_nonnulls(loginId, funcionarioId) = 1)` — toda sessão é de exatamente uma conta.

*Por que aqui tem FK e nos códigos não:* a sessão sempre pertence a uma conta que já existe, e
"derrubar todas as sessões da conta" precisa achar as linhas pela chave.

### Regras

**Sessão** (fecha D9.1–D9.3)
- Access token JWT: **15 min**. Refresh: **cliente 30 dias, funcionário 12 h**.
- **Rotação:** cada uso do refresh revoga o atual e emite um novo. Reapresentar um token já
  revogado → **todas** as sessões daquela conta são revogadas (sinal de token roubado).
- Todas as sessões da conta caem quando: a senha é redefinida ou alterada, ou o funcionário é
  desativado (D18). O logout continua encerrando somente a sessão atual.
- O bloqueio de novos logins do cliente (D5) não revoga suas sessões já autenticadas: access e
  refresh continuam válidos até seus prazos ou outro motivo legítimo de revogação. Isso não
  resolve o bloqueio dirigido de novos logins por CPF, nem restaura sessões anteriormente revogadas.
- **Cookie:** `httpOnly`, `Secure` fora do desenvolvimento, `SameSite=Strict`, enviado só para a
  rota de refresh. A chamada de refresh exige também um cabeçalho próprio da aplicação.
  Consequência: front e API no mesmo site — no desenvolvimento, o Vite encaminha `/api` ao backend.

**Respostas que não revelam contas** (fecha D3.2, D15.1, D15.2)
- Recuperação e autocadastro respondem sempre: *"Se os dados estiverem corretos, enviamos um código."*
- Autocadastro **sempre** verifica telefone por SMS: CPF novo → telefone informado;
  CPF de paciente sem login → telefone cadastrado (D15); CPF que já tem login → SMS orientando
  a usar "Recuperar senha".

**Alternativas descartadas:**
- *Tabela `Usuario` base unificando cliente e funcionário:* desfaria a D1 e a D2.
- *Duas tabelas de refresh (cliente e funcionário):* duplicaria a regra de rotação.
- *FK nos códigos:* não existe linha para apontar no cadastro de CPF novo.
- *Refresh igual para todos (7 dias):* sessão esquecida aberta por dias no computador da recepção.
- *Funcionário bloqueado até redefinir:* e-mail de funcionário é fácil de adivinhar, e qualquer
  pessoa travaria a recepção.
- *Limite antigo (4 pedidos → 5 min):* permitia ~1.150 SMS por dia por CPF.
- *Regra por IP:* fora do MVP. **Risco aceito:** um robô pode testar muitos CPFs diferentes, 3
  vezes cada, sem barreira global.

## D20 — Convenções da API e rotas de autenticação

> **Status: fechada.**
> O contrato rota por rota fica em `docs/api.md`; aqui ficam os porquês.

**O quê:**
1. **IDs em UUID** em todas as tabelas expostas pela API.
2. **Senha:** 8 a 72 caracteres, sem regra de composição.
3. **Prefixo `/api` sem versão.**
4. **Erro em formato único** (`{ erro: { codigo, mensagem } }`) com status fixo por tipo
   (tabela em `docs/api.md`). Regra de negócio violada → 422; conflito de horário → 409.
5. **404 também para "existe, mas você não pode ver"**.
6. **Ativação (D15) não sobrescreve** o cadastro feito pela clínica: só cria a senha.
7. **Recuperação de senha sem rota de verificação do código**: código e senha nova vão juntos.

**Por quê:**
1. *UUID:* ID sequencial revela quantos pacientes a clínica tem e permite chutar o próximo.
   Com UUID, um esquecimento de checagem de permissão não vira acesso ao paciente vizinho por
   `id + 1`.
2. *Senha:* recomendação atual do NIST — comprimento protege mais que exigir símbolo, e regra
   de composição leva o paciente a anotar a senha. 72 é o limite do bcrypt (D18): acima disso
   o resto seria ignorado em silêncio.
3. *Sem versão:* só existe um cliente da API (o nosso front), que muda junto no mesmo repositório (D8).
4. *Erro único:* o front trata todos os erros num lugar só. 409 separado de 422 porque conflito
   de horário pede outra ação na tela (escolher outro horário).
5. *404:* responder 403 confirmaria que aquele paciente/consulta existe.
6. *Ativação:* quem tem o telefone pode criar a senha, mas os dados que a clínica conferiu não
   devem ser trocados por qualquer coisa digitada na tela de cadastro.
7. *Sem rota de verificação:* seria mais um ponto para testar códigos; o limite de 3 tentativas
   já vive no `confirmar`. Custo aceito: código errado só aparece no último passo da tela.

**Alternativas descartadas:**
- *INT sequencial (rascunho):* segurança dependeria 100% da checagem em toda rota.
- *Senha com letra e número / mínimo de 6:* acima.
- *Prefixo `/api/v1`:* versão sem segundo cliente que precise dela.
- *Rota `recuperacao/verificar`:* acima.

## D21 — Rotas de cadastro (pacientes, funcionários, procedimentos, grade, bloqueios)

> **Status: fechada.**
> Contrato em `docs/api.md`; aqui ficam os porquês das regras que não vieram de D1–D20.

**O quê:**
1. **Primeiro acesso do funcionário:** `POST /api/funcionarios` não recebe senha. A conta nasce
   com uma senha aleatória que ninguém conhece; o funcionário define a dele por "Recuperar senha".
2. **O paciente edita no próprio cadastro só** `email`, `convenio`, `nascimento` e o endereço.
   `nome` e `telefone` só pela recepção; `cpf` por ninguém.
3. **Bloqueio em lote é tudo ou nada:** um conflito em qualquer dentista cancela o pedido inteiro.
4. **Bloqueio é apagado de verdade** (`DELETE`), ao contrário de funcionário e procedimento.
5. **Desativar funcionário revoga todas as sessões dele.**

**Por quê:**
1. O admin nunca conhece a senha de ninguém, e não precisa de campo "trocar no primeiro login"
   nem de rota nova — reaproveita a recuperação (D3, D19).
2. O telefone é o canal de recuperação de senha (D3). Se o paciente pudesse trocá-lo, quem
   roubasse a sessão trocaria o telefone e tomaria a conta de vez. O nome identifica o
   paciente para a clínica.
3. Feriado aplicado pela metade (uns dentistas bloqueados, outros não) é pior que nenhum:
   a recepção acharia que bloqueou todos.
4. Nenhuma tabela aponta para `Bloqueio`, então apagar não quebra histórico.
5. Sem isso, o access/refresh de quem saiu da clínica continuaria valendo até expirar (D19).

**Alternativas descartadas:**
- *Admin define senha temporária:* admin conhece a senha e exige "trocar no primeiro login".
- *Paciente edita tudo menos CPF:* troca de telefone sem verificação (acima).
- *Paciente não edita nada:* liga para a clínica até para mudar o e-mail.
- *Bloqueio em lote parcial* (cria os que dá e lista os que falharam): acima.

## D22 — Rotas de horários livres e consultas

> **Status: fechada.**
> Contrato em `docs/api.md`; aqui ficam os porquês das regras que não vieram de D1–D21.

**O quê:**
1. **Remarcação atômica:** `POST /api/consultas/{id}/remarcacao` cancela a original e cria a nova
   numa transação só. O modelo da D14 não muda: continua sendo uma consulta cancelada + uma nova.
2. **Dias com vaga no mês:** `GET /api/dias-disponiveis` para o calendário marcar dias lotados.
3. **Encaixe da clínica em múltiplos de 5 min** (refina a D12.3 "qualquer minuto livre").
   A oferta de `horarios` para R/D enumera esses inícios nas janelas livres, com a duração inteira dentro da
   janela. Para C, permanece o passo da duração ancorado no início da faixa. Grade e duração continuam aceitando
   minutos não múltiplos de cinco (issue #19).
4. **Consulta retroativa só pela clínica:** R/D registram consulta com horário no passado
   (urgência atendida sem agendamento). Grade e bloqueio não são checados nesse caso;
   sobreposição continua. Nasce `CONFIRMADA` e aparece em pendentes. Paciente → 422.
5. **Todo erro de horário é 409**, com `codigo` diferente para cada causa.
6. **Ações como sub-recursos** (`/cancelamento`, `/realizacao`, `/remarcacao`), não `PATCH status`.
7. **Trava da linha do dentista:** criar consulta e criar bloqueio fazem
   `SELECT … FOR UPDATE` no `Funcionario` do dentista dentro da transação.

**Por quê:**
1. Com duas chamadas soltas, se o horário novo fosse tomado entre elas, o paciente ficaria sem
   nenhuma consulta. E mover a consulta 30 min para frente conflitaria com a própria consulta
   antiga (D18, paciente sem sobreposição). Dentro da transação a antiga já está `CANCELADA`
   quando a nova é inserida, e a exclusion constraint ignora canceladas.
2. Escolha do grupo: paciente não clica dia por dia procurando vaga.
3. Evita início como 08:07 por erro de digitação e mantém a agenda legível.
4. Escolha do grupo. Grade e bloqueio não são checados porque descrevem quando o dentista
   **pode** atender; o atendimento retroativo já aconteceu. A sobreposição continua porque o
   dentista não atendeu dois pacientes ao mesmo tempo.
5. Para o front a ação é sempre a mesma (escolher outro horário); o `codigo` explica o motivo.
6. Cada ação tem regras e campos próprios (justificativa, 24 h, "só depois do início"). Um
   `PATCH status` genérico misturaria todas num lugar só.
7. A exclusion constraint compara linhas de **uma** tabela. Sem a trava, um bloqueio e uma
   consulta criados no mesmo instante passariam os dois pela checagem um do outro.

**Alternativas descartadas:**
- *Front remarca com duas chamadas:* acima.
- *Calendário sem marcar dias:* preterido pelo grupo.
- *Encaixe em qualquer minuto:* acima.
- *Só horário futuro para todos:* preterido pelo grupo — urgência sem agendamento ficaria fora do sistema.
- *Ligar a consulta nova à cancelada* (`remarcadaDe`): nenhuma regra do MVP lê esse vínculo.
- *Transação `SERIALIZABLE` em vez da trava:* também resolve, mas falha com erro de
  serialização que o código teria que repetir; a trava só faz a segunda transação esperar.

## D23 — Estrutura do código, erros, testes e ambiente

> **Status: fechada.**

**O quê:**

*Estrutura* (detalha a D17):
```
backend/
  docker-compose.yml   Postgres de desenvolvimento e de teste
  .env.example         nomes das variáveis, sem valores
  prisma/
    schema.prisma
    migrations/        SQL à mão para exclusion constraints e CHECKs (D6, D18)
    seed.ts            cria o primeiro admin
  src/
    app.ts             monta o Express sem abrir porta
    server.ts          abre a porta
    config/env.ts      valida as variáveis com Zod
    compartilhado/     erros, autenticação, papéis, validação, mensageria, relógio
    modulos/<dominio>/ <dominio>.rotas.ts · .controller.ts · .service.ts · .schemas.ts · .test.ts
```

*Nomes no código em português* (`Consulta`, `cancelarConsulta`, `horariosLivres`). Termos do
framework (`req`, `res`, `middleware`) ficam como são.

*Erros:* um middleware só traduz tudo para o formato do `docs/api.md`:
- `ErroDeNegocio` (status + código) → resposta direta.
- Erro de validação Zod → 400 `ENTRADA_INVALIDA` com os campos que falharam.
- Violação de exclusion constraint (Postgres `23P01`) → 409; o nome da constraint escolhe o
  código (`HORARIO_INDISPONIVEL` ou `PACIENTE_COM_CONSULTA_NO_HORARIO`).
- Qualquer outro → 500 `ERRO_INTERNO` com mensagem genérica; o stack trace vai só para o log.

*Log:* pino, com `senha`, `novaSenha`, `codigo`, `cpf`, `authorization` e `cookie` trocados por
`[OCULTO]` antes de gravar.

*Testes:*
- **TDD:** cada regra deste documento vira um teste que falha antes do código que a implementa.
- Vitest + Supertest contra o banco `dentagenda_test`, no mesmo Docker.
- Arquivos de teste rodam em série; o banco é limpo antes de cada arquivo.
- **Relógio injetável:** o código pede "agora" a um relógio, não a `Date.now()`, para testar a
  regra de 24 h, pendentes e expiração de código sem esperar o tempo passar.
- **Critério de pronto:** todo código de erro listado em `docs/api.md` tem pelo menos um teste.

*Ambiente:*
- Variáveis: `DATABASE_URL`, `DATABASE_URL_TESTE`, `JWT_SEGREDO`, `CODIGO_HMAC_SEGREDO`,
  `NODE_ENV`, `PORTA`, `ENVIADOR_MENSAGEM`, e as do primeiro admin: `ADMIN_INICIAL_EMAIL`,
  `ADMIN_INICIAL_NOME`, `ADMIN_INICIAL_CPF`, `ADMIN_INICIAL_CATEGORIA`, `ADMIN_INICIAL_CRO`
  (só se for dentista).
- `config/env.ts` recusa subir se faltar variável, e recusa `ENVIADOR_MENSAGEM=log` com
  `NODE_ENV=production` (D16).
- Scripts: `dev`, `build`, `start`, `test`, `lint`, `typecheck`, `db:migrate`, `db:seed`.
- `vite.config.js` do front ganha proxy de `/api` para o backend (D19).

*Primeiro admin:* `npm run db:seed` cria o admin com os dados das variáveis acima,
`dataInicio` = hoje e senha aleatória. Ele define a senha por "Recuperar senha" (mesmo fluxo da
D21). Se já existir algum admin, o seed não faz nada.

*Swagger:* documentação navegável em `/api/docs`, gerada a partir dos schemas Zod. Só fora de
produção. `docs/api.md` continua sendo o contrato revisado pelo grupo; o Swagger é para testar
rotas no navegador.

**Por quê:**
- *`app.ts` separado de `server.ts`:* o Supertest testa o app sem abrir porta.
- *Português:* domínio, documentação e contrato estão em português; traduzir no código cria
  dois vocabulários para a mesma coisa.
- *Middleware único de erro:* o formato de erro é o mesmo em todas as rotas sem cada controller repetir.
- *Log sem dado sensível:* CPF é dado pessoal (LGPD) e senha/código em log é credencial vazada.
- *Banco real nos testes:* as regras principais (sobreposição, CHECKs) existem só no Postgres (D6).
- *Testes em série:* mais simples que um banco por worker; o volume de testes do projeto não
  justifica o paralelismo.
- *Seed:* sem admin, ninguém cria funcionário. O seed não expõe rota nenhuma.
- *Swagger só fora de produção:* não expor o mapa da API publicamente.

**Alternativas descartadas:**
- *Nomes em inglês:* acima.
- *Rota pública de setup inicial:* a primeira pessoa a chamar viraria admin.
- *Código antes dos testes:* risco de regra sem teste.
- *Sem Swagger:* preterido pelo grupo.
- *Banco em memória/SQLite nos testes:* não tem exclusion constraint.

**A confirmar na implementação:** a biblioteca que gera o OpenAPI a partir do Zod precisa ser
compatível com a versão do Zod instalada — conferir na documentação atual antes de instalar.

## D24 — Códigos de erro genéricos e objetos de resposta

> **Status: fechada.**
> Fecha lacunas do `docs/api.md` encontradas ao escrever o plano de implementação.

**O quê:**
1. `codigo` dos erros que o contrato ainda não nomeava:
   - **401** sem token, token inválido ou expirado, refresh ausente/expirado/revogado →
     `NAO_AUTENTICADO`. `CREDENCIAIS_INVALIDAS` continua só no login.
   - **403** papel não permite → `SEM_PERMISSAO`. `CAMPO_NAO_EDITAVEL` continua no `PATCH` de paciente.
   - **404** recurso inexistente, sem permissão de ver (D20.5) ou rota inexistente → `NAO_ENCONTRADO`.
   - **500** → `ERRO_INTERNO` (D23).
2. **400** `ENTRADA_INVALIDA` traz `erro.campos: [{ "caminho": "endereco.cep", "mensagem": "..." }]`.
3. **Objeto `consulta`**, igual em toda rota de consultas:
   `{ id, paciente: { id, nome }, dentista: { id, nome }, procedimento: { id, nome }, inicio, fim,
   status, observacao, criadoEm, canceladoEm, canceladoPor, justificativa }`.
4. Onde o contrato escreve só `"paciente"` (`consultasForaDaGrade`, `CONSULTAS_NO_PERIODO`), o
   valor é `{ id, nome }`.
5. Toda data com hora na resposta sai no fuso de São Paulo (`…-03:00`).

**Por quê:**
1. Sem `codigo` fixo o front não distingue "sessão expirou" (renovar o token) de "sem permissão"
   (mostrar aviso).
2. O front precisa saber qual campo do formulário marcar.
3. e 4. Sem formato único, cada rota inventaria o seu; com nome junto do id, a agenda se monta
   com uma chamada só.
5. A clínica e os pacientes leem horário local; o exemplo do `api.md` já usava `-03:00`.

**Alternativas descartadas:**
- *Só o status HTTP, sem `codigo` nos erros genéricos:* quebraria a regra da D20.4 (formato único).
- *Consulta só com IDs (`pacienteId`, `dentistaId`):* três chamadas a mais por linha da agenda.
- *Datas de saída em UTC (`Z`):* o front teria que converter tudo.

## D25 — Regras de implementação não fixadas antes

> **Status: fechada.**
> Pontos que D1–D24 deixavam abertos e que o código precisa decidir. Contrato em `docs/api.md`.

**O quê:**
1. **CPF válido** = 11 dígitos com dígitos verificadores corretos; recusa sequência repetida
   (`11111111111`).
   A API exige o CPF sem pontuação. O backend mantém apenas `cpfValido`, consumido por
   `esquemaCpf`; sanitização, formatação e o alias `validarCpf` foram removidos por não terem
   consumidores (#32). A formatação para exibição continua no frontend. Aceitar pontuação
   por sanitização automática foi descartado para preservar o contrato de entrada.
2. **Bloqueio do funcionário:** as falhas contam a partir do último `SUCESSO`, `REDEFINICAO` ou
   do fim do último bloqueio. Tentativa durante o bloqueio → 423, gravada como `FALHA`, sem
   estender os 15 min. Senha **certa** durante o bloqueio (cliente ou funcionário) → 423.
3. **Limite de códigos:** janelas móveis (últimos 60 min e últimas 24 h), somando todas as
   finalidades do par (identificador, tipo).
4. **Recuperação** de CPF sem `Login`, e-mail inexistente ou funcionário inativo → 202 igual,
   grava linha de código sem envio (`destino` NULL).
5. **Autocadastro de CPF que já tem login:** grava linha de código (conta no limite) com código
   aleatório nunca enviado e `destino` NULL; ao telefone cadastrado vai só o SMS de orientação.
6. **Logout:** o access token carrega o `sessaoId` (id do `RefreshToken`); o logout revoga essa
   sessão e apaga o cookie.
7. **`PATCH` de paciente com `cpf`** → 422 `CPF_IMUTAVEL` para qualquer papel, conferido antes
   do 403 `CAMPO_NAO_EDITAVEL`.
8. **`dias-disponiveis`:** para C conta só horários no passo; para R/D conta também janelas de encaixe.
9. **Procedimento inexistente ou inativo** em `horarios-livres` e `dias-disponiveis` → 404.
10. **Ordem das checagens em `POST /api/consultas`** (o primeiro erro vence): entrada (400) →
    paciente, dentista e procedimento existem e são visíveis (404) → `DENTISTA_INATIVO` /
    `PROCEDIMENTO_INATIVO` → `HORARIO_NO_PASSADO` (C) → `FORA_DOS_5_MINUTOS` (R/D) →
    `FORA_DA_GRADE` → `FORA_DO_PASSO` (C) → `HORARIO_BLOQUEADO` → sobreposição (banco).
    "No passado" = `inicio` antes de agora.
11. **Remarcação feita pela clínica** manda **um** SMS ao paciente com o horário novo.
12. **`ADMIN_INICIAL_*`** são conferidas só pelo seed, não pela subida do servidor.
13. **Postgres de desenvolvimento:** `POSTGRES_USER` e `POSTGRES_PASSWORD` em `backend/.env`,
    lidas pelo Docker Compose.

**Por quê:**
1. Erro de digitação na recepção criaria um CPF errado UNIQUE, que travaria o verdadeiro dono
   no autocadastro.
2. Sem recomeçar a contagem, a primeira falha depois do bloqueio travaria de novo na hora; e
   tentativas durante o bloqueio estendendo o prazo deixariam um atacante travar a recepção
   para sempre (o motivo da D19).
3. Janela móvel não deixa 5 pedidos às 23:59 e mais 5 à 00:01. Somar as finalidades impede
   contornar o limite trocando de rota.
4. e 5. Mesmo princípio da D5 e da D19: o comportamento não pode revelar se a conta existe.
6. O cookie só vai para `/api/auth/refresh` (D19), então a rota de logout não o recebe.
7. CPF é imutável para todos; a resposta não deve depender do papel de quem tentou.
8. A recepção encaixa fora do passo (D12.3); um dia com só janela de encaixe tem vaga para ela.
9. O cliente não vê procedimento inativo (`docs/api.md`); 404 é a mesma resposta para os dois casos.
10. Erros de entrada e de permissão antes dos de regra; checagens baratas antes da transação.
11. Remarcação é uma ação só para o paciente; dois SMS (cancelada + nova) confundiriam.
12. O servidor não usa essas variáveis; exigir na subida obrigaria a mantê-las em produção.
13. Senha do banco fora do código e do git (D8).

**Alternativas descartadas:**
- *CPF só com formato (11 dígitos):* aceita erro de digitação.
- *Bloqueio do funcionário estendido a cada tentativa:* trava a recepção (acima).
- *Limite por dia de calendário:* acima.
- *Cookie de refresh com path `/api/auth`:* também resolveria o logout, mas mandaria o cookie a
  rotas que não precisam dele.
- *Dois SMS na remarcação:* acima.

## D26 — Postgres do Docker na porta 5433 do host

> **Status: fechada.**
> Encontrada na Tarefa 2 do plano, ao rodar a primeira migration.

**O quê:**
O `docker-compose.yml` publica o Postgres do container em `localhost:5433` (`"5433:5432"`).
`DATABASE_URL` e `DATABASE_URL_TESTE` em `backend/.env` usam a porta 5433.

**Por quê:**
Na máquina de um dos devs já havia um Postgres instalado no Windows escutando na 5432. Com os dois
na mesma porta, `localhost:5432` caía no Postgres local, e o Prisma falhava com `P1000`
(credenciais inválidas) mesmo com o `.env` certo. O `docker compose exec … psql` da Tarefa 1 não
pegou o problema porque entra direto no container, sem passar pela porta. A 5433 é a porta
seguinte, livre em instalação padrão, e não exige mexer em nada da máquina.

**Alternativas descartadas:**
- *Parar o serviço do Postgres do Windows:* resolve numa máquina só; o próximo dev com Postgres
  instalado cai no mesmo erro sem saber por quê.
- *Usar o Postgres do Windows:* contraria a D8 (mesma versão para os dois devs via Docker).

**Em aberto:** nada.

## D27 — Login: a 3ª falha e o tempo de resposta

> **Status: fechada.**
> Encontrada na Tarefa 6 do plano; detalha D5, D19 e D25.2 sem mudar nenhuma delas.

**O quê:**
1. **A tentativa que completa 3 falhas já responde 423** `CONTA_BLOQUEADA`, e não 401. No cliente,
   o bloqueio impede novos logins até redefinir a senha, sem revogar sessões já autenticadas
   nem impedir seu refresh válido (D5, D19).
2. **CPF ou e-mail inexistente também passa pelo bcrypt**, comparado com um hash fictício, antes de
   responder 401.
3. **As falhas contam pela ordem**, e não pelo horário: entram as falhas registradas depois do
   último `SUCESSO` ou `REDEFINICAO`, mesmo que tenham ocorrido no mesmo instante.

**Por quê:**
1. O `docs/api.md` define 423 como "3 falhas desde o último acerto", e na 3ª falha essa condição já
   vale. O paciente fica sabendo na hora que precisa redefinir a senha, em vez de errar uma 4ª vez
   para descobrir.
2. Sem isso, CPF inexistente responderia em ~1 ms e CPF real em ~250 ms (bcrypt custo 12). A
   diferença de tempo revelaria quais CPFs têm conta — a enumeração que a D5 quer evitar.
3. Comparando horário, um acerto e uma falha no mesmo milissegundo ficariam empatados, e a falha
   deixaria de contar.

**Alternativas descartadas:**
- *401 na 3ª falha e 423 só a partir da 4ª:* o paciente erra mais uma vez sem saber que já está
  bloqueado.
- *Responder rápido para identificador inexistente:* revela quem tem conta pelo tempo de resposta.

**Em aberto:** nada.

## D28 — E-mail sempre em minúsculas

> **Status: fechada.** Escolha do grupo na Tarefa 6 do plano.

**O quê:**
- Todo e-mail recebido pela API (login e recuperação de funcionário, cadastro e edição de
  funcionário e de paciente) é convertido para minúsculas antes de qualquer uso.
- O banco garante: `CHECK (email = lower(email))` em `Funcionario` e em `Cliente`
  (migration `email_minusculo`).

**Por quê:**
O e-mail é o login do funcionário (D2). Sem normalizar, `Ana@colzani.com.br` e
`ana@colzani.com.br` seriam contas diferentes: a funcionária digitaria com maiúscula e receberia
"credenciais inválidas", e o UNIQUE deixaria cadastrar a mesma pessoa duas vezes. O CHECK pega o
que não passa pela API (seed, inserção direta). No paciente o e-mail é só contato (D1.1), mas a
regra é a mesma para não haver dois formatos no banco.

**Alternativas descartadas:**
- *Comparar sem diferenciar maiúsculas no login (`lower(email)` na consulta):* o UNIQUE continuaria
  aceitando as duas grafias como contas diferentes.
- *Tipo `citext` do Postgres:* exige mais uma extensão e o Prisma o trata como texto comum; o
  CHECK resolve com o que já existe.

**Em aberto:** nada.

## D29 — Rotação do refresh mantém o prazo da sessão

> **Status: fechada.**
> Encontrada na Tarefa 7 do plano; a D19 fixa a rotação, mas não diz qual prazo o token novo recebe.

**O quê:**
1. Na rotação (`POST /api/auth/refresh`), o refresh novo herda o `expiraEm` da sessão original.
   O prazo conta do **login**: 12 h para funcionário e 30 dias para cliente, por mais que o refresh
   seja usado nesse meio-tempo. Depois disso, só fazendo login de novo.
2. Funcionário desativado não renova a sessão (401), mesmo que alguma sessão dele tenha escapado da
   revogação da D21.5.

**Por quê:**
1. O front renova o access token a cada 15 min enquanto a aba está aberta. Se cada renovação desse
   um prazo novo, a sessão esquecida aberta no computador da recepção nunca venceria — exatamente o
   que as 12 h da D19 queriam impedir.
2. A revogação ao desativar (D21.5) acontece numa rota; a checagem no refresh garante a regra mesmo
   se a desativação vier por outro caminho (seed, banco).

**Alternativas descartadas:**
- *Prazo renovado a cada uso (janela deslizante):* sessão de funcionário eterna enquanto houver uma
  aba aberta.

**Em aberto:** nada.

## D30 — Front integrado à API em fatias

> **Status: fechada.**
> Aprovada pelo usuário depois da Tarefa 9; muda a seção 2 da spec, que deixava o front fora do MVP.

**O quê:**
1. O front (`src/`) passa a usar a API real em três fatias, cada uma logo depois que o backend do
   domínio fica pronto: **F1 autenticação** (depois da Tarefa 9), **F2 pacientes** (depois da
   Tarefa 13), **F3 agenda e consultas** (depois da Tarefa 21). Tarefas no plano de implementação.
2. O proxy `/api` do Vite sai da Tarefa 23 e entra na F1 (sem ele o cookie de refresh não chega, D19).
3. O contrato é `docs/api.md`. Se o front precisar de algo que a API não dá, vira decisão nova e
   mudança no `api.md`; não se contorna no front.
4. Visual: as 8 telas do Figma listadas no `CLAUDE.md`.
5. **Verificação do front** (mudada pela D36, que acrescenta testes de tela): Vitest só no cliente HTTP (token em memória, renovação no 401, formato
   de erro); as telas são conferidas com `npm run lint`, `npm run build` e uso no navegador contra a
   API rodando.

**Por quê:**
1. Erro de contrato aparece com o backend ainda em construção, quando mudar o `api.md` é barato —
   não depois da Tarefa 23.
2. As armadilhas do protótipo (login por e-mail, `Dr. Silva` fixo, preços em string) saem enquanto
   a decisão que as substitui está fresca.
3. Teste automático onde a falha é silenciosa e difícil de ver na tela (renovação de sessão); as
   telas serão refeitas, e teste de tela se perderia junto.

**Alternativas descartadas:**
- *Front só depois da Tarefa 23:* o contrato só seria exercitado quando mudá-lo custasse mais.
- *Front em paralelo com dados simulados (mocks):* duplica o contrato em mocks que divergem da API.
- *Vitest + Testing Library nas telas:* 1–2 h a mais por fatia em telas que serão refeitas.

**Em aberto:**
1. ~~O Figma não tem tela para o paciente logado (C).~~ Resolvido na D35. Na F1 ele caía numa página simples (nome e
   sair).

## D31 — Ajustes de segurança da auditoria de 2026-10-22

> **Status: fechada.**
> Achados AUD-005, 007, 008, 009, 011 e 016 da auditoria; o AUD-005 muda a D19 (o access token
> deixa de ser conferido só pela assinatura).

**O quê:**
1. **Sessão e conta conferidas no banco (muda a D19).** Toda rota autenticada lê o `RefreshToken`
   do `sessaoId` do access token e recusa (401) sessão inexistente, revogada ou vencida, ou de outra
   conta. Para funcionário recusa também conta desativada, e `categoria` e `isAdmin` passam a vir do
   banco, não do token. Logout, desativação (D21.5), rebaixamento e troca de categoria valem no
   pedido seguinte, não em até 15 min. `sessaoId` no token precisa ser UUID.
2. `POST /api/auth/cliente/cadastro/confirmar` calcula o hash da senha antes de recusar CPF que já
   tem login, para o tempo de resposta não revelar quem é paciente (D19, D25.5).
3. O log de requisição grava a URL sem a query string e sem `req.query`: a busca de pacientes
   recebe CPF em `?busca=` (D23).
4. Senha: mínimo de 8 caracteres e máximo de **72 bytes** (D20 dizia 72 caracteres; o bcrypt trunca
   por bytes, e acento ocupa mais de um).
5. Corpo grande demais, charset ou encoding não suportado e requisição abortada viram 400
   `ENTRADA_INVALIDA`, como o JSON malformado, em vez de 500.
6. `PUT /api/dentistas/{id}/grade` trava a linha do dentista (`travarDentistas`, D22.7) antes de
   apagar e recriar a grade, para dois PUT simultâneos não gravarem as duas listas.

**Por quê:**
1. Era o oposto do que o `docs/api.md` promete ("revoga todas as sessões"): a sessão derrubada
   continuava autorizada até o access token vencer. Custo: uma consulta por pedido autenticado.
2. A recusa rápida é medível e derrubava o objetivo de não revelar quem é paciente.
3. O `redact` do pino só alcança campos de objeto, não trecho de URL.
4. Senha de 40 letras acentuadas passava no limite de caracteres e perdia o fim no hash.
5. Erro causado pelo cliente não é falha do servidor e não deve aparecer como `error` no log.
6. Sem constraint nem trava, a checagem de sobreposição em memória não cobre pedidos paralelos.

**Alternativas descartadas:**
- *Reduzir o TTL do access token:* não fecha a janela, só a encurta, e multiplica as renovações.
- *Cache da sessão por alguns segundos:* mantém uma janela de falha; só entra se a consulta por
  pedido virar gargalo medido.
- *`tokenVersion` na conta:* derruba todas as sessões de uma vez, mas não revoga uma sessão só (logout).

**Em aberto:** nada.

## D32 — Defesas de borda da API: helmet, limite por IP e CORS

> **Status: fechada**, com um ponto em aberto que depende do deploy (item 3 de "Em aberto").
> Achados AUD-006 e AUD-010 da auditoria de 2026-10-22; aprovada pelo usuário.

**O quê:**
1. `helmet` em todas as respostas (cabeçalhos de segurança padrão).
2. Limite de **200 pedidos por IP a cada 15 min** em `/api/auth/*` (`express-rate-limit`, memória do
   processo). Acima disso: 429 com `codigo: "LIMITE_DE_REQUISICOES"`. Vale para login, recuperação,
   cadastro; `POST /api/auth/refresh` é isento desde D40.
3. **Sem CORS.** A API e o front são servidos na mesma origem (em dev, o proxy do Vite). Cabeçalhos
   de CORS só entram se o front passar a ser servido de outra origem; isso vira decisão nova.
4. Dependências: `prisma`, `@prisma/client` e `@prisma/adapter-pg` de 7.10.0 para **7.10.1**, que
   zerou o `npm audit` do backend (`deepmerge-ts` e `mysql2` transitivos, em 4 avisos altos).

**Por quê:**
1. É custo zero e fecha a classe inteira de cabeçalhos ausentes.
2. O bloqueio por conta (D19) não impede um IP de mandar milhares de logins com CPFs diferentes,
   cada um gastando bcrypt de custo 12. 200 por 15 min cobre uma clínica inteira atrás de um IP.
3. Sem CORS, nenhuma origem de fora lê a API com o navegador de um usuário logado.

**Alternativas descartadas:**
- *Limite por IP em todas as rotas:* o risco está no bcrypt e nos códigos por SMS, que só existem em `/api/auth`.
- *Redis para o contador:* um processo só no MVP; o contador em memória reinicia com o servidor.
- *Pacote `cors` com lista de origens:* configuração que ninguém usa enquanto o front for same-origin.

**Em aberto:**
1. Atrás de proxy reverso, todo pedido chega com o IP do proxy e o limite vira um só para todos os
   usuários. No deploy, configurar `app.set('trust proxy', <saltos>)` com o número real de proxies.
2. O contador em memória não é compartilhado entre processos; com mais de uma instância, trocar o store.
3. Enviador real de SMS e e-mail (AUD-004): sem ele a API não sobe com `NODE_ENV=production` (D16).

## D33 — Agenda e consultas no front (fatia F3)

**Decisão:**
1. **Novo Agendamento** usa só a API existente: paciente (`GET /api/pacientes?busca=`), procedimentos,
   dentistas, `dias-disponiveis`, `horarios-livres` e `POST /api/consultas`. O "Valor Estimado" é somente
   leitura (`precoCentavos` do procedimento). Erro 409 de horário limpa o horário escolhido, recarrega as vagas e
   mostra mensagem pedindo outro horário.
2. **Remarcar** reaproveita a tela de Novo Agendamento com `/agenda?remarcar=<id>`: paciente, procedimento e
   dentista começam os da consulta original, e a confirmação chama `POST /api/consultas/{id}/remarcacao`. Não há
   rota nova na API.
3. **Detalhes da consulta** em `/consultas/:id` (só funcionário): cancelar (popup; a justificativa passa a ser
   obrigatória se a API devolver `JUSTIFICATIVA_OBRIGATORIA`), remarcar, marcar como realizada e observação com
   histórico. O Histórico da aba do paciente lista as consultas dele (`GET /api/consultas?pacienteId=`).
4. **Início** mostra consultas de hoje, próxima consulta, total de pacientes e consultas pendentes de registro
   (`/api/consultas/pendentes`). O cartão se chama "Pacientes cadastrados", não "ativos": a API não tem noção
   de paciente ativo, só o total.
   Os filtros de "hoje" e o mês inicial/mínimo dos calendários da clínica e do paciente seguem
   `America/Sao_Paulo`, independentemente do fuso do navegador (#21). O relógio fornece o instante; a conversão
   para dia e mês civis usa esse fuso explicitamente. Aritmética de meses usa UTC sem conversão de fuso, pois
   trabalha com meses civis, não com instantes. Fixar o fuso apenas nos testes ou reutilizar a conversão clínica
   para datas sintéticas foi descartado: isso esconderia o defeito ou deslocaria o mês indevidamente.
5. A lista existente oferece horários a cada cinco minutos para R/D e no passo da duração para C (issue #19).
   `janelasLivres` continua retornado para R/D, sem interface dedicada para manipular esses intervalos.
   Com "qualquer dentista", cada horário aparece uma vez e vale o primeiro dentista livre.
6. **Pendências de registro (#34, opção A):** o lembrete do Início oferece "Ver consultas pendentes" quando há
   pendências. A página `/consultas/pendentes?pagina=N`, só para funcionários, reutiliza a API existente com 20
   consultas por página, mais antigas primeiro. Pendência significa `CONFIRMADA` com **fim** no passado (D13).
   Recepção vê as da clínica; dentista só as próprias, conforme a API. Mostra paciente, data/intervalo e dentista,
   com acesso aos detalhes. `?origem=pendentes&pagina=N` nos detalhes preserva o retorno inclusive após refresh;
   somente essa origem enumerada é aceita, sem URL de retorno arbitrária. Ao voltar, a lista é relida; uma página
   que ficou sem itens recua à última válida. O Início também relê o lembrete ao retornar. A paginação não garante
   snapshot entre chamadas concorrentes. A lista vira cartões em telas estreitas, mantendo foco visível,
   carregamento, vazio e erro com nova tentativa. A gaveta foi descartada por exigir mais controle de foco e
   reabertura ao voltar dos detalhes. Sem item novo no menu, tema escuro, cache global ou ações clínicas em lote.

**Por quê:** fecha o fluxo marcar → ver → remarcar/cancelar/realizar sem mudar o contrato do `api.md`; a
alternativa de editar horário na mesma consulta já estava descartada (D14).

**Alternativas descartadas:**
- *Tela própria de remarcação:* duplicaria calendário, horários e erros de horário.
- *Rotular o total como "ativos":* o número não filtra nada; o rótulo mentiria.

**Em aberto:**
1. Interface dedicada de janelas para a recepção (usa `janelasLivres`): decidir com a Colzani se precisa de tela.
2. ~~Área do paciente (`/minha-conta`) provisória~~: resolvida na D35.
3. Valor Estimado editável pela clínica: decisão de produto, perguntar à Colzani.

## D34 — Swagger gerado dos schemas Zod, só fora de produção

**Decisão:**
1. `GET /api/docs.json` (OpenAPI 3.0.3) e `GET /api/docs` (Swagger UI) existem só com `NODE_ENV` diferente de
   `production`; em produção caem no 404 `NAO_ENCONTRADO` padrão (D23).
2. Cada `*.rotas.ts` exporta `rotasDocumentadas<Dominio>` (prefixo, tag e, por rota: método, caminho no estilo do
   Express, resumo, quem acessa e os schemas Zod de corpo e de consulta). `src/compartilhado/openapi.ts` converte com o
   `z.toJSONSchema` nativo do Zod 4 (`target: 'openapi-3.0'`, `io: 'input'`).
3. `src/modulos-documentados.ts` liga cada lista ao router correspondente, e `openapi.test.ts` falha se a lista e as
   rotas registradas divergirem, ou se o conjunto não for exatamente as 43 rotas do `api.md`.
4. A interface vem do pacote `swagger-ui-express` (dependência de runtime nova), servida pelo próprio servidor: não
   precisa de internet nem de liberar domínio na CSP do helmet (D32).
5. As respostas aparecem como `2XX` (sucesso) e `default` (erro no formato único). O status exato de cada rota e os
   códigos de erro continuam no `api.md`, que segue sendo o contrato.

**Por quê:** corpo e parâmetros vêm dos mesmos schemas que validam a entrada, então não envelhecem sozinhos; só o texto
de resumo e o papel de cada rota são escritos à mão, e o teste pega rota esquecida ou sobrando.

**Alternativas descartadas:**
- *Swagger UI por CDN:* sem dependência nova, mas exige internet e liberar o domínio na CSP.
- *Lib Zod→OpenAPI (`zod-to-openapi`, `zod-openapi`):* mais uma dependência para o que o Zod 4 já faz.
- *Gerar a lista lendo a pilha do Express:* o papel exigido (`exigirPapel`) não é legível ali, e o prefixo de montagem
  também não.

**Em aberto:**
1. Respostas de sucesso sem schema: só valem o `api.md`. Se o grupo quiser, dá para tipar os objetos de resposta (D24).
2. O Swagger fica visível a qualquer um em desenvolvimento; em produção não existe (nada a configurar).

## D35 — Área do paciente no front

> **Status: fechada.** Aprovada pelo usuário em 2026-10-22 (opção "telas do paciente"); fecha o "Em aberto" da D30 e o
> item 2 da D33. A pergunta à Colzani "o paciente vai marcar pelo sistema?" continua aberta (seção 6 das pendências).

**O quê:**
1. Duas rotas, só para o paciente logado (C): `/minha-conta` (Minhas consultas) e `/minha-conta/agendar` (Marcar
   consulta). Nenhuma rota nova na API: tudo o que a tela usa já atende o papel C (`docs/api.md`).
2. **Layout:** o mesmo `AppShell` das telas da clínica, com a navegação do paciente (Minhas consultas, Marcar consulta,
   Sair) e sem a busca de pacientes e o botão "Novo Agendamento". O Figma não tem tela do paciente; vale o visual das
   telas existentes.
3. **Minhas consultas** (C recebe só as próprias): "Próximas" vêm de `GET /api/consultas?status=CONFIRMADA&de=<hoje>`
   e mostram as que ainda não começaram, da mais perto para a mais longe. "Histórico" vem de
   `GET /api/consultas?porPagina=100`, sem as próximas, da mais nova para a mais antiga; se `total` passar de 100, a tela
   avisa quantas mostra. Duas leituras porque a lista é em ordem de `inicio` e a paginação cortaria as mais novas.
4. **Cancelar:** o mesmo popup da F3 (D33). Se faltar menos de 24 h pelo relógio do navegador, a justificativa já abre
   obrigatória; a regra continua sendo da API (`JUSTIFICATIVA_OBRIGATORIA` torna o campo obrigatório,
   `CONSULTA_JA_INICIADA` vira mensagem). Consulta que já começou não tem botão de cancelar. O texto do popup muda: quem
   cancela é o paciente, e o SMS só sai quando a clínica cancela (D14).
5. **Marcar:** procedimento (para C a API só devolve os ativos), dentista ou "qualquer dentista", calendário
   (`dias-disponiveis`) e horários (`horarios-livres`, só no passo — D12), e `POST /api/consultas` sem `pacienteId`
   (vem do token). Erro 409 de horário recarrega as vagas, como na F3.
6. **Fora desta decisão:** remarcar pelo paciente (ele cancela e marca outra; a API permite remarcação por C, mas sem
   tela), editar os próprios dados e alertas, e observação do paciente na consulta.

**Por quê:** a API já cobria o papel C desde o backend do MVP, e a apresentação mostra os três papéis (D10). Reaproveitar o
calendário, os horários e o popup da F3 mantém as mesmas regras e mensagens nas duas pontas.

**Alternativas descartadas:**
- *Reaproveitar a tela de Novo Agendamento com um modo "paciente":* ela tem busca e cadastro de paciente, remarcação e
  dentista travado para D; os condicionais iam passar do que a tela do paciente precisa. A tela nova usa os mesmos
  componentes (`CalendarioDeDias`, `Horarios`).
- *Layout próprio (o `AuthLayout` do login):* duas navegações para manter; o `AppShell` já resolve topo, menu e celular.
- *Deixar a área fora do MVP* (opção "b"): recusada pelo usuário.

**Em aberto:**
1. Se a Colzani responder que só a recepção agenda, basta tirar a rota `/minha-conta/agendar` e o link do menu.

## D36 — Testes de tela no front (Testing Library + jsdom)

> **Status: fechada.** Muda o item 5 da D30 ("Vitest só no cliente HTTP") e a alternativa descartada de lá.

**O quê:**
1. Telas testadas com `@testing-library/react` 16.3.3, `@testing-library/dom` 10.4.2, `@testing-library/user-event`
   14.6.7 e `jsdom` 30.1.2 (só `devDependencies`, versões exatas).
2. Cada teste de tela declara `// @vitest-environment jsdom` no topo; os testes de funções puras continuam no ambiente
   `node`, sem pagar a subida do jsdom.
3. A API é simulada no `fetch` (`src/testes/tela.jsx`), por método e caminho: o teste passa pelo cliente HTTP real
   (formato de erro, `ErroDaApi`, mensagens). A sessão entra por um `SessaoContexto` com o usuário do teste, e as rotas
   por `MemoryRouter`.
4. Testam os fluxos principais (o que o usuário faz e o que a tela mostra), não detalhe de markup.

**Por quê:** a D30 descartou teste de tela porque as telas seriam refeitas; depois da F3 elas estão ligadas à API e
estáveis, e as telas novas (área do paciente, administração) têm regra que só aparece na tela: campo que vira
obrigatório, botão que some, mensagem do código de erro certo.

**Alternativas descartadas:**
- *Playwright contra a API rodando:* precisa do navegador e do Postgres no `npm test` do front; o fluxo inteiro da API já
  está no ponta a ponta do backend (`backend/src/e2e/`).
- *MSW para simular a API:* mais uma dependência para o que um `fetch` falso por caminho já faz.
- *happy-dom:* mais rápido, mas com mais diferenças de comportamento do navegador que o jsdom.

**Em aberto:** nada.

## D37 — Telas de administração e disponibilidade

> **Status: fechada.** Fecha o item 4 de "O que falta" do README: funcionários, procedimentos, grade e bloqueios saem
> da API para a tela. Nenhuma rota nova na API.

**O quê:**
1. **Rotas do front e quem entra** (a matriz é a do `api.md`; a tela só esconde, quem garante é a API — D10):

   | Rota                    | Quem         | O que faz                                                                   |
   |-------------------------|--------------|-----------------------------------------------------------------------------|
   | `/admin/equipe`         | A            | Lista, cadastra, edita, desativa e reativa funcionários                      |
   | `/admin/procedimentos`  | A            | Lista, cadastra, edita, desativa e reativa procedimentos                     |
   | `/disponibilidade`      | R, D, A      | Grade semanal (A edita; R e D só leem) e bloqueios (R de todos; D os próprios) |

   `RotaProtegida` ganha `permitir(usuario)`: funcionário sem o papel volta para `/inicio`. O menu só mostra o que o
   usuário pode abrir.
2. **Desativar** é `PATCH { ativo: false }`; não existe `DELETE` (D18). Funcionário desativado perde as sessões (D21.5);
   procedimento desativado some para o paciente e da tela de agendamento. Os dois podem ser reativados.
3. **Funcionário novo** não recebe senha (D21.1): a tela avisa que a pessoa define a dela em "Esqueci minha senha" com o
   e-mail cadastrado. A edição manda só os campos que mudaram.
4. **Preço** é digitado em reais (`180,00`) e enviado em centavos inteiros; duração em minutos inteiros.
   O campo aceita inteiros sem agrupamento (`1250`) ou com grupos de milhar de três dígitos (`1.250`),
   com fração opcional de uma ou duas casas após vírgula (`12,5`, `12,50`, `1.250,00`); espaços externos são ignorados.
   Os separadores são validados antes da conversão (#20): `12.50`, `1.5` e agrupamentos inválidos são recusados com
   a mensagem existente. Não se aceita ponto decimal, pois o ponto representa milhar; removê-lo indiscriminadamente
   poderia salvar um preço maior que o pretendido. Interpretar os dois padrões por tentativa foi descartado para
   manter uma regra única e preservar formatos brasileiros válidos.
5. **Grade:** uma linha por dia da semana, com as faixas `HH:mm` de cada dia; "Salvar grade" faz o `PUT` da semana
   inteira. A resposta `consultasForaDaGrade` aparece como lista de consultas para a recepção resolver (D12.5), com link
   para cada uma.
6. **Bloqueios:** lista os que terminam de hoje em diante (`?de=<hoje>`, no fuso da clínica, #21).
   A data inicial sugerida para novos funcionários também usa o dia da clínica. O formulário de bloqueios pede início e fim
   (`datetime-local`) e, para a recepção, os dentistas (feriado em lote: um bloqueio por dentista, tudo ou nada). O
   instante vai com o fuso da clínica fixo em `-03:00`: o Brasil não tem horário de verão desde 2019, e a API recusa
   instante sem fuso. O 409 `CONSULTAS_NO_PERIODO` lista as consultas que impedem o bloqueio.
7. **Dentista** vê a própria grade e os próprios bloqueios, sem escolher outro dentista; dentista admin escolhe qualquer
   um para a grade (A), e os bloqueios de colegas a tela não oferece (a API responderia 404).

**Por quê:** sem essas telas a demonstração dependia de chamar a API na mão (Swagger). Grade e bloqueios ficam juntos
porque os dois respondem à mesma pergunta ("quando este dentista atende?").

**Alternativas descartadas:**
- *Grade e bloqueios em telas separadas:* dois seletores de dentista para a mesma pergunta.
- *Esconder só os botões e deixar a rota aberta:* a rota abriria e mostraria erro 403 em cada leitura.
- *Fuso padrão do navegador:* ele pode estar em outro fuso; o que vale é o da clínica (D12).
  `Intl` com `timeZone: 'America/Sao_Paulo'` explícito preserva essa regra (#21).

**Em aberto:**
1. Se o Brasil voltar a ter horário de verão, o `-03:00` fixo do bloqueio precisa virar cálculo pelo fuso
   `America/Sao_Paulo` (a API já calcula assim).

## D38 — Pedidos simultâneos em login, refresh e códigos (issue #6)

> **Status: fechada.** Detalha D5, D19, D25.3 e D27 para pedidos que chegam juntos; muda a D19 só na reapresentação de
> refresh dentro de 10 s. Cada caso tem teste com `Promise.all` em `auth.concorrencia.test.ts`.

**O quê:**
1. **Login:** o bcrypt roda fora de transação; depois, a decisão (ler as falhas, bloquear ou não, registrar a tentativa,
   criar a sessão) roda numa transação curta com trava consultiva do Postgres (`pg_advisory_xact_lock`) por
   `(tipo, identificador)`. Três senhas erradas juntas → duas 401 e uma 423 (D27); oito juntas → duas 401 e seis 423.
   Conta já bloqueada também paga o bcrypt antes do 423.
2. **Refresh:** a sessão é lida com `FOR UPDATE` na mesma transação da rotação. Um token revogado há menos de **10 s**
   (`JANELA_DE_CORRIDA_DO_REFRESH_MS`) e reapresentado recebe 401 **sem** derrubar as outras sessões: é a segunda aba que
   pediu junto. Depois de 10 s vale a D19 (reapresentação derruba todas as sessões da conta).
3. **Pedido de código:** `emitirCodigo` roda na própria transação com trava consultiva por `(tipo, identificador)`;
   cinco pedidos juntos → três 202 e dois 429 (D25.3).
4. **Tentativa de código:** a tentativa é reservada antes da comparação, num `UPDATE ... SET tentativas = tentativas + 1
   WHERE tentativas < 3` atômico; sem tentativa disponível, `CODIGO_INVALIDO`. Seis códigos errados juntos gastam três
   tentativas, e o código certo depois não vale mais.
5. **Confirmação de cadastro em dobro:** já era segura (o uso do código é condicional e o CPF é único); agora tem teste.

**Complemento da auditoria de 2026-11-05 (B01/B06):** o login relê a conta e compara o hash atual com o hash
efetivamente verificado pelo bcrypt antes de criar a sessão. Login e redefinição adquirem travas na ordem
identificador → conta estável (`loginId` ou `funcionarioId`); refresh adquire conta → sessão. A redefinição altera
a senha e revoga sessões dentro da mesma transação. Assim uma rotação não escapa à revogação por criar outra sessão
enquanto o reset espera. Somente travar sem reler o hash foi descartado: manteria a autorização por credencial antiga.

Emissão e consumo de códigos compartilham a trava por identificador e tipo. O consumo revalida expiração nas duas
atualizações e devolve sua decisão depois do commit, preservando as tentativas erradas. Bcrypt permanece fora das
transações, sem nova coluna ou mudança de política de bloqueio.

**Por quê:**
1. Cada tentativa lia "0 falhas" antes do bcrypt (~250 ms) e só gravava depois: oito tentativas paralelas passavam como
   oito primeiras, e o bloqueio de 3 tentativas (D5) não valia contra quem dispara em paralelo.
2. Duas abas abertas renovam o mesmo cookie quando o access token vence. Com a regra antiga, a aba que chegasse logo
   depois da rotação derrubava a sessão de todas: o usuário era deslogado sem ter feito nada.
3. Pedidos em paralelo liam a contagem antes de qualquer gravação: o limite de SMS não segurava rajada.
4. Pelo mesmo motivo, um código de 6 dígitos aceitava muito mais que 3 chutes, e o incremento em paralelo chegava a dar
   500.

**Alternativas descartadas:**
- *Transação longa com o bcrypt dentro:* cada tentativa seguraria uma conexão do pool por ~250 ms enquanto as outras da
  mesma conta esperam; uma rajada contra uma conta esgotaria o pool de todos.
- *Registrar a tentativa como FALHA antes do bcrypt e trocar para SUCESSO depois:* um login certo em andamento contaria
  como falha para as tentativas paralelas, podendo antecipar indevidamente o bloqueio de novos logins.
- *Coluna "substituído por" no refresh para reconhecer a rotação:* resolve o mesmo caso com mais uma coluna; a janela
  de tempo não muda o schema.
- *Janela maior (1 min):* deixaria um token roubado ser reapresentado sem alarme por mais tempo.

**Em aberto:** nada.

## D39 — Qualidade: acessibilidade, controles sem ação, matriz de papéis e relógio (issues #2, #3, #5, #7)

> **Status: fechada.** Fecha os critérios das issues #2, #3, #5 e #7 e a conferência de layout em 400px.

**O quê:**
1. **Acessibilidade (#2).**
   - `axe-core` 4.14.0 (devDependency, sem dependências próprias) roda em 14 telas com dados no `npm test`
     (`src/acessibilidade.test.jsx`). O jsdom não calcula cor nem layout, então a regra de contraste fica desligada ali;
     o contraste foi medido com o mesmo axe no Edge, em todas as telas e papéis (`docs/acessibilidade.md`).
   - Cores de texto escurecidas até 4,5:1 contra o fundo mais exigente em que aparecem (14 cores; `--muted` e
     `--primary-dark` incluídas). Ícones coloridos dos cartões ficam como estão (gráfico pede 3:1).
   - Fonte mínima de 12px; `:focus-visible` de 2px em `#00577a` (7:1 com o branco); campo dentro de invólucro mostra o
     foco no invólucro (`:focus-within`).
   - Foco preso nos painéis modais (`useFocoPreso`: gaveta, edição do paciente, popup de cancelamento).
   - Abas do perfil com `tablist`/`tab`/`tabpanel`, `aria-controls` e setas, Home e End.
   - Landmarks: o menu lateral é `<aside aria-label="Menu lateral">`, o topo é `<header>` fora de `<section>` (banner);
     telas sem título visível têm `<h1>` só para leitor de tela. Dias do calendário anunciam a data inteira.
2. **Controles sem ação (#3):** saíram Relatórios, Configurações, Notificações e Perfil (não há tela nem decisão para
   eles); os atalhos do Início viraram links para telas que o papel abre. `src/botoes.test.js` falha se algum `<button>`
   não tiver `onClick` nem `type="submit"`.
3. **Matriz de papéis (#5):** `backend/src/matriz-de-papeis.test.ts` deriva a matriz das colunas "Quem" do `api.md`,
   confere que ela é igual a `docs/matriz-de-papeis.md` e que tem exatamente as 43 rotas registradas, e chama cada rota com
   cada papel (anônimo, R, R-admin, D, C): 215 casos. No front, `/pacientes/novo` passa a ser só da recepção
   (`permitir={ehRecepcao}`), como o `POST /api/pacientes`.
4. **Relógio (#7):**
   - Front: toda leitura de "agora" passa por `useRelogio()` (`src/relogio.js`); os testes de tela injetam um relógio
     fixo, sem timers falsos. Funções puras recebem o instante (sem `new Date()` por padrão).
   - Backend: `criarContextoDeTeste` repõe o relógio no instante inicial antes de cada teste; o ponta a ponta é sequência
     declarada (`shuffle: false`). As duas suítes passam com `npm run test:embaralhado`.
   - Testes novos de `RotaProtegida`, `RotaPublica`, `SessaoProvider`, Início, Detalhes da consulta e Perfil.
   - #21: regressões de dia/mês da clínica e navegação de meses são executadas em São Paulo, UTC e Tóquio,
     com instantes ISO explícitos. Saudação e data por extenso do cabeçalho do Início permanecem locais;
     esta correção cobre os filtros por dia e os calendários.
5. **Layout em 400px**, conferido no Edge: o Sair vai para o topo (a barra de baixo não tinha espaço e o escondia), a barra
   de baixo rola quando o admin tem mais itens do que cabem, cartões laterais ocupam a largura toda e os seletores fora do
   cartão de agendamento ganharam o mesmo visual (`src/celular.css`).

**Por quê:** cada item é um critério escrito nas issues; o teste de cada um falha se a regressão voltar.

**Alternativas descartadas:**
- *`vitest-axe`/`jest-axe`:* embrulham o mesmo `axe-core` em mais uma dependência.
- *Lighthouse/pa11y no CI:* precisam de navegador e da API rodando no `npm test`.
- *Matriz escrita à mão no teste:* seria uma terceira fonte para divergir; derivar do `api.md` faz o contrato mandar.
- *Timers falsos do Vitest no lugar do relógio injetado:* funcionam, mas trocam o `Date` global de todo o teste,
  inclusive o da biblioteca de testes.

**Em aberto:**
1. Telas com Figma: as cores escurecidas e a fonte mínima mudam um pouco o visual do protótipo. Se o grupo quiser, ajustar
   o Figma para as cores novas.

## D40 — Preparação para produção: proxy, limite por IP, índices e retenção (issue #4)

> **Status: fechada**, com o prazo de retenção pendente da Colzani (seção 6 das pendências). Fecha o "Em aberto 1" da
> D32, muda o item 2 da D32 (refresh fora do limite) e a D5 num ponto (falha com mais de N dias deixa de contar).

**O quê:**
1. **`PROXY_CONFIAVEL`** (opcional) diz ao Express quem está na frente da API, para o limite por IP ver o IP de quem
   pediu e não o do proxy:
   - ausente ou vazio: não confia em proxy nenhum (o padrão de hoje; `X-Forwarded-For` é ignorado);
   - número inteiro ≥ 1: quantos proxies há na frente (Express `trust proxy` = N; ex.: `1` atrás de um Nginx);
   - lista separada por vírgula de IPs, sub-redes ou nomes do Express (`loopback`, `uniquelocal`): só esses.
   `true` é recusado na subida: confiar em qualquer um deixaria o cliente forjar o IP no `X-Forwarded-For` e fugir do
   limite.
2. **O limite por IP em `/api/auth` deixa de contar `POST /api/auth/refresh`.**
3. **Índices** (migration `indices_e_restrict`): `RefreshToken(loginId)`, `RefreshToken(funcionarioId)`,
   `Bloqueio(dentistaId, inicio)`, `GradeHorario(dentistaId)`, `AlertaCliente(clienteId)`, `Consulta(procedimentoId)` e
   `HistoricoObservacao(consultaId)`.
4. **As seis FKs `SET NULL`** (`AlertaCliente.autorFuncionarioId` e `.removidoPorFuncionarioId`,
   `Consulta.canceladoPorFuncionarioId`, `HistoricoObservacao.autorFuncionarioId`, `RefreshToken.loginId` e
   `.funcionarioId`) viram `RESTRICT`.
5. **Retenção:** `npm run limpar:dados` apaga o que passou de `RETENCAO_DIAS` dias (padrão **90, pendente de confirmação
   com a clínica**): tentativas de login, códigos de verificação, e sessões (refresh) vencidas ou revogadas. Sessão
   ainda válida nunca é apagada. Roda uma vez por dia pelo agendador do servidor (cron, Agendador de Tarefas); o README
   mostra como.
6. Consequência da retenção para o bloqueio (muda a D5): uma falha de login com mais de N dias some e deixa de contar.
   O paciente bloqueado há mais de N dias sem redefinir a senha volta a ter 3 tentativas.

**Por quê:**
1. Atrás do proxy do deploy todo pedido chegaria com o mesmo IP, e o limite de 200 pedidos valeria para a clínica
   inteira somada.
2. O limite existe por causa do bcrypt e dos SMS (D32), e o refresh não gasta nenhum dos dois; o token tem 256 bits e não
   se adivinha. E cada carregamento de página faz um refresh: na conferência do Bloco 4 (D39), percorrer as telas
   esgotou os 200 pedidos — uma recepção com vários computadores atrás do mesmo IP chegaria lá num dia normal.
3. São as colunas filtradas pelas rotas mais usadas (sessão conferida em todo pedido autenticado — D31 —, horários
   livres, grade, alertas do perfil, histórico de observação) e as FKs que o Postgres não indexa sozinho.
4. A D18 já diz que nada é apagado se outra tabela aponta. Com `SET NULL`, apagar um funcionário esbarrava nos CHECKs que
   exigem a coluna preenchida (ex.: cancelamento da clínica tem funcionário) e o erro aparecia como violação de CHECK, sem
   dizer a causa.
5. As três tabelas guardam CPF, e-mail e IP de quem tentou entrar, e crescem a cada tentativa, inclusive de ataque
   (LGPD: guardar só pelo tempo necessário). O código de verificação só conta por 24 h (D25.3); a sessão vencida não
   serve para nada.
6. Guardar a falha para sempre só para manter o bloqueio contradiz a retenção; 3 tentativas a cada N dias não ajudam
   quem tenta adivinhar a senha.

**Alternativas descartadas:**
- *`trust proxy = true`:* aceita qualquer `X-Forwarded-For`; o cliente escolheria o próprio IP.
- *Limite separado e maior só para o refresh:* mais um número para calibrar, protegendo algo que não precisa.
- *Rotina dentro do servidor (`setInterval`):* rodaria em cada instância e só enquanto o processo estivesse no ar.
- *`pg_cron` no banco:* extensão a mais no Postgres para uma tarefa que um agendador do sistema já faz.
- *Manter as falhas de quem está bloqueado:* as de CPFs inexistentes (ataque) nunca seriam apagadas.

**Em aberto:**
1. Prazo de retenção (`RETENCAO_DIAS`): confirmar com a Colzani (`docs/pendencias-colzani.md`, seção 6).
2. Com mais de uma instância da API, o contador do limite precisa de store compartilhado (D32, "Em aberto 2").

## D41 — Roteiro de demonstração e paciente de exemplo no `db:seed:dev`

> **Status: fechada.** Só dados fictícios de desenvolvimento; o `db:seed:dev` continua recusando `NODE_ENV=production`.

**O quê:**
1. O `db:seed:dev` cria também o paciente **Marcos Oliveira (exemplo)** (CPF `123.456.789-09`, sem login) com duas
   consultas de Limpeza com a Dra. Ana Costa: uma no último dia útil antes de hoje, às 09:00 (já passou: aparece como
   pendente de registro), e uma no próximo dia útil, às 10:00. Só cria as consultas se o paciente ainda não tiver
   nenhuma; o "hoje" vem de um parâmetro (relógio injetável, #7).
2. `docs/roteiro-de-demonstracao.md`: a apresentação percorre os quatro papéis só pelas telas, inclusive o 409 de
   horário (duas abas no mesmo horário) e a ativação da conta do paciente.

**Por quê:** "marcar como realizada" só vale depois do início da consulta, e as telas não marcam no passado (D22 deixa
recepção e dentista registrarem atendimento passado só pela API). Sem a consulta de ontem, a demonstração dependeria de
chamar a API na mão ou de esperar a hora da consulta.

**Alternativas descartadas:**
- *Tela de "registrar atendimento já acontecido":* funcionalidade nova só para a apresentação.
- *Mudar o relógio do servidor na demonstração:* afeta sessão, códigos e tudo o que depende da hora.

**Em aberto:** nada.

## D42 — Logout local e versões sequenciais de observação

> Aprovada pelo usuário: opção A no login e versão sequencial por consulta (B05/B08).

**O quê:** a saída oculta o usuário e limpa o token imediatamente, bloqueando restauração automática. Um marcador
sem credenciais persiste a saída no navegador. A tela de login distingue saída local de revogação confirmada e
oferece retentativa explícita. Refresh e respostas anteriores não reinstalam a sessão; login explícito e revogação
são coordenados para não misturar cookies de gerações diferentes. Não há token, senha ou usuário no storage.

Refresh, login, ativação de cadastro e logout compartilham uma trava de origem com
[Web Locks](https://developer.mozilla.org/en-US/docs/Web/API/Web_Locks_API). O marcador é conferido novamente
dentro da trava e antes de instalar um token. Um refresh 401 não é apresentado como prova de revogação: o aviso
permanece pendente. Sem suporte à coordenação entre abas, a revogação é tentada, mas a interface mantém a saída local
como pendente, inclusive após 204, em vez de prometer que outro documento não deixou uma resposta em trânsito.
Uma nova entrada explícita remove o marcador. O teste de disponibilidade de armazenamento usa um indicador
temporário sem credenciais e bloqueia a restauração se o navegador não permitir ler ou gravar.

A saída reserva sua posição na trava no momento do clique. Dentro dessa posição, renova o cookie atual e revoga
o token obtido, exigindo HTTP 204. Tokens capturados antes da espera servem para limpeza adicional. Assim uma
entrada de outra aba iniciada depois da saída preserva sua sessão, e uma entrada anterior é encerrada com o cookie
correto. Um refresh local já enfileirado é aguardado apenas para limpeza, sem adquirir outra trava.

Cada consulta tem `versaoObservacao`, inicialmente 0, e cada edição tem `HistoricoObservacao.versao`, positiva e
única por consulta. Atualizar texto e incrementar contador é um único UPDATE, que serializa escritores. A versão
retornada é gravada no histórico na mesma transação. Uma observação inicial cria a versão 1. O histórico é ordenado
por versão decrescente e retorna `id` e `versao`; a consulta retorna também `versaoObservacao`, permitindo ao cliente
descartar respostas antigas sem regredir status. A política de sobrescrita da D18 permanece: vence o último escritor.

**Legado:** a migration numera por `(editadoEm, id)` e inicia o contador no maior número. Empates antigos não permitem
recuperar a ordem real; o UUID é apenas desempate determinístico. O texto atual é preservado mesmo se divergir da
última linha legada. Novas edições passam a ter ordem real de escrita, inclusive com relógio recuando.

**Por quê:** timestamp pode empatar ou recuar; uma trava sem contador não dá identidade/ordem estável. Só limpar o
estado React no logout não impede que o cookie ou uma resposta atrasada restaure a conta após recarga.

**Alternativas descartadas:** timestamp lógico alteraria o significado do horário registrado; `count()+1` permitiria
corridas; limpar token sem bloquear refresh permitiria restauração contraditória. O marcador local não equivale a
revogação remota, que continua dependente de resposta do servidor.

**Implantação:** parar escritores, aplicar a migration e iniciar a aplicação atualizada. O novo campo obrigatório
do histórico impede escritas do código antigo; não manter versões antigas e novas escrevendo durante a migração.
Voltar a imagem não desfaz a migration. Testes e aplicação nesta sessão usam exclusivamente banco descartável.

## D43 — Falhas de notificação após cancelamento e remarcação (issue #1, parcial)

> **Status: fechada para esta garantia técnica.** Integração com provedores reais continua pendente.

**O quê:** cancelamento e remarcação feitos pela clínica continuam tentando avisar o paciente somente depois do
commit. A leitura do telefone e o envio ficam protegidos: uma falha nesse trecho preserva o HTTP 200 do cancelamento
ou o HTTP 201 da remarcação, com o estado já salvo. As regras e os erros da transação permanecem os mesmos.

Falhas geram um aviso `FALHA_NOTIFICACAO_CONSULTA`, com operação e ID da consulta. O aviso não inclui o erro bruto,
telefone, paciente, procedimento, texto da mensagem ou códigos. O corpo das respostas da API não muda;
sucesso da operação não comprova envio nem entrega da notificação.

**Por quê:** antes, um erro externo chegava ao cliente como HTTP 500 depois de persistir a alteração. Isso sugeria
que a operação não tinha ocorrido e incentivava uma repetição que já não poderia cancelar/remarcar a original.

**Limites:** não há provedor real, fila, persistência de entrega ou retentativa automática nesta etapa; uma
notificação pode ser perdida. O enviador de log continua restrito a desenvolvimento/testes, com produção bloqueada
pela D16. Autenticação e sua emissão de códigos não foram alteradas. A issue #1 permanece aberta.

**Alternativas descartadas:** propagar a falha após o commit reproduz o falso erro da operação; mover o envio
para dentro da transação não torna o serviço externo atômico com o banco. Uma fila durável exige um escopo próprio
de expiração, proteção do conteúdo e recuperação; não foi incluída nesta etapa sem provedor.

**Validação:** regressões com enviador indisponível e falha na leitura do telefone, para cancelamento e
remarcação. Conferem resposta, persistência e aviso sanitizado, além dos testes existentes de envio bem-sucedido
e ausência de envio quando a operação é feita pelo paciente.

Execução em 2026-11-10: os quatro casos novos falharam com HTTP 500 antes da correção e os 24 testes focados
passaram depois. Suíte completa aprovada: **646 testes de integração e 32 isolados**; lint, typecheck, build e
conferência dos 33 códigos de erro aprovados. Revisão independente sem achados acionáveis.
Os testes usaram PostgreSQL 17 descartável, sem volumes persistentes, restrito a `127.0.0.1:15434`, com segredos
gerados apenas em memória e sem arquivos de ambiente reais. Um segundo banco vazio, no mesmo container,
serviu exclusivamente ao teste de recusa de limpeza fora de `_test`. Nenhum banco existente foi acessado.

## D44 — Códigos e alterações de canal de acesso (issue #17)

**O quê:** emissão, edição cadastral e confirmação compartilham a trava de código por `(tipo, identificador)`.
O titular e o destino são lidos depois dessa trava. Alteração real do telefone expira códigos de recuperação e
ativação pelo CPF; alteração real do e-mail expira códigos de recuperação dos endereços antigo e novo. Inativar
funcionário também os expira, de modo que reativá-lo não restaure códigos antigos. Registros e contadores são
preservados. Editar sem mudar o canal não invalida códigos.

Consumo do código e seu efeito (redefinir senha/revogar sessões ou criar Login/sessão) pertencem à mesma transação.
Bcrypt fica antes da transação; envio da mensagem, depois do commit. Código incorreto retorna uma decisão inválida
na transação e só gera `CODIGO_INVALIDO` depois do commit, para manter a tentativa registrada. A ativação compara o
destino com o telefone cadastrado atual. Validade, limites, endpoints e respostas que não revelam contas permanecem.

**Ordem das travas:** código → identificador de login → conta estável → linhas/sessões, omitindo etapas que a operação
não usa. Múltiplos identificadores são ordenados e deduplicados. Edição de funcionário começa com uma trava exclusiva
por id, lê o e-mail antigo, trava os códigos antigo/novo e os identificadores de login na ordem descrita, depois a conta
e, por último, as linhas dos administradores ordenadas por id. A trava de edição estabiliza a descoberta do e-mail
antigo sem depender de snapshot externo. Login continua identificador → conta; refresh, conta → sessão.

**Por quê:** um código emitido para A podia redefinir B depois da transferência do e-mail; corrigir o telefone não
invalidava códigos enviados ao número anterior. Só invalidar na edição deixaria passar uma confirmação que já tivesse
consumido o código e ainda estivesse calculando a senha. Só comparar o destino não cobre telefone A→B→A.

**Alternativa descartada:** adicionar vínculo de conta por coluna/migration. A coordenação acima resolve os cenários
sem nova coluna; vínculo imutável isolado ainda exigiria invalidação por canal e atomicidade de consumo/efeito.

## D45 — Reinício dos serviços contínuos da demonstração (AUD-07)

> **Status: fechada quanto à política.** A validação operacional completa no destino permanece pendente.

**O quê:** o pacote `deploy/demonstracao/compose.yaml` usa `restart: unless-stopped` em `banco`, `api` e `front`.
São serviços contínuos; uma saída do processo deve permitir recuperação automática pelo Docker, respeitando
uma parada intencional para manutenção. `migrations` continua tarefa de execução única, sem reinício automático.
Não há mudança de imagem, volume, porta, rede, usuário, healthcheck ou prazo de encerramento da API.

**Por quê:** sem política, um serviço encerrado permanece parado até intervenção. A política escolhida recupera
os serviços contínuos quando o Docker está disponível e mantém uma parada manual mesmo após reiniciar o daemon.
Isso pressupõe Docker operacional; não configura sua inicialização no sistema nem comprova recuperação do host.

**Alternativas descartadas:** `always` pode retomar uma parada manual após reiniciar o daemon; `on-failure`
não cobre esse reinício do daemon. Reiniciar migrations automaticamente poderia repetir uma operação de instalação
sem uma nova decisão do operador. Permanecer sem política conserva a lacuna identificada em AUD-07.

**Consequências e limites:** healthcheck falho, sozinho, não reinicia o processo. `depends_on` orienta operações
Compose, mas não comprova a ordem nem a recuperação de todas as dependências após um reboot. Configuração inválida
pode repetir falhas; reinício não corrige credenciais, schema ou mensageria e não substitui alertas externos.
A D16 continua valendo: o enviador por log é recusado em produção. O adiamento de AUD-01 não autoriza contornar
essa guarda; esta decisão não libera exposição externa.

**Validação:** conferir a configuração sem interpolar segredos e ensaiar a política em container exclusivo sem
rede, portas ou volumes persistentes. Observar reinício após saída do processo e respeito à parada intencional.
Esses controles não equivalem a ensaiar API/frontend reais, persistência do banco, TLS ou reboot no servidor final.
O procedimento operacional fica em `docs/operacao-demonstracao.md`.

Referências: [políticas de reinício do Docker](https://docs.docker.com/engine/containers/start-containers-automatically/)
e [ordem de inicialização do Compose](https://docs.docker.com/compose/how-tos/startup-order/).

## D46 — Apresentação exclusivamente local no Windows

> **Status: aprovada em 15/11/2026.** Validação operacional registrada no roteiro local.

**O quê:** apresentação com janela compartilhada, dados fictícios e acesso exclusivo ao próprio computador.
PostgreSQL em Docker Desktop, com container/volume/bancos próprios e porta em `127.0.0.1`; API e frontend
no host em desenvolvimento, explicitamente vinculados a `127.0.0.1`. O proxy do Vite usa IPv4 explícito.
A API conserva a escuta de produção necessária aos containers. A D16 permanece intacta:
`production + log` continua recusado. Não há túnel, provedor real ou enviador remoto novo.

**Por quê:** o pacote de produção ainda depende de mensageria aprovada e validação da cadeia de proxy.
O ambiente local permite demonstrar os fluxos acadêmicos existentes sem expor códigos ou serviços na rede.
Credenciais fictícias ficam fora do Git, protegidas por DPAPI do usuário Windows; o operador compartilha
somente a janela da aplicação. Inicialização não usa nem sobrescreve o `.env` existente.

**Alternativas descartadas para esta apresentação:** liberar log em produção violaria D16; publicar
development/test não atende ao isolamento; provedor real ou caixa privada remota acrescentariam escopo
e dependências que o usuário adiou. O Compose de produção não é convertido em ambiente de desenvolvimento.

**Operação e limites:** configuração e dados persistem entre reinicializações; restauração usa banco novo
e preserva o anterior. Testes destrutivos usam banco próprio separado. Os resultados de carga anteriores
continuam históricos e não comprovam deploy remoto. AUD-02, Cloudflare, mensageria remota e validação
completa de produção permanecem no backlog. Procedimento: `docs/operacao-local.md`.

## D47 — Demonstração remota restrita por Quick Tunnel

> **Status: aprovada em 15/11/2026 pelo usuário.** Implementação e validação local autorizadas; abertura externa depende de lista exata de e-mails e autorização específica posterior.

**O quê:** pacote separado para dados fictícios, frontend compilado no Nginx, API em produção e PostgreSQL exclusivo em Docker. Cloudflared com saída para a Cloudflare, rede privada exclusiva até o proxy, outra rede proxy/API e rede interna API/banco. Nenhum serviço remoto publica portas no host. O proxy valida IP/protocolo da cadeia isolada e reescreve headers de encaminhamento; a API só confia nesse último salto. Quick Tunnel exige `--allowed-mail` com e-mail exato; lista vazia, domínio inteiro ou opção não suportada interrompem a operação. Nunca abrir túnel irrestrito como recuperação.

**Mensageria:** perfil explícito de demonstração restrita, habilitação adicional e banco exclusivo fictício. Enviador indisponível não entrega nem registra destino/texto/código; falha de forma explícita. Seis rotas de cadastro/recuperação ficam indisponíveis com 503 e código `MENSAGERIA_INDISPONIVEL_DEMO`. Quatro contas fictícias são pré-ativadas. Login, autorização, refresh, logout e cookies Secure/HttpOnly preservados. D16 continua recusando production + log; produção normal não ativa demo automaticamente. Notificações de consulta continuam posteriores ao commit, com falha sanitizada sem desfazer consultas.

**Por quê:** permite demonstrar os fluxos principais sem provedor real, códigos públicos ou servidor Vite exposto. O ambiente local D46, seus bancos, configuração DPAPI e volumes permanecem como contingência. Credenciais remotas ficam fora do Git; runtime e migrations usam papéis distintos. Backup individual validado antes de alterar arquivos existentes.

**Alternativas descartadas:** publicar development/test ou permitir log em produção enfraqueceria D16/D46; apenas loopback não autentica o conector perante processos locais; provedor real adicionaria credenciais e escopo desnecessários; túnel irrestrito não satisfaz acesso restrito. Express servindo frontend no host reduz containers, mas exige resolver autenticação de origem no host; reutilizar o empacotamento Docker mantém a cadeia isolada.

**Validação:** TDD nas guardas de configuração/mensageria e bloqueio de rotas; headers inválidos/falsificados, IPv4/IPv6, rate limit por cliente, cookies/sessões e quatro perfis pela cadeia compilada. Após autorização de exposição, ensaiar PIN e permanência da sessão, assets GET/POST, navegação por minutos e fluxos completos HTTPS; investigar a issue cloudflared #1752 sem remover restrição. Dispositivo externo e dois IPs devem ser verificados ou ficar explicitamente pendentes. Sem carga pela Cloudflare. Se crítico persistir: NO-GO remoto e apresentação local. Tunnel nomeado + Access exige proposta/autorização própria.

**Operação/Git:** branch demo/quick-tunnel-restrito, dependente de #50; sem commits, pushes, PR ou merge automáticos. Inicializar o stack não inicia o túnel. Encerrar preserva banco/volumes; nova execução do túnel gera outra URL e exige revalidação. Plano e evidências: docs/plano-demo-remota.md e runbook remoto.

**Atualização de 15/11/2026 — modo público temporário.** No ensaio do modo restrito, depois de e-mail e PIN o navegador mostrou `Forbidden`. A origem foi o cloudflared/Access (`HTTP request authorization failed before origin selection`); o Nginx não registrou requisição 4xx, então nada chegou à origem. É compatível com a issue cloudflare/cloudflared#1752. O usuário autorizou, só para a demonstração com dados fictícios, um Quick Tunnel sem `--allowed-mail`. Decisão: `RemotoIniciarTunel -Publico -ConfirmarExposicao` (nunca fallback do modo restrito, que continua disponível e não aceita `-Publico` junto de e-mail). Qualquer visitante vê a tela de login; toda funcionalidade exige o login do DentAgenda, e permanecem matriz de papéis, CSRF, cookies seguros, limite por IP, cadastro/recuperação em 503 e D16. Ação `RemotoUrl` mostra a URL do último túnel. Alternativa descartada: manter o e-mail/PIN e investigar o #1752, sem prazo para a apresentação. Risco aceito: a URL, enquanto durar, é pública; os dados são fictícios e o túnel é encerrado ao fim da demonstração.

## D48 — Tela "Consultas" da clínica e estado vazio do paciente

> **Status: aprovada em 15/11/2026 pelo usuário (mockups no artefato de design); só front-end.**

**O quê:**
- Rota `/consultas` (funcionários; no menu "Consultas", e "Minhas consultas" para o dentista) com duas visões:
  **Dia** (uma coluna por dentista, navegação por dia, "Hoje") e **Lista** (período padrão de hoje a 30 dias, filtros de
  dentista, status e nome do paciente).
- Recepção e administração veem todos os dentistas; o dentista recebe da API só a própria agenda (D10, `GET /api/consultas`).
  O filtro de dentista não aparece para ele.
- Ações por consulta, as mesmas dos Detalhes: **Marcar realizada** (só depois do início), **Remarcar**
  (`/agenda?remarcar=<id>`), **Cancelar** (diálogo existente) e **Detalhes**. Consulta confirmada cujo fim passou aparece como
  "Passou, sem registro", com aviso da quantidade (as "pendentes" da D13).
- Paciente sem nenhuma consulta vê "Nenhuma consulta" e o botão "Agendar consulta" (`/minha-conta/agendar`) no lugar
  das listas; com consultas só no histórico, as listas continuam.

**Por quê:** só havia "Consultas de hoje" no Início e o histórico por paciente; faltava ver o dia por dentista e a lista
geral. A API já aceitava `de`, `ate`, `dentistaId` e `status`, então nenhuma rota ou regra de permissão mudou.

**Não existe passo de "confirmar":** a consulta nasce `CONFIRMADA` (D13). O equivalente é "marcar realizada".

**Alternativas descartadas / fora desta entrega:** visão Semana (os mockups tinham o botão; não foi implementada),
bloqueios desenhados na grade do dia, filtro de paciente na API (a busca por nome é feita na tela sobre a página carregada,
até 100 consultas) e telas separadas por perfil (uma só rota atende os dois, pela regra da API).

**Limitação conhecida:** a conta de administração só vê todos os dentistas se for de recepção (flag somada, D10); um
administrador que também é dentista recebe só a própria agenda.

**Validação:** testes de tela (12) e de funções puras (6), axe nas duas visões, suíte do front 317/317. Carga em
`docs/performance-resultados-2026-11-15.md`.

## D49 — Quem edita a grade semanal: recepção, administração e o próprio dentista

> **Status: pedida pelo usuário em 16/11/2026, na véspera da apresentação, depois que os dentistas não conseguiram configurar a própria agenda.**

**O quê:** `PUT /api/dentistas/{id}/grade` passa de "só admin" (`A`) para `R`, `A` e `D`.
- Recepção e administração substituem a grade de qualquer dentista.
- O dentista substitui só a própria. Na grade de um colega a API responde 404, como já faz na leitura e nos bloqueios (D10, D20).
- A tela `/disponibilidade` mostra "Salvar grade" para recepção, administração e para o dentista na própria grade.
- Nada mais muda: faixas sobrepostas, `consultasForaDaGrade` (só lista, nunca cancela, D33) e o 404 para quem não é dentista.

**Por quê:** a D37 deixou a grade só para o administrador, mas quem sabe quando o dentista atende é a recepção e o próprio
dentista; sem isso, cada mudança de horário dependia de uma pessoa a mais.

**Alternativa descartada:** manter só o admin e avisar a equipe para pedir a ele. É o que travou os dentistas.

**Limitação conhecida (igual à D48):** um administrador que também é dentista é tratado como dentista nas rotas de agenda
(D10) e só edita a própria grade; para editar a dos colegas, a conta precisa ser de recepção.

**Efeito na matriz de papéis:** `PUT /api/dentistas/{id}/grade` passa de 401/403/✓/403/403 para 401/✓/✓/✓/403 (anônimo, R, R-admin, D, C).

## D50 — Demonstração permanente na VPS e carga pela internet

> **Status: aprovada em 30/11/2026 pelo usuário.**

**O quê:**
- O pacote da D47 (`deploy/remoto/`) passa a rodar também numa VPS, em `dentagenda.iagokoch.dev`, por um **túnel
  nomeado** da Cloudflare no próprio serviço `conector` (`vps.compose.yaml`). O hostname é configurado no painel e aponta
  para `http://172.30.247.3:8080`. `compose.yaml`, `nginx.conf`, API e front não mudam; nenhuma porta é publicada no host.
- Continua sendo demonstração restrita: só dados fictícios, `indisponivel-demo`, cadastro e recuperação em 503, login do
  DentAgenda obrigatório. Operação em `docs/operacao-vps.md` (`deploy/remoto/vps.sh`).
- Teste de carga com o k6 fora do servidor, pela internet, contra um **volume de banco descartável**
  (`carga.compose.yaml`). O volume da demonstração não é montado durante o teste; a demonstração fica fora do ar nesse
  período. As travas existentes continuam: o gerador exige banco `*_performance_test` e a API em modo demo exige
  `dentagenda_demo_remota`; por isso o banco descartável é semeado com o primeiro nome e renomeado para o segundo.

**Por quê:** a demonstração deixa de depender do computador de um integrante e ganha endereço fixo; a carga passa a
incluir rede real e a não dividir CPU entre cliente e servidor.

**Substitui, só na VPS:** a D47 proibia carga pela Cloudflare no Quick Tunnel. No túnel nomeado, em domínio próprio, os
cenários `smoke`, `conflito`, `consultas-tela` e `pico` ficam autorizados.

**Alternativas descartadas:** publicar a porta 443 com proxy no host (depende de como os outros serviços da VPS estão
montados e quebra a regra de IP confiável da D47); relaxar a trava de banco em `env.ts` para o teste (enfraquece a D47);
rodar a carga no banco da demonstração (suja os dados apresentados); segundo projeto Compose em paralelo (a rede do
conector e os IPs do Nginx são fixos).

**Risco aceito:** a tela de login fica pública de forma permanente. Os dados são fictícios, as senhas são aleatórias
(48 caracteres) e o limite por IP da D32 continua ativo.

## Próximo

Estado em 2026-10-22: MVP completo. Backend com as 43 rotas e 628 testes; front com todas as telas ligadas à API, nos
quatro papéis, e 175 testes. Detalhes no README, seção "O que falta". Em resumo:

1. ~~Spec, plano, backend, Swagger, fatias F1 a F3 e Tarefa 23.~~ Feitos (`docs/plano-implementacao.md`).
2. ~~Área do paciente (D35), administração (D37), qualidade (D38, D39), produção (D40) e demonstração (D41).~~ Feitos.
3. **Enviador real de SMS e e-mail** (issue #1): depende do provedor escolhido com a Colzani.
4. **Conferência humana** no navegador, no celular e com leitor de tela (`docs/roteiro-de-demonstracao.md`,
   `docs/acessibilidade.md`); o percurso automatizado no Edge já passou.
5. Pendências que dependem da clínica: `docs/pendencias-colzani.md` (D11.1, D11.3, D15.3, `dataInicio` da D18, prazo
   de retenção da D40, paciente marcando pelo sistema da D35 e as demais perguntas da seção 6).

## D51 — Limites técnicos dos inteiros de procedimento (BUG-001)

**O quê:** criação e edição de procedimento aceitam `duracaoMinutos` entre 1 e 2147483647, em minutos,
e `precoCentavos` entre 0 e 2147483647, em centavos. Os valores devem ser números inteiros JSON;
strings numéricas, frações e outros tipos continuam inválidos. A faixa vem do `Int` Prisma persistido
como `integer` PostgreSQL de 32 bits, combinada às restrições de positividade/não negatividade da D11/D18.
Não é um limite clínico novo nem altera duração/preço de consultas existentes.

**Por quê:** a auditoria Break-It reproduziu HTTP 500 ao enviar 2147483648 em cada campo. A investigação
de regressão confirmou a mesma falha em POST e PATCH. `z.int()` permitia inteiros maiores que o tipo SQL;
os schemas compartilhados passam a usar `z.int32()` e o middleware Zod existente mantém
`400 ENTRADA_INVALIDA`, com o caminho do campo. Uma entrada inválida é recusada antes da persistência:
não cria procedimento nem altera os demais campos de uma edição combinada.

**Alternativas descartadas:** ampliar o banco para bigint sem necessidade de domínio; tratar todo erro
Prisma como entrada inválida; confiar somente no formulário, que pode ser contornado. Não há migration,
alteração de exceções, atualização de dependências ou mudança visual. O frontend continua convertendo reais
para centavos e exibindo as mensagens de `ENTRADA_INVALIDA` já existentes.

**Verificação executada:** 40 regressões de criação e edição para mínimos, máximos, imediatamente acima,
negativos, zero, frações, tipos inválidos e ausência de efeitos parciais, em PostgreSQL descartável.
Antes: 36 aprovadas e 4 falhas HTTP 500; depois: 40 aprovadas. Suíte completa: 727 testes PostgreSQL
e 32 isolados aprovados, além de lint, typecheck, build e conferência dos 33 códigos de erro.

## Próximo

Estado em 2026-10-22: MVP completo. Backend com as 43 rotas e 628 testes; front com todas as telas ligadas à API, nos
quatro papéis, e 175 testes. Detalhes no README, seção "O que falta". Em resumo:

1. ~~Spec, plano, backend, Swagger, fatias F1 a F3 e Tarefa 23.~~ Feitos (`docs/plano-implementacao.md`).
2. ~~Área do paciente (D35), administração (D37), qualidade (D38, D39), produção (D40) e demonstração (D41).~~ Feitos.
3. **Enviador real de SMS e e-mail** (issue #1): depende do provedor escolhido com a Colzani.
4. **Conferência humana** no navegador, no celular e com leitor de tela (`docs/roteiro-de-demonstracao.md`,
   `docs/acessibilidade.md`); o percurso automatizado no Edge já passou.
5. Pendências que dependem da clínica: `docs/pendencias-colzani.md` (D11.1, D11.3, D15.3, `dataInicio` da D18, prazo
   de retenção da D40, paciente marcando pelo sistema da D35 e as demais perguntas da seção 6).
