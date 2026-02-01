---
name: kubectl-ai
description: Kubernetes AI operations using kubectl-ai. Provides intelligent cluster management, deployment, and troubleshooting capabilities.
---

# kubectl-ai Skill

Intelligent Kubernetes operations powered by AI.

## Installation
pip install kubectl-ai
kubectl-ai --version

## Capabilities

### Deployment Operations
kubectl-ai "deploy the todo frontend with 2 replicas"
kubectl-ai "create deployment for backend service"
kubectl-ai "update frontend image to version 2.0"

### Scaling
kubectl-ai "scale the backend to 5 replicas"
kubectl-ai "scale down frontend to save resources"

### Troubleshooting
kubectl-ai "check why pods are crashing"
kubectl-ai "find pods with high memory usage"
kubectl-ai "show me failing deployments"

### Resource Management
kubectl-ai "show resource usage by namespace"
kubectl-ai "list all services in todo namespace"

## Usage Patterns

### Progressive Deployment
1. Start with simple intent
2. Review suggested commands
3. Execute with confirmation
4. Validate results

### Example Workflow
kubectl-ai "deploy todo backend with image todo-backend:v1"
kubectl-ai "check if backend pods are running"
kubectl-ai "scale backend to 3 replicas"
kubectl-ai "show backend pod status"

## Best Practices
1. Use natural language descriptions
2. Be specific about namespaces
3. Verify before executing
4. Monitor after changes
5. Document commands used
