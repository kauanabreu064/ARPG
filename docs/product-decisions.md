# Decisões de produto

## Experiência durante a campanha

Direção definida pelo usuário em 29/10/2026:

- O mestre seleciona jogadores e concede a quantidade de XP que decidir.
- Também pode retirar XP para corrigir uma atribuição equivocada; o tratamento de XP já gasto ainda será definido.
- O jogador clica no indicador de XP na própria ficha para abrir uma loja de investimentos.
- A loja apresenta investimentos como aumentar os níveis das Práticas e adquirir Características.
- “Transformar em pontos” significa gastar XP para melhorar Práticas; não representa uma moeda ou conversão adicional.
- Custos, requisitos e saldo devem ser validados no servidor ao efetuar um investimento.
- O jogador não pode conceder experiência a si mesmo.
- Antes de implementar, conferir no livro os custos e limites da evolução durante a campanha e definir as regras de concessão pelo mestre. A melhoria de Práticas já existe na criação; reutilizar suas regras quando forem aplicáveis, sem presumir que todo o orçamento inicial se aplica durante a campanha.
- Esse fluxo de evolução durante a campanha é distinto do orçamento inicial de criação.

## Ajuste dinâmico dos recursos

- Futuramente Saúde, Determinação e Assimilação atuais serão ajustadas diretamente na ficha.
- O jogador não precisará abrir a tela pelo botão “Ajustar recursos atuais” a cada mudança.
- A tela atual é uma solução provisória, até implementar os controles dinâmicos.
- O formato dos controles, a confirmação de salvamento e o comportamento em caso de falha ainda serão definidos com o visual.
- Preservar as regras já autorizadas: somente a própria ficha concluída, em campanha em andamento, valores inteiros entre zero e o máximo, sem edição de experiência por esse fluxo.

## Criação por etapas

- Organizar a criação de personagem em etapas quando for trabalhado o visual.
- Manter a implementação funcional atual até essa etapa.

## Escopo

Estas são decisões para trabalho futuro. Este registro não autoriza inventar regras do RPG, implementar painel amplo do mestre ou alterar agora os fluxos de compra e edição.

## Revisão de requisitos de 29/10/2026

A lista completa das nove adições está em [Requisitos futuros](future-requirements.md).
Ela inclui Assimilação iniciada pelo mestre com registro de rolagens e carta física,
acampamento coletivo e NPCs, catálogo e aprovação de equipamentos, concessão/correção
de XP, histórico e restauração aprovada, escudo digital, fotos de perfil,
entrada tardia e novos eventos de propósitos.

A proposta de sequência e critérios de aceitação está no [plano de ação](action-plan.md).
As funcionalidades acima são futuras; a ordem original do usuário não é uma prioridade.

## Detalhamento do histórico da ficha

- Cada entrada exibe a mudança, como “−5 de Saúde (20 → 15)”.
- O jogador pode abrir essa entrada e consultar o estado completo da ficha imediatamente anterior à alteração.
- A solicitação de retorno aponta para essa versão completa; não é apenas a reversão isolada do campo alterado.
- O mestre aprova ou rejeita a restauração. Ela é registrada como uma nova mudança sem apagar o histórico.
- Mudanças posteriores ao pedido são mostradas ao mestre, que pode aprovar mesmo assim.
- A restauração preserva os dados coletivos atuais.
- Uma mudança ocorrida durante a análise exige conferir e confirmar a análise atualizada, sem exigir novo pedido do jogador.
- Pedidos e decisões de restauração só são permitidos enquanto a campanha estiver em andamento. Após o encerramento, histórico e decisões continuam consultáveis.
- Transferências de itens ainda não existem; seus efeitos serão definidos quando o inventário operacional for implementado.
