# DESPLIEGUE URGENTE — Tienda Perritos en EKS

Sigue estos pasos EN ORDEN, copiando y pegando los comandos. Ejecuta esto desde
tu máquina con `aws cli`, `kubectl` y `docker` ya instalados (o desde Cloud9 / TAITE 7).

## 0. Variables que debes reemplazar tú

Antes de empezar, ten a mano:
- `<TU_CLUSTER>` → nombre real de tu clúster EKS
- `<TU_REGION>` → ej: us-east-1
- `<TU_ECR_REGISTRY>` → algo como 123456789012.dkr.ecr.us-east-1.amazonaws.com

## 1. Conectar kubectl a tu clúster

```bash
aws eks update-kubeconfig --region <TU_REGION> --name <TU_CLUSTER>
kubectl get nodes      # debe mostrar tus nodos en estado Ready
```

## 2. Crear los repositorios en ECR (si no existen)

```bash
aws ecr create-repository --repository-name tienda-frontend --region <TU_REGION>
aws ecr create-repository --repository-name tienda-backend --region <TU_REGION>
```

## 3. Login a ECR y build de imágenes

```bash
aws ecr get-login-password --region <TU_REGION> | docker login --username AWS --password-stdin <TU_ECR_REGISTRY>

# Backend
cd backend
docker build -t <TU_ECR_REGISTRY>/tienda-backend:latest .
docker push <TU_ECR_REGISTRY>/tienda-backend:latest
cd ..

# Frontend
cd frontend
docker build -t <TU_ECR_REGISTRY>/tienda-frontend:latest .
docker push <TU_ECR_REGISTRY>/tienda-frontend:latest
cd ..
```

## 4. Editar los Deployments con tu registry real

Antes de aplicar, reemplaza en estos 2 archivos `REEMPLAZAR_CON_TU_ECR_REGISTRY` por tu `<TU_ECR_REGISTRY>` real:
- `k8s/backend-deployment.yaml`
- `k8s/frontend-deployment.yaml`

(Búscalo y cámbialo en un editor, o con sed:)
```bash
sed -i "s|REEMPLAZAR_CON_TU_ECR_REGISTRY|<TU_ECR_REGISTRY>|g" k8s/backend-deployment.yaml k8s/frontend-deployment.yaml
```

## 5. Aplicar TODO en orden

```bash
kubectl apply -f k8s/namespace.yaml
kubectl apply -f k8s/mysql-secret.yaml
kubectl apply -f k8s/mysql-init-configmap.yaml
kubectl apply -f k8s/mysql-deployment.yaml
kubectl apply -f k8s/mysql-service.yaml

# Esperar que MySQL esté listo antes de seguir (importante)
kubectl rollout status deployment/tienda-db -n tienda

kubectl apply -f k8s/backend-deployment.yaml
kubectl apply -f k8s/backend-service.yaml
kubectl rollout status deployment/tienda-backend -n tienda

kubectl apply -f k8s/frontend-deployment.yaml
kubectl apply -f k8s/frontend-service.yaml
kubectl rollout status deployment/tienda-frontend -n tienda

kubectl apply -f k8s/backend-hpa.yaml
kubectl apply -f k8s/frontend-hpa.yaml
```

## 6. Verificar que todo esté arriba

```bash
kubectl get pods -n tienda
kubectl get svc -n tienda
kubectl get hpa -n tienda
```

Espera a que todos los pods digan `Running` y `1/1` o `2/2` en READY.

## 7. Obtener la URL pública

```bash
kubectl get svc tienda-frontend -n tienda
```

Busca la columna `EXTERNAL-IP` (va a ser un DNS largo tipo `xxxxx.elb.amazonaws.com`).
Puede tardar 1-3 minutos en aparecer (antes dice `<pending>`, es normal, espera y vuelve a correr el comando).

Abre esa URL en el navegador: **http://<EXTERNAL-IP>**

## 8. Si algo falla — diagnóstico rápido

```bash
# Ver por qué un pod no levanta
kubectl describe pod <nombre-del-pod> -n tienda

# Ver logs del backend (para errores de conexión a MySQL, etc)
kubectl logs deployment/tienda-backend -n tienda

# Ver logs de MySQL
kubectl logs deployment/tienda-db -n tienda

# Si el pod queda en Pending: probablemente faltan nodos o recursos
kubectl get nodes
kubectl describe nodes
```

**Errores comunes:**
- Pod backend en `CrashLoopBackOff` → revisa logs, probablemente MySQL no estaba listo aún (el server.js ya tiene reintentos, dale 1-2 min).
- Pod en `Pending` → falta capacidad en los nodos, o problema de VPC/subredes (revisa tu Actividad 1 como dice el README del profe).
- Frontend carga pero "no se pudieron cargar productos" → revisa que `tienda-backend` Service exista y el backend esté `Running`. Prueba: `kubectl exec -it <pod-frontend> -n tienda -- curl http://tienda-backend:3001/api/health`

## 9. (Para más adelante) Autoscaling necesita metrics-server

Si quieres que el HPA realmente escale por CPU, verifica que el metrics-server esté instalado:

```bash
kubectl get deployment metrics-server -n kube-system
```

Si no existe, instálalo:
```bash
kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml
```

(En AWS Academy a veces da error con TLS — si pasa, dímelo y lo solucionamos con un patch.)
