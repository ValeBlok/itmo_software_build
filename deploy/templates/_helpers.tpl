{{/* Общие метки для всех ресурсов */}}
{{- define "app.labels" -}}
app.kubernetes.io/part-of: {{ .Release.Name }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
helm.sh/chart: {{ .Chart.Name }}-{{ .Chart.Version }}
{{- end }}

{{/*
Метки, по которым Deployment/Service находят свои поды.
Использование: include "app.selectorLabels" (dict "root" . "component" "backend")
*/}}
{{- define "app.selectorLabels" -}}
app.kubernetes.io/instance: {{ .root.Release.Name }}
app.kubernetes.io/component: {{ .component }}
{{- end }}
