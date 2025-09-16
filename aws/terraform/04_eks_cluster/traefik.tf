resource "helm_release" "traefik" {
  count      = var.enable_traefik_helm_release ? 1 : 0
  name       = var.traefik_helm_release_name
  namespace  = var.traefik_k8s_namespace
  repository = var.traefik_helm_repository
  chart      = var.traefik_helm_chart
  version    = var.traefik_helm_chart_version
  timeout    = var.traefik_helm_chart_timeout_seconds
  #values = [templatefile("${path.module}/traefik_values.yaml", {}] customizable values
  create_namespace = true
  depends_on = [
    module.eks_blueprints_addons
  ]
}

/*
kubectl get po --namespace traefik
kubectl get svc --namespace traefik --> Copy the Load balancer url and replace 

----
apiVersion: apps/v1
kind: Deployment
metadata:
  name: nginx 
  namespace: default
  labels:
    app: nginx 
spec:
  selector:
    matchLabels:
      app: nginx 
  replicas: 1 
  template:
    metadata:
      labels:
        app: nginx 
    spec:
      containers:
      - name: nginx 
        image: nginx:latest 
        ports:
        - containerPort: 80
---
apiVersion: v1
kind: Service
metadata:
  name:  nginx
  namespace: default
spec:
  selector:
    app:  nginx
  type:  ClusterIP
  ports:
  - name:  http
    port:  80
---
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: nginx
  namespace: default
  annotations: #custom annotations can be used
    traefik.ingress.kubernetes.io/router.entrypoints: websecure
spec:
  rules:
  - host: "<Load balancer url>"
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: nginx
            port:
              number: 80
---
put this into a file called test.yaml
Run kubectl apply -f test.yaml
curl -k https://<Load balancer url>

*/