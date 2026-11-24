helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update

helm install prometheus prometheus-community/kube-prometheus-stack   --namespace monitoring

helm install pg-exporter prometheus-community/prometheus-postgres-exporter \
  --namespace monitoring \
  --set config.datasource.host=database.database.svc.cluster.local \
  --set config.datasource.port="5432" \
  --set config.datasource.database=postgres \
  --set config.datasource.user=postgres \
  --set config.datasource.passwordSecret.name=database-secret \
  --set config.datasource.passwordSecret.key=POSTGRES_PASSWORD \
  --set serviceMonitor.enabled=true \
  --set serviceMonitor.labels.release=prometheus