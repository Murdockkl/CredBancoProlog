/*
  VALIDADOR DE CRÉDITO BANCARIO DE PARADIGMA LOGICO (PROLOG)
  Banco Digital | Todos os dados são ficti­cios.

  Como executar:
    So escrever no console "executar_simulacoes."

  Estrutura do perfil de cliente:
    cliente(Nome, Idade, RendaMensal, Score, Inadimplencias, DividaAtiva, Categoria)
*/

% ============================================================
% FATOS: BASE DE CONHECIMENTO REGULATÓRIA
% ============================================================

% Limiares minimos e maximos (regras do banco)
score_minimo(500).
idade_minima(18).
idade_maxima(75).
renda_minima_mensal(1500.0).
max_inadimplencias(1).
max_divida_ativa(10000.0).
max_comprometimento_renda(0.35).

% Tabela de taxas por faixa de score (mensal)
taxa_por_score(Score, 0.0089) :- Score >= 800, Score < 1200.
taxa_por_score(Score, 0.0139) :- Score >= 650, Score < 800.
taxa_por_score(Score, 0.0189) :- Score >= 500, Score < 650.
taxa_por_score(Score, 0.0) :- Score >= 1200.

% Multiplicador de limite por categoria de cliente
multiplicador_limite(premium,    0.40).
multiplicador_limite(padrao,     0.25).
multiplicador_limite(alto_risco, 0.10).

% ============================================================
% BASE DE FATOS: CLIENTES FICTICIOS
% cliente(id, nome, idade, renda_mensal, score, inadimpl, divida_ativa, categoria)
% ============================================================

cliente(marina,  'Marina Cavalcante', 34, 12000.0, 870, 0, 0.0,     premium).
cliente(rodrigo, 'Rodrigo Teixeira',  28,  4200.0, 610, 1, 2500.0,  padrao).
cliente(fernanda,'Fernanda Lopes',    22,  2100.0, 430, 3, 14000.0, alto_risco).
cliente(davi , 'Davi Santos', 17, 4000.0, 500, 0, 0.0, padrao).

% ============================================================
% REGRAS DE CONFORMIDADE (COMPLIANCE)
% Cada regra verifica um critério individualmente.
% ============================================================

% Critério: idade dentro do range permitido
conforme_idade(Idade) :-
    idade_minima(Min),
    idade_maxima(Max),
    Idade >= Min,
    Idade =< Max.

% Critério: renda mensal suficiente
conforme_renda(Renda) :-
    renda_minima_mensal(Min),
    Renda >= Min.

% Critério: score acima do mí­nimo
conforme_score(Score) :-
    score_minimo(Min),
    Score >= Min.

% Critério: inadimplências dentro do tolerado
conforme_inadimplencias(N) :-
    max_inadimplencias(Max),
    N =< Max.

% Critério: di­vida ativa abaixo do limite
conforme_divida(Divida) :-
    max_divida_ativa(Max),
    Divida =< Max.

% ============================================================
% REGRA DE CAPACIDADE DE PAGAMENTO
% Verifica se a parcela estimada cabe na margem de renda.
% Usa fórmula simplificada de parcela (juros simples).
% ============================================================

parcela_estimada(Valor, Prazo, Taxa, Parcela) :-
    Taxa > 0,
    Fator is (Taxa * (1 + Taxa)^Prazo) / ((1 + Taxa)^Prazo - 1),
    Parcela is Valor * Fator.

parcela_estimada(Valor, Prazo, 0.0, Parcela) :-
    Parcela is Valor / Prazo.

capacidade_pagamento(Renda, DividaAtiva, Valor, Prazo, Taxa) :-
    max_comprometimento_renda(MaxComp),
    Margem is Renda * MaxComp,
    parcela_estimada(Valor, Prazo, Taxa, Parcela),
    ComprometidoAtual is DividaAtiva / 12,
    TotalMensal is Parcela + ComprometidoAtual,
    TotalMensal =< Margem.

% ============================================================
% REGRA PRINCIPAL DE ELEGIBILIDADE
% Um cliente é elegí­vel se passar em TODOS os critérios.
% ============================================================

elegivel(ID) :-
    cliente(ID, _, Idade, Renda, Score, Inadimpl, Divida, _),
    conforme_idade(Idade),
    conforme_renda(Renda),
    conforme_score(Score),
    conforme_inadimplencias(Inadimpl),
    conforme_divida(Divida).

% ============================================================
% CÁLCULO DE LIMITE E TAXA
% ============================================================

calcular_taxa(ID, Taxa) :-
    cliente(ID, _, _, _, Score, _, _, _),
    taxa_por_score(Score, Taxa).

