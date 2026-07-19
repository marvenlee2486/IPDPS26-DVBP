# Reproducing the DVBP Artifact

This artifact evaluates dynamic vector bin-packing algorithms on the Microsoft
Azure VM packing trace. The experiment launches 4,930 simulations, so first run
the smoke test below and keep concurrency low unless sufficient memory is
available.

## Prerequisites

- CMake 3.26 or later and a C++20 compiler
- Python 3.10--3.13
- `sqlite3`, `curl`, and `unzip`

On macOS with Homebrew, the following installs the missing build tools:

```sh
brew install cmake python@3.12
```

## 1. Build the simulator

Run these commands from the repository root:

```sh
cmake -S . -B build
cmake --build build -j
```

## 2. Download and prepare the data

The original Azure Blob URL used in earlier versions of this README is no
longer public. Microsoft now hosts the Azure Packing Trace in its official
GitHub release:

```sh
bash scripts/prepare_data.sh
```

The script downloads `AzurePackingTraceV1.zip` and creates:

- `data/vm.csv` and `data/vmType.csv` for the analysis script;
- `data/vm_pId_0.csv` through `data/vm_pId_34.csv` for the C++ simulator.

The per-machine files are required because the simulator reads
`data/vm_pId_<machineId>.csv`, rather than `data/vm.csv` directly.

## 3. Set up Python

```sh
"$(brew --prefix python@3.12)/bin/python3.12" -m venv .venv
source .venv/bin/activate
python -m pip install --upgrade pip
python -m pip install -r requirements.txt
```

If Python 3.12 is already available on `PATH`, replace the first command with
`python3.12 -m venv .venv`.

## 4. Smoke test

```sh
mkdir -p generated
(cd build && ./dvbp -o generated/smoke -m 12 -s 0 -e 0 -r 0)
```

This should write `generated/smoke_nbin.csv`.

## 5. Run the artifact and generate figures

Every simulator process preallocates 10 million physical-machine slots. Start
with one worker on a typical workstation; increase it only after observing
memory consumption.

```sh
DVBP_MAX_CONCURRENT_PROCESSES=1 python run.py
DVBP_MAX_CONCURRENT_PROCESSES=1 python analyzer.py
```

CSV results are written to `generated/`; figures are written to `analyzer/`.

## Data attribution

The trace is licensed under CC-BY. If used in a publication, cite:

> Ori Hadary et al. “Protean: VM Allocation Service at Scale.” OSDI 2020.

See the [official Azure trace documentation](https://github.com/Azure/AzurePublicDataset/blob/master/AzureTracesForPacking2020.md)
for the complete schema, license, and citation information.
