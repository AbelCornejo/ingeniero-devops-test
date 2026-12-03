
# Prueba Técnica - Ingeniero DevOps Junior

## Sección 1 - Infraestructura como código en AWS (IaC)

### 1. Validación de Terraform

#### Terraform init

```bash
terraform init
```

![Terraform init](seccion-1-iac/evidencias/terraform_init.png)

#### Terraform fmt -check

```bash
terraform fmt -check
```

![Terraform fmt](seccion-1-iac/evidencias/terraform_fmt-check.png)

#### Terraform validate

```bash
terraform validate
```

![Terraform validate](seccion-1-iac/evidencias/terraform_validate.png)

### 2. Análisis de seguridad con Checkov

#### Instalación

```bash
pip install checkov
```

![Instalación de Checkov](seccion-1-iac/evidencias/install_checkov.png)

#### Ejecución

```bash
checkov -d .
```

Al realizar el análisis con "checkov" se identificaron algunos controles fallidos y se procedió con la corrección correspondiente.

#### Resultados

| Resultado | Análisis inicial | Análisis final |
|---|---:|---:|
| Controles aprobados | 65 | 68 |
| Controles fallidos | 8 | 6 |
| Controles omitidos | 0 | 0 |
| Total de controles | 73 | 74 |
| Porcentaje de aprobación | 89.04% | 91.89% |

![Resultados de Checkov](seccion-1-iac/evidencias/checkov_resultados.png)

[Ver resultado completo de Checkov](seccion-1-iac/evidencias/checkov-resultados.txt)

### 3. Hallazgos corregidos

| ID | Hallazgo | Corrección aplicada |
|---|---|---|
| CKV_AWS_126 | Monitoreo detallado de EC2 deshabilitado. | Se procedió en habilitar el monitoreo detallado mediante "monitoring = true". |
| CKV2_AWS_61 | Bucket S3 sin configuración de ciclo de vida. | Se agregó una regla lifecycle para cancelar cargas multipart incompletas después de 7 días (ó los días que deseen). |

### 4. Justificación de los hallazgos restantes

| ID | Hallazgo | Justificación |
|---|---|---|
| CKV_AWS_135 | EC2 sin optimización EBS. | La instancia "t2.micro" solicitada en la prueba no soporta EBS Optimization. |
| CKV_AWS_260 | Puerto HTTP 80 abierto a Internet. | Se mantiene abierto porque es un requisito de la prueba. En producción si se priorizaría el uso de HTTPS. |
| CKV2_AWS_62 | S3 sin notificaciones de eventos. | El bucket de prueba no requiere procesamiento automático de eventos. |
| CKV_AWS_18 | S3 sin registros de acceso. | No se implementó infraestructura adicional ya que se consideró en base al alcance de la prueba. |
| CKV_AWS_144 | S3 sin replicación entre regiones. | La prueba no establece requisitos de replicación multirregional ni recuperación ante desastres. |
| CKV_AWS_145 | S3 sin cifrado mediante KMS. | Se utiliza cifrado sse-s3, evitando agregar permisos adicionales de KMS al rol IAM. |

### 5. Política IAM

Se configuró el rol `ec2-s3-readonly-role` con permisos de solo lectura sobre el bucket S3 y sus objetos.

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": "s3:ListBucket",
      "Resource": "arn:aws:s3:::devops-junior-test-bucket-2026"
    },
    {
      "Effect": "Allow",
      "Action": "s3:GetObject",
      "Resource": "arn:aws:s3:::devops-junior-test-bucket-2026/*"
    }
  ]
}
```

[Ver archivo iam-policy.json](seccion-1-iac/iam-policy.json)

### 6. Principio de mínimo privilegio

Apliqué el principio de mínimo privilegio otorgando solo los permisos `s3:ListBucket` y `s3:GetObject`, así de esa forma evitar permisos innecesarios de escritura y eliminación.

Si se ejecutara el comando `aws s3 cp archivo.txt s3://tu-bucket/` utilizando las credenciales del rol, AWS rechazaría la operación con un error de acceso denegado (`AccessDenied`), ya que el rol no cuenta con el permiso `s3:PutObject`.

---

## Sección 2 - CI/CD

### 1. ¿Cuál es la causa raíz del error de compilación y cómo lo resolverías?

Según el log el problema se debe a una incompatibilidad entre la versión de Java configurada en el proyecto y el JDK que está utilizando Jenkins. Maven está intentando compilar con Java 5 e indica usar la versión 7 o posterior según el log, porque el compilador actual ya no soporta dicha versión.

Primero verificaría las versiones de Java y Maven que está utilizando el agente de Jenkins:

```bash
java -version
javac -version
mvn -version
```

Luego revisaría el archivo xml para poder identificar dónde se está configurando Java 5. Una vez confirmada la compatibilidad del proyecto y del servidor, actualizaría la versión de compilación correspondiente.

Finalmente ejecutaría nuevamente la compilación y verificaría que se haya generado correctamente el archivo.


### 2. ¿Por qué falla el SCP? Lista al menos 3 posibles causas y cómo verificarías cada una.

Según el error "Connection timed out" Jenkins no logra establecer una conexión con el servidor 10.0.1.45 por el puerto 22. Las posibles causas que consideraría serían las siguientes:

**Causa 1: Bloqueo del puerto 22 por el firewall.**

Primero validaría desde Jenkins si existe conectividad hacia el puerto 22 del servidor.

```bash
nc -zv -w 5 10.0.1.45 22
```

Si no existe conexión, revisaría las reglas del firewall en el servidor de destino, dependiendo de cuál esté utilizando. En todo caso que se confirma el bloqueo, habilitaría el acceso SSH únicamente desde la IP autorizada de Jenkins.

