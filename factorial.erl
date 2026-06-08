%% Erlang: there is NO `return` keyword at all.
%% A function's value is the value of its last evaluated expression.
-module(factorial).
-export([main/1]).

%% Tail-recursive: the recursive call is the LAST expression.
%% Erlang's tail-call optimization reuses the frame -> no stack growth.
factorial(N) -> factorial(N, 1).

factorial(0, Acc) -> Acc;
factorial(N, Acc) ->
    factorial(N - 1, N * Acc).  %% tail position

main([]) -> main([20000]); % default parameter
main([N]) ->
    io:format("~p~n", [factorial(5)]),
    io:format("~p! has ~p digits~n", [N, length(integer_to_list(factorial(list_to_integer(N))))]).
