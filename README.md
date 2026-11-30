# NFL Value: Advanced Player Metrics

An AI-driven NFL analytics project that builds **value-over-replacement metrics** (a WAR/VORP-style
framework for football) from play-by-play and snap-level data, with a later computer vision layer for
formations, matchups, and play concepts.

> The NFL has no "minutes played." The equivalent unit is the **snap**. Our foundation is
> play-by-play and player-level snap data.

## Goals

- Build a credible, transparent, validated player value metric, position by position
- Use a common currency (EPA / win probability), adjusted for teammates, opponents, and context
- Convert to wins, subtract position-specific replacement level, apply a positional adjustment
- Control small-sample noise with Bayesian shrinkage and report uncertainty intervals
- Later: computer vision for matchups and concepts, and an LLM layer for natural-language queries

## Phasing

| Tier | Timeline | Scope | Data |
|---|---|---|---|
| Tier 1 | Months 1-3 | QB, RB, WR/TE | Open data (nflverse) |
| Tier 2 | Months 3-6 | Pass rush, run defense | Open data, snap-level models |
| Tier 3 | Later | OL, coverage, special teams | Licensed tracking data or partner |
| Roll-up | After validation | Team-comparable WAR | All validated positions |

## Project structure

```
nfl-value/
├── README.md
├── pyproject.toml                  # Python deps, tooling config
├── Makefile                        # shortcuts: make ingest, make test, make backtest
├── .env.example                    # template for secrets (real .env is gitignored)
├── .gitignore
│
├── .github/
│   ├── workflows/
│   │   ├── ci.yml                  # lint + tests on every PR
│   │   └── data-quality.yml        # scheduled data checks
│   ├── PULL_REQUEST_TEMPLATE.md
│   └── CODEOWNERS                  # who must review which folders
│
├── config/                         # assumptions live here, not buried in code
│   ├── settings.yaml               # paths, seasons, environment
│   └── metrics/
│       ├── replacement_level.yaml  # replacement definition per position
│       ├── positional_adjust.yaml  # positional value assumptions
│       └── versions.yaml           # current metric version (v0.1, ...)
│
├── data/                           # GITIGNORED (never commit data)
│   ├── raw/                        # untouched downloads, exactly as received
│   ├── staging/                    # cleaned, typed, standardized IDs
│   ├── marts/                      # analysis-ready tables (player-game, player-season)
│   ├── metrics_out/                # computed metric outputs, by version
│   └── external/                   # manually obtained files (contracts, licensed data)
│
├── src/nflvalue/                   # the Python package
│   ├── common/                     # shared helpers: config loader, logging, paths, ID utilities
│   ├── ingestion/                  # download from sources into data/raw
│   │   ├── nflverse.py
│   │   └── sources.py              # registry of every source + license notes
│   ├── transform/                  # raw -> staging -> marts
│   │   ├── staging/
│   │   ├── marts/
│   │   └── entity_resolution.py    # stable player/team/game IDs
│   ├── quality/                    # data validation tests and checks
│   ├── features/                   # model inputs (usage, context, opponent adjustments)
│   ├── metrics/                    # the core IP
│   │   ├── core/
│   │   │   ├── epa_to_wins.py
│   │   │   ├── replacement.py
│   │   │   ├── positional_adjust.py
│   │   │   └── shrinkage.py        # Bayesian / partial pooling
│   │   ├── qb/
│   │   ├── rb/
│   │   ├── receivers/
│   │   ├── pass_rush/
│   │   └── rollup/                 # combining positions into team-level WAR (later)
│   ├── evaluation/                 # backtesting, stability, predictive tests, reports
│   ├── cv/                         # computer vision (placeholder until Phase 3)
│   │   ├── detection/
│   │   ├── tracking/
│   │   └── concepts/               # formations, routes, matchups
│   ├── llm/                        # natural-language querying and explanations (later)
│   └── api/                        # backend serving metric data to the app
│
├── app/                            # frontend (dashboards, leaderboards, explorer)
│   ├── src/
│   └── public/
│
├── notebooks/                      # exploration only, never production logic
│   ├── exploration/
│   └── analysis/
│
├── tests/                          # mirrors src/ structure
│   ├── ingestion/
│   ├── transform/
│   ├── metrics/
│   └── fixtures/                   # tiny sample datasets for fast tests
│
├── docs/
│   ├── methodology/                # how each metric works, in plain English
│   ├── data_dictionary/            # every table and column
│   ├── decisions/                  # decision records (why we chose X)
│   ├── licensing/                  # data source terms and legal notes
│   └── changelog.md                # metric version history
│
├── scripts/                        # one-off and operational scripts (backfills, exports)
└── infra/                          # deployment, Docker, cloud config (later)
```

