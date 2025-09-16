
# 🚀 Private EKS Cluster Setup for POC Applications

## 🛠 Prerequisites

Make sure you have the following tools installed:

- [AWS CLI](https://docs.aws.amazon.com/cli/latest/userguide/install-cliv2.html)
- [kubectl](https://kubernetes.io/docs/tasks/tools/)
- [Helm](https://helm.sh/docs/intro/install/)
- [Terraform](https://developer.hashicorp.com/terraform/downloads)

---

## 📦 What This Setup Includes

This codebase provisions:

- An **EKS Kubernetes cluster**
- **AWS Load Balancer Controller**
- **External DNS**
- **Traefik Ingress Controller**

### ⚠️ Notes:

- **ACM certificates** are not yet configured — required for HTTPS support.
- **Cloudflare integration** needs proper setup (e.g., token secrets).
- **Traefik** deploys successfully and creates a LoadBalancer, but full functionality (TLS, DNS routing) needs further testing.
- Lack of certificates is currently a **blocker for further testing**.

---

## 🚀 Terraform Deployment Steps

> ⚠️ Run these commands **in the exact order below** to avoid dependency issues.

```bash
terraform init && terraform validate && terraform plan

terraform apply -target="module.vpc" -auto-approve

terraform apply -target="module.eks" -auto-approve

terraform apply --auto-approve

aws eks --region ca-central-1 update-kubeconfig --name <your-cluster-name>
```

---

## ⚙️ Install Traefik (Post-Cluster Setup)

> These steps will be automated in future versions.

```bash
kubectl create namespace traefik

helm repo add traefik https://helm.traefik.io/traefik

helm repo update

# Optional: Check available versions
helm search repo traefik/traefik --versions

helm install traefik  --namespace traefik --set dashboard.enabled=true traefik/traefik

# Verify Traefik is running and created a LoadBalancer
kubectl get pods --namespace traefik
```

---

## ✅ Verify Installations

```bash
kubectl -n kube-system get pods | grep aws-load-balancer-controller

kubectl logs -f -n kube-system $(kubectl get pods -n kube-system -l app.kubernetes.io/name=aws-load-balancer-controller -o jsonpath="{.items[0].metadata.name}")

kubectl logs -f -n kube-system $(kubectl get pods -n kube-system -l app=external-dns -o jsonpath="{.items[0].metadata.name}")

kubectl logs -f -n traefik $(kubectl get pods -n traefik -l app.kubernetes.io/name=traefik -o jsonpath="{.items[0].metadata.name}")
```

---

## 🔐 AWS Authentication

> Export your AWS credentials to avoid authentication issues during CLI commands.

```bash
export AWS_ACCESS_KEY_ID=<your-access-key>
export AWS_SECRET_ACCESS_KEY=<your-secret-key>
export AWS_DEFAULT_REGION=ca-central-1
```

---

## 🧭 Next Steps (To-Do)

- [ ] Automate Traefik installation and configuration
- [ ] Add ACM + Cloudflare DNS integration
- [ ] Automate TLS certificate provisioning
- [ ] Add monitoring/logging stack (e.g., SigNoz)
- [ ] How do teams or engineers have access to the EKS cluster via CLI



### local execution 
- make this files executable
- `bash _local/runTerraform.sh plan` or any terraform command 
