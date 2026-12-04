# EKS Auto Mode Architecture

## Original Architecture — Before Remediation

The original EKS Auto Mode configuration incorrectly used the cluster IAM role as the worker node IAM role.

Although EC2 instances were successfully provisioned, they could not assume the assigned IAM role and therefore failed to register with Kubernetes.

```mermaid
graph TD
    A[EKS Control Plane] --> B[Built-in NodePools]
    B --> C[Default NodeClass]
    C --> D[AmazonEKSAutoClusterRole]
    D --> E[EC2 Worker Instance]
    E --> F[EC2 Role Assumption Denied]
    F --> G[Node Registration Failed]
    G --> H[NGINX Pods Pending]

    style F fill:#fee2e2,stroke:#dc2626,color:#991b1b
    style G fill:#fee2e2,stroke:#dc2626,color:#991b1b
    style H fill:#fee2e2,stroke:#dc2626,color:#991b1b
```

## Corrected Architecture — After Remediation

A dedicated worker node IAM role was created with the appropriate EC2 trust relationship, IAM permissions, and EKS access policy.

A custom NodeClass and NodePool were introduced without recreating the EKS control plane.

```mermaid
graph TD
    A[EKS Control Plane] --> B[Custom NodePool]
    B --> C[Custom NodeClass]
    C --> D[AmazonEKSAutoNodeRole]
    D --> E[EC2 Worker Instance]
    E --> F[EC2 Authentication Successful]
    F --> G[Worker Node Ready]
    G --> H[NGINX Pod 1 Running]
    G --> I[NGINX Pod 2 Running]

    style F fill:#dcfce7,stroke:#16a34a,color:#166534
    style G fill:#dcfce7,stroke:#16a34a,color:#166534
    style H fill:#dcfce7,stroke:#16a34a,color:#166534
    style I fill:#dcfce7,stroke:#16a34a,color:#166534
```

## IAM and EKS Authorization Architecture

```mermaid
graph TD
    A[EKS Service] -->|AssumeRole| B[AmazonEKSAutoClusterRole]
    B --> C[AWS Infrastructure Management]

    D[EC2 Worker Node] -->|AssumeRole| E[AmazonEKSAutoNodeRole]
    E --> F[IAM Permissions Policies]
    E --> G[EKS Access Entry]
    G --> H[AmazonEKSAutoNodePolicy]
    H --> I[Kubernetes API Authorization]
```

## Component Responsibilities

| Component | Responsibility |
|---|---|
| EKS Control Plane | Manage Kubernetes cluster operations |
| Kubernetes Scheduler | Assign pods to compatible registered nodes |
| EKS Auto Mode | Automatically provision compute capacity |
| NodePool | Define worker node provisioning requirements |
| NodeClass | Define AWS-specific infrastructure configuration |
| NodeClaim | Represent and track an individual provisioned node |
| Cluster IAM Role | Authorize EKS infrastructure management |
| Node IAM Role | Provide AWS credentials to EC2 worker nodes |
| EKS Access Entry | Authorize the node identity within the cluster |
| Kubelet | Register the worker node and manage assigned pods |

## Design Decision

Custom Auto Mode compute resources were introduced to resolve the incorrect node identity configuration while preserving the existing EKS control plane.

The NGINX deployment used a nodeSelector to explicitly target the custom NodePool, isolating the validation workload from the original faulty configuration.

The original built-in NodePools remained configured at the time of successful application validation.
