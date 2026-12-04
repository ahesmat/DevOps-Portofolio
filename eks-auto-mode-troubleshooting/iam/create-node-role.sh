#!/usr/bin/env bash

set -euo pipefail

# Configuration
ROLE_NAME="AmazonEKSAutoNodeRole"
CLUSTER_NAME="${1:-MyFirstEKSCluster}"
REGION="${2:-us-east-1}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

ACCOUNT_ID=$(aws sts get-caller-identity \
    --query Account \
    --output text)

ROLE_ARN="arn:aws:iam::${ACCOUNT_ID}:role/${ROLE_NAME}"

# Create the IAM role if it does not already exist
if aws iam get-role --role-name "$ROLE_NAME" >/dev/null 2>&1; then
    echo "IAM role already exists: $ROLE_NAME"
else
    echo "Creating IAM node role..."

    aws iam create-role \
        --role-name "$ROLE_NAME" \
        --assume-role-policy-document \
        "file://${SCRIPT_DIR}/node-trust-policy.json"
fi

# Attach required IAM permissions
echo "Attaching IAM policies..."

aws iam attach-role-policy \
    --role-name "$ROLE_NAME" \
    --policy-arn arn:aws:iam::aws:policy/AmazonEKSWorkerNodeMinimalPolicy

aws iam attach-role-policy \
    --role-name "$ROLE_NAME" \
    --policy-arn arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryPullOnly

# Allow IAM role propagation
aws iam wait role-exists \
    --role-name "$ROLE_NAME"

# Create the EKS access entry if it does not exist
if aws eks describe-access-entry \
    --cluster-name "$CLUSTER_NAME" \
    --principal-arn "$ROLE_ARN" \
    --region "$REGION" >/dev/null 2>&1; then

    echo "EKS access entry already exists."
else
    echo "Creating EKS access entry..."

    aws eks create-access-entry \
        --cluster-name "$CLUSTER_NAME" \
        --principal-arn "$ROLE_ARN" \
        --type EC2 \
        --region "$REGION"
fi

# Associate the EKS Auto Mode node access policy
echo "Associating EKS access policy..."

aws eks associate-access-policy \
    --cluster-name "$CLUSTER_NAME" \
    --principal-arn "$ROLE_ARN" \
    --policy-arn arn:aws:eks::aws:cluster-access-policy/AmazonEKSAutoNodePolicy \
    --access-scope type=cluster \
    --region "$REGION"

# Verify attached IAM permissions
aws iam list-attached-role-policies \
    --role-name "$ROLE_NAME"

echo "IAM and EKS access configuration completed."
echo "Node role ARN: $ROLE_ARN"