## How data flows

```
Source -> data/raw -> data/staging -> data/marts -> features -> metrics -> evaluation -> api -> app
          (as-is)     (cleaned)       (joined)      (inputs)    (value)    (trusted?)    (serve)
```

| Layer | Rule |
|---|---|
| raw | Never edited. Always possible to rebuild from here. |
| staging | One cleaned table per source. Fix types, names, IDs, and nothing else. |
| marts | Joined, analysis-ready tables (`player_game`, `player_season`, `team_game`). |
| features | Derived model inputs, kept separate so models stay swappable. |
| metrics | Versioned output, traceable to the code and data that produced it. |

Each layer only reads from the layer before it.

## Folder ownership

| Folder | Purpose | Primary owner |
|---|---|---|
| `config/` | Editable assumptions (replacement level, positional adjustment) | Modeler + domain expert |
| `ingestion/` | Fetch data only, no cleaning | Data engineer |
| `transform/` | Raw to clean, joined tables; stable IDs | Data engineer |
| `quality/` | Automated data checks | Data engineer |
| `features/` | Model inputs | Modeler |
| `metrics/` | Metric logic (core IP) | Lead modeler + domain expert |
| `evaluation/` | Stability, predictive tests, backtests | Lead modeler |
| `cv/` | Computer vision (later) | Future CV hire |
| `api/`, `app/` | Serving and display | Full-stack engineer |
| `notebooks/` | Scratch space only | Everyone |
| `docs/` | Methodology, data dictionary, decisions | Everyone, reviewed by domain expert |

## Team and task distribution (Phase 1)

| Role | Responsibilities |
|---|---|
| CEO / Product Lead | Customer discovery, licensing, partnerships, pricing, prioritization |
| Data Engineer | Ingest nflverse, build player-game-play schema with stable IDs, data-quality tests |
| ML / Data Scientist | Value framework, replacement-level method, first position models, backtesting harness |
| Domain Expert / 2nd Modeler | Sanity-check outputs, positional value assumptions, scheme and context factors |
| Full-Stack Engineer | Internal leaderboard, API, public dashboard |

## Conventions

1. `snake_case` everywhere; tables named like `mart_player_game`, `stg_nflverse_pbp`.
2. One canonical player ID (nflverse GSIS ID suggested); map all other IDs to it.
3. Parquet files queried with DuckDB.
4. One position = one folder under `metrics/`, with the same internal structure.
5. No production logic in notebooks. Notebooks explore, `src/` ships.
6. Every metric output is stamped with metric version and data snapshot date.
7. Tests mirror source: `src/nflvalue/metrics/qb/` is tested by `tests/metrics/qb/`.
8. Never commit data or secrets.

## Getting started

```bash
# 1. Create a virtual environment and install dependencies
python -m venv .venv && source .venv/bin/activate
pip install -e ".[dev]"

# 2. Copy the env template
cp .env.example .env

# 3. Run the checks
make lint
make test
```

## Data sources

Prototype on open data from [nflverse](https://github.com/nflverse) via `nflreadpy`. Most nflverse data is
CC-BY 4.0 (FTN charting is CC-BY-SA 4.0). Record every source and its terms in
`src/nflvalue/ingestion/sources.py` and `docs/licensing/`. Consult a sports-data attorney before commercial launch.

## Key risks

- Data access and licensing (largest threat, especially tracking data and video)
- Seasonality of the NFL product cycle
- Strong free competition
- Overbuilding AI instead of delivering accurate, actionable insight
- Overscoping: do not attempt all positions at once

## Open questions

- [ ] Wedge customer (fantasy, bettors, media, teams)?
- [ ] Path to licensed tracking data?
- [ ] First position group? (Recommended: QB)
- [ ] Replacement-level definition (snap-based vs. salary-based)?
- [ ] Who fills the domain-expert seat?
- [ ] Equity, vesting, and IP agreements finalized?
