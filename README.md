# NFL WAR: Advanced Player Metrics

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

## Developer setup

Follow these steps once to get a working local copy of the project. Budget about 20-30 minutes.

### 1. Install prerequisites

| Tool | Why you need it | Required version |
|---|---|---|
| **Git** | Version control | Any recent version |
| **GitHub CLI (`gh`)** | Clone, authenticate, and open pull requests from the terminal | Any recent version |
| **Python** | Runs all data and modeling code | 3.10+ (3.11 recommended; CI uses 3.11) |
| **pip** | Installs Python dependencies (ships with Python) | Any recent version |
| **Make** | Optional shortcuts like `make test` | Optional (see Windows note below) |
| **Code editor** | VS Code or PyCharm suggested | Your choice |

**macOS** (using [Homebrew](https://brew.sh)):
```bash
brew install git gh python@3.11
```

**Windows** (PowerShell, using winget):
```powershell
winget install Git.Git
winget install GitHub.cli
winget install Python.Python.3.11
```
Close and reopen your terminal afterward so the new tools are on your PATH. When installing Python, make sure "Add Python to PATH" is checked.

**Linux (Debian/Ubuntu):**
```bash
sudo apt update
sudo apt install git python3 python3-venv python3-pip make
```
Install `gh` by following the official instructions at https://cli.github.com (the package is not always in default repositories).

**Verify everything installed:**
```bash
git --version
gh --version
python --version      # use python3 on macOS/Linux if "python" is not found
pip --version
```

### 2. Configure Git (first time only)

```bash
git config --global user.name "Your Name"
git config --global user.email "you@example.com"
```
Use the same email as your GitHub account so commits are attributed to you.

### 3. Authenticate with GitHub

```bash
gh auth login
```
Choose **GitHub.com**, then **HTTPS**, then authenticate via browser. Confirm it worked:
```bash
gh auth status
```
You must be a member of the project's GitHub organization with Write access. Ask the project lead if you cannot see the repository. Two-factor authentication is required for the organization.

### 4. Clone the repository

```bash
gh repo clone <your-org>/nfl-value
cd nfl-value
```
Replace `<your-org>` with the GitHub organization name.

### 5. Create a virtual environment

A virtual environment keeps this project's dependencies separate from everything else on your machine. Always work inside it.

**macOS / Linux:**
```bash
python3 -m venv .venv
source .venv/bin/activate
```

**Windows (PowerShell):**
```powershell
python -m venv .venv
.venv\Scripts\Activate.ps1
```
If PowerShell blocks the script, run `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned` once, then retry.

Your prompt should now start with `(.venv)`. You need to activate the environment each time you open a new terminal.

### 6. Install dependencies

```bash
python -m pip install --upgrade pip
pip install -e ".[dev]"
```
This reads `pyproject.toml` and installs the project's libraries (nflreadpy, polars, pandas, duckdb, scikit-learn, statsmodels, and others) plus developer tools (pytest, ruff, jupyter). The `-e` flag installs our own `nflvalue` package in editable mode so `import nflvalue` works everywhere and picks up your code changes immediately.

### 7. Set up environment variables

```bash
cp .env.example .env          # Windows PowerShell: Copy-Item .env.example .env
```
Fill in any values you need. **Never commit `.env`.** It is gitignored, but double-check before committing.

### 8. Verify your setup

```bash
pytest
ruff check src tests
```
Both should pass. If you have Make installed, `make test` and `make lint` do the same thing. If either fails on a fresh clone, tell the team before changing anything.

### 9. Get the data

Data is **not stored in Git**. Once the ingestion module exists, populate your local `data/raw/` folder with:
```bash
make ingest        # or: python -m nflvalue.ingestion.nflverse
```
Do not commit anything under `data/`. See `data/README.md` and the data flow section above.

---

## Daily workflow

Never commit directly to `main`. It is protected, and every change goes through a pull request.

```bash
# 1. Start from the latest main
git checkout main
git pull

# 2. Create a short-lived branch (use a prefix: data/, model/, app/, docs/, fix/)
git checkout -b model/qb-epa-baseline

# 3. Do your work, committing small and often
git add <files>
git commit -m "Add QB EPA per play baseline"

# 4. Push and open a pull request
git push -u origin model/qb-epa-baseline
gh pr create --fill
```

**Before opening a PR:**
- [ ] `pytest` and `ruff check src tests` pass
- [ ] Docs and the data dictionary are updated if you changed a schema or methodology
- [ ] No data files or secrets are staged (`git status` to check)
- [ ] For metric changes: backtest results attached, metric version bumped in `config/metrics/versions.yaml`, and `docs/changelog.md` updated

**Review:** at least one reviewer approves, and code owners must approve changes in their folders (see `.github/CODEOWNERS`). Fill in the PR template completely. After merge, delete your branch and pull `main` again.

**Useful `gh` commands:**
```bash
gh pr status               # your open PRs and review state
gh pr checkout <number>    # check out a teammate's PR to test it
gh issue list              # open tasks
gh issue create            # file a new task (label: data, model, app, research)
```

## Working rules

- Put production logic in `src/nflvalue/`, never in notebooks. Notebooks are for exploration only. Clear outputs before committing.
- Keep PRs small and focused so they get reviewed quickly.
- Put assumptions (replacement level, positional adjustments) in `config/`, not hard-coded in functions.
- Add tests in `tests/` mirroring the `src/` structure.
- Pin or update dependencies deliberately. Changing a library version can change published metric numbers.

## Troubleshooting

| Problem | Fix |
|---|---|
| `python: command not found` | Try `python3`. On Windows, reinstall Python with "Add Python to PATH" checked. |
| `pip` installs to the wrong place | Your virtual environment is not active. Re-run the activate command from step 5. |
| `ModuleNotFoundError: nflvalue` | Run `pip install -e ".[dev]"` again from the repo root with the environment active. |
| `make: command not found` (Windows) | Make is not installed by default on Windows. Run the underlying commands directly (`pytest`, `ruff check src tests`), or install Make via `winget install GnuWin32.Make`. |
| `gh: command not found` after install | Close and reopen your terminal. |
| `Permission denied` or 404 on clone | You are not in the organization yet, or `gh auth status` shows the wrong account. |
| Push rejected on `main` | Expected. `main` is protected. Create a branch and open a PR. |
| Accidentally committed data or a secret | Stop and tell the team lead immediately. Rotate any exposed secret before cleaning history. |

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