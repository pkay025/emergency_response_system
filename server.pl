%==========================
% Web UI Server
% Emergency Response System
%==========================
% Start with:  swipl server.pl
% Then open:   http://localhost:8080

:- use_module(library(http/thread_httpd)).
:- use_module(library(http/http_dispatch)).
:- use_module(library(http/http_parameters)).
:- use_module(library(http/http_json)).
:- use_module(library(http/http_server_files)).

:- consult(main).

:- multifile user:file_search_path/2.
:- dynamic   user:file_search_path/2.
:- prolog_load_context(directory, Dir),
   atom_concat(Dir, '/ui', UiDir),
   asserta(user:file_search_path(ui, UiDir)).

:- http_handler(root(.), http_reply_file(ui('index.html'), []), []).
:- http_handler(root('favicon.svg'), http_reply_file(ui('favicon.svg'), []), []).
:- http_handler(root(api/scenarios), handle_scenarios, []).
:- http_handler(root(api/run), handle_run, []).

server_port(8080).

% Only reachable from this computer.
start_server :-
    server_port(Port),
    http_server(http_dispatch, [port(localhost:Port)]),
    format("~nEmergency Response UI: http://localhost:~w~n", [Port]),
    format("Type halt. to stop.~n~n").

:- initialization(start_server).

% ----------- GET /api/scenarios -----------

handle_scenarios(_Request) :-
    findall(S, scenario_dict(S), Scenarios),
    reply_json_dict(Scenarios).

scenario_dict(_{id:Id, type:Type, severity:Severity, location:Location,
                fire:F, ambulance:A, police:P, traffic:T, weather:W}) :-
    scenario(Id, [incident(Type, Severity, Location),
                  units_available(F, A, P), traffic(T), weather(W)]).

% ----------- GET /api/run -----------

handle_run(Request) :-
    http_parameters(Request,
        [ type(Type,         [oneof([fire, accident, robbery])]),
          severity(Severity, [oneof([low, medium, high])]),
          location(Location, [atom]),
          fire(F,            [nonneg]),
          ambulance(A,       [nonneg]),
          police(P,          [nonneg]),
          traffic(Traffic,   [oneof([light, moderate, heavy])]),
          weather(Weather,   [oneof([clear, rainy])]),
          repeat(Repeat,     [boolean, default(false)])
        ]),
    % Same order as environment.pl: agent_simple matches on position.
    Percepts = [ incident(Type, Severity, Location),
                 units_available(F, A, P),
                 traffic(Traffic),
                 weather(Weather) ],
    % agent_model keeps shared state, so handle one request at a time.
    with_mutex(agents, run_agents(Repeat, Percepts, Results)),
    reply_json_dict(Results).

% Editing the form starts a fresh incident. Only "Report again"
% (repeat=true) keeps agent_model's memory from the previous run.
run_agents(Repeat, Percepts, Results) :-
    ( Repeat == true -> true ; reset_model ),
    memory_before(Memory),
    findall(R, agent_result(Percepts, Memory, R), Results).

memory_before(_{kind:memory, type:Type, location:Location, response:Response}) :-
    last_seen(Type, Location, Action), !,
    action_dict(Action, Response).
memory_before(_{kind:memory}).

agent_result(Percepts, Memory, _{agent:Agent, action:Action, why:Why}) :-
    member(Agent, [agent_simple, agent_model, agent_goal, agent_utility]),
    run_agent(Agent, Percepts, Action),
    once(explain(Agent, Percepts, Memory, Why)).

% First answer only, as in run_scenario/1.
run_agent(Agent, Percepts, Dict) :-
    (   catch(call(Agent, Percepts, Action), _, fail)
    ->  action_dict(Action, Dict)
    ;   Dict = _{name:none}
    ).

action_dict(Action, _{name:Name, args:Args}) :-
    Action =.. [Name|Args].

% ----------- Agent reasoning shown in the UI -----------

explain(agent_simple, _, _, _{kind:rule}).
explain(agent_model, _, Memory, Memory).
explain(agent_goal, Percepts, _, _{kind:goal, goal:Goal}) :-
    member(Incident, Percepts),
    determine_goal(Incident, Goal), !.
explain(agent_utility, Percepts, _, _{kind:scores, scores:Scores}) :-
    possible_actions(Percepts, Actions),
    findall(_{action:Dict, score:Score},
            ( member(Action, Actions),
              once(utility(Percepts, Action, Score)),
              action_dict(Action, Dict) ),
            Scores), !.
explain(_, _, _, _{kind:unknown}).
