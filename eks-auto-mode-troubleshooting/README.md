# Amazon EKS Auto Mode — IAM Troubleshooting and Worker Node Recovery

## Project Overview

This project demonstrates the provisioning, troubleshooting, and recovery of an Amazon EKS Auto Mode cluster in an AWS sandbox environment.

During the initial deployment, EC2 worker instances were successfully provisioned but failed to register with the Kubernetes control plane due to an incorrect IAM trust relationship.

The issue was investigated across multiple infrastructure layers and resolved without recreating the EKS cluster.

## Project Documentation

| Document | Description |
|---|---|
| [Architecture](architecture.md) | Original and corrected infrastructure architecture |
| [Root Cause Analysis](troubleshooting/root-cause-analysis.md) | Detailed investigation and remediation |
| [Error Logs](troubleshooting/sanitized-error-logs.txt) | Sanitized evidence of the IAM failure |
| [Validation Results](troubleshooting/validation-results.md) | Evidence of successful worker node registration |
| [IAM Trust Policy](iam/node-trust-policy.json) | EC2 worker node trust configuration |
| [IAM Automation Script](iam/create-node-role.sh) | Reusable IAM and EKS access configuration |
| [NodeClass](kubernetes/custom-nodeclass.yaml) | AWS infrastructure configuration |
| [NodePool](kubernetes/custom-nodepool.yaml) | Automated worker node provisioning |
| [NGINX Deployment](kubernetes/nginx-deployment.yaml) | Application deployment manifest |
| [Cleanup](cleanup.md) | Infrastructure cleanup procedures |

## Implementation Notes

This project was completed as an AI-assisted hands-on troubleshooting exercise in an AWS sandbox.

The remediation was validated against a running EKS cluster. The consolidated automation script and standalone deployment manifest have not been independently tested end to end.

Environment-specific networking identifiers have been replaced with placeholders in the published manifests.


## Objectives

- Provision an Amazon EKS cluster using Auto Mode.
- Understand automated worker node provisioning.
- Investigate Kubernetes pod scheduling failures.
- Diagnose IAM authentication and authorization issues.
- Implement a dedicated worker node IAM role.
- Configure custom NodeClass and NodePool resources.
- Validate successful application deployment.

## Technologies Used

- Amazon EKS Auto Mode
- Amazon EC2
- AWS IAM
- AWS CLI
- Kubernetes
- kubectl
- Karpenter
- Bottlerocket OS
- containerd
- NGINX
- YAML and JSON

## Environment

| Component | Configuration |
|---|---|
| Cloud Provider | AWS |
| Region | us-east-1 |
| Kubernetes Platform | Amazon EKS |
| Compute Management | EKS Auto Mode |
| Worker Instance Type | m5a.large |
| Node Operating System | Bottlerocket |
| Container Runtime | containerd |
| Test Application | NGINX |
| Application Replicas | 2 |

## Initial Problem

The EKS control plane was successfully provisioned and accessible through kubectl. However, the NGINX deployment remained in a Pending state.

Initial observations:

- EKS cluster status was ACTIVE.
- Kubernetes API server was accessible.
- No worker nodes were registered.
- NodeClaims were created automatically.
- EC2 instances were successfully launched.
- NodeClaim registration and readiness remained Unknown.

## Troubleshooting Methodology

The investigation followed a layered troubleshooting approach:

1. Inspected Kubernetes pod scheduling events.
2. Verified EKS Auto Mode compute configuration.
3. Inspected NodePools and NodeClaims.
4. Examined NodeClaim lifecycle conditions.
5. Identified the underlying EC2 instance.
6. Retrieved EC2 console output using AWS CLI.
7. Analyzed operating system and kubelet logs.
8. Identified an IAM role assumption failure.

## Root Cause

The EKS cluster IAM role was incorrectly assigned as the worker node IAM role.

The role was trusted by the EKS service but could not be assumed by EC2 instances.

The kubelet logs revealed the following error:

```text
AssumeRoleUnauthorizedAccess:
EC2 cannot assume the role AmazonEKSAutoClusterRole.
```

As a result, the worker nodes could not obtain AWS credentials, authenticate with the Kubernetes API server, or register with the cluster.

## Remediation

The issue was resolved through the following actions:

1. Created a dedicated IAM role named AmazonEKSAutoNodeRole.
2. Configured an EC2 trust relationship.
3. Attached the required AWS-managed IAM policies:
   - AmazonEKSWorkerNodeMinimalPolicy
   - AmazonEC2ContainerRegistryPullOnly
4. Created an EKS access entry for the new IAM role.
5. Associated the AmazonEKSAutoNodePolicy cluster access policy.
6. Created a custom NodeClass using the correct IAM role.
7. Created a custom NodePool referencing the new NodeClass.
8. Configured a nodeSelector on the NGINX deployment to target the custom NodePool.
9. Verified successful worker node registration and application deployment.

The existing EKS control plane was preserved throughout the remediation.

## Results

| Metric | Before Remediation | After Remediation |
|---|---|---|
| EKS Control Plane | Active | Active |
| EC2 Instance Provisioning | Successful | Successful |
| IAM Role Assumption | Failed | Successful |
| NodeClaim Readiness | Unknown | True |
| Registered Worker Nodes | 0 | 1 |
| NGINX Replicas Running | 0/2 | 2/2 |
| Cluster Recreation | Not performed | Not required |

## Key Learnings

- IAM trust policies and permissions policies serve different purposes.
- An active EKS control plane does not guarantee functional worker nodes.
- Successful EC2 provisioning does not guarantee Kubernetes node registration.
- NodeClaims provide visibility into the worker node provisioning lifecycle.
- Kubernetes scheduling and automated infrastructure provisioning are separate responsibilities.
- NodeSelectors can isolate workloads to specific NodePools.
- EKS access entries provide authorization for AWS IAM identities within an EKS cluster.
- Infrastructure issues can manifest as Kubernetes application scheduling failures.

## Project Structure

```text
eks-auto-mode-troubleshooting/
├── README.md
├── iam/
├── kubernetes/
├── troubleshooting/
└── screenshots/
```

## Project Status

- [x] EKS cluster provisioned
- [x] Root cause identified
- [x] Dedicated IAM node role configured
- [x] Custom NodeClass created
- [x] Custom NodePool created
- [x] Worker node successfully registered
- [x] NGINX deployment validated
- [ ] Disable obsolete built-in NodePools
- [ ] Document resource cleanup procedure

## Conclusion

This project demonstrates a practical infrastructure troubleshooting workflow across Kubernetes, AWS IAM, EC2, and automated compute provisioning.

The original worker node registration failure was successfully resolved by correcting the node identity configuration and implementing custom EKS Auto Mode compute resources without rebuilding the cluster.

## References

- [Amazon EKS Documentation](https://docs.aws.amazon.com/eks/latest/userguide/what-is-eks.html)
- [Amazon EKS Auto Mode](https://docs.aws.amazon.com/eks/latest/userguide/automode.html)
- [Karpenter Documentation](https://karpenter.sh/docs/)
- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [AWS IAM Documentation](https://docs.aws.amazon.com/iam/)
