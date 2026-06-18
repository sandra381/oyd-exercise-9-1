# Exercise 9.1 — Observability

**Curso:** Optimizaciones y Desempeño — Cloud Deployment Automation
**Sesión:** 9 — June 18, 2026
**Repositorio:** `oyd-exercise-9-1`

Módulo de observabilidad en Terraform para FinAPI: log group de CloudWatch,
alarmas de error 5xx y latencia sobre un ALB, una alarma de
`EstimatedCharges` casi en tiempo real (us-east-1) y un budget mensual de
respaldo, todo conectado a SNS notificado por correo.

## Qué se hizo

### Task 1 — Log group y SNS
En `modules/observability/main.tf`:
- `aws_cloudwatch_log_group` con nombre `/finapi/dev`, retención controlada
  por `var.log_retention_days`.
- `aws_sns_topic` `finapi-alerts` para las alarmas de la región default.
- `aws_sns_topic_subscription` con `protocol = "email"`, apuntando a
  `var.notification_email`.

### Task 2 — Alarmas de error 5xx y latencia
Dos `aws_cloudwatch_metric_alarm` sobre el namespace `AWS/ApplicationELB`,
con dimensión `LoadBalancer = var.alb_arn_suffix`:
- **HTTP 5xx**: suma (`statistic = "Sum"`) de `HTTPCode_Target_5XX_Count`
  ≥ 5, en 2 períodos de 60s.
- **Latencia**: promedio (`statistic = "Average"`) de `TargetResponseTime`
  ≥ 1 segundo.

Ambas con `treat_missing_data = "notBreaching"` y notificando al SNS topic
en `alarm_actions` y `ok_actions`.

### Task 3 — Alarma de EstimatedCharges (alias us-east-1)
Las métricas de `AWS/Billing` solo se publican en `us-east-1`, sin importar
la región del resto de la infraestructura. Para esto:
- En `versions.tf` (raíz) se agregó un segundo bloque `provider "aws"` con
  `alias = "us_east_1"` y `region = "us-east-1"`.
- En `modules/observability/main.tf` se declaró
  `configuration_aliases = [aws.us_east_1]` dentro de `required_providers`.
- El recurso `aws_cloudwatch_metric_alarm.estimated_charges` usa
  `provider = aws.us_east_1` explícitamente.
- El alias se pasa al módulo desde el `main.tf` raíz vía
  `providers = { aws = aws, aws.us_east_1 = aws.us_east_1 }`.

#### Problema encontrado y solución real

El primer `apply` falló con:

```
Error: creating CloudWatch Metric Alarm (finapi-estimated-charges):
api error ValidationError: Invalid region us-east-2 specified.
Only us-east-1 is supported.
```

El mensaje sugiere que el problema es el provider/región de la alarma,
pero el `provider = aws.us_east_1` ya estaba correctamente escrito y
correctamente recibido por el módulo. Usando `TF_LOG=debug` se confirmó
que la alarma sí se intentaba crear contra `monitoring.us-east-1`. La
causa real era otra: CloudWatch exige que el `alarm_actions` de una
alarma apunte a un SNS topic que esté en la MISMA región que la alarma.
La alarma vive en us-east-1, pero `finapi-alerts` (el topic original) se
creó en la región default (us-east-2) — por eso AWS lo rechazaba, aunque
el error mencionaba "región" en vez de mencionar el topic.

**Solución:** se creó un segundo SNS topic + suscripción, exclusivamente
en us-east-1, solo para esta alarma:

```hcl
resource "aws_sns_topic" "alerts_us_east_1" {
  provider = aws.us_east_1
  name     = "finapi-alerts-us-east-1"
}

resource "aws_sns_topic_subscription" "alerts_email_us_east_1" {
  provider  = aws.us_east_1
  topic_arn = aws_sns_topic.alerts_us_east_1.arn
  protocol  = "email"
  endpoint  = var.notification_email
}
```

Y se cambió el `alarm_actions` de `estimated_charges` para que apunte a
`aws_sns_topic.alerts_us_east_1.arn` en vez del topic original. Esto
implicó confirmar una segunda suscripción de SNS por correo.

### Task 4 — Budget mensual
`aws_budgets_budget.monthly`, tipo `COST`, mensual, límite
`var.monthly_budget_usd`, con un bloque de notificación al 80% de uso
real, notificando por email.

### Task 5 — Wiring desde la raíz
`main.tf` (raíz) invoca `module "observability"` pasando todas las
variables y el mapa de `providers` con el alias de us-east-1.

## Cómo se ejecutó

```bash
terraform init
terraform plan  -var-file="envs/dev/dev.tfvars"
terraform apply -var-file="envs/dev/dev.tfvars"
```

Después del `apply` se revisó el correo de `notification_email` dos
veces (una por cada SNS topic: el de la región default y el de
us-east-1) y se confirmaron ambas suscripciones desde los links
recibidos. Se verificó en consola que ambas quedaran en Confirmed.

## Outputs

Resultado real de `terraform output` tras el `apply` (guardado también en
`evidence/outputs.txt`):

```
Apply complete! Resources: 9 added, 0 changed, 0 destroyed.

Outputs:

budget_name = "terraform-20260618022526196500000001"
estimated_charges_alarm_name = "finapi-estimated-charges"
http_5xx_alarm_name = "finapi-http-5xx"
latency_alarm_name = "finapi-latency"
log_group_name = {
  "arn" = "arn:aws:logs:us-east-2:121218949493:log-group:/finapi/dev"
  "id" = "/finapi/dev"
  "kms_key_id" = ""
  "log_group_class" = "STANDARD"
  "name" = "/finapi/dev"
  "name_prefix" = ""
  "retention_in_days" = 14
  "skip_destroy" = false
  "tags" = tomap(null) /* of string */
  "tags_all" = tomap({})
}
sns_topic_arn = "arn:aws:sns:us-east-2:121218949493:finapi-alerts"
```

## Evidencias

Capturas tomadas tras el `terraform apply` y la confirmación de SNS,
guardadas en `evidence/`.

### Log group en CloudWatch
![Log group /finapi/dev](evidence/log-group.png)

### Alarma de CloudWatch
![Alarma en estado OK/ALARM](evidence/alarm.png)
![Alarma en estado OK/ALARM](evidence/alarm_2.png)

### Suscripción SNS confirmada
![Suscripción SNS Confirmed](evidence/sns-confirmed.png)
