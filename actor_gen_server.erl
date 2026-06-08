%% actor_gen_server.erl
%%
%% This module implements the same "counter actor" idea as actor.erl, but using
%% OTP's gen_server behaviour.
%%
%% The point for this talk:
%%
%% - In a manual actor loop, "return" doesn't exist. You send replies as messages.
%% - gen_server:call/2 gives you a return-shaped abstraction *on top of* the actor
%%   process model.
%% - The Erlang VM orchestrates the coordination: correlation, reply routing, and
%%   timeouts.
%%
%% In other words: this is "return" on an actor-oriented process model,
%% orchestrated by the virtual machine.

-module(actor_gen_server).
-behaviour(gen_server).

%% We intentionally define get/1 as part of the public API.
-compile({no_auto_import, [get/1]}).

-export([init/1, handle_call/3, handle_cast/2, handle_info/2, terminate/2, code_change/3]).
%% Public API
-export([start_link/1, add/2, report_to/2, get/1, stop/1]).
%% escript demo entrypoint
-export([main/1]).

%% --- Public API ---

%% Start a counter server.
%% Note: In a real OTP app you'd usually start this under a supervisor.
start_link(InitialCount) when is_integer(InitialCount) ->
    gen_server:start_link(?MODULE, #{count => InitialCount}, []).

%% Asynchronous update. Caller does not block.
add(Server, N) when is_integer(N) ->
    gen_server:cast(Server, {add, N}).

%% Asynchronous "reply-to" pattern.
%% This keeps the explicit coordination pattern from actor.erl.
report_to(Server, To) when is_pid(To) ->
    gen_server:cast(Server, {report_to, To}).

%% Synchronous request/response.
%% This is the gen_server equivalent of "return": the caller waits.
get(Server) ->
    gen_server:call(Server, get).

stop(Server) ->
    gen_server:call(Server, stop).

%% --- gen_server callbacks ---

init(State) ->
    {ok, State}.

handle_cast({add, N}, State=#{count := Count}) ->
    {noreply, State#{count => Count + N}};

handle_cast({report_to, To}, State=#{count := Count}) ->
    %% This is "no return": just send a message to whatever address we were given.
    To ! {value, self(), Count},
    {noreply, State};

handle_cast(_Msg, State) ->
    {noreply, State}.

handle_call(get, From, State=#{count := Count}) ->
    %% "From" is how the VM identifies where to send the reply.
    %% It is typically a tuple like {CallerPid, Tag}.
    %%
    %% This is the key idea:
    %% - the server doesn't know anything about the caller's stack
    %% - the VM + gen_server protocol uses From/Tag to route the reply
    %% - gen_server:call/2 blocks the caller waiting for this reply
    _ = From,
    {reply, Count, State};

handle_call(stop, _From, State) ->
    {stop, normal, ok, State};

handle_call(_Req, _From, State) ->
    {reply, {error, unknown_request}, State}.

handle_info(_Info, State) ->
    {noreply, State}.

terminate(_Reason, _State) ->
    ok.

code_change(_OldVsn, State, _Extra) ->
    {ok, State}.

%% --- Demo ---

main(_Arg) ->
    %% Small demo showing both styles:
    %% - async cast (no waiting)
    %% - sync call (return-shaped, caller waits)
    %% - explicit reply-to message
    Log = spawn(fun logger_loop/0),

    {ok, A} = start_link(0),
    {ok, B} = start_link(0),

    add(A, 10),
    add(A, 5),
    add(B, 100),

    %% Explicit reply-to (no return)
    report_to(A, Log),
    report_to(B, Log),

    %% Return-shaped call: blocks waiting on the reply.
    io:format("A.get() -> ~p~n", [get(A)]),
    io:format("B.get() -> ~p~n", [get(B)]),

    stop(A),
    stop(B),
    Log ! stop,
    ok.

logger_loop() ->
    receive
        {value, From, V} ->
            io:format("~p holds ~p~n", [From, V]),
            logger_loop();
        stop ->
            ok
    end.
