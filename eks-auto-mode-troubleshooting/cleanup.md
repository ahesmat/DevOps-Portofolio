# Infrastructure Cleanup

## Overview

Amazon EKS control planes and provisioned EC2 instances may incur charges even when no application traffic is present.

The following procedures document how to remove obsolete compute configurations and clean up the lab environment when it is no longer required.

## 1. Disable Obsolete Built-in NodePools

After validating the custom NodePool, the original built-in NodePools can be disabled while keeping EKS Auto Mode enabled.

```bash
aws eks update-cluster-config \
  --name MyFirstEKSCluster \
  --region us-east-1 \
  --compute-config '{"enabled":true,"nodePools":[]}'
```

Verify the remaining NodePools:

```bash
kubectl get nodepools
```

The custom NodePool should remain available.

## 2. Remove the Test Application

```bash
kubectl delete deployment nginx
```

## 3. Remove Custom Compute Resources

```bash
kubectl delete nodepool custom-general-purpose
```

Verify that the associated NodeClaims and worker nodes are removed:

```bash
kubectl get nodeclaims
kubectl get nodes
```

After the associated compute resources have been removed:

```bash
kubectl delete nodeclass custom-nodeclass
```

## 4. Delete the EKS Cluster

Only perform this step when the entire lab environment is no longer required.

Before deleting the cluster, remove any associated Kubernetes load balancer services, ingress resources, managed node groups or Fargate profiles, if present.

```bash
aws eks delete-cluster \
  --name MyFirstEKSCluster \
  --region us-east-1
```

Wait for cluster deletion:

```bash
aws eks wait cluster-deleted \
  --name MyFirstEKSCluster \
  --region us-east-1
```

## 5. Remove the Dedicated IAM Node Role

After confirming that no remaining resources use the dedicated IAM role, detach its permissions policies:

```bash
aws iam detach-role-policy \
  --role-name AmazonEKSAutoNodeRole \
  --policy-arn arn:aws:iam::aws:policy/AmazonEKSWorkerNodeMinimalPolicy
```

```bash
aws iam detach-role-policy \
  --role-name AmazonEKSAutoNodeRole \
  --policy-arn arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryPullOnly
```

Verify that no instance profiles or other dependencies remain before deleting the role:

```bash
aws iam list-instance-profiles-for-role \
  --role-name AmazonEKSAutoNodeRole
```

```bash
aws iam delete-role \
  --role-name AmazonEKSAutoNodeRole
```

## 6. Verify Remaining Resources

Review the AWS environment for leftover resources associated with this project:

- EC2 instances
- EBS volumes
- Elastic Load Balancers
- CloudWatch log groups
- IAM instance profiles
- Network interfaces
- Security groups

Do not delete shared or sandbox-managed resources.

## Important Notes

- Cleanup procedures are documented but have not been validated end to end during this lab.
- The original EKS control plane was preserved during successful troubleshooting.
- The IAM automation script combines individually tested commands but has not been independently tested as a complete script.
- Environment-specific network identifiers in the NodeClass manifest must be replaced before deployment.

## References

- [Enable or Disable Built-in NodePools](https://docs.aws.amazon.com/eks/latest/userguide/set-builtin-node-pools.html)
- [Delete an EKS Cluster](https://docs.aws.amazon.com/eks/latest/userguide/delete-cluster.html)
