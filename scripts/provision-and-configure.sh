#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

echo "Step 1: Apply the Terraform configuration"
terraform -chdir=terraform init -input=false
terraform -chdir=terraform apply

echo "Step 2: Read the VM names from Terraform"
vm_names=$(
  terraform -chdir=terraform output -json lab_vm_names |
    .venv/bin/python -c 'import json, sys; print("\n".join(json.load(sys.stdin)))'
)
if [[ -z "$vm_names" ]]; then
  echo "Terraform returned no lab VMs." >&2
  exit 1
fi

echo "Step 3: Wait for SSH through IAP on each VM"
while IFS= read -r vm; do
  for attempt in 1 2 3 4 5 6; do
    if gcloud compute ssh "$vm" \
      --project=terraform-atlantis-shivam-2026 \
      --zone=asia-south1-a \
      --tunnel-through-iap \
      --ssh-flag="-o ConnectTimeout=10" \
      --command='hostname' </dev/null; then
      break
    fi
    if [[ "$attempt" == 6 ]]; then
      echo "SSH failed on $vm after six attempts." >&2
      exit 1
    fi
    sleep 10
  done
done <<< "$vm_names"

echo "Step 4: Verify that dynamic inventory grouped every provisioned VM"
inventory=ansible/inventory/lab.gcp_compute.yml
.venv/bin/ansible-inventory -i "$inventory" --list |
  .venv/bin/python -c '
import json, sys
inventory = json.load(sys.stdin)
expected = set(sys.argv[1].splitlines())
grouped = set()
for group in ("web", "tools"):
    grouped.update(inventory.get(group, {}).get("hosts", []))
if grouped != expected:
    sys.exit(f"Inventory mismatch. Expected {sorted(expected)}, found {sorted(grouped)}")
' "$vm_names"

echo "Step 5: Run the Ansible roles"
.venv/bin/ansible-playbook -i "$inventory" ansible/site.yml
