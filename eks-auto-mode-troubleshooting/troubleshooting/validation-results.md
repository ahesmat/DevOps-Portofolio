# Post-Remediation Validation

## Overview

Following the IAM remediation and creation of custom EKS Auto Mode compute resources, the cluster was validated using Kubernetes CLI commands.

The following outputs are based on the actual successful validation session. Dynamic fields and environment-specific identifiers have been removed or replaced.

## 1. NodeClass Verification

Command:

```bash
kubectl get nodeclass
```

Output:

```text
NAME               ROLE                       READY
custom-nodeclass   AmazonEKSAutoNodeRole      True
default            AmazonEKSAutoClusterRole   True
```

The custom NodeClass successfully passed validation using the dedicated worker node IAM role.

## 2. NodePool Verification

Command:

```bash
kubectl get nodepools
```

Output:

```text
NAME                     NODECLASS          NODES   READY
custom-general-purpose   custom-nodeclass   1       True
general-purpose          default            0       True
system                   default            0       True
```

The custom NodePool successfully provisioned one worker node.

## 3. NodeClaim Verification

Command:

```bash
kubectl get nodeclaims
```

Sanitized output:

```text
NAME                           TYPE        CAPACITY    ZONE         NODE           READY
custom-general-purpose-g285w   m5a.large   on-demand   us-east-1b   [WORKER_NODE]  True
```

The NodeClaim successfully completed the provisioning lifecycle.

## 4. Worker Node Verification

Command:

```bash
kubectl get nodes
```

Sanitized output:

```text
NAME           STATUS   ROLES    VERSION
[WORKER_NODE]  Ready    <none>   v1.37.1-eks-577a51e
```

The EC2 worker node successfully registered with Kubernetes.

### Worker Node Configuration

| Property | Value |
|---|---|
| Instance Type | m5a.large |
| Capacity Type | On-demand |
| Availability Zone | us-east-1b |
| Operating System | Bottlerocket |
| Architecture | amd64 |
| Container Runtime | containerd |
| Status | Ready |

## 5. Application Verification

Command:

```bash
kubectl get pods -o wide
```

Sanitized output:

```text
NAME                    READY   STATUS    RESTARTS   NODE
nginx-ddbcd44d8-68tjl   1/1     Running   0          [WORKER_NODE]
nginx-ddbcd44d8-sldvz   1/1     Running   0          [WORKER_NODE]
```

Both NGINX replicas were successfully scheduled on the newly provisioned worker node.

## 6. Acceptance Criteria

- [x] EKS control plane operational
- [x] Dedicated IAM worker node role created
- [x] EC2 trust policy configured
- [x] Required IAM permissions attached
- [x] EKS access policy associated
- [x] Custom NodeClass ready
- [x] Custom NodePool ready
- [x] Custom NodeClaim ready
- [x] Worker node registered successfully
- [x] Both NGINX replicas running
- [x] Zero container restarts
- [x] Existing EKS control plane preserved

## 7. Outstanding Items

The original built-in NodePools remained configured at the time of validation.

Their removal or replacement should be considered before using this configuration for additional workloads.

## Conclusion

The remediation successfully resolved the worker node registration failure for the custom NodePool.

Application scheduling was restored without deleting or recreating the EKS cluster.
