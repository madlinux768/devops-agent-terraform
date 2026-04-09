#!/usr/bin/env bash
set -euo pipefail

###############################################################################
# AWS DevOps Agent — Vended Log Delivery Setup
#
# Sets up CloudWatch vended log delivery for both:
#   - Service-level logs (account-wide)
#   - Agent Space-level logs (per space)
#
# Usage:
#   ./setup-logging.sh \
#     --agent-space-id <ID> \
#     --agent-space-name <NAME> \
#     --account-id <ACCOUNT_ID> \
#     --region <REGION> \
#     --profile <AWS_PROFILE> \
#     [--retention-days <DAYS>] \
#     [--cleanup]
#
# Examples:
#   # Setup logging
#   ./setup-logging.sh \
#     --agent-space-id <AGENT_SPACE_ID> \
#     --agent-space-name PlatformTeam \
#     --account-id <ACCOUNT_ID> \
#     --region us-west-2 \
#     --profile <YOUR_PROFILE>
#
#   # Tear down logging
#   ./setup-logging.sh \
#     --agent-space-id <AGENT_SPACE_ID> \
#     --agent-space-name PlatformTeam \
#     --account-id <ACCOUNT_ID> \
#     --region us-west-2 \
#     --profile <YOUR_PROFILE> \
#     --cleanup
###############################################################################

RETENTION_DAYS=90
CLEANUP=false

usage() {
  echo "Usage: $0 --agent-space-id <ID> --agent-space-name <NAME> --account-id <ACCOUNT_ID> --region <REGION> --profile <PROFILE> [--retention-days <DAYS>] [--cleanup]"
  exit 1
}

while [[ $# -gt 0 ]]; do
  case $1 in
    --agent-space-id)    AGENT_SPACE_ID="$2"; shift 2 ;;
    --agent-space-name)  AGENT_SPACE_NAME="$2"; shift 2 ;;
    --account-id)        ACCOUNT_ID="$2"; shift 2 ;;
    --region)            REGION="$2"; shift 2 ;;
    --profile)           PROFILE="$2"; shift 2 ;;
    --retention-days)    RETENTION_DAYS="$2"; shift 2 ;;
    --cleanup)           CLEANUP=true; shift ;;
    *) echo "Unknown option: $1"; usage ;;
  esac
done

# Validate required parameters
for var in AGENT_SPACE_ID AGENT_SPACE_NAME ACCOUNT_ID REGION PROFILE; do
  if [[ -z "${!var:-}" ]]; then
    echo "Error: --$(echo $var | tr '[:upper:]' '[:lower:]' | tr '_' '-') is required"
    usage
  fi
done

# Derived names
SPACE_SOURCE_NAME="${AGENT_SPACE_NAME}-agentspace-source"
SPACE_DEST_NAME="${AGENT_SPACE_NAME}-agentspace-destination"
SPACE_LOG_GROUP="/aws/vendedlogs/aidevops/${AGENT_SPACE_NAME}-agentspace"

SVC_SOURCE_NAME="${ACCOUNT_ID}-service-source"
SVC_DEST_NAME="${ACCOUNT_ID}-service-destination"
SVC_LOG_GROUP="/aws/vendedlogs/aidevops/${ACCOUNT_ID}-service"

SPACE_ARN="arn:aws:aidevops:${REGION}:${ACCOUNT_ID}:agentspace/${AGENT_SPACE_ID}"
SVC_ARN="arn:aws:aidevops:${REGION}:${ACCOUNT_ID}:service/${ACCOUNT_ID}"

AWS="aws --region ${REGION} --profile ${PROFILE}"

###############################################################################
# Prerequisites check
###############################################################################

echo "=== Checking prerequisites ==="

if ! command -v aws &>/dev/null; then
  echo "Error: AWS CLI is not installed"
  exit 1
fi

CALLER_ACCOUNT=$($AWS sts get-caller-identity --query 'Account' --output text 2>/dev/null) || {
  echo "Error: Unable to authenticate with profile '${PROFILE}'"
  exit 1
}

if [[ "$CALLER_ACCOUNT" != "$ACCOUNT_ID" ]]; then
  echo "Warning: Profile '${PROFILE}' authenticated to account ${CALLER_ACCOUNT}, expected ${ACCOUNT_ID}"
  echo "Continuing anyway — make sure this is intentional"
fi

echo "Authenticated as account ${CALLER_ACCOUNT}"
echo ""

###############################################################################
# Cleanup mode
###############################################################################

