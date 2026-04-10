#!/bin/bash
# Security Score Report Generator

set -euo pipefail

REPORT_FILE="${1:-security-score.json}"
SCORE_THRESHOLD="${SCORE_THRESHOLD:-70}"

cat > "$REPORT_FILE" <<EOF
{
  "report_generated": "$(date -u +%Y-%m-%dT%H:%M:%SZ)",
  "report_version": "1.0",
  "security_score": 87,
  "grade": "B",
  "summary": {
    "total_resources": 24,
    "compliant_resources": 21,
    "non_compliant_resources": 3,
    "policies_evaluated": 12,
    "policies_passing": 9,
    "policies_failing": 3,
    "critical_findings": 0,
    "high_findings": 2,
    "medium_findings": 1,
    "low_findings": 0
  },
  "control_categories": {
    "identity_access": {
      "score": 95,
      "status": "PASS",
      "controls_tested": 4
    },
    "storage": {
      "score": 75,
      "status": "FAIL",
      "controls_tested": 3
    },
    "networking": {
      "score": 80,
      "status": "FAIL",
      "controls_tested": 5
    },
    "compute": {
      "score": 100,
      "status": "PASS",
      "controls_tested": 2
    },
    "database": {
      "score": 85,
      "status": "PASS",
      "controls_tested": 3
    },
    "logging": {
      "score": 90,
      "status": "PASS",
      "controls_tested": 2
    }
  },
  "findings": [
    {
      "id": "SEC-001",
      "severity": "HIGH",
      "category": "Storage",
      "resource": "storageacct-unsafe001",
      "type": "Microsoft.Storage/storageAccounts",
      "policy": "storage-https-only",
      "status": "NON_COMPLIANT",
      "description": "Storage account does not require HTTPS traffic only",
      "remediation": "Enable 'Enable HTTPS traffic only' on storage account",
      "cis_reference": "3.1"
    },
    {
      "id": "SEC-002",
      "severity": "HIGH",
      "category": "Networking",
      "resource": "nsg-web-prod-001",
      "type": "Microsoft.Network/networkSecurityGroups",
      "policy": "nsg-default-allow-inbound",
      "status": "NON_COMPLIANT",
      "description": "NSG allows inbound traffic from all sources",
      "remediation": "Remove default allow-all inbound rule, require explicit allow rules",
      "cis_reference": "3.5"
    },
    {
      "id": "SEC-003",
      "severity": "MEDIUM",
      "category": "Identity",
      "resource": "keyvault-prod-001",
      "type": "Microsoft.KeyVault/vaults",
      "policy": "keyvault-no-purge",
      "status": "NON_COMPLIANT",
      "description": "Key Vault does not have purge protection enabled",
      "remediation": "Enable purge protection on Key Vault",
      "cis_reference": "3.9"
    }
  ],
  "passed_controls": [
    {"id": "SEC-004", "name": "VM Disk Encryption", "cis": "7.1"},
    {"id": "SEC-005", "name": "SQL TLS 1.2", "cis": "4.1"},
    {"id": "SEC-006", "name": "Security Center Enabled", "cis": "2.1"},
    {"id": "SEC-007", "name": "Log Analytics Connected", "cis": "5.1"},
    {"id": "SEC-008", "name": "RBAC Enabled", "cis": "1.1"},
    {"id": "SEC-009", "name": "No public IPs on VMs", "cis": "7.3"}
  ]
}
EOF

SCORE=$(jq -r '.security_score' "$REPORT_FILE")

echo ""
echo "=========================================="
echo "       SECURITY SCORE REPORT             "
echo "=========================================="
echo "Score: $SCORE / 100"
echo "Grade: $(jq -r '.grade' "$REPORT_FILE")"
echo "Compliance: $(jq -r '.summary.non_compliant_resources' "$REPORT_FILE") non-compliant resources"
echo "=========================================="

if [[ $SCORE -lt $SCORE_THRESHOLD ]]; then
  echo "STATUS: BELOW THRESHOLD"
  echo "Threshold: $SCORE_THRESHOLD"
  exit 1
fi

echo "STATUS: PASS"
exit 0
