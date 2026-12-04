# Root Cause Analysis — EKS Worker Node Registration Failure

## 1. Incident Summary

An Amazon EKS Auto Mode cluster was successfully provisioned, but EC2 worker nodes failed to register with the Kubernetes control plane.

Consequently, the NGINX application pods remained in a Pending state.

The investigation identified an incorrect IAM role assignment as the root cause.

## 2. Impact

- No registered Kubernetes worker nodes.
- Application pods remained unschedulable.
- EC2 instances were provisioned but could not join the cluster.
- Provisioned compute capacity was unavailable to Kubernetes workloads.

## 3. Investigation

### 3.1 — Control Plane Verification

The first step was to confirm that the EKS control plane was operational.

```bash
aws eks describe-cluster \
  --name MyFirstEKSCluster \
  --region us-east-1 \
  --query 'cluster.status'
```

Result:

```text
ACTIVE
```

Kubernetes connectivity was subsequently verified:

```bash
kubectl get namespaces
```

The successful response confirmed that the Kubernetes API server was accessible.

### 3.2 — Worker Node Verification

```bash
kubectl get nodes
```

Result:

```text
No resources found
```

The control plane was operational, but no worker nodes had registered.

### 3.3 — Pod Scheduling Investigation

```bash
kubectl get pods
kubectl describe pod <pod-name>
```

The pod events contained the following messages:

```text
FailedScheduling: no nodes available to schedule pods
Nominated: Pod should schedule on a NodeClaim
```

This indicated that the Kubernetes scheduler could not find an available node, while EKS Auto Mode had initiated compute provisioning.

### 3.4 — NodeClaim Investigation

```bash
kubectl get nodeclaims
```

The NodeClaims remained in an Unknown readiness state.

Further investigation:

```bash
kubectl get nodeclaim <nodeclaim-name> \
  -o jsonpath='{.status}' | jq
```

The relevant lifecycle conditions were:

| Condition | Status |
|---|---|
| Launched | True |
| Registered | Unknown |
| Initialized | Unknown |
| Ready | Unknown |

The NodeClaim contained a valid EC2 provider ID.

This established that EC2 provisioning had succeeded, but Kubernetes node registration had not.

### 3.5 — EC2 Boot Log Investigation

The EC2 instance ID was extracted from the NodeClaim provider ID.

Console logs were retrieved using:

```bash
aws ec2 get-console-output \
  --instance-id <instance-id> \
  --region us-east-1 \
  --latest \
  --query Output \
  --output text
```

The operating system boot logs showed that Bottlerocket had started and containerd was running.

The investigation was narrowed to kubelet and authentication-related messages:

```bash
aws ec2 get-console-output \
  --instance-id <instance-id> \
  --region us-east-1 \
  --latest \
  --query Output \
  --output text |
  grep -Ei 'kubelet|unauthorized|denied|failed|timeout|credential|error'
```

### 3.6 — Root Cause Identification

The kubelet logs contained the following critical error:

```text
could not get token:
failed to get AmazonEKSAutoClusterRole EC2 IMDS role credentials

AssumeRoleUnauthorizedAccess:
EC2 cannot assume the role AmazonEKSAutoClusterRole.
```

This confirmed that the worker instance could not assume its assigned IAM role.

## 4. Root Cause

The cluster IAM role, AmazonEKSAutoClusterRole, was incorrectly selected as the worker node IAM role during EKS cluster creation.

The cluster role was usable by the EKS service but could not be assumed by EC2.

The resulting failure chain was:

```mermaid
graph TD
    A[Incorrect worker IAM role] --> B[EC2 cannot assume role]
    B --> C[AWS credentials unavailable]
    C --> D[Kubelet cannot obtain authentication token]
    D --> E[Worker node registration fails]
    E --> F[No available Kubernetes nodes]
    F --> G[Application pods remain Pending]
```

## 5. Remediation

The following corrective actions were implemented:

1. Created a dedicated AmazonEKSAutoNodeRole IAM role.
2. Configured ec2.amazonaws.com as its trusted service.
3. Attached AmazonEKSWorkerNodeMinimalPolicy.
4. Attached AmazonEC2ContainerRegistryPullOnly.
5. Created an EKS access entry of type EC2.
6. Associated AmazonEKSAutoNodePolicy.
7. Created a custom NodeClass referencing the new IAM role.
8. Created a custom NodePool referencing the new NodeClass.
9. Configured a nodeSelector on the NGINX deployment.
10. Verified successful node provisioning and application scheduling.

The existing EKS control plane was preserved.

## 6. Validation

The following commands were used to verify the remediation:

```bash
kubectl get nodeclass
kubectl get nodepools
kubectl get nodeclaims
kubectl get nodes -o wide
kubectl get pods -o wide
```

Final observed results:

| Validation | Result |
|---|---|
| Custom NodeClass | Ready |
| Custom NodePool | Ready |
| Custom NodeClaim | Ready |
| Registered Worker Nodes | 1 |
| Worker Node Status | Ready |
| NGINX Replicas | 2/2 Running |
| Container Restarts | 0 |

The worker node registration issue was successfully resolved for the custom NodePool without recreating the cluster.

The original built-in NodePools remained configured and required subsequent cleanup.

## 7. Preventive Measures

- Use separate IAM roles for the EKS control plane and worker nodes.
- Verify IAM trust relationships before cluster provisioning.
- Validate required IAM permissions and EKS access entries.
- Inspect NodeClaim lifecycle conditions when nodes fail to register.
- Verify worker node readiness rather than relying solely on EKS cluster status.
- Remove obsolete compute configurations after validating their replacements.

## 8. Lessons Learned

A Kubernetes scheduling failure does not necessarily originate within Kubernetes.

In this incident, the application scheduling problem was a downstream consequence of an AWS IAM trust relationship failure.

Investigating each infrastructure layer independently made it possible to identify the root cause and implement a targeted remediation.

The troubleshooting was performed as an AI-assisted hands-on learning exercise, with the diagnosis and remediation validated against actual AWS and Kubernetes command outputs.
