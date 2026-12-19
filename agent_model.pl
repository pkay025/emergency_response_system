%==========================
% Model-Based Reflex Agent
% Emergency Response System
%==========================
% Internal state: the last incident and how we responded to it.
% If the same incident is reported again after we responded, the first
% response was not enough, so the agent escalates to backup.

:- dynamic last_seen/3.
% last_seen(Type, Location, Response)

agent_model(Percepts, Action) :-
    member(incident(Type, Severity, Location), Percepts),
    decide(Type, Severity, Location, Percepts, Action),
    update_state(Type, Location, Action).

update_state(Type, Location, Action) :-
    retractall(last_seen(_,_,_)),
    assertz(last_seen(Type, Location, Action)).

% Forget everything (start of a new simulation)
reset_model :-
    retractall(last_seen(_,_,_)).

% True if we already responded to this same incident
already_responded(Type, Location) :-
    last_seen(Type, Location, Response),
    Response \= hold.

decide(_, _, _, Percepts, request_backup(all_units)) :-
    member(units_available(0,0,0), Percepts), !.

% Uses memory: same incident again, so escalate
decide(Type, _, Location, _, request_backup(all_units)) :-
    already_responded(Type, Location), !.

decide(fire, high, Location, Percepts, dispatch(fire_truck, Location)) :-
    member(units_available(F,_,_), Percepts),
    F > 0, !.

decide(accident, _, Location, Percepts, dispatch(ambulance, Location)) :-
    member(units_available(_,A,_), Percepts),
    A > 0, !.

decide(robbery, _, Location, Percepts, dispatch(police, Location)) :-
    member(units_available(_,_,P), Percepts),
    P > 0, !.

decide(_, _, _, _, hold).