**Causa 2: Servicio SSH detenido o escuchando en otro puerto.**

Validaría el estado del servicio SSH en el servidor de destino.

```bash
sudo systemctl status ssh
```

Luego verificaría si el puerto 22 se encuentra en escucha. Si el servicio está detenido, revisaría su configuración y sus logs antes de iniciarlo.

**Causa 3: Problemas de conectividad o quizá enrutamiento.**

Validaría si Jenkins tiene comunicación y una ruta hacia la red privada donde se encuentra el servidor de destino.

También verificaría descartes básicos como por ejemplo que el servidor esté encendido y que la IP configurada en el pipeline sea la correcta. También que la falta de respuesta al ping.

### 3. ¿En qué orden priorizas los arreglos y por qué?

1. Corregiría primero el error de compilación, ya que necesitamos generar correctamente el archivo WAR antes de realizar el despliegue.
2. Revisaría el pipeline de Jenkins, debido a que está intentando ejecutar el SCP a pesar de que la compilación ha fallado. Configuraría el flujo para que el despliegue no se ejecute si falla el build.
3. Resolvería el problema de conectividad SSH, validando el firewall, el servicio SSH y la comunicación entre ambos servidores.
4. Finalmente, ejecutaría nuevamente el pipeline y validaría que el despliegue se haya realizado correctamente y posterior a ello un monitoreo para que la aplicación esté operativa.

---

## Sección 3 - Monitoreo

### Parte A - Identificación de patrones

#### 1. ¿Qué patrón ves en api-payments? ¿Qué hipótesis tienes?

He notado que las alertas de CPU en api-payments superan el 90% alrededor de las 02:15 de la madrugada y suelen durar entre 7 y 11 minutos. Sospecho que a esa hora se ejecuta alguna tarea programada, como un cron, el procesamiento de un gran volumen de transacciones, la generación de reportes o un respaldo.

Para confirmarlo, revisaría las tareas programadas del servidor con `crontab -l`, además de los logs de la aplicación y el historial de métricas de CPU correspondientes a ese horario. Así podría identificar qué proceso está provocando el consumo elevado.

#### 2. ¿Qué harías de inmediato con db-replica Disk > 85% continua?

Primero verificaría el espacio disponible en el servidor para identificar qué partición está presentando un consumo elevado.

```bash
df -h
df -i
```

Luego identificaría los directorios que están ocupando mayor espacio en la partición afectada. Revisaría si el consumo se debe a la acumulación de logs, backups antiguos, archivos temporales o alguna data innecesaria de la bd. Si existen archivos que pueden eliminarse de manera segura, liberaría espacio siguiendo las políticas de retención. Si el consumo corresponde al incremento normal de la bd, evaluaría ampliar el almacenamiento según corresponda.


#### 3. ¿Qué relación hay entre los eventos del 25-May a las 09:45 y 09:47?

Observo que auth-service presenta errores HTTP 5xx a las 09:45 y, dos minutos después, api-payments presenta el mismo tipo de alarma.

Mi hipótesis es que api-payments depende de auth-service para realizar algunas operaciones. Si auth-service presenta problemas, podría afectar posteriormente al servicio de payments, generando un posible fallo. Para confirmarlo, revisaría los logs de ambos servicios durante el mismo intervalo de tiempo, sus dependencias y los errores de comunicación entre ellos.


### Parte B - Comandos Linux

#### 1. Filtrar líneas con ERROR o SEVERE y guardarlas en errores.log.

```bash
grep -E 'ERROR|SEVERE' catalina.log > errores.log
```

#### 2. Contar ocurrencias de OutOfMemoryError.

```bash
grep -o 'OutOfMemoryError' catalina.log | wc -l
```

#### 3. Extraer todas las IPs únicas con formato x.x.x.x.

```bash
grep -oE '\b([0-9]{1,3}\.){3}[0-9]{1,3}\b' catalina.log | sort -u
```

---

## Sección 4 - Scripting

### 1. Script de Health Check

El script se encuentra en Python para verificar la disponibilidad de servicios, teniendo en cuenta lo siguiente según la prueba:

1. Recibe una lista de URLs desde un archivo de texto ("urls.txt").
2. Realiza una petición HTTP GET por cada URL, registra el código de estado, el tiempo de respuesta en milisegundos y determina si el servicio está arriba o caído.
3. Genera automáticamente un archivo CSV con los resultados obtenidos.
4. Muestra en color rojo los servicios caídos en la terminal.
5. Maneja un timeout de 5 segundos mediante excepciones, evitando que el programa termine abruptamente.

Se considera que un servicio está arriba cuando devuelve un código HTTP entre 200 y 299. Las respuestas no exitosas, los errores de conexión y los timeouts se consideran servicios caídos.

### 2. Instrucciones de ejecución

Ingresar al directorio:

```bash
cd seccion4-scripting
```

Ejecutar el script:

```bash
python health_check.py urls.txt
```

### 3. Evidencia de ejecución

![Ejecución del Health Check](seccion4-scripting/evidencias/health_check.png)


### 4. Archivo CSV generado

Los resultados se almacenan automáticamente en el archivo `health_check.csv`, con los siguientes campos según lo indicado en la prueba:

- timestamp
- url
- status_code
- response_time_ms
- estado

Para visualizar su contenido:

```bash
cat health_check.csv
```

![Evidencia del CSV generado](seccion4-scripting/evidencias/evidencia_healthcheck_csv.png)

### 5. Entregables

- [Código fuente - health_check.py](seccion4-scripting/health_check.py)
- [Lista de URLs - urls.txt](seccion4-scripting/urls.txt)
- [Resultados - health_check.csv](seccion4-scripting/health_check.csv)