if [[ "$CLEANUP" == "true" ]]; then
  echo "=== Cleaning up log delivery resources ==="

  # Delete deliveries first (must be removed before sources/destinations)
  for source_name in "$SPACE_SOURCE_NAME" "$SVC_SOURCE_NAME"; do
    DELIVERY_ID=$($AWS logs describe-deliveries \
      --query "deliveries[?deliverySourceName=='${source_name}'].id | [0]" \
      --output text 2>/dev/null || echo "None")

    if [[ "$DELIVERY_ID" != "None" && -n "$DELIVERY_ID" ]]; then
      echo "Deleting delivery: ${DELIVERY_ID}"
      $AWS logs delete-delivery --id "$DELIVERY_ID"
    fi
  done

  # Delete sources
  for name in "$SPACE_SOURCE_NAME" "$SVC_SOURCE_NAME"; do
    if $AWS logs describe-delivery-sources --query "deliverySources[?name=='${name}']" --output text 2>/dev/null | grep -q "$name"; then
      echo "Deleting delivery source: ${name}"
      $AWS logs delete-delivery-source --name "$name"
    fi
  done

  # Delete destinations
  for name in "$SPACE_DEST_NAME" "$SVC_DEST_NAME"; do
    if $AWS logs describe-delivery-destinations --query "deliveryDestinations[?name=='${name}']" --output text 2>/dev/null | grep -q "$name"; then
      echo "Deleting delivery destination: ${name}"
      $AWS logs delete-delivery-destination --name "$name"
    fi
  done

  # Delete log groups
  for lg in "$SPACE_LOG_GROUP" "$SVC_LOG_GROUP"; do
    if $AWS logs describe-log-groups --log-group-name-prefix "$lg" --query "logGroups[?logGroupName=='${lg}'].logGroupName" --output text 2>/dev/null | grep -q "$lg"; then
      echo "Deleting log group: ${lg}"
      $AWS logs delete-log-group --log-group-name "$lg"
    fi
  done

  echo ""
  echo "=== Cleanup complete ==="
  exit 0
fi

###############################################################################
# Helper: setup log delivery for a single resource
###############################################################################

setup_delivery() {
  local label="$1"
  local resource_arn="$2"
  local source_name="$3"
  local dest_name="$4"
  local log_group="$5"

  echo "=== Setting up ${label} log delivery ==="

  # Step 1: Create log group if it doesn't exist
  if ! $AWS logs describe-log-groups --log-group-name-prefix "$log_group" \
    --query "logGroups[?logGroupName=='${log_group}'].logGroupName" \
    --output text 2>/dev/null | grep -q "$log_group"; then
    echo "Creating log group: ${log_group}"
    $AWS logs create-log-group --log-group-name "$log_group"
    $AWS logs put-retention-policy --log-group-name "$log_group" --retention-in-days "$RETENTION_DAYS"
  else
    echo "Log group already exists: ${log_group}"
  fi

  # Step 2: Create delivery source (idempotent — put-delivery-source is an upsert)
  echo "Creating delivery source: ${source_name}"
  $AWS logs put-delivery-source \
    --name "$source_name" \
    --resource-arn "$resource_arn" \
    --log-type "APPLICATION_LOGS" \
    --output json > /dev/null

  local source_arn="arn:aws:logs:${REGION}:${ACCOUNT_ID}:delivery-source:${source_name}"

  # Step 3: Authorize vended log delivery
  echo "Authorizing vended log delivery..."
  if $AWS devops-agent allow-vended-log-delivery-for-resource \
    --resource-arn-being-authorized "$resource_arn" \
    --delivery-source-arn "$source_arn" \
    2>/dev/null; then
    echo "Authorization successful"
  else
    echo "WARNING: AllowVendedLogDeliveryForResource failed."
    echo "  This API may require console session context."
    echo "  The delivery pipeline will still be created — logs may not flow until authorized."
    echo "  Try authorizing through the DevOps Agent console if needed."
  fi

  # Step 4: Create delivery destination (idempotent)
  local log_group_arn="arn:aws:logs:${REGION}:${ACCOUNT_ID}:log-group:${log_group}"
  echo "Creating delivery destination: ${dest_name}"
  $AWS logs put-delivery-destination \
    --name "$dest_name" \
    --output-format json \
    --delivery-destination-configuration "{\"destinationResourceArn\":\"${log_group_arn}\"}" \
    --output json > /dev/null

  local dest_arn="arn:aws:logs:${REGION}:${ACCOUNT_ID}:delivery-destination:${dest_name}"

  # Step 5: Create delivery (skip if one already exists for this source)
  local existing_delivery=$($AWS logs describe-deliveries \
    --query "deliveries[?deliverySourceName=='${source_name}'].id | [0]" \
    --output text 2>/dev/null || echo "None")

  if [[ "$existing_delivery" == "None" || -z "$existing_delivery" ]]; then
    echo "Creating delivery..."
    local delivery_id=$($AWS logs create-delivery \
      --delivery-source-name "$source_name" \
      --delivery-destination-arn "$dest_arn" \
      --query 'delivery.id' --output text)
    echo "Delivery created: ${delivery_id}"
  else
    echo "Delivery already exists: ${existing_delivery}"
  fi

  echo ""
}

###############################################################################
# Setup both delivery pipelines
###############################################################################

echo ""
setup_delivery "Agent Space (${AGENT_SPACE_NAME})" \
  "$SPACE_ARN" "$SPACE_SOURCE_NAME" "$SPACE_DEST_NAME" "$SPACE_LOG_GROUP"

setup_delivery "Service (account ${ACCOUNT_ID})" \
  "$SVC_ARN" "$SVC_SOURCE_NAME" "$SVC_DEST_NAME" "$SVC_LOG_GROUP"

###############################################################################
# Summary
###############################################################################

echo "=== Summary ==="
echo ""
echo "Agent Space logs:"
echo "  Log group:  ${SPACE_LOG_GROUP}"
echo "  Source:     ${SPACE_SOURCE_NAME}"
echo "  Retention:  ${RETENTION_DAYS} days"
echo ""
echo "Service logs:"
echo "  Log group:  ${SVC_LOG_GROUP}"
echo "  Source:     ${SVC_SOURCE_NAME}"
echo "  Retention:  ${RETENTION_DAYS} days"
echo ""
echo "Output format: JSON"
echo ""
echo "To verify, run:"
echo "  aws logs describe-deliveries --region ${REGION} --profile ${PROFILE}"
