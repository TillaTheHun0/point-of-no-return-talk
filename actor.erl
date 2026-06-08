%% Actor-oriented: NO return, NO shared state -- only async messages.
%% An actor receives a message, updates its OWN private state, and sends
%% messages onward. Nothing is "handed back along the call path"; a reply
%% is just more mail, sent to whatever address you were given.
-module(actor).
-export([counter/1, logger/0, main/1]).

%% A counter actor. Its state (Count) lives ONLY in this process.
%% Two counters spawned from the same code share NOTHING -- separate
%% processes, separate Count. It loops by tail-calling itself with the
%% new state; the §4 last-call optimization lets it run forever in O(1) stack.
counter(Count) ->
    receive
        {add, N} ->
            counter(Count + N);                  %% new state, no return
        {report, To} ->
            To ! {value, self(), Count},         %% forward state onward as mail
            counter(Count);
        stop ->
            ok                                    %% actor terminates
    end.

%% A logger actor: it exists only to receive. It never returns anything to
%% anyone -- it just acts on each message (here, prints) and loops.
%% This is where a "reply" actually lands: at another address, not a caller.
logger() ->
    receive
        {value, From, V} ->
            io:format("~p holds ~p~n", [From, V]),
            logger();
        stop ->
            ok
    end.

main(_Arg) ->
    Log = spawn(?MODULE, logger, []),

    %% Two independent counters. Same code, completely separate state.
    A = spawn(?MODULE, counter, [0]),
    B = spawn(?MODULE, counter, [0]),

    A ! {add, 10},        %% fire-and-forget; nobody blocks
    A ! {add, 5},
    B ! {add, 100},       %% B's state is untouched by messages to A

    %% Ask each counter to forward its state to the logger.
    %% Note main does NOT wait for an answer -- it has no idea when, or in
    %% what order, the logger prints. There is no value coming back here.
    A ! {report, Log},
    B ! {report, Log},

    %% Give the asynchronous messages time to be delivered, then shut down.
    timer:sleep(100),
    A ! stop,
    B ! stop,
    Log ! stop,
    ok.
