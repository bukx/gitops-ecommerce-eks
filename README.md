# GitOps E-Commerce Platform on EKS

[![Catalog CI](https://github.com/bukx/gitops-ecommerce-eks/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/bukx/gitops-ecommerce-eks/actions/workflows/ci.yml?query=branch%3Amain)
[![Validate](https://github.com/bukx/gitops-ecommerce-eks/actions/workflows/validate.yml/badge.svg?branch=main&event=push)](https://github.com/bukx/gitops-ecommerce-eks/actions/workflows/validate.yml?query=branch%3Amain+event%3Apush)

Production-style microservices platform deployed on Amazon EKS with Terraform, Helm, Argo CD, Istio, and GitHub Actions. The repo models how a platform team could run GitOps-driven application delivery, service mesh traffic management, and cross-region e-commerce infrastructure from a single codebase.

![Architecture Diagram](docs/architecture.png)

## Why this repo matters

This is one of the strongest portfolio repos because it combines several important concerns in one place: infrastructure provisioning, CI, GitOps delivery, service mesh rollout control, and application-level failover patterns.

## What is included

- Terraform infrastructure for AWS networking, EKS, data stores, and supporting services
- microservice source code under `services/`
- Argo CD and Istio Helm charts
- Kubernetes manifests under `k8s/`
- GitHub Actions workflows under `.github/`
- architecture and supporting docs under `docs/`

## Platform design

- **Infrastructure:** Terraform provisions VPCs, EKS, RDS, ElastiCache, and ECR across two AWS regions
- **Packaging:** Docker images are built from the microservices in `services/`
- **Delivery:** GitHub Actions builds and publishes artifacts
- **GitOps:** Argo CD synchronizes Kubernetes state from Git
- **Traffic control:** Istio routes catalog traffic to the stable deployment.
- **Resilience:** Route 53 supports DNS-based regional failover

## Quick start

```bash
# Provision infrastructure
cd terraform/environments/us-east-1 && terraform init && terraform apply

# Install Argo CD and Istio
helm install argocd helm/argocd/ -n argocd --create-namespace
helm install istio helm/istio/ -n istio-system --create-namespace

# Register an application with Argo CD
kubectl apply -f k8s/base/catalog/argocd-app.yaml

# Push code and let the pipeline deliver the change
git push origin main
```

## Repository layout

```text
.
|-- services/            # microservice code and Dockerfiles
|-- helm/                # Argo CD and Istio Helm charts
|-- k8s/                 # Kubernetes manifests
|-- terraform/           # AWS infrastructure
|-- docs/                # diagrams and supporting documentation
`-- .github/             # GitHub Actions workflows
```

## What this demonstrates

- GitOps-driven Kubernetes delivery on AWS
- stable service mesh routing

The CI workflow builds the catalog image when `services/` or
`.github/workflows/ci.yml` changes on `main`. When ECR publishing is enabled,
CI records the commit-tagged image in the job summary.
Set that image in the Kustomize configuration tracked by Argo CD to roll it out.
- end-to-end platform engineering across CI, IaC, and runtime operations
- practical architecture for a resilient multi-service application


## Optional ECR publishing

CI builds the catalog image on `main` even when AWS is unconfigured. To enable publishing, set the `AWS_DEPLOY_ROLE_ARN` Actions secret to an OIDC role that trusts this repository’s `main` branch and can push to the `catalog-service` ECR repository. Set the `AWS_REGION` Actions variable if the repository is outside `us-east-1`. Run the CI workflow manually from `main` to publish after configuring AWS.
