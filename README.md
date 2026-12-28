# AWS EKS Jenkins CI/CD Pipeline

An automated pipeline that deploys a static website (Waso Strategy) to Amazon EKS. A push to GitHub triggers Jenkins, which builds a Docker image, pushes it to Docker Hub and rolls it out on Kubernetes.

## Architecture

```mermaid
flowchart LR
    Dev([Developer]) -->|git push| GH[GitHub repository]
    GH -->|webhook| J[Jenkins on EC2]
    J -->|docker build and push| DH[(Docker Hub)]
    J -->|kubectl apply and set image| API[EKS API server]
    subgraph EKS[Amazon EKS cluster, ap-south-1]
        API --> D[Deployment: 2 replicas]
        D --> P1[Pod 1: Apache]
        D --> P2[Pod 2: Apache]
        S[Service] --> P1
        S --> P2
    end
    DH -.->|image pull| P1
    DH -.->|image pull| P2
    U([User]) -->|HTTP| S
```

## Pipeline flow

```mermaid
flowchart TD
    A[Code change pushed to GitHub] --> B[GitHub webhook triggers Jenkins]
    B --> C[Clone code]
    C --> D[Build Docker image]
    D --> E[Push build-number and latest tags to Docker Hub]
    E --> F[Configure AWS and EKS access]
    F --> G[Apply manifests and update image]
    G --> H{Rollout successful?}
    H -->|Yes| I[New version is live]
    H -->|No| K[Build marked as failed]
```

## Tools used

| Purpose | Tool |
|---|---|
| Source control | Git, GitHub |
| CI/CD | Jenkins (job `waso-eks-pipeline`) |
| Containers | Docker, Docker Hub (`pranavtatar/docker-repo-5`) |
| Orchestration | Amazon EKS, Kubernetes 1.36 |
| Compute | EC2 `c7i-flex.large` |
| Web server | Apache on Ubuntu |

## Infrastructure

- **Region:** Mumbai (`ap-south-1`)
- **Cluster:** `beautiful-alternative-unicorn` (EKS Auto Mode enabled)
- **Worker nodes:** managed node group `nodegroup4`
- **Servers:** a development server and a Jenkins server

## Repository contents

```text
.
├── aws/  cicd/  github/  kubernetes/   (screenshots)
├── css/  fonts/  images/  js/
├── Dockerfile
├── index.html
├── project-detail.html
└── README.md
```

The Kubernetes manifests (`deployment.yml`, `service.yml`) are stored in `/k8s` on the Jenkins server, and the pipeline script is configured in the Jenkins job.

## 1. EC2 servers

A development server holds the website code and a Jenkins server runs the pipeline. Install Java 21, Jenkins, Git, Docker, AWS CLI and kubectl on the Jenkins server.

![EC2 instances](aws/01-ec2-instances-overview.png)

## 2. EKS cluster and worker node

Create the cluster and a managed node group. Add an EKS access entry for the IAM user and allow port 443 from Jenkins.

![EKS cluster](aws/02-eks-cluster-active.png)

![Node group and node](aws/03-eks-nodegroup-and-node.png)

## 3. GitHub webhook

Add the payload URL `http://<jenkins-ip>:8080/github-webhook/` so that each push triggers Jenkins.

![Webhook](github/04-github-webhook-configured.png)

## 4. Code update

Push the website and `Dockerfile` to GitHub. A change to `index.html` tests the automation.

![Code update](github/05-github-index-html-updated.png)

## 5. Jenkins pipeline

Add Docker Hub and AWS credentials, then create the pipeline job.

![Jenkins builds](cicd/06-jenkins-pipeline-build2.png)

## 6. Docker Hub images

Each build is pushed with its build number and `latest`.

![Docker Hub tags](cicd/07-dockerhub-image-tags.png)

## 7. Kubernetes deployment

```bash
kubectl rollout status deployment/waso-deployment1
kubectl get pods -o wide
```

![Rollout and pods](kubernetes/08-kubectl-rollout-and-pods.png)

## 8. Live website

```bash
curl -I http://<node-public-ip>:<node-port>
```

![HTTP check](kubernetes/09-curl-headers-verification.png)

![Live website](kubernetes/10-live-waso-strategy-browser.png)

## Challenge faced

Node launches failed with `VcpuLimitExceeded` because the account had a limit of 8 On-Demand vCPUs. The node group launched successfully after unused capacity was freed, including stopping the development server.

## Cleanup

To stop AWS charges, delete the Kubernetes Service, the node group and the EKS cluster, terminate the EC2 instances, and delete the IAM access key.

## Credits

Website template by [Tooplate](https://www.tooplate.com/) (Waso Strategy).
