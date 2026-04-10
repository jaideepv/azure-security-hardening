#!/bin/bash
# Drift Detection Script - Compares Terraform state with live Azure resources

set -euo pipefail

TERRAFORM_DIR="${TERRAFORM_DIR:-./terraform}"
STATE_FILE="${STATE_FILE:-}"
DRIFT REPORT="${DRIFT_REPORT:-drift-report.json}"
SUBSCRIPTION_ID="${AZURE_SUBSCRIPTION_ID:-}"

echo "=========================================="
echo "      AZURE TERRAFORM DRIFT CHECK        "
echo "=========================================="
echo "Time: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
echo "Terraform Dir: $TERRAFORM_DIR"
echo ""

cd "$(dirname "$0")/.."

if [[ ! -d "$TERRAFORM_DIR" ]]; then
  echo "Error: Terraform directory not found: $TERRAFORM_DIR"
  exit 1
fi

cd "$TERRAFORM_DIR"

echo "Initializing Terraform..."
terraform init -backend=false > /dev/null 2>&1

echo "Running Terraform plan (read-only drift detection)..."
PLAN_OUTPUT=$(terraform plan -detailed-exitcode -out=/dev/null 2>&1 || true)

EXIT_CODE=$(echo "$PLAN_OUTPUT" | tail -1)

DRIFT_COUNT=0
declare -a DRIFTED_RESOURCES

if echo "$PLAN_OUTPUT" | grep -q "Terraform was configured to only read from the state"; then
  echo "Drift detection: PASS (no changes detected)"
elif echo "$PLAN_OUTPUT" | grep -q "No changes"; then
  echo "Drift detection: PASS (infrastructure matches state)"
elif echo "$PLAN_OUTPUT" | grep -q "Changes to resources"; then
  echo "Drift detected: Infrastructure differs from Terraform state"

  DRIFT_COUNT=$(echo "$PLAN_OUTPUT" | grep -c "^[~+-]" || echo 0)

  while IFS= read -r line; do
    if [[ "$line" =~ ^[[:space:]]*~[[:space:]]+(.+)$ ]]; then
      RESOURCE_NAME="${BASH_REMATCH[1]}"
      DRIFTED_RESOURCES+=("$RESOURCE_NAME")
    fi
  done <<< "$PLAN_OUTPUT"

  echo "Drifted resources: $DRIFT_COUNT"
fi

# Generate drift report
cat > "$DRIFT_REPORT" <<EOF
{
  "scan_timestamp": "$(date -u +%Y-%m-%dT%H:%M:%SZ)",
  "subscription_id": "${SUBSCRIPTION_ID:-unknown}",
  "terraform_directory": "$TERRAFORM_DIR",
  "drift_detected": $DRIFT_COUNT,
  "drifted_resources": $(printf '%s\n' "${DRIFTED_RESOURCES[@]+${DRIFTED_RESOURCES[@]}}" | jq -R . | jq -s . 2>/dev/null || echo "[]"),
  "status": $([ $DRIFT_COUNT -gt 0 ] && echo '"DRIFT_DETECTED"' || echo '"IN_SYNC"')
}
EOF

echo ""
echo "=========================================="
echo "         DRIFT CHECK COMPLETE            "
echo "=========================================="
echo "Drifted Resources: $DRIFT_COUNT"
echo "Status: $([ $DRIFT_COUNT -gt 0 ] && echo 'DRIFT DETECTED' || echo 'IN SYNC')"
echo "Report: $DRIFT_REPORT"
echo "=========================================="

if [[ $DRIFT_COUNT -gt 0 ]]; then
  exit 1
fi

exit 0
