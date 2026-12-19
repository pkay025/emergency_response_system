# Emergency Response System

A Prolog project by Group 14 that compares four types of intelligent agent. Each agent receives the same emergency and decides what to do: dispatch a unit, reroute it, request backup or hold.

## Requirements

[SWI-Prolog](https://www.swi-prolog.org/Download.html), with `swipl` available in your terminal. Nothing else needs installing.

## Run the web UI

From the project folder:

```
swipl server.pl
```

Open http://localhost:8080. Type `halt.` in the terminal to stop the server.

- Choose a preset scenario, or click a location on the map and set your own conditions.
- Click an agent to see its decision on the map.
- Click **Report this incident again** to see the model-based agent use its memory.

The map's roads and routes are illustrative. The agents do not calculate routes.

## Run in the terminal

```
swipl main.pl
```

```prolog
?- run_all.            % all five scenarios
?- run_scenario(s1).   % one scenario
?- reset_model.        % clear the model-based agent's memory
```

## The agents

| Agent | How it decides |
|---|---|
| Simple reflex | Uses the first rule that matches the current percepts. |
| Model-based | Remembers the last incident and its response. If the same incident is reported again after it responded, it requests backup. |
| Goal-based | Sets a goal from the severity (save lives, reduce damage or maintain order), then picks an action to meet it. |
| Utility-based | Scores each possible action on severity, traffic and unit match, then picks the highest score. |

## Percepts

Every agent receives a list in this order:

```prolog
[ incident(Type, Severity, Location),
  units_available(FireTrucks, Ambulances, PoliceUnits),
  traffic(Level),
  weather(Condition) ]
```

Weather is included in the percepts, but no agent uses it yet.

## Scenarios

| ID | Incident | Units (fire, ambulance, police) | Traffic | Weather |
|---|---|---|---|---|
| s1 | High-severity fire, downtown | 2, 1, 3 | Heavy | Clear |
| s2 | Medium-severity accident, airport | 1, 2, 1 | Moderate | Rainy |
| s3 | Low-severity robbery, mall | 1, 1, 2 | Light | Clear |
| s4 | Low-severity fire, school | 1, 1, 1 | Light | Clear |
| s5 | High-severity accident, highway | 0, 0, 0 | Heavy | Rainy |

To add one, define its `environment_state/2` in `environment/environment.pl` and map it in `environment/scenarios.pl`. It then appears in the web UI. To include it in `run_all`, add it to that predicate in `main.pl`.

## Project structure

```
main.pl         Runs the agents in the terminal
server.pl       Serves the web UI and runs the agents for it
agents/         The four agents
environment/    Environment states and scenarios
ui/             The web page
```
