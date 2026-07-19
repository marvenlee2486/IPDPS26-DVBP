#!/usr/bin/env bash

set -euo pipefail

REPO_ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
DATA_DIR="$REPO_ROOT/data"
ARCHIVE="$REPO_ROOT/AzurePackingTraceV1.zip"
DATASET_URL="https://github.com/Azure/AzurePublicDataset/releases/download/dataset-packing-2020/azurevmallocation_dataset2020_AzurePackingTraceV1.zip"
DATABASE_NAME="packing_trace_zone_a_v1.sqlite"
DATABASE="$DATA_DIR/$DATABASE_NAME"

for command in curl unzip sqlite3; do
    if ! command -v "$command" >/dev/null 2>&1; then
        echo "Required command not found: $command" >&2
        exit 1
    fi
done

mkdir -p "$DATA_DIR"

if [[ ! -f "$ARCHIVE" ]]; then
    curl --fail --location --retry 3 --output "$ARCHIVE" "$DATASET_URL"
fi

if [[ ! -f "$DATABASE" ]]; then
    unzip -o "$ARCHIVE" -d "$DATA_DIR"
fi

if [[ ! -f "$DATABASE" ]]; then
    echo "Expected database not found after extraction: $DATABASE" >&2
    exit 1
fi

sqlite3 -header -csv "$DATABASE" \
    'SELECT vmId, tenantId, vmTypeId, priority, starttime, endtime FROM vm;' \
    > "$DATA_DIR/vm.csv"

sqlite3 -header -csv "$DATABASE" 'SELECT * FROM vmType;' \
    > "$DATA_DIR/vmType.csv"

for machine_id in {0..34}; do
    sqlite3 -header -csv "$DATABASE" \
        "SELECT DISTINCT v.vmId, v.tenantId, v.vmTypeId, v.priority, v.starttime, v.endtime
         FROM vm AS v
         JOIN vmType AS t ON t.vmTypeId = v.vmTypeId
         WHERE t.machineId = $machine_id;" \
        > "$DATA_DIR/vm_pId_${machine_id}.csv"
done

echo "Prepared Azure Packing Trace data in $DATA_DIR"
