#!/bin/bash

# kubectl create namespace argocd

kubectl apply -f "/home/devuser/cicd-rl/jt/deployment/02.monitoring.namespace.yaml"
bash "/home/devuser/cicd-rl/jt/deployment/kube.prometheus.stack.sh"
kubectl apply -f "/home/devuser/cicd-rl/jt/deployment/."
kubectl apply -n argocd --server-side --force-conflicts -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

argocd context add minikube
kubectl config set-context --current --namespace=argocd

res = $("kubectl --namespace monitoring get secrets prometheus-grafana -o jsonpath="{.data.admin-password}" | base64 -d ; echo")
echo $res >> "/home/devuser/cicd-rl/jt/deployment/prom.crd.config"