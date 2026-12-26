# Azure Enterprise Terraform & DevOps POC (`azure-poc-network-lab`)

An enterprise-grade Infrastructure as Code (IaC) reference implementation demonstrating **zero-secret authentication**, **hardened remote state management**, and **GitOps CI/CD governance** using **Terraform**, **Microsoft Azure**, and **Azure DevOps**.

---

## 🏗️ Architecture Overview

```text
+-------------------+      Pull Request       +-----------------------------------+

|  Feature Branch   | ----------------------> |    Azure Repos ('main' branch)    |
+-------------------+                         |  - Branch Policies & PR Checks    |
                                              +-----------------+-----------------+
                                                                |
                                            Triggers CI/CD      v
+---------------------------------------------------------------------------------+

|                         Azure DevOps Multi-Stage Pipeline                       |
|                                                                                 |
|   +-----------------------+       +---------------+       +-----------------+   |
|   | Stage 1: Plan         | ----> | tfplan        | ----> | 'prod' Gate     |   |
|   | (fmt, validate, plan) |       | (Artifact)    |       | Manual Approval |   |
|   +-----------+-----------+       +---------------+       +--------+--------+   |
|               |                                                    |            |
|               |                                           Approved v            |
|               |                                           +-----------------+   |
|               |                                           | Stage 2: Apply  |   |
|               |                                           | (or Destroy)    |   |
|               |                                           +--------+--------+   |
+---------------|----------------------------------------------------|------------+

                |                                                    |
                +-----------------------+----------------------------+
                                        |
                                        | Passwordless OIDC (No Secrets)
                                        v
                        +-------------------------------+

                        |      Microsoft Entra ID       |
                        | (Workload Identity Federation)|
                        +-------+---------------+-------+

                                |               |
         Entra ID RBAC          |               |  Subscription RBAC
  (Storage Blob Data Contrib.)  |               |  (Contributor)
                                v               v
                +-----------------------+   +-----------------------+

                | Azure Storage Backend |   |  Azure Infrastructure |
                | - Access Keys: OFF    |   |  - Resource Groups    |
                | - Versioning: ON      |   |  - VNets / Subnets    |
                | - Soft-Delete: 14d    |   |  - NSGs               |
                +-----------------------+   +-----------------------+
