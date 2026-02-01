---
name: minikube-ops
description: Local Kubernetes cluster operations with Minikube. Handles cluster setup, configuration, and management.
---

# Minikube Operations Skill

Local Kubernetes development cluster management.

## Installation

### macOS
brew install minikube

### Linux
curl -LO https://storage.googleapis.com/minikube/releases/latest/minikube-linux-amd64
sudo install minikube-linux-amd64 /usr/local/bin/minikube

### Windows
choco install minikube

## Cluster Management

### Start Cluster
minikube start --cpus=4 --memory=8192 --disk-size=20g
minikube start --kubernetes-version=v1.28.0

### Configure Addons
minikube addons enable ingress
minikube addons enable metrics-server
minikube addons enable dashboard
minikube addons list

### Service Access
minikube service <service-name> -n <namespace>
minikube tunnel

## Storage Configuration

### Persistent Volumes
minikube ssh "sudo mkdir -p /mnt/data/postgres"
minikube ssh "sudo chmod 777 /mnt/data/postgres"

## Troubleshooting

### Common Issues
minikube status
minikube logs
minikube ssh
minikube delete
minikube start

## Best Practices
1. Allocate sufficient resources
2. Enable necessary addons
3. Use persistent storage
4. Regular cluster cleanup
5. Monitor resource usage