calcular_limite(ID, ValorSolicitado, Limite) :-
    cliente(ID, _, _, Renda, _, _, Divida, Categoria),
    multiplicador_limite(Categoria, Mult),
    RendaAnual is Renda * 12,
    LimiteBase is RendaAnual * Mult,
    Comprometimento is Divida / RendaAnual,
    FatorReducao is max(0.0, 1.0 - Comprometimento),
    LimiteAjustado is LimiteBase * FatorReducao,
    Limite is min(LimiteAjustado, ValorSolicitado).

% ============================================================
% MOTIVOS DE REPROVAÇÃO (para diagnóstico)
% Cada cláusula gera uma mensagem se o critério falhar.
% ============================================================

motivo_reprovacao(ID, 'Idade fora do intervalo permitido (18-75 anos)') :-
    cliente(ID, _, Idade, _, _, _, _, _),
    \+ conforme_idade(Idade).

motivo_reprovacao(ID, 'Renda mensal abaixo do mí­nimo exigido (R$ 1.500)') :-
    cliente(ID, _, _, Renda, _, _, _, _),
    \+ conforme_renda(Renda).

motivo_reprovacao(ID, 'Score de crédito insuficiente (minimo: 500)') :-
    cliente(ID, _, _, _, Score, _, _, _),
    \+ conforme_score(Score).

motivo_reprovacao(ID, 'Inadimplências recentes acima do tolerado (máx. 1)') :-
    cliente(ID, _, _, _, _, Inadimpl, _, _),
    \+ conforme_inadimplencias(Inadimpl).

motivo_reprovacao(ID, 'Dí­vida ativa superior ao limite permitido (R$ 10.000)') :-
    cliente(ID, _, _, _, _, _, Divida, _),
    \+ conforme_divida(Divida).

% ============================================================
% DECISÃO DE CRÉDITO FINAL
% ============================================================

decisao_credito(ID, ValorSolicitado, Prazo, aprovada, Limite, Taxa, []) :-
    elegivel(ID),
    calcular_taxa(ID, Taxa),
    calcular_limite(ID, ValorSolicitado, Limite),
    cliente(ID, _, _, Renda, _, Divida, _, _),
    capacidade_pagamento(Renda, Divida, Limite, Prazo, Taxa),
    !.

decisao_credito(ID, ValorSolicitado, Prazo, reprovada, 0, 0, Motivos) :-
    findall(M, motivo_reprovacao(ID, M), Motivos),
    (   Motivos \= []
    ->  true
    ;   % capacidade de pagamento falhou
        Motivos = ['Seu pagamento anual exede 35% de sua renda']
    ).

% ============================================================
% SAÍDA FORMATADA - INTERFACE DE APRESENTAÇÃO
% ============================================================

imprimir_separador :-
    format("~`=t~60|~n").

imprimir_resultado(ID, ValorSolicitado, Prazo) :-
    cliente(ID, Nome, Idade, Renda, Score, Inadimpl, Divida, Categoria),
    decisao_credito(ID, ValorSolicitado, Prazo, Status, Limite, Taxa, Motivos),     imprimir_separador, imprimir_separador,
    format("  Cliente  : ~w~n", [Nome]),
    format("  Idade    : ~w anos~n", [Idade]),
    format("  Renda    : R$ ~2f/mês~n", [Renda]),
    format("  Score    : ~w~n", [Score]),
    format("  Inadimp. : ~w ocorrências~n", [Inadimpl]),
    format("  DÃ­vida   : R$ ~2f~n", [Divida]),
    format("  Categoria: ~w~n", [Categoria]),
    format("  Valor req.: R$ ~2f | Prazo: ~w meses~n", [ValorSolicitado, Prazo]),
    imprimir_separador,
    format("  DECISÃO : ~w~n", [Status]),
    (   Status == aprovada
    ->  TaxaPerc is Taxa * 100,
        format("  Limite   : R$ ~2f~n", [Limite]),
        format("  Taxa     : ~2f%% a.m.~n", [TaxaPerc])
    ;   format("  Motivos  :~n"),
        forall(member(M, Motivos), format("    . ~w~n", [M]))
    ),
    imprimir_separador, imprimir_separador,
    nl, nl.

executar_simulacoes :-
    format("~n### SIMULADOR DE CRÉDITO PROLOG ###~n~n"),
    imprimir_resultado(marina,   40000.0, 36),
    imprimir_resultado(rodrigo,  15000.0, 24),
    imprimir_resultado(fernanda, 20000.0, 48),
    imprimir_resultado(davi, 10000, 40).
% ============================================================
% CONSULTAS ÚTEIS PARA EXPLORAÇÃO
%
%  ?- elegivel(marina).          % verdadeiro ou falso
%  ?- motivo_reprovacao(fernanda, M).   % lista motivos
%  ?- taxa_por_score(870, T).    % T = 0.0089
%  ?- decisao_credito(rodrigo, 15000.0, 24, S, L, T, Ms).
% ============================================================

:- initialization(executar_simulacoes, main).
